--[[ Wargames Rotation Helper - Motor/Vigia.lua
     Vigías: grupos de barras o de iconos que siguen lo que tú elijas (efectos, reutilizaciones, objetos, tótems...).
     Grupo = { nombre, forma = "barras"|"iconos", clase, arbol, ver, cond, pos, aspecto..., items = { vigía, ... } }
     Vigía = { tipo, ids = "47465, Desgarrar", u = unidad, mia, cuando = "si"|"no"|"siempre", dur, cond, color, parpadea, sonido, mensaje, texto }
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local E = A.E
local V = { internos = {}, ajenos = {}, dr = {}, golpe = {} }
A.Vigia = V

-- { clave, nombre, ayuda, usa unidad, nombres de los estados si / no }
V.TIPOS = {
	{ "buff", "Beneficio", "Un efecto bueno en ti, tu objetivo, tu foco, tu mascota o alguien del grupo.", true, "Si está", "Si falta" },
	{ "debuff", "Perjuicio", "Un efecto malo: tus daños con el tiempo, aturdimientos, debilitaciones...", true, "Si está", "Si falta" },
	{ "cd", "Reutilización", "Cuánto le queda a un hechizo para estar listo.", false, "Si está listo", "Si se recarga" },
	{ "usable", "Reactivo", "Hechizos que solo se pueden usar a veces: Abrumar, Ejecutar, Martillo de cólera...", false, "Si se puede", "Si no se puede" },
	{ "objeto", "Objeto", "Un objeto por número, nombre o enlace. Para lo que llevas puesto, el hueco: 13 y 14 son los abalorios, 10 los guantes.", false, "Si está listo", "Si se recarga" },
	{ "interno", "Recarga interna", "Tiempo hasta que un abalorio o encantamiento puede volver a saltar. Con la caja vacía sigue el último que haya saltado.", false, "Si puede saltar", "Si se recarga" },
	{ "totem", "Tótem", "1 fuego, 2 tierra, 3 agua, 4 aire; o el nombre del tótem. También la gárgola y los treants cuentan como tótem en algunos casos.", false, "Si está", "Si falta" },
	{ "arma", "Mejora de arma", "Venenos, aceites y armas de chamán: 16 principal, 17 secundaria.", false, "Si está", "Si falta" },
	{ "runa", "Runa", "Runas 1 y 2 sangre, 3 y 4 profana, 5 y 6 escarcha.", false, "Si está lista", "Si se recarga" },
	{ "lanza", "Lanzamiento", "Lo que está lanzando una unidad. Con la caja vacía, cualquier hechizo.", true, "Si lanza", "Si no lanza" },
	{ "golpe", "Próximo golpe", "Tiempo hasta tu próximo golpe blanco: 16 principal, 17 secundaria, 18 a distancia.", false, "Si ya sale", "Si se recarga" },
	{ "ajeno", "Recarga ajena", "Reutilización de un hechizo que usa otra persona. Escribe la duración en segundos.", false, "Si no lo ha usado", "Si se recarga" },
	{ "dr", "Resistencia a control", "Los 18 segundos de rendimiento decreciente tras un control en tu objetivo. El número son los controles seguidos.", false, "Si no hay", "Mientras dura" },
	{ "cond", "Solo condición", "Enseña el icono de un hechizo cuando se cumple la condición extra.", false, "Si se cumple", "Si no se cumple" },
}
V.TIPO = {}
for _, t in ipairs(V.TIPOS) do V.TIPO[t[1]] = t end
V.UNIDADES = { { "player", "Tú" }, { "target", "Objetivo" }, { "focus", "Foco" }, { "pet", "Mascota" }, { "grupo", "Grupo" }, { "mouseover", "Ratón" }, { "targettarget", "Su objetivo" }, { "boss1", "Jefe" } }
local UNIDAD = {}
for _, u in ipairs(V.UNIDADES) do UNIDAD[u[1]] = true end
V.SONIDOS = { { "", "Ninguno" }, { "Sound\\Interface\\MapPing.wav", "Suave" }, { "Sound\\Interface\\ReadyCheck.wav", "Aviso" }, { "Sound\\Interface\\RaidWarning.wav", "Alarma" }, { "Sound\\Doodad\\BellTollAlliance.wav", "Campana" } }
local INTERROGANTE = "Interface\\Icons\\INV_Misc_QuestionMark"
-- tipos cuyo tiempo corre mientras NO están listos
local RECARGA = { cd = true, objeto = true, interno = true, runa = true, golpe = true, ajeno = true, dr = true }

-- ---------------------------------------------------------------- ayudas

-- tipos en los que el número no es un hechizo
V.CRUDO = { objeto = true, totem = true, arma = true, golpe = true, runa = true }
local partes = setmetatable({}, { __mode = "k" })
-- "47465, Desgarrar" -> { { id =, nombre = }, ... } por orden de prioridad
function V.Partes(it)
	local c = partes[it]
	if c and c.src == it.ids then return c end
	c = { src = it.ids }
	for t in (it.ids or ""):gmatch("[^,;]+") do
		t = A.Trim(t)
		if t ~= "" then
			local id = tonumber(t)
			c[#c + 1] = { id = id, nombre = (V.CRUDO[it.tipo] and not (it.tipo == "totem" and id and id > 4) and t) or A.NombreHechizo(t) or t }
		end
	end
	partes[it] = c
	return c
end

local condi = setmetatable({}, { __mode = "k" })
local function Cond(x)
	local c = condi[x]
	if not c or c.src ~= x.cond then
		c = { src = x.cond, g = A.Cond.Leer(x.cond) or {} }
		condi[x] = c
		if (x.cond or ""):find("vida_min") or (x.cond or ""):find("heridos") then E.quiereAliados = true end
	end
	return A.Cond.Cumple(c.g)
end

local function Icono(p)
	local _, _, t = GetSpellInfo(p.id or p.nombre)
	return t
end

-- ---------------------------------------------------------------- registro de combate

local vigilados, finales = {}, {}
function V:Vigilar()
	wipe(vigilados)
	for _, g in ipairs(self:Grupos()) do
		for _, it in ipairs(g.items) do
			if it.tipo == "interno" or it.tipo == "ajeno" or it.tipo == "dr" then
				for _, p in ipairs(V.Partes(it)) do
					vigilados[p.nombre] = vigilados[p.nombre] or {}
					vigilados[p.nombre][it.tipo] = true
				end
			end
		end
	end
end

local function Golpe(mano, ahora)
	local v, v2 = UnitAttackSpeed("player")
	if mano == 18 then v = UnitRangedDamage("player") elseif mano == 17 then v = v2 end
	if v and v > 0 then V.golpe[mano] = V.golpe[mano] or {}; V.golpe[mano].fin, V.golpe[mano].dur = ahora + v, v end
end
local function Blanco()
	local ahora = GetTime()
	local _, v2 = UnitAttackSpeed("player")
	local mano = 16
	-- el registro no dice la mano: se apunta a la que más cerca estaba de golpear
	if v2 then
		local a, b = V.golpe[16], V.golpe[17]
		if not b then mano = a and a.fin - ahora > 0.4 and 17 or 16
		elseif a and math.abs(b.fin - ahora) < math.abs(a.fin - ahora) then mano = 17 end
	end
	Golpe(mano, ahora)
end

A:On("COMBAT_LOG_EVENT_UNFILTERED", function(_, _, sub, og, oq, _, dg, _, _, id, nombre)
	local yo = UnitGUID("player")
	if og == yo and (sub == "SWING_DAMAGE" or sub == "SWING_MISSED") then Blanco(); return end
	if sub == "SPELL_AURA_APPLIED" or sub == "SPELL_AURA_REFRESH" or sub == "SPELL_DAMAGE" or sub == "SPELL_ENERGIZE" then
		local w = vigilados[nombre]
		if og == yo and (A.Internos[id] or (w and w.interno)) then
			local x = V.internos[nombre]
			local dur = A.Internos[id]
			-- mientras se recarga no puede volver a saltar: otra aplicación es la misma activación
			if not x or GetTime() - x.t > (dur or 5) - 1 then V.internos[nombre] = { t = GetTime(), dur = dur, id = id } end
		end
		if sub == "SPELL_AURA_APPLIED" and w and w.dr then
			local k = dg .. nombre
			local x = V.dr[k] or { n = 0 }
			x.n = (x.t and GetTime() - x.t < 18) and x.n + 1 or 1
			x.t, V.dr[k] = nil, x
		end
	elseif sub == "SPELL_AURA_REMOVED" then
		local w = vigilados[nombre]
		if w and w.dr then local k = dg .. nombre; V.dr[k] = V.dr[k] or { n = 1 }; V.dr[k].t = GetTime() end
	elseif sub == "SPELL_CAST_SUCCESS" and og ~= yo then
		local w = vigilados[nombre]
		if w and w.ajeno then V.ajenos[nombre] = { t = GetTime(), quien = oq, id = id } end
	end
end)
A:On("PLAYER_REGEN_ENABLED", function() wipe(V.dr) end)
-- golpes especiales que sustituyen al blanco, y el disparo automático
local especial
A:On("UNIT_SPELLCAST_SUCCEEDED", function(_, u, n)
	if u ~= "player" then return end
	if not especial then
		especial = {}
		for _, id in ipairs({ 78, 845, 6807, 1464, 56815 }) do especial[A.NombreHechizo(id) or id] = 16 end
		especial[A.NombreHechizo(75) or 75] = 18
	end
	if especial[n] then Golpe(especial[n], GetTime()) end
end)

-- ---------------------------------------------------------------- leer cada tipo

-- Cada lector rellena r (si, fin, dur, cuenta, tex, nombre, nota) y devuelve false si no se puede vigilar ahora
local Lee = {}

local grupoUnidades, grupoT = {}, 0
local function UnidadesGrupo()
	if GetTime() - grupoT > 1 then
		grupoT = GetTime(); wipe(grupoUnidades)
		local n = GetNumRaidMembers()
		if n > 0 then for i = 1, n do grupoUnidades[i] = "raid" .. i end
		else grupoUnidades[1] = "player"; for i = 1, GetNumPartyMembers() do grupoUnidades[i + 1] = "party" .. i end end
	end
	return grupoUnidades
end

local function Aura(it, r, filtro)
	if it.mia then filtro = filtro .. "|PLAYER" end
	local u = it.u or "player"
	if u == "grupo" then
		-- el que antes se acaba de los que lo llevan
		for _, p in ipairs(V.Partes(it)) do
			for _, m in ipairs(UnidadesGrupo()) do
				local n, _, tex, c, _, dur, fin = UnitAura(m, p.nombre, nil, filtro)
				if n and (not r.si or (fin or 0) < (r.fin or 0)) then
					r.si, r.tex, r.cuenta, r.dur, r.fin, r.nombre, r.nota = true, tex, c, dur, fin, n, UnitName(m)
				end
			end
			if r.si then return end
		end
		return
	end
	if not UnitExists(u) or UnitIsDeadOrGhost(u) then return false end
	for _, p in ipairs(V.Partes(it)) do
		local n, _, tex, c, _, dur, fin = UnitAura(u, p.nombre, nil, filtro)
		if n then r.si, r.tex, r.cuenta, r.dur, r.fin, r.nombre = true, tex, c, dur, fin, n; return end
	end
	-- «si falta» un perjuicio solo tiene sentido en un enemigo
	if filtro:find("HARMFUL") and u ~= "player" and not UnitCanAttack("player", u) then return false end
end
function Lee.buff(it, r) return Aura(it, r, "HELPFUL") end
function Lee.debuff(it, r) return Aura(it, r, "HARMFUL") end

local function Recarga(r, ini, dur)
	if ini and ini > 0 and dur and dur > 1.6 and ini + dur > GetTime() then r.si, r.fin, r.dur = false, ini + dur, dur else r.si = true end
end
function Lee.cd(it, r)
	local algo
	for _, p in ipairs(V.Partes(it)) do
		if A.Conocido(p.nombre) then
			local ini, dur = GetSpellCooldown(p.nombre)
			local antes = r.fin
			local x = { }
			Recarga(x, ini, dur)
			if not algo or x.si or (x.fin or 0) < (antes or 0) then
				r.si, r.fin, r.dur, r.nombre, r.tex = x.si, x.fin, x.dur, p.nombre, Icono(p)
				local _, sin = IsUsableSpell(p.nombre)
				r.sinRecurso = sin
				r.lejos = IsSpellInRange(p.nombre, "target") == 0
			end
			algo = true
			if x.si then return end
		end
	end
	if not algo then return false end
end
function Lee.usable(it, r)
	for _, p in ipairs(V.Partes(it)) do
		if A.Conocido(p.nombre) then
			r.nombre, r.tex = p.nombre, Icono(p)
			if IsUsableSpell(p.nombre) and E:Resta(p.nombre) <= 1.5 then r.si = true; return end
		end
	end
	if not r.nombre then return false end
end
function Lee.objeto(it, r)
	for _, p in ipairs(V.Partes(it)) do
		local n = p.id
		if n and n <= 19 then
			local link = GetInventoryItemLink("player", n)
			if link then
				r.tex, r.nombre = GetInventoryItemTexture("player", n), link:match("%[(.-)%]")
				local ini, dur = GetInventoryItemCooldown("player", n)
				Recarga(r, ini, dur); return
			end
		else
			local nombre, link, _, _, _, _, _, _, _, tex = GetItemInfo(n or p.nombre)
			local id = n or (link and tonumber(link:match("item:(%d+)")))
			local c = id and GetItemCount(id, nil, true) or 0
			if c > 0 or (id and IsEquippedItem(id)) then
				r.tex, r.nombre, r.cuenta = tex, nombre, c
				local ini, dur = GetItemCooldown(id)
				Recarga(r, ini, dur); return
			end
		end
	end
	return false
end
local orden = {}
function Lee.interno(it, r, w)
	local ahora, x, nombre = GetTime(), nil, nil
	local l = V.Partes(it)
	if #l == 0 then
		wipe(orden)
		for n, v in pairs(V.internos) do if v.dur and ahora < v.t + v.dur then orden[#orden + 1] = v; v.nombre = n end end
		table.sort(orden, function(a, b) return a.t < b.t end)
		x = orden[w and w.k or 1]
		if not x then return false end
		nombre = x.nombre
	else
		for _, p in ipairs(l) do local v = V.internos[p.nombre]; if v and (not x or v.t > x.t) then x, nombre = v, p.nombre end end
	end
	if x then
		local _, _, t = GetSpellInfo(x.id)
		r.tex, r.nombre = t, nombre
		Recarga(r, x.t, it.dur or x.dur or 45)
	else r.si = true end
end
function Lee.ajeno(it, r)
	local x
	for _, p in ipairs(V.Partes(it)) do local v = V.ajenos[p.nombre]; if v and (not x or v.t > x.t) then x = v; r.nombre = p.nombre end end
	if not x then r.si = true; return end
	local _, _, t = GetSpellInfo(x.id)
	r.tex, r.nota = t, x.quien
	Recarga(r, x.t, it.dur or 60)
end
function Lee.dr(it, r)
	local g = UnitGUID("target")
	if not g then return false end
	local x
	for _, p in ipairs(V.Partes(it)) do local v = V.dr[g .. p.nombre]; if v and v.t and (not x or v.t > x.t) then x = v; r.nombre = p.nombre end end
	if not x then r.si = true; return end
	r.cuenta = x.n
	Recarga(r, x.t, it.dur or 18)
end
function Lee.totem(it, r)
	local l = V.Partes(it)
	for i = 1, 4 do
		local hay, n, ini, dur, tex = GetTotemInfo(i)
		if hay and n and n ~= "" and ini + dur > GetTime() then
			for _, p in ipairs(l) do
				if p.id == i or (n:find(p.nombre, 1, true)) then r.si, r.fin, r.dur, r.tex, r.nombre = true, ini + dur, dur, tex, n; return end
			end
		end
	end
end
function Lee.arma(it, r)
	local ran = (it.ids or ""):find("17") and 17 or 16
	if not GetInventoryItemLink("player", ran) or (ran == 17 and not OffhandHasWeapon()) then return false end
	local m, mt, mc, o, ot, oc = GetWeaponEnchantInfo()
	r.tex = GetInventoryItemTexture("player", ran)
	r.nombre = ran == 16 and "Arma principal" or "Arma secundaria"
	if ran == 17 then m, mt, mc = o, ot, oc end
	if m then r.si, r.dur, r.fin, r.cuenta = true, 1800, GetTime() + (mt or 0) / 1000, mc end
end
local RUNA = { "Interface\\PlayerFrame\\UI-PlayerFrame-Deathknight-Blood", "Interface\\PlayerFrame\\UI-PlayerFrame-Deathknight-Unholy", "Interface\\PlayerFrame\\UI-PlayerFrame-Deathknight-Frost", "Interface\\PlayerFrame\\UI-PlayerFrame-Deathknight-Death" }
local RUNAN = { "Sangre", "Profana", "Escarcha", "Muerte" }
function Lee.runa(it, r)
	if A.Clase() ~= "DEATHKNIGHT" then return false end
	local i = tonumber((it.ids or ""):match("[1-6]") or 1)
	local t = GetRuneType(i)
	if not t then return false end
	r.tex, r.nombre = RUNA[t], RUNAN[t]
	local ini, dur, lista = GetRuneCooldown(i)
	if lista then r.si = true else Recarga(r, ini, dur) end
end
function Lee.lanza(it, r)
	local u = it.u or "target"
	if u == "grupo" then u = "player" end
	if not UnitExists(u) then return false end
	local n, _, _, tex, ini, fin, _, _, fijo = UnitCastingInfo(u)
	if not n then n, _, _, tex, ini, fin, _, fijo = UnitChannelInfo(u) end
	if not n then return end
	local l = V.Partes(it)
	local vale = #l == 0
	for _, p in ipairs(l) do if p.nombre == n then vale = true end end
	if vale then r.si, r.nombre, r.tex, r.fin, r.dur, r.nota = true, n, tex, fin / 1000, (fin - ini) / 1000, fijo and "no se corta" or nil end
end
function Lee.golpe(it, r)
	local m = tonumber(it.ids) or 16
	if not GetInventoryItemLink("player", m) then return false end
	r.tex, r.nombre = GetInventoryItemTexture("player", m), m == 16 and "Golpe" or m == 17 and "Golpe secundario" or "Disparo"
	local x = V.golpe[m]
	if x and x.fin > GetTime() then r.si, r.fin, r.dur = false, x.fin, x.dur else r.si = true end
end
function Lee.cond(_, r) r.si = true end

-- ---------------------------------------------------------------- grupos

local activos = {}
function V:Grupos()
	wipe(activos)
	local arbol = A.Arbol()
	for _, g in ipairs(A.db.vigias) do
		if g.clase == A.Clase() and not g.off and (not g.arbol or g.arbol == 0 or g.arbol == arbol) then activos[#activos + 1] = g end
	end
	return activos
end

function V.ItemNuevo(tipo, ids)
	return { tipo = tipo, ids = ids or "", u = (tipo == "debuff" or tipo == "lanza") and "target" or "player", mia = tipo == "debuff" or nil,
		cuando = RECARGA[tipo] and "no" or "si" }
end
function V:Nuevo(forma, nombre)
	local g = { nombre = nombre or (forma == "barras" and "Mis barras" or "Mis iconos"), forma = forma, clase = A.Clase(), arbol = 0, ver = "siempre", items = {}, alfa = 1,
		pos = { "CENTER", "CENTER", forma == "barras" and -260 or 0, forma == "barras" and -60 or -240 }, sep = 3, tiempo = true, rotulo = forma == "barras" }
	if forma == "barras" then g.ancho, g.alto, g.max, g.casteo, g.icono = 200, 18, 0, true, true else g.tam, g.cols = 36, 8 end
	table.insert(A.db.vigias, g)
	return g
end
function V:Borrar(g)
	for i, x in ipairs(A.db.vigias) do if x == g then table.remove(A.db.vigias, i); break end end
	self:Aplicar()
end

-- Crea un grupo ya hecho para tu clase
V.PLANTILLAS = { { "d", "Mis daños en el objetivo" }, { "b", "Mis beneficios" }, { "c", "Mis reutilizaciones" }, { "i", "Abalorios: recarga interna" }, { "g", "Mis efectos en el grupo" }, { "s", "Golpes y mejoras de arma" } }
function V:Plantilla(k)
	local c, g = A.Clase(), nil
	local p = A.PlantillasVigia[c]
	local function Meter(tipo, lista, cuando, u)
		for _, id in ipairs(lista) do
			-- un talento que no tienes no estorba: solo entra lo que sabes, o efectos que no son hechizos tuyos
			local n = A.NombreHechizo(id)
			if n and (tipo ~= "cd" or A.Conocido(n)) then
				local it = V.ItemNuevo(tipo, tostring(id))
				it.cuando = cuando or it.cuando; it.u = u or it.u
				if tipo == "debuff" and not A.Conocido(n) and c ~= "DEATHKNIGHT" and not A.EfectoAparte[id] then it = nil end
				if it then g.items[#g.items + 1] = it end
			end
		end
	end
	if k == "d" then g = self:Nuevo("barras", "Mis daños"); g.ver = "enemigo"; Meter("debuff", p.d, "si"); g.pos = { "CENTER", "CENTER", 260, -60 }
	elseif k == "b" then g = self:Nuevo("barras", "Mis beneficios"); Meter("buff", p.b, "si")
	elseif k == "c" then g = self:Nuevo("iconos", "Mis reutilizaciones"); Meter("cd", p.c, "siempre")
	elseif k == "i" then g = self:Nuevo("iconos", "Abalorios"); g.pos[4] = -290
		for _ = 1, 3 do g.items[#g.items + 1] = V.ItemNuevo("interno") end
	elseif k == "g" then g = self:Nuevo("barras", "En el grupo"); Meter("buff", A.PlantillaGrupo[c] or {}, "si", "grupo"); for _, it in ipairs(g.items) do it.mia = true end; g.pos[4] = 60
	elseif k == "s" then g = self:Nuevo("barras", "Golpes y armas"); g.pos[4] = -160
		g.items = { V.ItemNuevo("golpe", "16"), V.ItemNuevo("golpe", "17"), V.ItemNuevo("arma", "16"), V.ItemNuevo("arma", "17") }
		if c == "HUNTER" then g.items = { V.ItemNuevo("golpe", "18") } end
		for _, it in ipairs(g.items) do if it.tipo == "arma" then it.cuando = "no"; it.parpadea = true end end
	end
	self:Aplicar()
	return g
end

-- Comprueba un grupo que viene de fuera: solo pasan los campos conocidos
local CAMPOS_G = { nombre = "t", arbol = "n", ver = "t", cond = "c", alfa = "n", sep = "n", tiempo = "b", rotulo = "b", ancho = "n", alto = "n", max = "n", casteo = "b", icono = "b", tam = "n", cols = "n", compacto = "b", sube = "b" }
local CAMPOS_I = { ids = "t", mia = "b", cuando = "t", dur = "n", cond = "c", parpadea = "b", sonido = "t", mensaje = "t", texto = "t" }
local function Pasar(o, d, campos)
	for k, t in pairs(campos) do
		local v = o[k]
		if t == "n" and type(v) == "number" then d[k] = math.max(-9999, math.min(9999, v))
		elseif t == "b" and type(v) == "boolean" then d[k] = v
		elseif t == "t" and type(v) == "string" then d[k] = v:gsub("|", ""):sub(1, 200)
		elseif t == "c" and type(v) == "string" and A.Cond.Leer(v) then d[k] = v end
	end
end
function V.Limpiar(o)
	if type(o) ~= "table" or type(o.items) ~= "table" or not A.NOMBRE_CLASE[o.clase or ""] or (o.forma ~= "barras" and o.forma ~= "iconos") then return nil, "no es un grupo de vigías" end
	local g = { clase = o.clase, forma = o.forma, items = {}, nombre = "Importado", alfa = 1, sep = 3, ver = "siempre", arbol = 0 }
	if g.forma == "barras" then g.ancho, g.alto, g.max = 200, 18, 0 else g.tam, g.cols = 36, 8 end
	Pasar(o, g, CAMPOS_G)
	if g.forma == "iconos" then g.cols = math.max(1, math.floor(g.cols)) end
	local p = type(o.pos) == "table" and o.pos or {}
	g.pos = { "CENTER", "CENTER", tonumber(p[3]) or 0, tonumber(p[4]) or 0 }
	for i, x in ipairs(o.items) do
		if i > 40 then break end
		if type(x) == "table" and V.TIPO[x.tipo or ""] then
			local it = V.ItemNuevo(x.tipo)
			it.mia = nil
			Pasar(x, it, CAMPOS_I)
			if UNIDAD[x.u or ""] then it.u = x.u end
			local vale
			for _, s in ipairs(V.SONIDOS) do if s[1] == it.sonido then vale = true end end
			if not vale then it.sonido = nil end
			if type(x.color) == "table" then it.color = { tonumber(x.color[1]) or 1, tonumber(x.color[2]) or 1, tonumber(x.color[3]) or 1 } end
			g.items[#g.items + 1] = it
		end
	end
	if #g.items == 0 then return nil, "el grupo está vacío" end
	return g
end
-- La posición se exporta siempre respecto al centro de la pantalla
function V.Exportable(g)
	local c = V.Limpiar(g)
	if c then c.pos = A.Copiar(g.pos) end
	return c
end

-- ---------------------------------------------------------------- calcular

local R0 = {}
-- Devuelve r si hay que enseñarlo
function V:Estado(it, w)
	local r = w.r
	wipe(r)
	if it.off then return nil end
	if Lee[it.tipo](it, r, w) == false then return nil end
	local condOk = not it.cond or Cond(it)
	if it.tipo == "cond" then r.si = condOk elseif not condOk then return nil end
	local si = r.si and true or false
	if it.cuando == "si" and not si then return nil end
	if it.cuando == "no" and si then return nil end
	local p = V.Partes(it)[1] or R0
	w.tex = r.tex or w.tex or (not V.CRUDO[it.tipo] and p.nombre and Icono(p)) or nil
	r.tex = r.tex or w.tex or INTERROGANTE
	r.nombre = (it.texto and it.texto ~= "" and it.texto) or r.nombre or (p.nombre and not tonumber(p.nombre) and p.nombre) or V.TIPO[it.tipo][2]
	-- apagado: en «siempre», lo que no está; lo que falta es una llamada de atención
	if RECARGA[it.tipo] then r.gris = not si else r.gris = not si and it.cuando == "siempre" end
	r.falta = not si and not RECARGA[it.tipo]
	return r
end

function V:GrupoVisible(g)
	if g.ver == "combate" and not UnitAffectingCombat("player") then return false end
	if g.ver == "enemigo" and not (UnitCanAttack("player", "target") and not UnitIsDead("target")) then return false end
	if UnitInVehicle("player") then return false end
	return not g.cond or g.cond == "" or Cond(g)
end
V.RECARGA = RECARGA
