--[[ Wargames Rotation Helper - Motor/Rotaciones.lua
     Rotaciones de fábrica y propias: leerlas, prepararlas, elegir la que toca y guardarlas.
     Una rotación = { nombre, clase, arbol, cura, cuando, aoe, pasos = { { s = sección, id = 47486 | "obj:33447" | "ran:13", cond = texto, esp, off } } }
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local R = { fabrica = {}, orden = {} }
A.Rot = R

R.SECCIONES = { "P", "A", "C", "I", "D", "B" }
R.NOMBRE = { P = "Un objetivo", A = "Varios objetivos", C = "Reutilizaciones", I = "Cortar", D = "Supervivencia", B = "Preparación" }
R.AYUDA = {
	P = "La rotación de siempre, de mayor a menor prioridad. Se enseña el primero que se pueda usar.",
	A = "Se usa cuando hay varios enemigos (o si lo fijas tú). Si está vacía, manda «Un objetivo».",
	C = "Habilidades grandes. Salen en su propia fila cuando están listas.",
	I = "Sale aparte, con un aviso, cuando el objetivo lanza algo que se puede cortar.",
	D = "Defensas y curas propias. Salen aparte cuando se cumple su condición.",
	B = "Fuera de combate: beneficios, venenos y formas que te faltan.",
}

-- Rotaciones de fábrica: texto con una línea por paso -> "P 47486 | condición -- comentario". "P*" = espera al recurso.
function R.Fabrica(def, texto)
	def.pasos = {}
	for linea in texto:gmatch("[^\r\n]+") do
		linea = A.Trim((linea:gsub("%-%-.*$", "")))
		local s, esp, id, cond = linea:match("^(%u)(%*?)%s+([%w:]+)%s*|?%s*(.-)$")
		if s then def.pasos[#def.pasos + 1] = { s = s, esp = esp == "*" or nil, id = tonumber(id) or id, cond = cond ~= "" and cond or nil } end
	end
	def.fabrica = true
	R.fabrica[def.uid] = def
	R.orden[#R.orden + 1] = def
end

-- ---------------------------------------------------------------- pasos

function R.InfoPaso(p)
	local id = p.id
	if type(id) == "string" then
		local t, n = id:match("^(%a+):(%d+)$")
		n = tonumber(n)
		if t == "ran" and n then
			local link = GetInventoryItemLink("player", n)
			local nombre = link and link:match("%[(.-)%]") or (n == 13 and "Abalorio de arriba" or n == 14 and "Abalorio de abajo" or "Ranura " .. n)
			return nombre, GetInventoryItemTexture("player", n) or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket", "ran", n
		elseif t == "obj" and n then
			local nombre, _, _, _, _, _, _, _, _, tex = GetItemInfo(n)
			return nombre or ("Objeto " .. n), tex or GetItemIcon(n) or "Interface\\Icons\\INV_Misc_QuestionMark", "obj", n
		end
		return id, "Interface\\Icons\\INV_Misc_QuestionMark", "?", 0
	end
	local nombre, _, tex = GetSpellInfo(id)
	return nombre or ("Hechizo " .. tostring(id)), tex or "Interface\\Icons\\INV_Misc_QuestionMark", "hechizo", id
end

-- Lo que escribe el jugador (id, nombre, enlace, abalorio1...) -> id de paso
function R.Interpretar(t)
	t = A.Trim(t)
	local h = t:match("Hspell:(%d+)") or t:match("^(%d+)$")
	if h then h = tonumber(h); return GetSpellInfo(h) and h or nil end
	local o = t:match("Hitem:(%d+)") or t:match("^obj:(%d+)$")
	if o then return "obj:" .. o end
	local r = t:match("^ran:(%d+)$")
	if r and tonumber(r) >= 1 and tonumber(r) <= 19 then return "ran:" .. r end
	local l = t:lower()
	if l == "abalorio1" then return "ran:13" elseif l == "abalorio2" then return "ran:14" end
	local link = t ~= "" and GetSpellLink(t)
	h = link and link:match("Hspell:(%d+)")
	return h and tonumber(h) or nil
end

-- Prepara una rotación para el motor: condiciones leídas y pasos repartidos por secciones
function R.Compilar(rot)
	local c = { rot = rot, cuando = A.Cond.Leer(rot.cuando) or {} }
	for _, s in ipairs(R.SECCIONES) do c[s] = {} end
	for i, p in ipairs(rot.pasos) do
		local cond = A.Cond.Leer(p.cond)
		if cond and c[p.s] and not p.off then
			local l = c[p.s]
			local _, _, tipo, n = R.InfoPaso(p)
			l[#l + 1] = { i = i, p = p, tipo = tipo, n = n, cond = cond, esp = p.esp }
		end
	end
	return c
end

-- ---------------------------------------------------------------- elegir

function R:DeClase(clase)
	local out = {}
	for _, d in ipairs(self.orden) do if d.clase == clase then out[#out + 1] = d end end
	for _, d in pairs(A.db.rotaciones) do if d.clase == clase then out[#out + 1] = d end end
	table.sort(out, function(a, b)
		if (a.fabrica or false) ~= (b.fabrica or false) then return a.fabrica or false end
		if a.arbol ~= b.arbol then return (a.arbol or 9) < (b.arbol or 9) end
		return a.uid < b.uid
	end)
	return out
end

function R:Dame(uid) return uid and (A.db.rotaciones[uid] or self.fabrica[uid]) or nil end

local comp = {}
function R:Compilada(rot)
	if not comp[rot.uid] then comp[rot.uid] = R.Compilar(rot) end
	return comp[rot.uid]
end
function R:Cambiada(uid) if uid then comp[uid] = nil else wipe(comp) end; self.sucia = true end

-- La que toca ahora: la fijada a mano o, si no, la de tu árbol cuyo «cuando» se cumpla
function R:Activa()
	local fija = self:Dame(A.pj[A.Spec()])
	if fija and fija.clase == A.Clase() then return self:Compilada(fija), true end
	if not self.auto or self.sucia then
		self.auto = {}
		self.sucia = nil
		local arbol, puntos = A.Arbol()
		if puntos > 0 then
			for _, d in ipairs(self.orden) do
				if d.clase == A.Clase() and d.arbol == arbol then self.auto[#self.auto + 1] = d end
			end
		else
			for _, d in ipairs(self.orden) do if d.clase == A.Clase() and d.inicio then self.auto[1] = d; break end end
			if not self.auto[1] then for _, d in ipairs(self.orden) do if d.clase == A.Clase() then self.auto[1] = d; break end end end
		end
	end
	for _, d in ipairs(self.auto) do
		local c = self:Compilada(d)
		if A.Cond.Cumple(c.cuando) then return c, false end
	end
	return self.auto[1] and self:Compilada(self.auto[1]), false
end

function R:Fijar(uid)
	A.pj[A.Spec()] = uid
	self.sucia = true
end

function R:Iniciar()
	local function Sucia() R.sucia = true end
	for _, e in ipairs({ "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_ENTERING_WORLD" }) do A:On(e, Sucia) end
end

-- ---------------------------------------------------------------- propias

function R:Nueva(nombre, base)
	A.db.nSerie = A.db.nSerie + 1
	local uid = "u" .. time() .. "_" .. A.db.nSerie
	local d = base and A.Copiar(base) or { clase = A.Clase(), arbol = (A.Arbol()), pasos = {} }
	d.uid, d.fabrica, d.nombre = uid, nil, nombre
	d.autor = d.autor or UnitName("player")
	A.db.rotaciones[uid] = d
	return d
end

function R:Borrar(uid)
	A.db.rotaciones[uid] = nil
	for _, pj in pairs(A.db.personajes) do for s, u in pairs(pj) do if u == uid then pj[s] = nil end end end
	self:Cambiada(uid)
end

-- Comprueba una rotación que viene de fuera. Solo pasan los campos conocidos.
function R.Limpiar(t)
	if type(t) ~= "table" or type(t.pasos) ~= "table" or not A.NOMBRE_CLASE[t.clase or ""] then return nil, "no es una rotación" end
	local d = { clase = t.clase, nombre = tostring(t.nombre or "Importada"):gsub("|", ""):sub(1, 40), autor = tostring(t.autor or "?"):gsub("|", ""):sub(1, 24),
		arbol = tonumber(t.arbol), cura = t.cura and true or nil, aoe = tonumber(t.aoe), pasos = {} }
	if type(t.cuando) == "string" and A.Cond.Leer(t.cuando) then d.cuando = t.cuando end
	for i, p in ipairs(t.pasos) do
		if i > 200 then break end
		if type(p) == "table" and R.NOMBRE[p.s or ""] and (type(p.id) == "number" or (type(p.id) == "string" and p.id:find("^%a+:%d+$"))) then
			local cond = type(p.cond) == "string" and p.cond or nil
			local ok, err = A.Cond.Leer(cond)
			if not ok then return nil, "el paso " .. i .. " falla: " .. err end
			d.pasos[#d.pasos + 1] = { s = p.s, id = p.id, cond = cond, esp = p.esp and true or nil, off = p.off and true or nil }
		end
	end
	if #d.pasos == 0 then return nil, "la rotación está vacía" end
	return d
end
