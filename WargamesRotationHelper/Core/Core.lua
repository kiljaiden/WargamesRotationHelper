--[[ Wargames Rotation Helper - Core/Core.lua (WoW 3.3.5a)
     Base de datos, ajustes por defecto, eventos, temporizadores y órdenes.
     Este addon solo aconseja: nunca lanza nada por ti.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ADDON, ns = ...
local A = {}
ns.A = A
_G.WargamesRH = A

A.ADDON = ADDON
A.VERSION = GetAddOnMetadata(ADDON, "Version") or "1.0.0"
A.NOMBRE = "Wargames Rotation Helper"
A.DEDICATORIA = "Creado por Don Arequipa - Líder de la Comunidad Wargames"
A.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
A.ICONO = "Interface\\AddOns\\WargamesRotationHelper\\Media\\Emblema"

BINDING_HEADER_WARGAMESRH = A.NOMBRE
BINDING_NAME_WRH_VENTANA = "Abrir la ventana"
BINDING_NAME_WRH_ACTIVO = "Encender o apagar el ayudante"
BINDING_NAME_WRH_AOE = "Cambiar un objetivo / automático / varios"
BINDING_NAME_WRH_RAFAGA = "Mostrar u ocultar las reutilizaciones"

A.DEFAULTS = {
	activo = true, rafaga = true,
	modo = "completo",             -- sencillo | completo
	guardar = { activo = true, max = 12 },   -- reservar lo grande para el momento bueno, en jefes
	cds = {},                      -- [CLASE] = { [hechizo] = reutilización aprendida }
	resumenes = {}, resumenChat = true,
	perfiles = {}, perfilDe = {},
	recibir = true,                -- avisar cuando alguien ofrece una rotación
	aoe = "auto",                  -- auto | uno | varios
	pantalla = {
		mostrar = "combate",       -- combate | enemigo | siempre
		tam = 56, tamSig = 34, tamCD = 34, alfa = 1, siguientes = 2,
		atajo = true, nombre = false, cds = true, corte = true, defensa = true, preparar = true,
		barrido = true, sonidoCorte = true, porque = false, disipar = true, golpes = true,
		pos = { "CENTER", "CENTER", 0, -150 },
	},
	barras = { activo = true, color = { 1, 0.82, 0.2 }, cds = true },
	alertas = { activo = true, brillo = true, soloCombate = false, escala = 1, alfa = 0.85, separacion = 150, y = 0, sonido = false, no = {} },
	entrenar = { aviso = true, libro = true, todo = true, ignorar = {} },
	vigias = {},                   -- grupos de barras e iconos
	aprendido = {},                -- [personaje] = { [efecto] = { t = daño por golpe, p = segundos } }
	muere = { activo = true, marco = true, propia = false, ancho = 200, alto = 16, pos = { "CENTER", "CENTER", 0, -225 },
		relleno = "rayas", color = { 1, 0.55, 0.1 }, alfa = 0.8, borde = true, colorBorde = { 1, 0.85, 0.4 }, suave = true, destello = true,
		texto = true, ladoTexto = "der", tamTexto = 10, craneo = true, calavera = "banda", enRetrato = true, pulso = true, tamCraneo = 28, cx = 0, cy = 0 },
	rotaciones = {},               -- [uid] = rotación propia
	personajes = {},               -- ["Nombre - Reino"] = { [1] = uid o nil (automática), [2] = ... }
	minimapa = { angulo = 190, oculto = false },
	ventana = { escala = 1 },
	nSerie = 0,
}

-- ---------------------------------------------------------------- utilidades

function A:Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cffd4a017Wargames Rotation Helper|r: " .. tostring(msg))
end

function A.Trim(s) return ((s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function A.Mostrar(f, v) if v then f:Show() else f:Hide() end end

function A.Copiar(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = A.Copiar(v) end
	return c
end

-- Rellena en "t" lo que falte de "def" (sin pisar lo que ya hay)
function A.Rellenar(t, def)
	for k, v in pairs(def) do
		if t[k] == nil then
			t[k] = A.Copiar(v)
		elseif type(v) == "table" and type(t[k]) == "table" and next(v) and not v[1] then
			A.Rellenar(t[k], v)
		end
	end
	return t
end

local pend = {}
local timers = CreateFrame("Frame")
timers:Hide()
timers:SetScript("OnUpdate", function(s)
	local now = GetTime()
	for i = #pend, 1, -1 do
		local t = pend[i]
		if now >= t.at then table.remove(pend, i); t.fn() end
	end
	if #pend == 0 then s:Hide() end
end)
function A:Despues(seg, fn) pend[#pend + 1] = { at = GetTime() + seg, fn = fn }; timers:Show() end

function A.ClavePJ() return (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?") end
function A.Spec() return (GetActiveTalentGroup and GetActiveTalentGroup()) or 1 end
function A.Clase() local _, c = UnitClass("player"); return c or "WARRIOR" end

A.CLASES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
A.NOMBRE_CLASE = {
	WARRIOR = "Guerrero", PALADIN = "Paladín", HUNTER = "Cazador", ROGUE = "Pícaro", PRIEST = "Sacerdote",
	DEATHKNIGHT = "Caballero de la Muerte", SHAMAN = "Chamán", MAGE = "Mago", WARLOCK = "Brujo", DRUID = "Druida",
}
function A.ColorClase(clase)
	local c = clase and RAID_CLASS_COLORS and RAID_CLASS_COLORS[clase]
	return c and ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) or "|cffffffff"
end

-- Árbol de talentos con más puntos (1-3)
function A.Arbol()
	local mejor, puntos = 1, -1
	for i = 1, GetNumTalentTabs() or 0 do
		local _, _, p = GetTalentTabInfo(i, false, false, A.Spec())
		if (p or 0) > puntos then mejor, puntos = i, p or 0 end
	end
	return mejor, puntos
end

-- ---------------------------------------------------------------- eventos

local manejadores = {}
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, evento, ...)
	for _, fn in ipairs(manejadores[evento]) do fn(evento, ...) end
end)
function A:On(evento, fn)
	if not manejadores[evento] then manejadores[evento] = {}; ev:RegisterEvent(evento) end
	table.insert(manejadores[evento], fn)
end

A:On("ADDON_LOADED", function(_, nombre)
	if nombre ~= ADDON then return end
	WargamesRotationHelperDB = WargamesRotationHelperDB or {}
	A.db = A.Rellenar(WargamesRotationHelperDB, A.DEFAULTS)
end)

A:On("PLAYER_LOGIN", function()
	A.pj = A.db.personajes[A.ClavePJ()] or {}
	A.db.personajes[A.ClavePJ()] = A.pj
	A.Perfil:Enlazar()
	A.db.cds[A.Clase()] = A.db.cds[A.Clase()] or {}
	A.E.cdMax = A.db.cds[A.Clase()]
	A.listo = true
	A.Rot:Iniciar()
	A.Pantalla:Crear()
	A.Alertas:Crear()
	A.Vigia:Crear()
	A.Muerte:Crear()
	A.Barras:Programar()
	A.Entrenador:Iniciar()
	A.Minimapa:Crear()
	A.Motor:Iniciar()
	if not A.db.bienvenida then A:Despues(5, function() if not UnitAffectingCombat("player") then A:Bienvenida() end end) end
	A:Print("/wrh abre la ventana. " .. A.DEDICATORIA .. ".")
end)

-- Avisa a las piezas de que cambió algún ajuste
-- Letra y barra elegidas en Ajustes (o por JaidenUI+); si no, la de serie de cada texto
function A.Fuente(fs, serie, tam)
	local d = A.db and A.db.letra or {}
	tam = math.max(6, tam * (d.letra or 1))
	if (d.font or "") == "" or not fs:SetFont(d.font, tam, "OUTLINE") then fs:SetFont(serie, tam, "OUTLINE") end
end
function A.TexBarra() local d = A.db and A.db.letra; return d and (d.barra or "") ~= "" and d.barra or "Interface\\TargetingFrame\\UI-StatusBar" end

function A:Aplicar()
	if not A.listo then return end
	A.Pantalla:Aplicar()
	A.Alertas:Aplicar()
	A.Vigia:Aplicar()
	A.Muerte:Aplicar()
	A.Barras:Programar()
	A.Minimapa:Actualizar()
end

-- ---------------------------------------------------------------- interruptores

local TEXTO = { activo = "ayudante", rafaga = "reutilizaciones" }
function A:Conmutar(k)
	if not A.db then return end
	A.db[k] = not A.db[k]
	A:Print(TEXTO[k] .. (A.db[k] and ": |cff55dd55sí|r" or ": |cffff5040no|r"))
	A:Aplicar()
	if A.RefrescarVentana then A:RefrescarVentana() end
end

A.NOMBRE_AOE = { auto = "automático", uno = "un objetivo", varios = "varios objetivos" }
function A:CambiarAoE(v)
	A.db.aoe = v or (A.db.aoe == "auto" and "uno" or A.db.aoe == "uno" and "varios" or "auto")
	A:Print("modo " .. A.NOMBRE_AOE[A.db.aoe])
	if A.RefrescarVentana then A:RefrescarVentana() end
end

-- ---------------------------------------------------------------- órdenes

SLASH_WARGAMESRH1 = "/wrh"
SLASH_WARGAMESRH2 = "/rotacion"
SlashCmdList["WARGAMESRH"] = function(msg)
	msg = A.Trim(msg):lower()
	if msg == "on" or msg == "off" then A.db.activo = msg ~= "on"; A:Conmutar("activo")
	elseif msg == "mover" then A.Pantalla:Mover()
	elseif msg == "aoe" then A:CambiarAoE()
	elseif msg == "cd" then A:Conmutar("rafaga")
	elseif msg == "procs" then A.Alertas:Probar()
	elseif msg == "vigias" then A:Abrir("vigias")
	elseif msg == "muere" then A.Muerte:Probar()
	elseif msg == "resumen" then A:Abrir("resumen")
	elseif msg == "sencillo" or msg == "completo" then A:CambiarModo(msg)
	elseif msg == "bienvenida" then A:Bienvenida()
	elseif msg == "entrenar" or msg == "wt" then A:Abrir("entrenar")
	elseif msg == "reset" then A.db.pantalla.pos = A.Copiar(A.DEFAULTS.pantalla.pos); A:Aplicar()
	elseif msg == "ayuda" then
		A:Print("/wrh · /wrh mover · /wrh on|off · /wrh aoe · /wrh cd · /wrh procs · /wrh vigias · /wrh muere · /wrh resumen · /wrh sencillo|completo · /wrh bienvenida · /wrh entrenar · /wrh reset")
	else A:Alternar() end
end
