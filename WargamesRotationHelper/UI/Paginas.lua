--[[ Wargames Rotation Helper - UI/Paginas.lua
     Lista con desplazamiento y las páginas: iconos y barras, compartir, alertas, por aprender y ayuda.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T, Co, R = A.Tema, A.Controles, A.Rot
local Pg = A.Paginas
local Mostrar = A.Mostrar
local INTERROGANTE = "Interface\\Icons\\INV_Misc_QuestionMark"

-- (1.2.1) letra de las ventanas (UI/Letra.lua): WargamesRotationHelperDB.letra = { font, letra }
-- (1.3.0) La fuente, la barra y el tamaño valen también para el icono, los vigías y «¿Muere?».
local LT = ns.Letra
LT.hayBarras = true
LT.onChange = function() A:Aplicar() end
LT.escalaPropia = { leer = function() return A.db.ventana.escala or 1 end, poner = function(v) A.db.ventana.escala = v end }
LT:Init(function()
	if not A.db then return nil end
	A.db.letra = A.db.letra or {}
	return A.db.letra
end)
for _, n in ipairs({ "WargamesRHFrame", "WargamesRHBienvenida" }) do LT:Add(n) end

-- ---------------------------------------------------------------- piezas comunes

-- botones = { { texto, fn(indice, dato), ayuda, ancho }, ... } a la derecha de cada fila
function A.Lista(padre, nFilas, alto, botones)
	local Ls = CreateFrame("Frame", nil, padre)
	T:Panel(Ls, "fondo", "bordeSuave", 0.85)
	Ls.filas, Ls.datos, Ls.desde = {}, {}, 0
	Ls:SetHeight(nFilas * alto + 8)
	for k = 1, nFilas do
		local b = CreateFrame("Button", nil, Ls)
		b:SetHeight(alto); b:SetPoint("TOPLEFT", 4, -4 - (k - 1) * alto); b:SetPoint("TOPRIGHT", -9, -4 - (k - 1) * alto)
		b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetTexture(T.WHITE); b.sel:SetAllPoints(); b.sel:SetVertexColor(0.83, 0.63, 0.09, 0.22); b.sel:Hide()
		local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.WHITE); hl:SetAllPoints(); hl:SetVertexColor(1, 0.85, 0.4, 0.08)
		b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetWidth(alto - 4); b.ico:SetHeight(alto - 4); b.ico:SetPoint("LEFT", 2, 0)
		b.ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		local derecha = -4
		b.bot = {}
		for j = #(botones or {}), 1, -1 do
			local d = botones[j]
			local w = d[4] or 22
			local x = Co.Chip(b, d[1], w, alto - 8)
			x:SetPoint("RIGHT", derecha, 0)
			derecha = derecha - w - 2
			x:SetScript("OnClick", function() if b.d then d[2](Ls.desde + k, b.d) end end)
			if d[3] then T:Ayuda(x, d[3]) end
			b.bot[j] = x
		end
		b.txt = T:Texto(b, 12); b.txt:SetPoint("TOPLEFT", b, "TOPLEFT", alto + 4, -3); b.txt:SetPoint("TOPRIGHT", b, "TOPRIGHT", derecha - 2, -3)
		b.txt:SetHeight(14)
		b.sub = T:Texto(b, 9, "tenue"); b.sub:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", alto + 4, 3); b.sub:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", derecha - 2, 3)
		b.sub:SetHeight(11)
		b:SetScript("OnClick", function() if b.d then Ls.elegido = Ls.desde + k; Ls:Pintar(); if Ls.alElegir then Ls.alElegir(Ls.elegido, b.d) end end end)
		b:SetScript("OnEnter", function(s) if s.d and Ls.alEntrar then Ls.alEntrar(s, s.d) end end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		Ls.filas[k] = b
	end
	Ls.pulgar = Ls:CreateTexture(nil, "OVERLAY"); Ls.pulgar:SetTexture(T.WHITE); Ls.pulgar:SetVertexColor(0.83, 0.63, 0.09, 0.7); Ls.pulgar:SetWidth(3)
	Ls.vacio = T:Texto(Ls, 11, "tenue"); Ls.vacio:SetPoint("TOP", 0, -30); Ls.vacio:SetWidth(240); Ls.vacio:SetJustifyH("CENTER")
	function Ls:Poner(datos) self.datos = datos; self.desde = math.max(0, math.min(self.desde, #datos - nFilas)); self:Pintar() end
	function Ls:Pintar()
		for k, b in ipairs(self.filas) do
			local d = self.datos[self.desde + k]
			b.d = d
			if d then
				b.ico:SetTexture(d.icono or INTERROGANTE); b.ico:SetDesaturated(d.gris and true or false)
				b.txt:SetText(d.texto or ""); b.sub:SetText(d.sub or "")
				b.txt:SetAlpha(d.gris and 0.5 or 1)
				for j, x in ipairs(b.bot) do
					Mostrar(x, not self.bloqueada)
					if d.bot and d.bot[j] then x.texto:SetText(d.bot[j]) end
				end
				Mostrar(b.sel, self.elegido == self.desde + k)
				b:Show()
			else b:Hide() end
		end
		local n, util = #self.datos, nFilas * alto
		if n > nFilas then
			local h = math.max(16, util * nFilas / n)
			self.pulgar:SetHeight(h); self.pulgar:ClearAllPoints()
			self.pulgar:SetPoint("TOPRIGHT", -3, -4 - (util - h) * self.desde / (n - nFilas)); self.pulgar:Show()
		else self.pulgar:Hide() end
		self.vacio:SetText(n == 0 and (self.textoVacio or "") or "")
	end
	Ls:EnableMouseWheel(true)
	Ls:SetScript("OnMouseWheel", function(s, d)
		s.desde = math.min(math.max(0, #s.datos - nFilas), math.max(0, s.desde - d * 2)); s:Pintar()
	end)
	return Ls
end

-- Caja de texto con pista; recuerda el foco para los enlaces con Mayús+clic
function A.CajaPista(padre, w, pista)
	local e = T:Caja(padre, w, 22)
	local p = T:Texto(e, 10, "tenue"); p:SetPoint("LEFT", 8, 0); p:SetText(pista or "")
	e.pista = p
	e:HookScript("OnEditFocusGained", function(s) p:Hide(); A.V.foco = s end)
	e:HookScript("OnEditFocusLost", function(s) Mostrar(p, (s:GetText() or "") == "") end)
	e:HookScript("OnTextChanged", function(s) if (s:GetText() or "") ~= "" then p:Hide() elseif not s:HasFocus() then p:Show() end end)
	return e
end

function A.Cabecera(p, icono, titulo, sub)
	local ico = p:CreateTexture(nil, "ARTWORK"); ico:SetWidth(30); ico:SetHeight(30); ico:SetPoint("TOPLEFT", 12, -10)
	ico:SetTexture(icono); ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local t = T:Texto(p, 18, "oro", "Fonts\\MORPHEUS.TTF"); t:SetPoint("TOPLEFT", ico, "TOPRIGHT", 8, 2); t:SetText(titulo)
	local s = T:Texto(p, 10, "tenue"); s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -1); s:SetText(sub or "")
	return t, s
end

function A.VerHechizo(b, id, extra)
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	if type(id) == "number" then GameTooltip:SetHyperlink("spell:" .. id)
	elseif type(id) == "string" and id:match("^obj:") then GameTooltip:SetHyperlink("item:" .. id:match("%d+"))
	elseif type(id) == "string" and id:match("^ran:") then GameTooltip:SetInventoryItem("player", tonumber(id:match("%d+"))) end
	if extra then GameTooltip:AddLine(extra, 0.7, 0.7, 0.7, true) end
	GameTooltip:Show()
end

-- Atajos para leer y guardar ajustes de una tabla de A.db
local function Get(g, k) return function() return A.db[g][k] end end
local function Set(g, k) return function(v) A.db[g][k] = v end end

-- ================================================================= iconos y barras

Pg.pantalla = function(p)
	A.Cabecera(p, "Interface\\Icons\\INV_Misc_Spyglass_03", "Iconos de rotación", "Lo que ves en combate. Pulsa «Mover» arriba para colocarlo.")
	local pct = function(v) return math.floor(v * 100 + 0.5) .. "%" end
	local a = Co.Form(p, 14, 56, 345)
	a:Titulo("Cuándo se ve")
	a:Opciones(nil, { { "combate", "En combate" }, { "enemigo", "Con enemigo", "Con un enemigo de objetivo, aunque no estés en combate." }, { "siempre", "Siempre" } },
		Get("pantalla", "mostrar"), Set("pantalla", "mostrar"), 112)
	a:Espacio()
	a:Titulo("Tamaño")
	a:Deslizador("Icono principal", 30, 110, 2, Get("pantalla", "tam"), Set("pantalla", "tam"))
	a:Deslizador("Siguientes", 18, 80, 2, Get("pantalla", "tamSig"), Set("pantalla", "tamSig"))
	a:Deslizador("Reutilizaciones, defensas y preparación", 18, 80, 2, Get("pantalla", "tamCD"), Set("pantalla", "tamCD"))
	a:Deslizador("Cuántos siguientes", 0, 2, 1, Get("pantalla", "siguientes"), Set("pantalla", "siguientes"))
	a:Deslizador("Opacidad", 0.2, 1, 0.05, Get("pantalla", "alfa"), Set("pantalla", "alfa"), pct)
	a:Espacio()
	a:Titulo("Reutilizaciones en jefes")
	a:Casilla("Guardarlas para el momento bueno", function() return A.db.guardar.activo end, function(v) A.db.guardar.activo = v end,
		"Las habilidades de minuto y medio o más, y los abalorios, esperan a Heroísmo o a que salte un abalorio. Si al jefe le queda poco, salen ya.")
	a:Deslizador("Espera como mucho", 0, 60, 1, function() return A.db.guardar.max end, function(v) A.db.guardar.max = v end, function(v) return math.floor(v + 0.5) .. " s" end)
	a:Titulo("Ventana")
	a:Deslizador("Tamaño de esta ventana (al volver a abrirla)", 0.7, 1.3, 0.05, Get("ventana", "escala"), Set("ventana", "escala"), pct)
	a:Rueda("Fuente (ventanas, iconos y vigías)", LT.FontList, function() return LT.DB().font end, function(v) LT:Set("font", v) end)
	a:Rueda("Barras (vigías y «¿Muere?»)", LT.BarList, function() return LT.DB().barra end, function(v) LT:Set("barra", v) end)
	a:Deslizador("Tamaño de letra", 0.8, 1.6, 0.05, function() return LT.DB().letra end, function(v) LT:Set("letra", v) end, pct)
	a:Casilla("Botón en el minimapa", function() return not A.db.minimapa.oculto end, function(v) A.db.minimapa.oculto = not v end)

	local b = Co.Form(p, 385, 56, 345)
	b:Titulo("Qué se enseña")
	b:Casilla("Fila de reutilizaciones", Get("pantalla", "cds"), Set("pantalla", "cds"), "Habilidades grandes y abalorios listos, encima del icono principal.")
	b:Casilla("Aviso para cortar", Get("pantalla", "corte"), Set("pantalla", "corte"), "A la izquierda, en rojo, cuando el objetivo lanza algo que puedes cortar.")
	b:Casilla("Sonido al avisar del corte", Get("pantalla", "sonidoCorte"), Set("pantalla", "sonidoCorte"))
	b:Casilla("Supervivencia", Get("pantalla", "defensa"), Set("pantalla", "defensa"), "Defensas y curas propias cuando te hacen falta, debajo del icono principal.")
	b:Casilla("Preparación fuera de combate", Get("pantalla", "preparar"), Set("pantalla", "preparar"), "Beneficios, venenos o formas que te faltan. No sale en ciudades y posadas.")
	b:Casilla("Defensas ante golpes de jefe", Get("pantalla", "golpes"), Set("pantalla", "golpes"), "Cuando el jefe prepara uno de los golpes más fuertes, saca tus defensas aunque estés con la vida llena. El aviso del golpe lo sigue dando Centinela.")
	b:Casilla("A quién disipar", Get("pantalla", "disipar"), Set("pantalla", "disipar"), "A la derecha, el hechizo y el nombre del aliado. No recomienda lo que es peligroso quitar, como Peste necrótica.")
	b:Casilla("Explicar por qué toca", Get("pantalla", "porque"), Set("pantalla", "porque"), "Escribe la condición debajo del icono. Para verla con más detalle, pon el ratón encima del icono con Alt pulsado.")
	b:Casilla("Tecla del hechizo", Get("pantalla", "atajo"), Set("pantalla", "atajo"), "La lee de tus barras: Blizzard, ElvUI, Bartender4 o Dominos.")
	b:Casilla("Nombre del hechizo", Get("pantalla", "nombre"), Set("pantalla", "nombre"))
	b:Casilla("Barrido del tiempo global", Get("pantalla", "barrido"), Set("pantalla", "barrido"))
	b:Espacio()
	b:Titulo("En tus barras de acción", "Un marco de luz en el botón que toca pulsar.")
	b:Casilla("Iluminar el hechizo recomendado", Get("barras", "activo"), Set("barras", "activo"))
	b:Casilla("Iluminar también las reutilizaciones (azul)", Get("barras", "cds"), Set("barras", "cds"))
	b:Color("Color del recomendado", Get("barras", "color"), Set("barras", "color"))
	function p:Refrescar() a:Refrescar(); b:Refrescar() end
end

-- ================================================================= alertas

Pg.procs = function(p)
	A.Cabecera(p, "Interface\\Icons\\Spell_Holy_SurgeOfLight", "Alertas de activación", "Dibujos a los lados de tu personaje cuando se activa algo, y brillo en el botón que se aprovecha.")
	local f = Co.Form(p, 14, 56, 330)
	f:Titulo("Ajustes")
	f:Casilla("Alertas en pantalla", Get("alertas", "activo"), Set("alertas", "activo"))
	f:Casilla("Iluminar el botón en las barras", Get("alertas", "brillo"), Set("alertas", "brillo"))
	f:Casilla("Solo en combate", Get("alertas", "soloCombate"), Set("alertas", "soloCombate"))
	f:Casilla("Sonido al activarse", Get("alertas", "sonido"), Set("alertas", "sonido"))
	f:Espacio()
	f:Deslizador("Tamaño", 0.5, 2, 0.05, Get("alertas", "escala"), Set("alertas", "escala"), function(v) return math.floor(v * 100 + 0.5) .. "%" end)
	f:Deslizador("Opacidad", 0.1, 1, 0.05, Get("alertas", "alfa"), Set("alertas", "alfa"), function(v) return math.floor(v * 100 + 0.5) .. "%" end)
	f:Deslizador("Separación del centro", 60, 400, 5, Get("alertas", "separacion"), Set("alertas", "separacion"))
	f:Deslizador("Altura", -300, 300, 5, Get("alertas", "y"), Set("alertas", "y"))
	f:Espacio()
	f:Boton("Probar 5 segundos", function() A.Alertas:Probar() end, "rojo", 180, "Enseña todas las alertas de tu clase (también con /wrh procs).")

	local t = T:Texto(p, 15, "oro", "Fonts\\MORPHEUS.TTF"); t:SetPoint("TOPLEFT", 370, -56); t:SetText("Las de tu clase")
	local lista
	lista = A.Lista(p, 13, 34, { { "Sí", function(_, d)
		local no = A.db.alertas.no
		no[d.id] = not no[d.id] or nil
		A.Alertas:Aplicar(); p:Refrescar()
	end, "Encender o apagar", 34 } })
	lista:SetPoint("TOPLEFT", 366, -80); lista:SetWidth(368)
	lista.textoVacio = "Tu clase no tiene activaciones de este tipo."
	lista.alEntrar = function(b, d) A.VerHechizo(b, d.id, d.alerta and "Clic para probarla" or "Se ilumina en tus barras cuando se puede usar") end
	lista.alElegir = function(_, d) if d.alerta then A.Alertas:Probar(d.id) end end
	local LUGAR = { lados = "a los dos lados", izq = "a la izquierda", der = "a la derecha", arriba = "arriba" }
	function p:Refrescar()
		f:Refrescar()
		local out, no = {}, A.db.alertas.no
		for _, d in ipairs(A.Procs[A.Clase()] or {}) do
			local n, _, ic = GetSpellInfo(d[1])
			local h = {}
			for _, x in ipairs(d.brillo or {}) do local nh = A.NombreHechizo(x); if nh then h[#h + 1] = nh end end
			out[#out + 1] = { id = d[1], alerta = true, texto = n or ("Hechizo " .. d[1]), icono = ic, gris = no[d[1]], bot = { no[d[1]] and "No" or "Sí" },
				sub = LUGAR[d[2]] .. (d.min and (", con " .. d.min .. " acumulaciones") or "") .. (#h > 0 and " · ilumina " .. table.concat(h, ", ") or "") }
		end
		for _, d in ipairs(A.Reacciones[A.Clase()] or {}) do
			local n, _, ic = GetSpellInfo(d[1])
			out[#out + 1] = { id = d[1], texto = n or ("Hechizo " .. d[1]), icono = ic, gris = no[d[1]], bot = { no[d[1]] and "No" or "Sí" }, sub = "solo brillo en la barra" }
		end
		lista:Poner(out)
	end
end

-- ================================================================= por aprender

Pg.entrenar = function(p)
	local _, sub = A.Cabecera(p, "Interface\\Icons\\INV_Misc_Book_09", "Por aprender", "")
	local GRUPOS = { { "ya", "Ya puedes" }, { "pronto", "Próximos 2 niveles" }, { "lejos", "Más adelante" }, { "talento", "Piden talento" }, { "ignorados", "Ignorados" }, { "sabidos", "Ya los sabes" }, { "armas", "Armas" } }
	local ver = "ya"
	local chips = {}
	for i, g in ipairs(GRUPOS) do
		local c = Co.Chip(p, g[2], 100, 22); c:SetPoint("TOPLEFT", 12 + (i - 1) * 103, -52)
		c:SetScript("OnClick", function() ver = g[1]; p.lista.desde = 0; p:Refrescar() end)
		chips[i] = c
	end
	local lista
	lista = A.Lista(p, 12, 34, { { "Ignorar", function(_, d)
		if not d.id or d.arma then return end
		local ig = A.db.entrenar.ignorar
		ig[d.id] = not ig[d.id] or nil
		p:Refrescar()
	end, "Los ignorados no cuentan en los avisos ni se compran con «Aprender todo».", 62 } })
	p.lista = lista
	lista:SetPoint("TOPLEFT", 12, -80); lista:SetWidth(722)
	lista.alEntrar = function(b, d) if d.arma then A.VerHechizo(b, d.id) else A.VerHechizo(b, d.id, "Nivel " .. d.nivel .. " · " .. T.Dinero(d.coste)) end end
	local VACIO = { ya = "No te falta nada por aprender a tu nivel.", pronto = "Nada nuevo en los próximos dos niveles.", lejos = "No queda nada más adelante.",
		talento = "Ninguno depende de un talento que no tengas.", ignorados = "No has ignorado ninguno.", sabidos = "Todavía ninguno.", armas = "" }
	local op = {}
	local function Opcion(x, texto, k, ayuda)
		local f = Co.Form(p, x, 510, 220)
		f:Casilla(texto, Get("entrenar", k), Set("entrenar", k), ayuda)
		op[#op + 1] = f
	end
	Opcion(16, "Avisar al subir de nivel", "aviso", "Un mensaje en el chat con lo que puedes aprender y lo que cuesta.")
	Opcion(250, "Botón en el libro de hechizos", "libro")
	Opcion(490, "«Aprender todo» en el instructor", "todo", "Compra de una vez todo lo disponible en el instructor de tu clase, menos lo ignorado.")
	function p:Refrescar()
		for _, f in ipairs(op) do f:Refrescar() end
		local l = A.Entrenador:Listas()
		for i, g in ipairs(GRUPOS) do
			chips[i]:Marcar(ver == g[1])
			chips[i].texto:SetText(g[2] .. (l[g[1]] and g[1] ~= "sabidos" and " " .. #l[g[1]] or ""))
		end
		sub:SetText(#l.ya == 0 and "Al día con tu instructor." or ("%d por aprender ahora, %s en total."):format(#l.ya, T.Dinero(l.ya.coste)))
		lista.textoVacio = VACIO[ver]
		local out = {}
		if ver == "armas" then
			for _, a in ipairs(A.Entrenador:Armas()) do
				out[#out + 1] = { id = a.id, arma = true, texto = a.nombre, icono = a.icono, gris = a.sabe, bot = { a.sabe and "Sabida" or "Falta" },
					sub = a.sabe and "ya la sabes" or (a.donde ~= "" and a.donde or "pregunta a un maestro de armas de tu facción") }
			end
		else
			for _, d in ipairs(l[ver]) do
				d.texto = d.nombre .. (d.rango ~= "" and "  |cff9a8f78" .. d.rango .. "|r" or "")
				d.sub = "Nivel " .. d.nivel .. " · " .. (d.coste > 0 and T.Dinero(d.coste) or "gratis") .. (ver == "talento" and d.req and (" · necesita " .. (GetSpellInfo(d.req) or "un talento")) or "")
				d.bot = { ver == "ignorados" and "Recuperar" or "Ignorar" }
				out[#out + 1] = d
			end
		end
		lista:Poner(out)
	end
end
T.Dinero = function(c) return A.Entrenador.Dinero(c) end

-- ================================================================= compartir

Pg.compartir = function(p)
	A.Cabecera(p, "Interface\\Icons\\INV_Letter_15", "Importar y exportar", "Un texto !WRH:1! con una rotación o un grupo de vigías. No lleva código, solo hechizos y condiciones.")
	local t1 = T:Texto(p, 15, "oro", "Fonts\\MORPHEUS.TTF"); t1:SetPoint("TOPLEFT", 14, -56); t1:SetText("Exportar")
	local lista = A.Lista(p, 5, 30)
	lista:SetPoint("TOPLEFT", 12, -78); lista:SetWidth(250)
	local m1, e1 = T:Editor(p); m1:SetPoint("TOPLEFT", 272, -78); m1:SetWidth(462); m1:SetHeight(158)
	local n1 = T:Texto(p, 10, "tenue"); n1:SetPoint("TOPLEFT", m1, "BOTTOMLEFT", 0, -4); n1:SetText("Elige una rotación o un grupo y cópialo con Ctrl+C."); n1:SetWidth(220)
	lista.alElegir = function(_, d)
		if d.g then
			local c = A.Vigia.Exportable(d.g)
			if not c then n1:SetText("Ese grupo está vacío."); return end
			local tx = A.Codec.Codificar({ wrh = 1, vigia = c })
			e1:SetText(tx); p.Ofrecible(tx, "vigia", d.g.nombre)
			e1:SetFocus(); e1:HighlightText()
			n1:SetText("Grupo «" .. d.g.nombre .. "» listo: Ctrl+C, u ofrécelo:")
			return
		end
		local r = R:Dame(d.uid)
		local limpia = R.Limpiar(r)
		if not limpia then return end
		if r.fabrica then limpia.autor = "Wargames" end
		local tx = A.Codec.Codificar({ wrh = 1, rot = limpia })
		e1:SetText(tx); p.Ofrecible(tx, "rot", r.nombre)
		e1:SetFocus(); e1:HighlightText()
		n1:SetText("«" .. r.nombre .. "» lista: Ctrl+C, u ofrécela:")
	end

	local t2 = T:Texto(p, 15, "oro", "Fonts\\MORPHEUS.TTF"); t2:SetPoint("TOPLEFT", 14, -268); t2:SetText("Importar")
	local m2, e2 = T:Editor(p); m2:SetPoint("TOPLEFT", 12, -290); m2:SetWidth(722); m2:SetHeight(140)
	local n2 = T:Texto(p, 11, "tenue"); n2:SetPoint("TOPLEFT", m2, "BOTTOMLEFT", 2, -8); n2:SetWidth(700)
	local lista2, vigia
	-- ofrecer lo exportado a otros jugadores
	local of
	local function Ofrecer(canal) if of then A.Envio:Ofrecer(of[1], of[2], of[3], canal) else A:Print("elige antes una rotación o un grupo de la lista.") end end
	for i, d in ipairs({ { "Objetivo", function() return UnitIsPlayer("target") and UnitName("target") or "" end }, { "Grupo", "GRUPO" }, { "Hermandad", "GUILD" } }) do
		local b = Co.Chip(p, d[1], 76, 20); b:SetPoint("TOPRIGHT", m1, "BOTTOMRIGHT", -(3 - i) * 79, -4)
		b:SetScript("OnClick", function() local c = d[2]; if type(c) == "function" then c = c() end; Ofrecer(c) end)
		T:Ayuda(b, "Ofrecer: " .. d[1], "Manda un enlace por el chat a quienes tengan el addon. Solo lo reciben si lo pulsan.")
	end
	p.Ofrecible = function(texto, tipo, nombre) of = { texto, tipo, nombre } end
	local re = Co.Form(p, 390, 494, 340)
	re:Casilla("Avisarme cuando alguien ofrezca algo", function() return A.db.recibir end, function(v) A.db.recibir = v end)
	local guardar = T:Boton(p, "Guardar", 130, 24); guardar:SetPoint("TOPLEFT", m2, "BOTTOMLEFT", 0, -58)
	local usar = T:Boton(p, "Guardar y usar", 150, 24, "rojo"); usar:SetPoint("LEFT", guardar, "RIGHT", 6, 0)
	local function Mirar()
		lista2, vigia = nil, nil
		local txt = A.Trim(e2:GetText())
		if txt == "" then n2:SetText("Pega aquí el texto que te hayan pasado. Verás qué trae antes de guardarlo."); n2:SetTextColor(T:C("tenue"))
		else
			local d, err = A.Codec.Decodificar(txt)
			if d and d.vigia then vigia, err = A.Vigia.Limpiar(d.vigia)
			elseif d and not d.rot then d, err = nil, "el texto es válido, pero no trae una rotación" end
			local r
			if d and d.rot and not d.vigia then r, err = R.Limpiar(d.rot) end
			if r then
				lista2 = r
				local faltan = 0
				for _, x in ipairs(r.pasos) do if type(x.id) == "number" and not GetSpellInfo(x.id) then faltan = faltan + 1 end end
				n2:SetTextColor(T:C("texto"))
				n2:SetText(("|cffd4a017%s|r de %s · %s%s|r · %d pasos%s"):format(r.nombre, r.autor, A.ColorClase(r.clase), A.NOMBRE_CLASE[r.clase], #r.pasos,
					faltan > 0 and (" · |cffff8040" .. faltan .. " hechizos no existen en este cliente|r") or ""))
			elseif vigia then
				n2:SetTextColor(T:C("texto"))
				n2:SetText(("Grupo de vigías |cffd4a017%s|r · %s%s|r · %d %s"):format(vigia.nombre, A.ColorClase(vigia.clase), A.NOMBRE_CLASE[vigia.clase], #vigia.items, vigia.forma))
			else n2:SetTextColor(T:C("aviso")); n2:SetText("No se puede importar: " .. (err or "texto no reconocido") .. ".") end
		end
		Mostrar(guardar, lista2 or vigia); Mostrar(usar, lista2 and lista2.clase == A.Clase())
	end
	m2.alCambiar = Mirar
	local function Guardar(fijar)
		if vigia then
			table.insert(A.db.vigias, vigia)
			A:Print("grupo «" .. vigia.nombre .. "» guardado en Vigías" .. (vigia.clase ~= A.Clase() and " para otra clase." or "."))
			A.Vigia:Aplicar()
			e2:SetText(""); e2:ClearFocus(); A:RefrescarVentana()
			return
		end
		if not lista2 then return end
		local d = R:Nueva(lista2.nombre, lista2)
		if fijar then R:Fijar(d.uid) end
		A:Print("rotación «" .. d.nombre .. "» guardada" .. (fijar and " y en uso." or "."))
		e2:SetText(""); e2:ClearFocus()
		A:RefrescarVentana()
	end
	guardar:SetScript("OnClick", function() Guardar(false) end)
	usar:SetScript("OnClick", function() Guardar(true) end)
	function p:Refrescar()
		local out = {}
		for _, r in ipairs(R:DeClase(A.Clase())) do out[#out + 1] = { uid = r.uid, texto = r.nombre, icono = A.IconoRot(r), sub = r.fabrica and "de fábrica" or ("de " .. (r.autor or "?")) } end
		for _, g in ipairs(A.db.vigias) do
			if g.clase == A.Clase() then out[#out + 1] = { g = g, texto = g.nombre, icono = "Interface\\Icons\\INV_Misc_PocketWatch_01", sub = "vigías · " .. g.forma } end
		end
		lista:Poner(out)
		re:Refrescar()
		if A.porImportar then e2:SetText(A.porImportar); A.porImportar = nil end
		Mirar()
	end
end

-- ================================================================= ayuda

Pg.ayuda = function(p)
	A.Cabecera(p, "Interface\\Icons\\INV_Misc_QuestionMark", "Ayuda y créditos", A.DEDICATORIA)
	local a = Co.Form(p, 14, 56, 345)
	a:Titulo("Cómo funciona")
	a:Nota("Mira tu clase, tus talentos y la pelea, y te enseña el siguiente hechizo de la lista que se pueda usar. Solo aconseja: nunca lanza nada por ti.", "texto")
	a:Nota("Los hechizos que no sabes se saltan solos, así que las rotaciones también valen mientras subes de nivel.", "texto")
	a:Nota("Para cambiar una rotación, duplícala en «Rotaciones» y edita la copia: ordena los pasos, quita los que no uses y ponles condiciones.", "texto")
	a:Espacio()
	a:Titulo("Colores del icono")
	a:Nota("Azul: te falta maná, ira o energía; espera.", "texto")
	a:Nota("Rojo: el objetivo está lejos.", "texto")
	a:Nota("Gris con número: segundos que faltan.", "texto")
	a:Nota("Alt y el ratón encima: por qué toca ese hechizo.", "texto")
	a:Espacio()
	a:Titulo("Órdenes")
	for _, l in ipairs({ "/wrh - abre esta ventana", "/wrh mover - coloca los iconos", "/wrh on, /wrh off - enciende o apaga", "/wrh aoe - un objetivo, varios o automático",
		"/wrh cd - enseña u oculta las reutilizaciones", "/wrh procs - prueba las alertas", "/wrh vigias - tus barras e iconos", "/wrh muere - prueba la marca de «¿Muere?»", "/wrh resumen - tus últimos combates", "/wrh sencillo, /wrh completo - cuánto se ve", "/wrh bienvenida - repite el asistente", "/wrh entrenar - lo que te falta por aprender", "/wrh reset - devuelve los iconos a su sitio" }) do a:Nota(l, "texto") end
	a:Nota("También hay teclas en Menú > Teclas > Wargames Rotation Helper.")
	local b = Co.Form(p, 385, 56, 345)
	b:Titulo("Condiciones a mano")
	b:Nota("Se escriben como  debuff(47465)<3 & rabia>=50 / buff(52437)", "texto")
	b:Nota("&  además      /  o bien      !  lo contrario", "texto")
	b:Nota("Dentro del paréntesis vale el número o el nombre del hechizo. El botón «Añadir condición» las escribe por ti.", "texto")
	b:Espacio()
	b:Titulo("Créditos")
	b:Nota(A.DEDICATORIA .. ".", "oro")
	b:Nota("Código, textos y dibujos propios. Las ideas vienen de seis addons libres, con nuestro agradecimiento:", "texto")
	b:Nota("Rotation Master, de PreZ (licencia MIT con atribución): rotaciones con condiciones, editor y compartir.", "texto")
	b:Nota("SpellActivationOverlay, de Ennvina (licencia MIT): alertas de activación y brillo en los botones.", "texto")
	b:Nota("What's Training?, de Fusionpit (licencia MIT): lista de hechizos por aprender.", "texto")
	b:Nota("NeedToKnow, de NephMakes (licencia GPL): barras de duración. Solo ideas.", "texto")
	b:Nota("TellMeWhen, de Cybeloras y colaboradores (licencia GPL): iconos con condiciones. Solo ideas.", "texto")
	b:Nota("Does It Die, de JoeGG (licencia MIT): marca de daño y calavera en la vida del objetivo.", "texto")
	b:Nota("Las licencias están en LICENCIA.txt, en la carpeta del addon.")
end
