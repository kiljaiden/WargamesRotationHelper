--[[ Wargames Rotation Helper - UI/Editor.lua
     Página «Rotaciones»: elegir, duplicar y editar. Y la ventanita para montar condiciones sin escribirlas.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T, Co, R, K = A.Tema, A.Controles, A.Rot, A.Cond
local Mostrar = A.Mostrar

-- Icono de una rotación: el primer hechizo de su lista principal
function A.IconoRot(r)
	for _, p in ipairs(r.pasos) do if p.s == "P" and type(p.id) == "number" then local _, tex = R.InfoPaso(p); return tex end end
	return A.ICONO
end

-- ================================================================= ventanita de condiciones

local W
local OPS = { "<", "<=", "=", ">=", ">" }

local function CrearCond()
	local f = CreateFrame("Frame", "WargamesRHCondicion", A.V.f)
	f:SetWidth(560); f:SetHeight(400); f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG"); f:EnableMouse(true); f:SetToplevel(true)
	T:Panel(f, "fondo", "oro", 0.99)
	local t = T:Texto(f, 17, "oro", "Fonts\\MORPHEUS.TTF"); t:SetPoint("TOPLEFT", 14, -12); t:SetText("Añadir condición")
	local x = T:Boton(f, "X", 22, 22); x:SetPoint("TOPRIGHT", -10, -10); x:SetScript("OnClick", function() f:Hide() end)
	W = { f = f, cat = 1 }
	local cats = {}
	for i, c in ipairs(K.CATEGORIAS) do
		local b = Co.Chip(f, c, 150, 24); b:SetPoint("TOPLEFT", 12, -44 - (i - 1) * 27)
		b:SetScript("OnClick", function() W.cat = i; W.d = nil; W.lista.elegido = nil; W.lista.desde = 0; W.Pintar() end)
		cats[i] = b
	end
	local lista = A.Lista(f, 9, 22); W.lista = lista
	lista:SetPoint("TOPLEFT", 172, -44); lista:SetWidth(376)
	for _, b in ipairs(lista.filas) do b.ico:Hide(); b.sub:Hide(); b.txt:SetPoint("TOPLEFT", 6, -4) end
	lista.alElegir = function(_, d) W.d = d.d; W.op = W.d.aura and not W.d.oblig and nil or W.d.oblig and (W.op or ">=") or nil; W.Pintar() end

	local y = -262
	local arg = A.CajaPista(f, 250, ""); arg:SetPoint("TOPLEFT", 172, y)
	local runas = {}
	for i, r in ipairs(K.RUNAS) do
		runas[i] = Co.Chip(f, r, 66, 22); runas[i]:SetPoint("TOPLEFT", 172 + (i - 1) * 69, y)
		runas[i]:SetScript("OnClick", function() arg:SetText(r); W.Pintar() end)
	end
	local ops = {}
	for i, o in ipairs(OPS) do
		ops[i] = Co.Chip(f, o, 30, 22); ops[i]:SetPoint("TOPLEFT", 172 + (i - 1) * 33, y - 30)
		ops[i]:SetScript("OnClick", function() W.op = (W.op ~= o or W.d.oblig) and o or nil; W.Pintar() end)
	end
	local num = A.CajaPista(f, 70, "número"); num:SetPoint("LEFT", ops[5], "RIGHT", 6, 0)
	local uni = T:Texto(f, 11, "tenue"); uni:SetPoint("LEFT", num, "RIGHT", 6, 0)
	local neg = T:Casilla(f, 22); neg:SetPoint("TOPLEFT", 10, y)
	local negT = T:Texto(neg, 11); negT:SetPoint("LEFT", neg, "RIGHT", 2, 1); negT:SetText("Lo contrario")
	local res = T:Texto(f, 12, "oro"); res:SetPoint("TOPLEFT", 14, y - 64); res:SetWidth(530)
	local y1 = T:Boton(f, "Añadir", 150, 24, "rojo"); y1:SetPoint("BOTTOMLEFT", 12, 12)
	local y2 = T:Boton(f, "Añadir como «o bien»", 170, 24); y2:SetPoint("LEFT", y1, "RIGHT", 6, 0)
	T:Ayuda(y1, "Añadir", "Se tienen que cumplir las de antes y además esta.")
	T:Ayuda(y2, "Añadir como «o bien»", "Basta con que se cumplan las de antes, o esta.")

	-- Monta la condición con lo elegido
	local function Montar()
		local d = W.d
		if not d then return nil, "elige una condición de la lista" end
		local a
		if d.arg then
			a = A.Trim(arg:GetText())
			if d.arg == "hechizo" then
				local h = R.Interpretar(a)
				a = type(h) == "number" and tostring(h) or (a:gsub("[|%[%]]", ""))
			elseif d.arg == "objeto" then a = a:match("Hitem:(%d+)") or a:match("^%d+$") or "" end
			if a == "" then return nil, "falta el dato" end
		end
		local s = (neg:GetChecked() and "!" or "") .. d.clave .. (a and "(" .. a .. ")" or "")
		if d.valor and W.op then
			local v = tonumber((A.Trim(num:GetText()):gsub(",", ".")))
			if not v then return nil, "falta el número" end
			s = s .. W.op .. v
		end
		local ok, err = K.Leer(s)
		if not ok then return nil, err end
		return s
	end
	function W.Pintar()
		for i, b in ipairs(cats) do b:Marcar(i == W.cat) end
		local out = {}
		for _, d in ipairs(K.orden) do if d.cat == W.cat then out[#out + 1] = { d = d, texto = d.nombre } end end
		lista:Poner(out)
		local d = W.d
		Mostrar(arg, d and d.arg and d.arg ~= "runa")
		for i, b in ipairs(runas) do Mostrar(b, d and d.arg == "runa"); b:Marcar(arg:GetText() == K.RUNAS[i]) end
		if d and d.arg then
			arg.pista:SetText(d.arg == "hechizo" and "Nombre, número o Mayús+clic en el hechizo" or d.arg == "objeto" and "Número o Mayús+clic en el objeto" or d.arg == "numero" and "Número" or "[mod:shift]")
		end
		for i, b in ipairs(ops) do Mostrar(b, d and d.valor); b:Marcar(OPS[i] == W.op) end
		Mostrar(num, d and d.valor and W.op); uni:SetText(d and d.valor and W.op and (d.unidad == "s" and "segundos" or d.unidad) or "")
		Mostrar(neg, d ~= nil)
		local s, err = Montar()
		if s then res:SetTextColor(T:C("oro")); res:SetText(K.Describir(s)) else res:SetTextColor(T:C("tenue")); res:SetText(d and ("Todavía no: " .. err .. ".") or "Elige una condición de la lista.") end
		if s then y1:Enable(); y2:Enable() else y1:Disable(); y2:Disable() end
	end
	arg:HookScript("OnTextChanged", function() if W.d then W.Pintar() end end)
	num:HookScript("OnTextChanged", function() if W.d then W.Pintar() end end)
	neg:SetScript("OnClick", function() W.Pintar() end)
	local function Fin(sep)
		local s = Montar()
		if s then W.fn(s, sep); f:Hide() end
	end
	y1:SetScript("OnClick", function() Fin(" & ") end)
	y2:SetScript("OnClick", function() Fin(" / ") end)
	function W.Abrir(fn, hay)
		W.fn, W.d, W.op = fn, nil, nil
		arg:SetText(""); num:SetText(""); neg:SetChecked(false)
		lista.elegido = nil
		Mostrar(y2, hay)
		f:Show(); W.Pintar()
	end
end

-- Abre la ventanita: fn(texto, separador) recibe la condición montada
function A.MontarCond(fn, hay)
	if not W then CrearCond() end
	W.Abrir(fn, hay)
end

-- ================================================================= página

StaticPopupDialogs["WARGAMESRH_BORRAR"] = {
	text = "¿Borrar la rotación «%s»?", button1 = YES, button2 = NO,
	OnAccept = function(_, uid) R:Borrar(uid); A:RefrescarVentana() end,
	timeout = 0, whileDead = true, hideOnEscape = true,
}

local COORD_CLASE = {
	WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.49609375, 0, 0.25 }, ROGUE = { 0.49609375, 0.7421875, 0, 0.25 }, DRUID = { 0.7421875, 0.98828125, 0, 0.25 },
	HUNTER = { 0, 0.25, 0.25, 0.5 }, SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 }, PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 }, WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 },
	PALADIN = { 0, 0.25, 0.5, 0.75 }, DEATHKNIGHT = { 0.25, 0.49609375, 0.5, 0.75 },
}

