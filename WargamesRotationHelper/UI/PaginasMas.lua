--[[ Wargames Rotation Helper - UI/PaginasMas.lua
     Páginas «Resumen de combate» y «Perfiles», y el asistente de bienvenida.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T, Co, Z, F, V = A.Tema, A.Controles, A.Resumen, A.Perfil, A.Vigia
local Pg = A.Paginas
local Mostrar = A.Mostrar

-- ================================================================= resumen

local function Color(v, bien, regular) return v >= bien and "|cff55dd55" or v >= regular and "|cffffd040" or "|cffff6050" end

Pg.resumen = function(p)
	A.Cabecera(p, "Interface\\Icons\\INV_Misc_Note_01", "Resumen de combate", "Cómo fueron tus últimos combates de más de 20 segundos. Solo se guarda en tu ordenador.")
	local lista = A.Lista(p, 13, 32); lista:SetPoint("TOPLEFT", 12, -52); lista:SetWidth(250)
	lista.textoVacio = "Todavía no hay combates. Pega a un muñeco durante medio minuto."
	lista.elegido = 1
	lista.alElegir = function() p:Refrescar() end
	local f = Co.Form(p, 14, 486, 240)
	f:Casilla("Resumen en el chat al acabar", function() return A.db.resumenChat end, function(v) A.db.resumenChat = v end)
	f:Boton("Borrar historial", function() wipe(Z.Guardados()); p:Refrescar() end, nil, 130)

	local tit = T:Texto(p, 18, "oro", "Fonts\\MORPHEUS.TTF"); tit:SetPoint("TOPLEFT", 280, -54); tit:SetWidth(450)
	local sub = T:Texto(p, 10, "tenue"); sub:SetPoint("TOPLEFT", 280, -76); sub:SetWidth(450)
	local cajas = {}
	for i, n in ipairs({ "Actividad", "Consejos seguidos", "Cortes" }) do
		local c = CreateFrame("Frame", nil, p); c:SetWidth(146); c:SetHeight(58); c:SetPoint("TOPLEFT", 278 + (i - 1) * 152, -96)
		T:Panel(c, "fondo", "bordeSuave", 0.85)
		c.v = T:Texto(c, 22, "oro"); c.v:SetPoint("TOP", 0, -8); c.v:SetJustifyH("CENTER")
		c.n = T:Texto(c, 10, "tenue"); c.n:SetPoint("BOTTOM", 0, 7); c.n:SetText(n)
		c:EnableMouse(true)
		cajas[i] = c
	end
	T:Ayuda(cajas[1], "Actividad", "Parte del tiempo con objetivo en la que no dejaste huecos pudiendo lanzar algo.")
	T:Ayuda(cajas[2], "Consejos seguidos", "Veces que lanzaste lo que se te recomendaba. No hace falta un 100%: a veces sabes más que el addon.")
	T:Ayuda(cajas[3], "Cortes", "Los que cortaste y los que pudiste cortar.")
	local t1 = T:Texto(p, 15, "oro", "Fonts\\MORPHEUS.TTF"); t1:SetPoint("TOPLEFT", 280, -168); t1:SetText("Efectos mantenidos")
	local x1 = T:Texto(p, 11); x1:SetPoint("TOPLEFT", 280, -190); x1:SetWidth(220); x1:SetJustifyV("TOP")
	local t2 = T:Texto(p, 15, "oro", "Fonts\\MORPHEUS.TTF"); t2:SetPoint("TOPLEFT", 515, -168); t2:SetText("Reutilizaciones")
	local x2 = T:Texto(p, 11); x2:SetPoint("TOPLEFT", 515, -190); x2:SetWidth(215); x2:SetJustifyV("TOP")
	local t3 = T:Texto(p, 15, "oro", "Fonts\\MORPHEUS.TTF"); t3:SetPoint("TOPLEFT", 280, -370); t3:SetText("Qué mejorar")
	local x3 = T:Texto(p, 12); x3:SetPoint("TOPLEFT", 280, -392); x3:SetWidth(450); x3:SetJustifyV("TOP"); x3:SetSpacing(3)

	function p:Refrescar()
		f:Refrescar()
		local out, l = {}, Z.Guardados()
		for i, r in ipairs(l) do
			out[i] = { r = r, texto = r.obj, icono = "Interface\\Icons\\Ability_DualWield", sub = ("%s · %d:%02d · actividad %d%%"):format(date("%d/%m %H:%M", r.cuando), r.t / 60, r.t % 60, Z.Actividad(r)) }
		end
		if not lista.elegido or lista.elegido > #out then lista.elegido = 1 end
		lista:Poner(out)
		local r = l[lista.elegido]
		for _, x in ipairs({ tit, sub, t1, t2, t3, x1, x2, x3, cajas[1], cajas[2], cajas[3] }) do Mostrar(x, r) end
		if not r then return end
		tit:SetText(r.obj)
		-- comparación con la vez anterior contra el mismo enemigo
		local antes
		for i = lista.elegido + 1, #l do if l[i].obj == r.obj then antes = l[i]; break end end
		local dif = antes and Z.Actividad(r) - Z.Actividad(antes)
		sub:SetText(("%s · %d:%02d%s"):format(r.rot, r.t / 60, r.t % 60, dif and (dif == 0 and " · misma actividad que la vez anterior" or (" · actividad %s%d%% que la vez anterior"):format(dif > 0 and "+" or "", dif)) or ""))
		local a, s = Z.Actividad(r), Z.Seguidos(r)
		cajas[1].v:SetText(Color(a, 90, 75) .. a .. "%|r")
		cajas[2].v:SetText(Color(s, 70, 45) .. s .. "%|r")
		cajas[3].v:SetText(r.cortables > 0 and (Color(r.cortes / r.cortables * 100, 80, 40) .. r.cortes .. " de " .. r.cortables .. "|r") or "|cff9a8f78ninguno|r")
		local m = {}
		for i, x in ipairs(r.mant) do if i <= 10 then m[#m + 1] = Color(x[2], 90, 70) .. x[2] .. "%|r  " .. x[1] end end
		x1:SetText(#m > 0 and table.concat(m, "\n") or "|cff9a8f78Tu rotación no pide mantener ninguno.|r")
		m = {}
		for i, x in ipairs(r.cds) do if i <= 10 then m[#m + 1] = Color(x[2] / x[3] * 100, 99, 50) .. x[2] .. " de " .. x[3] .. "|r  " .. x[1] end end
		x2:SetText(#m > 0 and table.concat(m, "\n") or "|cff9a8f78Sin habilidades grandes medidas. Se aprenden al usarlas por primera vez.|r")
		x3:SetText("- " .. table.concat(Z.Consejos(r), "\n- "))
	end
end

-- ================================================================= perfiles

Pg.perfiles = function(p)
	A.Cabecera(p, "Interface\\Icons\\INV_Misc_GroupLooking", "Perfiles", "Guardan posición, tamaños, barras, alertas y «¿Muere?». Cada especialización puede usar el suyo.")
	local lista = A.Lista(p, 9, 34, { { "Borrar", function(_, d) if d.n ~= "General" then F:Borrar(d.n); A:RefrescarVentana() end end, "Quien lo usara vuelve al perfil General.", 54 } })
	lista:SetPoint("TOPLEFT", 12, -56); lista:SetWidth(360)
	lista.alElegir = function(_, d) F:Usar(d.n) end
	local f = Co.Form(p, 390, 56, 340)
	f:Titulo("En uso")
	local uso = f:Nota("", "texto")
	f:Nota("Pulsa un perfil de la lista para usarlo con tu especialización actual. Todo lo que cambies se guarda en él.", "texto")
	f:Espacio(16)
	f:Titulo("Crear otro", "Empieza como una copia del que estás usando.")
	local caja = A.CajaPista(p, 220, "Nombre del perfil"); caja:SetPoint("TOPLEFT", 390, -f.y)
	local b = T:Boton(p, "Crear", 100, 22, "rojo"); b:SetPoint("LEFT", caja, "RIGHT", 6, 0)
	local function Crear()
		local ok, err = F:Crear(caja:GetText())
		if ok then caja:SetText(""); caja:ClearFocus() else A:Print(err .. ".") end
	end
	b:SetScript("OnClick", Crear); caja:SetScript("OnEnterPressed", Crear)
	function p:Refrescar()
		local out, act = {}, F:Actual()
		for i, n in ipairs(F:Lista()) do
			local c = F:Cuantos(n)
			out[i] = { n = n, texto = n, icono = "Interface\\Icons\\INV_Misc_GroupLooking", bot = { n == "General" and "Fijo" or "Borrar" },
				sub = n == act and "|cff55dd55en uso ahora|r" or n == "General" and "el de todos los que no tienen otro" or (c == 1 and "lo usa 1 especialización" or "lo usan " .. c .. " especializaciones") }
			if n == act then lista.elegido = i end
		end
		lista:Poner(out)
		uso:SetText(A.ColorClase(A.Clase()) .. UnitName("player") .. "|r, especialización " .. A.Spec() .. ": |cffd4a017" .. act .. "|r")
	end
end

-- ================================================================= bienvenida

function A:CambiarModo(m)
	A.db.modo = m or (A.db.modo == "sencillo" and "completo" or "sencillo")
	A:Print("modo " .. A.db.modo .. (A.db.modo == "sencillo" and ": solo el hechizo que toca y el aviso para cortar." or ": con todo."))
	if A.RecolocarNav then A.RecolocarNav() end
	A:Aplicar(); A:RefrescarVentana()
end

local W
function A:Bienvenida()
	if W then W.paso = 1; W:Pintar(); W:Show(); return end
	W = CreateFrame("Frame", "WargamesRHBienvenida", UIParent)
	W:SetWidth(520); W:SetHeight(330); W:SetPoint("CENTER", 0, 160); W:SetFrameStrata("DIALOG"); W:EnableMouse(true)
	T:Panel(W, "fondo", "oro", 0.98)
	tinsert(UISpecialFrames, "WargamesRHBienvenida")
	local t = T:Texto(W, 20, "oro", "Fonts\\MORPHEUS.TTF"); t:SetPoint("TOPLEFT", 18, -16)
	local s = T:Texto(W, 12); s:SetPoint("TOPLEFT", 18, -44); s:SetWidth(484)
	local num = T:Texto(W, 10, "tenue"); num:SetPoint("BOTTOM", 0, 20)
	local ant = T:Boton(W, "Atrás", 100, 24); ant:SetPoint("BOTTOMLEFT", 14, 12)
	local sig = T:Boton(W, "Siguiente", 130, 24, "rojo"); sig:SetPoint("BOTTOMRIGHT", -14, 12)
	local hojas, forms = {}, {}
	for i = 1, 3 do hojas[i] = CreateFrame("Frame", nil, W); hojas[i]:SetAllPoints(); forms[i] = Co.Form(hojas[i], 18, 100, 484) end
	-- 1: modo
	local f = forms[1]
	f:Opciones(nil, { { "sencillo", "Sencillo" }, { "completo", "Completo" } }, function() return A.db.modo end, function(v) A.db.modo = v; if A.RecolocarNav then A.RecolocarNav() end end, 238)
	f:Espacio()
	f:Nota("Sencillo: un icono con el hechizo que toca y el aviso para cortar. Nada más en pantalla.", "texto")
	f:Nota("Completo: además, los dos siguientes, las reutilizaciones, las defensas, qué disipar y lo que te falta antes de pelear.", "texto")
	f:Nota("Puedes cambiarlo cuando quieras con el botón de abajo a la izquierda de la ventana, o con /wrh sencillo.")
	-- 2: sitio y tamaño
	f = forms[2]
	f:Deslizador("Tamaño del icono", 30, 110, 2, function() return A.db.pantalla.tam end, function(v) A.db.pantalla.tam = v end)
	f:Espacio()
	local mover = f:Boton("Mover", function() A.Pantalla:Mover(); W:Pintar() end, "rojo", 180)
	f:Espacio()
	f:Casilla("Iluminar también el botón en mis barras", function() return A.db.barras.activo end, function(v) A.db.barras.activo = v end)
	f:Casilla("Explicar debajo del icono por qué toca ese hechizo", function() return A.db.pantalla.porque end, function(v) A.db.pantalla.porque = v end)
	-- 3: vigías
	f = forms[3]
	local quiere = {}
	for _, x in ipairs(V.PLANTILLAS) do
		f:Casilla(x[2], function() return quiere[x[1]] end, function(v) quiere[x[1]] = v end)
	end
	local TXT = {
		{ "Bienvenido a " .. A.NOMBRE, "Te dice qué hechizo toca ahora según tu clase, tus talentos y la pelea. ¿Cuánto quieres ver en pantalla?" },
		{ "Ponlo a tu gusto", "Elige el tamaño, pulsa «Mover» y arrastra los recuadros. Lo mejor es justo debajo de tu personaje." },
		{ "¿Quieres seguir algo más?", "Barras e iconos ya preparados para tu clase. Marca los que quieras o ninguno: se pueden crear y borrar después en «Vigías»." },
	}
	function W:Pintar()
		t:SetText(TXT[self.paso][1]); s:SetText(TXT[self.paso][2])
		num:SetText("Paso " .. self.paso .. " de 3")
		for i = 1, 3 do Mostrar(hojas[i], i == self.paso) end
		forms[self.paso]:Refrescar()
		Mostrar(ant, self.paso > 1)
		sig.texto:SetText(self.paso == 3 and "Empezar" or "Siguiente")
		mover.texto:SetText(A.Pantalla.moviendo and "Fijar" or "Mover")
	end
	ant:SetScript("OnClick", function() W.paso = W.paso - 1; W:Pintar() end)
	sig:SetScript("OnClick", function()
		if W.paso < 3 then W.paso = W.paso + 1; W:Pintar(); return end
		for _, x in ipairs(V.PLANTILLAS) do
			if quiere[x[1]] then local g = V:Plantilla(x[1]); if #g.items == 0 then V:Borrar(g) end end
		end
		wipe(quiere)
		W:Hide()
		A:Print("listo. Ataca a algo y mira el icono. |cffd4a017/wrh|r abre la ventana.")
	end)
	W:SetScript("OnHide", function()
		A.db.bienvenida = true
		if A.Pantalla.moviendo then A.Pantalla:Mover() end
		A:Aplicar()
	end)
	W.paso = 1
	W:Pintar()
end
