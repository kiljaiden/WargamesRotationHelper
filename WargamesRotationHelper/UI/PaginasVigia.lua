--[[ Wargames Rotation Helper - UI/PaginasVigia.lua
     Páginas «Vigías» (grupos de barras e iconos) y «¿Muere?».
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T, Co, V, K = A.Tema, A.Controles, A.Vigia, A.Cond
local Pg = A.Paginas
local Mostrar = A.Mostrar
local function SinFoco() if A.V.foco then A.V.foco:ClearFocus() end end
local function Pct(v) return math.floor(v * 100 + 0.5) .. "%" end

StaticPopupDialogs["WARGAMESRH_BORRAR_VIGIA"] = {
	text = "¿Borrar el grupo «%s»?", button1 = YES, button2 = NO,
	OnAccept = function(_, g) V:Borrar(g); A:RefrescarVentana() end,
	timeout = 0, whileDead = true, hideOnEscape = true,
}

-- ================================================================= vigías

Pg.vigias = function(p)
	local g, i, hoja = nil, nil, "items"
	local tipo = "debuff"
	A.Cabecera(p, "Interface\\Icons\\INV_Misc_PocketWatch_01", "Vigías", "Barras e iconos con lo que tú quieras seguir. Elige una plantilla y ajústala, o empieza de cero.")

	local function Item() return g and i and g.items[i] or nil end
	local function Cambio() V:Aplicar(); p:Refrescar() end

	-- ---------------------------------------------------------- columna izquierda
	local lg = A.Lista(p, 6, 34); lg:SetPoint("TOPLEFT", 12, -52); lg:SetWidth(226)
	lg.textoVacio = "Todavía no tienes grupos. Prueba una plantilla de abajo."
	lg.alElegir = function(_, d) SinFoco(); g, i = d.g, nil; p:Refrescar() end
	local function Nuevo(x) g, i, hoja = x, (#x.items > 0 and 1 or nil), "items"; Cambio() end
	local fl = Co.Form(p, 12, 272, 226)
	fl:Botones({ { "+ Barras", function() SinFoco(); Nuevo(V:Nuevo("barras")) end, "rojo", "Un grupo de barras que se vacían con el tiempo." },
		{ "+ Iconos", function() SinFoco(); Nuevo(V:Nuevo("iconos")) end, "rojo", "Un grupo de iconos con su tiempo." } })
	local borrar = fl:Botones({ { "Exportar", function() A:IrA("compartir") end, nil, "Saca el texto del grupo para compartirlo." },
		{ "Borrar", function() if g then local d = StaticPopup_Show("WARGAMESRH_BORRAR_VIGIA", g.nombre); if d then d.data = g end end end, nil, "Borra el grupo elegido." } })[2]
	fl:Espacio(4)
	fl:Titulo("Plantillas", "Grupos ya hechos para tu clase.")
	for _, x in ipairs(V.PLANTILLAS) do
		fl:Boton(x[2], function()
			SinFoco()
			local n = V:Plantilla(x[1])
			if #n.items == 0 then V:Borrar(n); A:Print("tu clase o tu nivel todavía no tienen nada para esa plantilla.") else Nuevo(n) end
		end, nil, 226)
	end

	-- ---------------------------------------------------------- pestañas
	local X, W = 250, 484
	local c1 = Co.Chip(p, "Qué vigila", 120, 22); c1:SetPoint("TOPLEFT", X, -52)
	local c2 = Co.Chip(p, "Aspecto y cuándo se ve", 170, 22); c2:SetPoint("LEFT", c1, "RIGHT", 4, 0)
	c1:SetScript("OnClick", function() SinFoco(); hoja = "items"; p:Refrescar() end)
	c2:SetScript("OnClick", function() SinFoco(); hoja = "grupo"; p:Refrescar() end)
	local hi = CreateFrame("Frame", nil, p); hi:SetAllPoints()
	local hg = CreateFrame("Frame", nil, p); hg:SetAllPoints()

	-- ---------------------------------------------------------- lo que vigila
	local li
	local function Mover(k, d)
		SinFoco()
		if g and g.items[k + d] then g.items[k], g.items[k + d] = g.items[k + d], g.items[k]; i = k + d; Cambio() end
	end
	li = A.Lista(hi, 5, 32, {
		{ "^", function(k) Mover(k, -1) end, "Subir" }, { "v", function(k) Mover(k, 1) end, "Bajar" },
		{ "x", function(k) SinFoco(); table.remove(g.items, k); i = nil; Cambio() end, "Quitar" },
	})
	li:SetPoint("TOPLEFT", X, -80); li:SetWidth(W)
	li.textoVacio = "Grupo vacío. Elige un tipo, escribe el hechizo y pulsa «Añadir»."
	li.alElegir = function(k) SinFoco(); i = k; p:Refrescar() end
	local tipos = {}
	for k, t in ipairs(V.TIPOS) do
		local b = Co.Chip(hi, t[2], 95, 18)
		b.texto:SetFont("Fonts\\FRIZQT__.TTF", 9)
		b:SetPoint("TOPLEFT", X + ((k - 1) % 5) * 97, -254 - math.floor((k - 1) / 5) * 20)
		b:SetScript("OnClick", function() tipo = t[1]; p:Refrescar() end)
		T:Ayuda(b, t[2], t[3])
		tipos[k] = b
	end
	local caja = A.CajaPista(hi, 366, "Nombre, número o Mayús+clic; varios con comas"); caja:SetPoint("TOPLEFT", X, -317)
	local add = T:Boton(hi, "Añadir", 112, 22, "rojo"); add:SetPoint("LEFT", caja, "RIGHT", 6, 0)
	-- enlaces y nombres -> texto que se guarda
	local VACIO = { interno = true, lanza = true, cond = true }
	local DEFECTO = { totem = "1", arma = "16", runa = "1", golpe = "16" }
	local function Leer(txt, tp)
		txt = txt:gsub("|c%x+|Hspell:(%d+).-|h|r", "%1"):gsub("|c%x+|Hitem:(%d+).-|h|r", "%1"):gsub("[|]", "")
		txt = A.Trim(txt)
		if txt == "" then return DEFECTO[tp] or (VACIO[tp] and "") or nil end
		return txt
	end
	local function Anadir()
		if not g then return end
		local ids = Leer(caja:GetText(), tipo)
		if not ids then A:Print("escribe qué hay que vigilar."); return end
		table.insert(g.items, V.ItemNuevo(tipo, ids))
		i = #g.items; li.desde = 999
		caja:SetText(""); caja:ClearFocus(); Cambio()
	end
	add:SetScript("OnClick", Anadir); caja:SetScript("OnEnterPressed", Anadir)
	-- soltar un hechizo u objeto
	local function Soltar()
		local t, a, b = GetCursorInfo()
		if not g or not (t == "spell" or t == "item") then return end
		local ids, tp = nil, tipo
		if t == "item" then ids, tp = tostring(a), "objeto"
		else
			local link = GetSpellLink(a, b or "spell"); ids = link and link:match("Hspell:(%d+)")
			if not (tp == "buff" or tp == "debuff" or tp == "cd" or tp == "usable") then tp = "cd" end
		end
		ClearCursor()
		if ids then table.insert(g.items, V.ItemNuevo(tp, ids)); i = #g.items; li.desde = 999; Cambio() end
	end
	li:EnableMouse(true); li:SetScript("OnReceiveDrag", Soltar); li:SetScript("OnMouseUp", function() if GetCursorInfo() then Soltar() end end)
	for _, b in ipairs(li.filas) do b:SetScript("OnReceiveDrag", Soltar); b:HookScript("OnClick", function() if GetCursorInfo() then Soltar() end end) end

	-- detalle del vigía elegido
	local det = CreateFrame("Frame", nil, hi); det:SetAllPoints()
	local function Get(k) return function() local x = Item(); return x and x[k] end end
	local function Set(k) return function(v) local x = Item(); if x then x[k] = v end end end
	local a = Co.Form(det, X, 346, 236); a.alCambiar = Cambio
	a:CajaTexto("Qué vigila (por orden, con comas)", Get("ids"), function(v) local x = Item(); if x then x.ids = Leer(v, x.tipo) or x.ids end end, 236)
	local tu = T:Texto(det, 11); tu:SetPoint("TOPLEFT", X, -387); tu:SetText("En quién")
	a.y = 401
	local bu = a:Opciones(nil, V.UNIDADES, Get("u"), Set("u"), 56)
	for _, b in ipairs(bu) do b.texto:SetFont("Fonts\\FRIZQT__.TTF", 9) end
	local cuando = a:Opciones("Cuándo se ve", { { "si", "Si está" }, { "no", "Si falta" }, { "siempre", "Siempre" } }, Get("cuando"), Set("cuando"), 76)
	for _, b in ipairs(cuando) do b.texto:SetFont("Fonts\\FRIZQT__.TTF", 9) end
	local cond = a:CajaTexto("Además, solo si (condición)", Get("cond"), function(v)
		local x = Item(); v = A.Trim(v)
		if not x then return end
		local ok, err = K.Leer(v)
		if ok then x.cond = v ~= "" and v or nil else A:Print("esa condición no vale: " .. err .. ".") end
	end, 150, "vacío: siempre")
	local mas = T:Boton(det, "Montarla", 82, 22); mas:SetPoint("LEFT", cond, "RIGHT", 4, 0)
	mas:SetScript("OnClick", function()
		SinFoco()
		local x = Item(); if not x then return end
		A.MontarCond(function(s, sep) x.cond = x.cond and (x.cond .. sep .. s) or s; Cambio() end, x.cond ~= nil)
	end)

	local b = Co.Form(det, X + 248, 346, 236); b.alCambiar = Cambio
	b:CajaTexto("Rótulo propio", Get("texto"), function(v) v = A.Trim(v:gsub("|", "")); Set("texto")(v ~= "" and v or nil) end, 236, "el nombre del hechizo")
	b:CajaTexto("Mensaje grande al aparecer", Get("mensaje"), function(v) v = A.Trim(v:gsub("|", "")); Set("mensaje")(v ~= "" and v or nil) end, 236, "ninguno")
	local so = b:Opciones("Sonido al aparecer", V.SONIDOS, function() return Get("sonido")() or "" end, function(v) Set("sonido")(v ~= "" and v or nil); if v ~= "" then PlaySoundFile(v) end end, 45)
	for _, x in ipairs(so) do x.texto:SetFont("Fonts\\FRIZQT__.TTF", 9) end
	local function EsAura() local x = Item(); return x and (x.tipo == "buff" or x.tipo == "debuff") end
	local y0 = b.y
	b:Casilla("Solo si es mío", Get("mia"), function(v) Set("mia")(v or nil) end, "No cuenta el mismo efecto puesto por otra persona.", EsAura)
	b.y, b.x, b.w = y0, X + 248 + 118, 118
	b:Casilla("Parpadea", Get("parpadea"), function(v) Set("parpadea")(v or nil) end, "Para lo que no quieres que se te pase.")
	b.x, b.w = X + 248, 110
	b:Color("Color", function() local x = Item(); return x and V.ColorDe(x, i) end, Set("color"))
	b.y, b.x, b.w = b.y - 22, X + 248 + 118, 118
	local ld = T:Texto(det, 11); ld:SetPoint("TOPLEFT", b.x, -b.y - 3); ld:SetText("Segundos")
	local cd = A.CajaPista(det, 50, "auto"); cd:SetPoint("LEFT", ld, "RIGHT", 6, 0)
	local function GuardaDur(s) local x = Item(); if x then local n = tonumber((s:GetText():gsub(",", "."))); n = n and n > 0 and n or nil; if n ~= x.dur then x.dur = n; V:Aplicar() end end end
	cd:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)
	cd:HookScript("OnEditFocusLost", GuardaDur)
	T:Ayuda(cd, "Segundos", "Duración de la recarga interna, ajena o de resistencia. Vacío: la conocida.")

	-- ---------------------------------------------------------- aspecto del grupo
	local function GGet(k) return function() return g and g[k] end end
	local function GSet(k) return function(v) if g then g[k] = v end end end
	local comun = Co.Form(hg, X, 84, 236); comun.alCambiar = Cambio
	comun:CajaTexto("Nombre", GGet("nombre"), function(v) v = A.Trim(v:gsub("|", "")):sub(1, 30); if v ~= "" then GSet("nombre")(v) end end, 236)
	comun:Opciones("Cuándo se ve", { { "siempre", "Siempre" }, { "combate", "En combate" }, { "enemigo", "Con enemigo" } }, GGet("ver"), GSet("ver"), 76)
	local ramas = { { 0, "Todas" } }
	for k = 1, GetNumTalentTabs() or 0 do ramas[#ramas + 1] = { k, (GetTalentTabInfo(k)) } end
	for _, x in ipairs(comun:Opciones("Con qué talentos", ramas, GGet("arbol"), GSet("arbol"), 115)) do x.texto:SetFont("Fonts\\FRIZQT__.TTF", 9.5) end
	local gc = comun:CajaTexto("Además, solo si (condición)", GGet("cond"), function(v)
		v = A.Trim(v); local ok, err = K.Leer(v)
		if not g then return end
		if ok then g.cond = v ~= "" and v or nil else A:Print("esa condición no vale: " .. err .. ".") end
	end, 150, "vacío: siempre")
	local gm = T:Boton(hg, "Montarla", 82, 22); gm:SetPoint("LEFT", gc, "RIGHT", 4, 0)
	gm:SetScript("OnClick", function() SinFoco(); if g then A.MontarCond(function(s, sep) g.cond = g.cond and (g.cond .. sep .. s) or s; Cambio() end, g.cond ~= nil) end end)
	comun:Deslizador("Opacidad", 0.2, 1, 0.05, GGet("alfa"), GSet("alfa"), Pct)
	comun:Casilla("Grupo apagado", GGet("off"), function(v) GSet("off")(v or nil) end)
	comun:Espacio()
	comun:Boton("Colocar en pantalla", function() A.Pantalla:Mover() end, "rojo", 180, "Arrastra cada grupo a su sitio y pulsa otra vez para fijarlos. Clic derecho en un grupo: editarlo.")
	local function Casillas(f)
		f:Casilla("Enseñar el tiempo", GGet("tiempo"), GSet("tiempo"))
		f:Casilla("Enseñar el nombre", GGet("rotulo"), GSet("rotulo"))
		f:Casilla("Juntar los que se ven", GGet("compacto"), function(v) GSet("compacto")(v or nil) end, "Apagado, cada uno tiene siempre su mismo sitio. Encendido, no quedan huecos.")
		f:Casilla("Crecer hacia arriba", GGet("sube"), function(v) GSet("sube")(v or nil) end)
	end
	local hb = CreateFrame("Frame", nil, hg); hb:SetAllPoints()
	local fb = Co.Form(hb, X + 248, 84, 236); fb.alCambiar = function() V:Aplicar() end
	fb:Deslizador("Ancho", 80, 400, 5, GGet("ancho"), GSet("ancho"))
	fb:Deslizador("Alto", 10, 40, 1, GGet("alto"), GSet("alto"))
	fb:Deslizador("Separación", 0, 20, 1, GGet("sep"), GSet("sep"))
	fb:Deslizador("Misma velocidad para todas", 0, 60, 1, GGet("max"), GSet("max"), function(v) return v == 0 and "no" or math.floor(v + 0.5) .. " s" end)
	fb:Nota("Con un valor puesto, todas las barras se vacían igual de rápido y se ve cuál acaba antes.")
	fb:Casilla("Icono", GGet("icono"), GSet("icono"))
	fb:Casilla("Marca de «relánzalo ya»", GGet("casteo"), GSet("casteo"), "Una zona clara con lo que tardas en lanzar ese hechizo. Cuando la barra entra en ella, es el momento de volver a lanzarlo.")
	Casillas(fb)
	local hc = CreateFrame("Frame", nil, hg); hc:SetAllPoints()
	local fc = Co.Form(hc, X + 248, 84, 236); fc.alCambiar = fb.alCambiar
	fc:Deslizador("Tamaño", 16, 80, 1, GGet("tam"), GSet("tam"))
	fc:Deslizador("Iconos por fila", 1, 16, 1, GGet("cols"), GSet("cols"))
	fc:Deslizador("Separación", 0, 20, 1, GGet("sep"), GSet("sep"))
	Casillas(fc)

	local nada = T:Texto(p, 12, "tenue"); nada:SetPoint("TOPLEFT", X + 4, -96); nada:SetWidth(470)
	nada:SetText("Un grupo puede ser de barras o de iconos, y cada uno vigila lo que tú pongas: tus daños en el objetivo, lo que tienes activo, lo que se recarga, abalorios, tótems, venenos...\n\nEmpieza por una plantilla de la izquierda: se llena sola con lo que sabe tu personaje.")

	local UN = {}
	for _, u in ipairs(V.UNIDADES) do UN[u[1]] = u[2] end
	function p:Refrescar()
		if V.elegido then g, i, V.elegido = V.elegido, nil, nil end
		local out, sigue = {}, false
		lg.elegido = nil
		for _, x in ipairs(A.db.vigias) do
			if x.clase == A.Clase() then
				local q = x.items[1]; local pr = q and V.Partes(q)[1]
				out[#out + 1] = { g = x, texto = x.nombre, gris = x.off, icono = pr and select(3, GetSpellInfo(pr.id or pr.nombre)) or "Interface\\Icons\\INV_Misc_PocketWatch_01",
					sub = (x.forma == "barras" and "Barras" or "Iconos") .. " · " .. #x.items .. (x.off and " · apagado" or "") }
				if x == g then sigue = true; lg.elegido = #out end
			end
		end
		if not sigue then g = out[1] and out[1].g or nil; i = nil; lg.elegido = g and 1 or nil end
		lg:Poner(out)
		if g then borrar:Enable() else borrar:Disable() end
		Mostrar(nada, not g); Mostrar(c1, g); Mostrar(c2, g)
		Mostrar(hi, g and hoja == "items"); Mostrar(hg, g and hoja == "grupo")
		c1:Marcar(hoja == "items"); c2:Marcar(hoja == "grupo")
		if not g then return end
		if hoja == "grupo" then
			Mostrar(hb, g.forma == "barras"); Mostrar(hc, g.forma == "iconos")
			comun:Refrescar()
			if g.forma == "barras" then fb:Refrescar() else fc:Refrescar() end
			return
		end
		local l = {}
		for k, it in ipairs(g.items) do
			local t, n, ic = V.TIPO[it.tipo], {}, nil
			for _, pr in ipairs(V.Partes(it)) do
				n[#n + 1] = it.tipo == "objeto" and pr.id and pr.id > 19 and GetItemInfo(pr.id) or pr.nombre
				ic = ic or (it.tipo == "objeto" and pr.id and (pr.id > 19 and GetItemIcon(pr.id) or GetInventoryItemTexture("player", pr.id))) or (not V.CRUDO[it.tipo] and select(3, GetSpellInfo(pr.id or pr.nombre))) or nil
			end
			l[k] = { texto = it.texto or (#n > 0 and table.concat(n, ", ")) or t[2], icono = ic,
				sub = t[2] .. (t[4] and " · " .. (UN[it.u] or "?") or "") .. " · " .. (it.cuando == "si" and t[5] or it.cuando == "no" and t[6] or "Siempre"):lower() .. (it.cond and " · con condición" or "") }
		end
		li.elegido = i
		li:Poner(l)
		for k, t in ipairs(V.TIPOS) do tipos[k]:Marcar(t[1] == tipo) end
		local it = Item()
		Mostrar(det, it)
		if it then
			local t = V.TIPO[it.tipo]
			cuando[1].texto:SetText(t[5]); cuando[2].texto:SetText(t[6])
			a:Refrescar(); b:Refrescar()
			Mostrar(tu, t[4]); for _, x in ipairs(bu) do Mostrar(x, t[4]) end
			local dur = it.tipo == "interno" or it.tipo == "ajeno" or it.tipo == "dr"
			Mostrar(ld, dur); Mostrar(cd, dur)
			if not cd:HasFocus() then cd:SetText(it.dur or "") end
		end
	end
end

-- ================================================================= ¿muere?

Pg.muere = function(p)
	A.Cabecera(p, "Interface\\Icons\\Ability_Creature_Cursed_02", "¿Muere?", "Marca en la vida del objetivo lo que les queda por pegar a tus daños con el tiempo. Si basta para matarlo, sale una calavera.")
	local function Get(k) return function() return A.db.muere[k] end end
	local function Set(k) return function(v) A.db.muere[k] = v end end
	local a = Co.Form(p, 14, 56, 345)
	a:Titulo("Dónde")
	a:Casilla("Encendido", Get("activo"), Set("activo"))
	a:Casilla("En el marco del objetivo", Get("marco"), Set("marco"), "Funciona con el marco del juego (también el de Centinela), ElvUI, EllesmereUI y otros.")
	a:Casilla("En una barra propia", Get("propia"), Set("propia"), "Una barra de vida aparte. Se coloca con «Mover».")
	a:Deslizador("Ancho de la barra propia", 80, 400, 5, Get("ancho"), Set("ancho"))
	a:Deslizador("Alto de la barra propia", 8, 40, 1, Get("alto"), Set("alto"))
	a:Espacio()
	a:Titulo("Calavera")
	a:Casilla("Enseñarla cuando va a morir", Get("craneo"), Set("craneo"))
	a:Opciones(nil, A.Muerte.CALAVERAS, Get("calavera"), Set("calavera"), 112)
	a:Casilla("Encima del retrato, si lo hay", Get("enRetrato"), Set("enRetrato"))
	a:Casilla("Que palpite", Get("pulso"), Set("pulso"))
	a:Deslizador("Tamaño", 12, 80, 1, Get("tamCraneo"), Set("tamCraneo"))
	a:Deslizador("A los lados", -200, 200, 2, Get("cx"), Set("cx"))
	a:Deslizador("Altura", -100, 100, 2, Get("cy"), Set("cy"))
	local b = Co.Form(p, 385, 56, 345)
	b:Titulo("Marca de daño")
	b:Opciones(nil, { { "rayas", "Rayas" }, { "liso", "Liso" }, { "degradado", "Degradado" } }, Get("relleno"), Set("relleno"), 112)
	b:Color("Color", Get("color"), Set("color"))
	b:Deslizador("Opacidad", 0.2, 1, 0.05, Get("alfa"), Set("alfa"), Pct)
	b:Casilla("Contorno", Get("borde"), Set("borde"))
	b:Color("Color del contorno", Get("colorBorde"), Set("colorBorde"))
	b:Casilla("Movimiento suave", Get("suave"), Set("suave"))
	b:Casilla("Destello al poner un efecto", Get("destello"), Set("destello"))
	b:Espacio()
	b:Titulo("Número")
	b:Casilla("Daño que queda por hacer", Get("texto"), Set("texto"), "Con ~ delante es una estimación: todavía no ha visto pegar a ese efecto. Si va a morir, añade en cuántos segundos.")
	b:Opciones(nil, { { "izq", "A la izquierda" }, { "dentro", "Dentro" }, { "der", "A la derecha" } }, Get("ladoTexto"), Set("ladoTexto"), 112)
	b:Deslizador("Tamaño del número", 7, 20, 1, Get("tamTexto"), Set("tamTexto"))
	b:Botones({ { "Probar 5 segundos", function() A.Muerte:Probar() end, "rojo", "Necesitas un objetivo para verlo en su marco." },
		{ "Olvidar lo aprendido", function() A.Muerte:Olvidar() end, nil, "Vuelve a aprender cuánto pegan tus efectos, por ejemplo tras cambiar mucho de equipo." } })
	b:Espacio()
	b:Nota("Cuenta solo tus efectos. No sabe si alguien va a curar al objetivo, y los golpes críticos no se suman: si dice que muere, es que muere sin suerte.", "texto")
	b:Nota("También vale en las rotaciones y vigías: condición «Tus daños lo van a matar».", "texto")
	function p:Refrescar() a:Refrescar(); b:Refrescar() end
end