A.Paginas.rotaciones = function(p)
	local clase, uid, sec, paso = A.Clase(), nil, "P", nil
	-- antes de cambiar de rotación o de paso, cierra la caja abierta para que guarde en el sitio correcto
	local function SinFoco() if A.V.foco then A.V.foco:ClearFocus() end end
	A.Cabecera(p, A.ICONO, "Rotaciones", "La automática sigue a tus talentos. Duplica cualquiera para hacerla a tu gusto.")

	-- clases
	for i, c in ipairs(A.CLASES) do
		local b = CreateFrame("Button", nil, p)
		b:SetWidth(22); b:SetHeight(22); b:SetPoint("TOPRIGHT", -12 - (#A.CLASES - i) * 25, -14)
		local t = b:CreateTexture(nil, "ARTWORK"); t:SetAllPoints(); t:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"); t:SetTexCoord(unpack(COORD_CLASE[c]))
		b.sel = b:CreateTexture(nil, "OVERLAY"); b.sel:SetTexture(A.MEDIA .. "halo"); b.sel:SetBlendMode("ADD"); b.sel:SetPoint("CENTER"); b.sel:SetWidth(32); b.sel:SetHeight(32); b.sel:SetVertexColor(1, 0.82, 0.2)
		b:SetScript("OnClick", function() SinFoco(); clase = c; uid, paso = nil, nil; p:Refrescar() end)
		T:Ayuda(b, A.NOMBRE_CLASE[c])
		b.c = c
		p["clase" .. i] = b
	end

	-- columna izquierda: rotaciones
	local rots = A.Lista(p, 9, 34); rots:SetPoint("TOPLEFT", 12, -52); rots:SetWidth(226)
	rots.alElegir = function(_, d) SinFoco(); uid, paso = d.uid, nil; p:Refrescar() end
	local usar = T:Boton(p, "Usar esta", 226, 24, "rojo"); usar:SetPoint("TOPLEFT", rots, "BOTTOMLEFT", 0, -6)
	usar:SetScript("OnClick", function()
		local c, fija = R:Activa()
		if fija and c.rot.uid == uid then R:Fijar(nil) else R:Fijar(uid) end
		A:RefrescarVentana()
	end)
	local function Fila(y, t1, f1, a1, t2, f2, a2)
		local a = T:Boton(p, t1, 111, 22); a:SetPoint("TOPLEFT", usar, "BOTTOMLEFT", 0, y); a:SetScript("OnClick", f1); T:Ayuda(a, t1, a1)
		local b = T:Boton(p, t2, 111, 22); b:SetPoint("LEFT", a, "RIGHT", 4, 0); b:SetScript("OnClick", f2); T:Ayuda(b, t2, a2)
		return a, b
	end
	Fila(-5, "Duplicar", function()
		SinFoco()
		local r = R:Dame(uid); if not r then return end
		local n = R:Nueva((r.nombre .. " (copia)"):sub(1, 40), r)
		if r.fabrica then n.autor = UnitName("player") end
		uid, paso = n.uid, nil; p:Refrescar()
	end, "Crea una copia tuya que puedes cambiar.", "Nueva", function()
		SinFoco()
		local n = R:Nueva("Mi rotación"); n.clase = clase
		uid, paso = n.uid, nil; p:Refrescar()
	end, "Empieza una rotación vacía.")
	local _, borrar = Fila(-31, "Exportar", function() A:IrA("compartir") end, "Saca el texto para compartirla.", "Borrar", function()
		local r = R:Dame(uid)
		if r and not r.fabrica then local d = StaticPopup_Show("WARGAMESRH_BORRAR", r.nombre); if d then d.data = uid end end
	end, "Borra esta rotación tuya.")

	-- datos de la rotación propia
	local props = Co.Form(p, 12, 455, 226)
	local marcoProps = CreateFrame("Frame", nil, p); marcoProps:SetAllPoints(); props.padre = marcoProps
	local function Mia() local r = R:Dame(uid); return r and not r.fabrica and r or nil end
	local function Tocada() R:Cambiada(uid) end
	props.alCambiar = function() Tocada(); p:Refrescar() end
	props:CajaTexto("Nombre", function() local r = Mia(); return r and r.nombre end, function(v) local r = Mia(); v = A.Trim(v:gsub("|", "")):sub(1, 40); if r and v ~= "" then r.nombre = v end end, 226)
	props:Deslizador("«Varios» desde (enemigos)", 2, 8, 1, function() local r = Mia(); return r and r.aoe or 3 end, function(v) local r = Mia(); if r then r.aoe = v end end)

	-- columna derecha: secciones y pasos
	local X = 250
	local chips = {}
	for i, s in ipairs(R.SECCIONES) do
		local c = Co.Chip(p, R.NOMBRE[s], 78, 22); c:SetPoint("TOPLEFT", X + (i - 1) * 81, -52)
		c.texto:SetFont("Fonts\\FRIZQT__.TTF", 9.5)
		c:SetScript("OnClick", function() SinFoco(); sec, paso = s, nil; p:Refrescar() end)
		T:Ayuda(c, R.NOMBRE[s], R.AYUDA[s])
		chips[i] = c
	end
	local expl = T:Texto(p, 10, "tenue"); expl:SetPoint("TOPLEFT", X + 2, -78); expl:SetWidth(482); expl:SetHeight(24); expl:SetJustifyV("TOP")

	-- posiciones en rot.pasos de la sección actual
	local function Indices()
		local r, l = R:Dame(uid), {}
		if r then for i, x in ipairs(r.pasos) do if x.s == sec then l[#l + 1] = i end end end
		return l
	end
	local function Mover(i, d)
		SinFoco()
		local r, l = Mia(), Indices()
		local a, b = l[i], l[i + d]
		if not (r and a and b) then return end
		r.pasos[a], r.pasos[b] = r.pasos[b], r.pasos[a]
		paso = i + d
		Tocada(); p:Refrescar()
	end
	local lista = A.Lista(p, 9, 32, {
		{ "^", function(i) Mover(i, -1) end, "Subir (más prioridad)" },
		{ "v", function(i) Mover(i, 1) end, "Bajar" },
		{ "x", function(i) SinFoco(); local r = Mia(); if r then table.remove(r.pasos, Indices()[i]); paso = nil; Tocada(); p:Refrescar() end end, "Quitar" },
	})
	lista:SetPoint("TOPLEFT", X, -104); lista:SetWidth(484)
	lista.alElegir = function(i) SinFoco(); paso = i; p:Refrescar() end
	lista.alEntrar = function(b, d) A.VerHechizo(b, d.p.id, d.frase) end

	local function Anadir(id)
		local r = Mia()
		if not r then return end
		if not id then A:Print("no encuentro ese hechizo u objeto."); return end
		r.pasos[#r.pasos + 1] = { s = sec, id = id }
		paso = #Indices(); lista.desde = 999
		Tocada(); p:Refrescar()
	end
	-- arrastrar desde el libro o las bolsas
	local function Soltar()
		local tipo, a, b = GetCursorInfo()
		if not tipo or not Mia() then return end
		local id
		if tipo == "spell" then local link = GetSpellLink(a, b or "spell"); id = link and tonumber(link:match("Hspell:(%d+)"))
		elseif tipo == "item" then id = "obj:" .. a end
		ClearCursor(); Anadir(id)
	end
	lista:EnableMouse(true)
	lista:SetScript("OnReceiveDrag", Soltar)
	lista:SetScript("OnMouseUp", function() if GetCursorInfo() then Soltar() end end)
	for _, b in ipairs(lista.filas) do
		b:SetScript("OnReceiveDrag", Soltar)
		b:HookScript("OnClick", function() if GetCursorInfo() then Soltar() end end)
	end

	-- pie: añadir paso (propias) o aviso (de fábrica)
	local edi = CreateFrame("Frame", nil, p); edi:SetPoint("TOPLEFT", lista, "BOTTOMLEFT", 0, -6); edi:SetPoint("BOTTOMRIGHT", -12, 8)
	local caja = A.CajaPista(edi, 366, "Nombre, número o Mayús+clic; abalorio1, abalorio2"); caja:SetPoint("TOPLEFT")
	local add = T:Boton(edi, "Añadir paso", 112, 22, "rojo"); add:SetPoint("LEFT", caja, "RIGHT", 6, 0)
	local function Meter() local t = caja:GetText(); if A.Trim(t) ~= "" then Anadir(R.Interpretar(t)); caja:SetText(""); caja:ClearFocus() end end
	add:SetScript("OnClick", Meter); caja:SetScript("OnEnterPressed", Meter)
	local aviso = T:Texto(p, 12, "tenue"); aviso:SetPoint("TOPLEFT", lista, "BOTTOMLEFT", 4, -12); aviso:SetWidth(474)

	local det = CreateFrame("Frame", nil, edi); det:SetPoint("TOPLEFT", 0, -28); det:SetPoint("BOTTOMRIGHT")
	T:Panel(det, "fondo", "bordeSuave", 0.85)
	local dt = T:Texto(det, 12, "oro"); dt:SetPoint("TOPLEFT", 8, -8); dt:SetWidth(240); dt:SetHeight(14)
	local ct = A.CajaPista(det, 340, "Sin condición: siempre que esté listo"); ct:SetPoint("TOPLEFT", 8, -26)
	local cb = T:Boton(det, "Añadir condición", 124, 22); cb:SetPoint("LEFT", ct, "RIGHT", 4, 0)
	local ds = T:Texto(det, 10, "texto"); ds:SetPoint("TOPLEFT", 10, -52); ds:SetWidth(462); ds:SetHeight(26); ds:SetJustifyV("TOP")
	local function Paso() local r, i = R:Dame(uid), paso and Indices()[paso]; return r and i and r.pasos[i] or nil end
	local leyendo
	ct:HookScript("OnTextChanged", function(s)
		local x = Paso()
		if not x then return end
		local t = A.Trim(s:GetText())
		local ok, err = K.Leer(t)
		if ok then
			ds:SetTextColor(T:C("texto")); ds:SetText(K.Describir(t))
			if not leyendo and Mia() and (x.cond or "") ~= t then x.cond = t ~= "" and t or nil; Tocada(); p.PintarPasos() end
		else ds:SetTextColor(T:C("aviso")); ds:SetText("Error: " .. err .. ". Se conserva la condición anterior.") end
	end)
	cb:SetScript("OnClick", function()
		local t = A.Trim(ct:GetText())
		A.MontarCond(function(s, sep) local a = A.Trim(ct:GetText()); ct:SetText(a ~= "" and (a .. sep .. s) or s) end, t ~= "")
	end)
	local f2 = Co.Form(det, 250, 5, 110); f2.alCambiar = function() Tocada(); p.PintarPasos() end
	f2:Casilla("Esperar recurso", function() local x = Paso(); return x and x.esp end, function(v) local x = Paso(); if x and Mia() then x.esp = v or nil end end,
		"Si falta ira, maná o energía, se queda en este paso (en azul) en vez de pasar al siguiente.")
	local f3 = Co.Form(det, 372, 5, 100); f3.alCambiar = f2.alCambiar
	f3:Casilla("Paso apagado", function() local x = Paso(); return x and x.off end, function(v) local x = Paso(); if x and Mia() then x.off = v or nil end end, "Se salta, sin borrarlo.")

	function p.PintarPasos()
		local out = {}
		local r = R:Dame(uid)
		for _, i in ipairs(Indices()) do
			local x = r.pasos[i]
			local n, tex, tipo = R.InfoPaso(x)
			local sabe = clase ~= A.Clase() or tipo ~= "hechizo" or A.Conocido(n)
			out[#out + 1] = { p = x, texto = n .. (x.esp and "  |cff8090ff(espera)|r" or "") .. (x.off and "  |cffff5040(apagado)|r" or "") .. (not sabe and "  |cff9a8f78(no lo sabes)|r" or ""),
				icono = tex, gris = x.off or not sabe, sub = K.Describir(x.cond), frase = K.Describir(x.cond) }
		end
		lista.elegido = paso
		lista.bloqueada = not Mia()
		lista.textoVacio = Mia() and "Sección vacía. Escribe un hechizo abajo o arrástralo desde tu libro." or "Esta rotación no tiene nada aquí."
		lista:Poner(out)
	end

	function p:Refrescar()
		local act, fija = R:Activa()
		if not R:Dame(uid) or R:Dame(uid).clase ~= clase then uid = (clase == A.Clase() and act) and act.rot.uid or (R:DeClase(clase)[1] or {}).uid; paso = nil end
		for i = 1, #A.CLASES do local b = p["clase" .. i]; Mostrar(b.sel, b.c == clase) end
		local out = {}
		rots.elegido = nil
		for i, r in ipairs(R:DeClase(clase)) do
			local enUso = act and act.rot.uid == r.uid
			out[i] = { uid = r.uid, texto = r.nombre, icono = A.IconoRot(r), sub = (enUso and "|cff55dd55en uso" .. (fija and "|r · " or " (automática)|r · ") or "") .. (r.fabrica and "de fábrica" or ("de " .. (r.autor or "?"))) }
			if r.uid == uid then rots.elegido = i end
		end
		rots:Poner(out)
		local r, mia = R:Dame(uid), Mia()
		Mostrar(usar, clase == A.Clase())
		usar.texto:SetText((fija and act and act.rot.uid == uid) and "Volver a automática" or "Usar esta")
		if mia then borrar:Enable(); marcoProps:Show(); props:Refrescar() else borrar:Disable(); marcoProps:Hide() end
		for i, s in ipairs(R.SECCIONES) do chips[i]:Marcar(s == sec) end
		expl:SetText(R.AYUDA[sec])
		p.PintarPasos()
		Mostrar(edi, mia); Mostrar(aviso, not mia)
		aviso:SetText(r and ("Rotación de fábrica" .. (r.cuando and (": sale sola cuando " .. K.Describir(r.cuando)) or "") .. ". Pulsa «Duplicar» para cambiar el orden, los pasos o las condiciones.") or "")
		local x = mia and Paso()
		Mostrar(det, x)
		if x then
			dt:SetText((R.InfoPaso(x)))
			if not ct:HasFocus() then leyendo = true; ct:SetText(""); ct:SetText(x.cond or ""); ct:SetCursorPosition(0); leyendo = false end
			if not x.cond then ds:SetTextColor(T:C("texto")); ds:SetText(K.Describir(nil)) end
			f2:Refrescar(); f3:Refrescar()
		end
	end
end
