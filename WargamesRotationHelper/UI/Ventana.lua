--[[ Wargames Rotation Helper - UI/Ventana.lua: ventana principal.
     Columna de secciones a la izquierda y la página elegida a la derecha.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema

local ANCHO, ALTO = 980, 640
local V = { paginas = {}, nav = {} }
A.V = V
A.Paginas = {}   -- [clave] = function(marco) ... end  (Paginas.lua y Editor.lua)

A.NAV = {
	{ cab = "Rotación" },
	{ clave = "rotaciones", texto = "Rotaciones", icono = "Interface\\Icons\\Ability_Warrior_BattleShout" },
	{ clave = "pantalla", texto = "Iconos de rotación", icono = "Interface\\Icons\\INV_Misc_Spyglass_03" },
	{ clave = "resumen", texto = "Resumen de combate", icono = "Interface\\Icons\\INV_Misc_Note_01" },
	{ clave = "compartir", av = true, texto = "Importar y exportar", icono = "Interface\\Icons\\INV_Letter_15" },
	{ cab = "Ayudas" },
	{ clave = "vigias", av = true, texto = "Vigías", icono = "Interface\\Icons\\INV_Misc_PocketWatch_01" },
	{ clave = "muere", av = true, texto = "¿Muere?", icono = "Interface\\Icons\\Ability_Creature_Cursed_02" },
	{ clave = "procs", av = true, texto = "Alertas de activación", icono = "Interface\\Icons\\Spell_Holy_SurgeOfLight" },
	{ clave = "entrenar", texto = "Por aprender", icono = "Interface\\Icons\\INV_Misc_Book_09" },
	{ cab = "Addon" },
	{ clave = "perfiles", av = true, texto = "Perfiles", icono = "Interface\\Icons\\INV_Misc_GroupLooking" },
	{ clave = "ayuda", texto = "Ayuda y créditos", icono = "Interface\\Icons\\INV_Misc_QuestionMark" },
}

function A:VentanaAbierta() return V.f and V.f:IsShown() end

function A:IrA(clave)
	if not V.f or not A.Paginas[clave] then return end
	V.actual = clave
	for _, p in pairs(V.paginas) do p:Hide() end
	local p = V.paginas[clave]
	if not p then
		p = CreateFrame("Frame", nil, V.cuerpo)
		p:SetAllPoints()
		A.Paginas[clave](p)
		V.paginas[clave] = p
	end
	p:Show()
	if p.Refrescar then p:Refrescar() end
	for _, b in ipairs(V.nav) do A.Mostrar(b.sel, b.d.clave == clave) end
end

function A:RefrescarVentana()
	if not A:VentanaAbierta() then return end
	local p = V.paginas[V.actual or ""]
	if p and p.Refrescar then p:Refrescar() end
	V.onoff.texto:SetText(A.db.activo and "|cff55dd55Activado|r" or "|cffff5040Desactivado|r")
	V.mover.texto:SetText(A.Pantalla.moviendo and "Fijar" or "Mover")
	V.aoe.texto:SetText(A.db.aoe == "auto" and "Automático" or A.db.aoe == "uno" and "Un objetivo" or "Varios")
	local c, fija = A.Rot:Activa()
	V.pie:SetText(A.ColorClase(A.Clase()) .. UnitName("player") .. "|r · " .. (c and (c.rot.nombre .. (fija and " (elegida por ti)" or " (automática)")) or "sin rotación"))
end

local function Crear()
	local f = CreateFrame("Frame", "WargamesRHFrame", UIParent)
	f:SetWidth(ANCHO); f:SetHeight(ALTO)
	f:SetFrameStrata("HIGH"); f:SetToplevel(true); f:SetClampedToScreen(true)
	f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(s)
		s:StopMovingOrSizing()
		local p, _, rp, x, y = s:GetPoint()
		A.db.ventana.pos = { p, rp, x, y }
	end)
	T:Panel(f, "fondo", "borde", 0.97)
	if T:Kit() then
		local roca = f:CreateTexture(nil, "BACKGROUND", nil, 1)
		roca:SetTexture(T.ROCA); roca:SetPoint("TOPLEFT", 1, -1); roca:SetPoint("BOTTOMRIGHT", -1, 1); roca:SetAlpha(0.35)
	end
	tinsert(UISpecialFrames, "WargamesRHFrame")

	-- cabecera
	local logo = f:CreateTexture(nil, "ARTWORK")
	logo:SetTexture(A.ICONO); logo:SetWidth(34); logo:SetHeight(34); logo:SetPoint("TOPLEFT", 12, -12)
	logo:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local tit = T:Texto(f, 22, "oro", "Fonts\\MORPHEUS.TTF"); tit:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, 2); tit:SetText(A.NOMBRE)
	local sub = T:Texto(f, 10, "tenue"); sub:SetPoint("TOPLEFT", tit, "BOTTOMLEFT", 0, -2)
	sub:SetText("Qué lanzar ahora, qué se activa y qué te falta por aprender   " .. A.VERSION)

	local x = T:Boton(f, "X", 24, 24); x:SetPoint("TOPRIGHT", -12, -14); x:SetScript("OnClick", function() f:Hide() end)
	V.mover = T:Boton(f, "Mover", 90, 24, "rojo"); V.mover:SetPoint("RIGHT", x, "LEFT", -6, 0)
	V.mover:SetScript("OnClick", function() A.Pantalla:Mover() end)
	T:Ayuda(V.mover, "Mover", "Arrastra los iconos, los grupos de vigías y la barra de «¿Muere?» a donde quieras y pulsa otra vez para fijarlo.")
	V.aoe = T:Boton(f, "", 110, 24); V.aoe:SetPoint("RIGHT", V.mover, "LEFT", -6, 0)
	V.aoe:SetScript("OnClick", function() A:CambiarAoE() end)
	T:Ayuda(V.aoe, "Uno o varios objetivos", "Automático cuenta los enemigos que os están pegando o a los que pegáis. También puedes fijarlo (/wrh aoe o una tecla).")
	V.onoff = T:Boton(f, "", 110, 24); V.onoff:SetPoint("RIGHT", V.aoe, "LEFT", -6, 0)
	V.onoff:SetScript("OnClick", function() A:Conmutar("activo") end)
	T:Ayuda(V.onoff, "Encender o apagar", "Enciende o apaga los consejos de rotación (/wrh on, /wrh off). Las alertas de activación siguen funcionando.")

	-- columna de secciones
	local izq = CreateFrame("Frame", nil, f)
	izq:SetPoint("TOPLEFT", 12, -58); izq:SetPoint("BOTTOMLEFT", 12, 34); izq:SetWidth(200)
	T:Panel(izq, "panel", "bordeSuave", 0.9)
	local todo = {}
	for _, d in ipairs(A.NAV) do
		if d.cab then
			local t = T:Texto(izq, 14, "oro", "Fonts\\MORPHEUS.TTF")
			t:SetText(d.cab)
			todo[#todo + 1] = { t, 24, d, 10 }
		else
			local b = CreateFrame("Button", nil, izq)
			b:SetHeight(28); b:SetWidth(192)
			b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetTexture(T.WHITE); b.sel:SetAllPoints(); b.sel:SetVertexColor(0.83, 0.63, 0.09, 0.22); b.sel:Hide()
			local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.WHITE); hl:SetAllPoints(); hl:SetVertexColor(1, 0.85, 0.4, 0.08)
			local ico = b:CreateTexture(nil, "ARTWORK"); ico:SetWidth(22); ico:SetHeight(22); ico:SetPoint("LEFT", 6, 0)
			ico:SetTexture(d.icono); ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			local txt = T:Texto(b, 12); txt:SetPoint("LEFT", ico, "RIGHT", 8, 0); txt:SetPoint("RIGHT", -4, 0); txt:SetText(d.texto)
			b.d = d
			b:SetScript("OnClick", function() A:IrA(d.clave) end)
			V.nav[#V.nav + 1] = b
			todo[#todo + 1] = { b, 29, d, 4 }
		end
	end
	local modo = T:Boton(izq, "", 188, 24); modo:SetPoint("BOTTOM", 0, 6)
	modo:SetScript("OnClick", function() A:CambiarModo() end)
	T:Ayuda(modo, "Modo sencillo o completo", "El sencillo deja en pantalla solo el hechizo que toca y el aviso para cortar, y esconde aquí los apartados avanzados.")
	-- en modo sencillo se esconden los apartados avanzados
	function A.RecolocarNav()
		local y, sen = 6, A.db.modo == "sencillo"
		for _, x in ipairs(todo) do
			local ver = not (sen and x[3].av)
			A.Mostrar(x[1], ver)
			if ver then x[1]:ClearAllPoints(); x[1]:SetPoint("TOPLEFT", x[4], -y - (x[3].cab and 4 or 0)); y = y + x[2] end
		end
		modo.texto:SetText(sen and "Ver todas las opciones" or "Pasar a modo sencillo")
	end
	A.RecolocarNav()

	-- cuerpo
	local cuerpo = CreateFrame("Frame", nil, f)
	cuerpo:SetPoint("TOPLEFT", izq, "TOPRIGHT", 8, 0); cuerpo:SetPoint("BOTTOMRIGHT", -12, 34)
	T:Panel(cuerpo, "panel", "bordeSuave", 0.9)
	V.cuerpo = cuerpo

	-- pie
	local pie = T:Texto(f, 10, "tenue"); pie:SetPoint("BOTTOMLEFT", 14, 12); pie:SetText(A.DEDICATORIA)
	V.pie = T:Texto(f, 10, "tenue"); V.pie:SetPoint("BOTTOMRIGHT", -14, 12); V.pie:SetJustifyH("RIGHT")
	V.f = f
	f:Hide()

	-- Mayús+clic en hechizos y objetos: escribe el enlace en la última caja de la ventana que tenga el cursor
	hooksecurefunc("ChatEdit_InsertLink", function(texto)
		if texto and f:IsShown() and V.foco and V.foco:HasFocus() then V.foco:SetText(texto) end
	end)
end

function A:Abrir(pagina)
	if not A.listo then return end
	if not V.f then Crear() end
	local f = V.f
	f:SetScale(A.db.ventana.escala or 1)
	f:ClearAllPoints()
	local p = A.db.ventana.pos
	if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER") end
	f:Show()
	A:IrA(pagina or V.actual or "rotaciones")
	A:RefrescarVentana()
end

function A:Alternar()
	if A:VentanaAbierta() then V.f:Hide() else A:Abrir() end
end
