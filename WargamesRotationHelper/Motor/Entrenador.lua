--[[ Wargames Rotation Helper - Motor/Entrenador.lua
     Qué te falta por aprender: hechizos de instructor por nivel con su coste, aviso al subir, botón en el libro de
     hechizos y «Aprender todo» en la ventana del instructor. También, dónde aprender cada arma.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = { }
A.Entrenador = T

-- Hechizos que solo enseña el instructor de la otra facción
local SOLO_ALIANZA = { 13820, 23214, 3561, 3562, 3565, 32271, 49359, 10059, 11416, 11419, 32266, 49360, 33690, 33691, 32182, 31801 }
local SOLO_HORDA = { 34768, 34769, 34767, 34766, 3567, 3563, 3566, 32272, 49358, 11417, 11418, 11420, 32267, 49361, 35715, 35717, 2825, 53736 }
local otra

local function DeOtraFaccion(id)
	if not otra then
		otra = {}
		local f = UnitFactionGroup("player")
		for _, x in ipairs(f == "Horde" and SOLO_ALIANZA or SOLO_HORDA) do otra[x] = true end
	end
	return otra[id]
end

local function Num(rango) return tonumber((rango or ""):match("(%d+)")) or 0 end

-- Rango más alto de cada hechizo en tu libro
local libro = {}
local function LeerLibro()
	wipe(libro)
	for t = 1, GetNumSpellTabs() do
		local _, _, ini, n = GetSpellTabInfo(t)
		for i = ini + 1, ini + n do
			local nombre, rango = GetSpellName(i, BOOKTYPE_SPELL)
			if nombre then libro[nombre] = math.max(libro[nombre] or 0, Num(rango)) end
		end
	end
end
local function Sabe(id)
	if IsSpellKnown(id) then return true end
	local n, r = GetSpellInfo(id)
	return n and libro[n] and libro[n] >= Num(r) or false
end

-- Devuelve { ya, pronto, lejos, talento, ignorados, sabidos }, cada una con .coste
function T:Listas()
	LeerLibro()
	local out = {}
	for _, k in ipairs({ "ya", "pronto", "lejos", "talento", "ignorados", "sabidos" }) do out[k] = { coste = 0 } end
	local datos = A.Instructor[A.Clase()] or {}
	local nivel = UnitLevel("player")
	local propios, filas = {}, {}
	for niv, txt in pairs(datos) do
		for trozo in txt:gmatch("[^,]+") do
			local id, coste, req = trozo:match("^(%d+):(%d+):?(%d*)$")
			id = tonumber(id)
			local nombre, rango, icono = GetSpellInfo(id)
			if nombre and not DeOtraFaccion(id) then
				propios[id] = true
				filas[#filas + 1] = { id = id, nombre = nombre, rango = rango or "", num = Num(rango), icono = icono, nivel = niv, coste = tonumber(coste), req = tonumber(req) }
			end
		end
	end
	for _, f in ipairs(filas) do
		local k
		if Sabe(f.id) then k = "sabidos"
		elseif A.db.entrenar.ignorar[f.id] then k = "ignorados"
		-- el rango previo es de un talento que no tienes: el instructor no te lo enseñará
		elseif f.req and not propios[f.req] and not Sabe(f.req) then k = "talento"
		elseif f.nivel <= nivel then k = "ya"
		elseif f.nivel <= nivel + 2 then k = "pronto"
		else k = "lejos" end
		f.grupo = k
		table.insert(out[k], f)
		out[k].coste = out[k].coste + f.coste
	end
	for _, l in pairs(out) do
		table.sort(l, function(a, b)
			if a.nivel ~= b.nivel then return a.nivel < b.nivel end
			if a.nombre ~= b.nombre then return a.nombre < b.nombre end
			return a.num < b.num
		end)
	end
	return out
end

-- ---------------------------------------------------------------- armas

T.ARMAS = { [201] = "Espadas de una mano", [202] = "Espadas de dos manos", [196] = "Hachas de una mano", [197] = "Hachas de dos manos", [198] = "Mazas de una mano",
	[199] = "Mazas de dos manos", [200] = "Armas de asta", [227] = "Bastones", [1180] = "Dagas", [15590] = "Armas de puño", [264] = "Arcos", [266] = "Armas de fuego",
	[5011] = "Ballestas", [2567] = "Armas arrojadizas" }
local PUEDE = {
	WARRIOR = { 201, 202, 196, 197, 198, 199, 200, 227, 1180, 15590, 264, 266, 5011, 2567 },
	PALADIN = { 201, 202, 196, 197, 198, 199, 200 }, HUNTER = { 201, 202, 196, 197, 200, 227, 1180, 15590, 264, 266, 5011 },
	ROGUE = { 201, 196, 198, 1180, 15590, 264, 266, 5011, 2567 }, PRIEST = { 198, 227, 1180 }, DEATHKNIGHT = { 201, 202, 196, 197, 198, 199, 200 },
	SHAMAN = { 196, 197, 198, 199, 227, 1180, 15590 }, MAGE = { 201, 227, 1180 }, WARLOCK = { 201, 227, 1180 }, DRUID = { 198, 199, 200, 227, 1180, 15590 },
}
local CIUDAD = { [2704] = { "Orgrimmar", "Horde" }, [11868] = { "Orgrimmar", "Horde" }, [11869] = { "Cima del Trueno", "Horde" }, [11870] = { "Entrañas", "Horde" },
	[16621] = { "Ciudad de Lunargenta", "Horde" }, [17005] = { "Ciudad de Lunargenta", "Horde" }, [11865] = { "Forjaz", "Alliance" }, [13084] = { "Forjaz", "Alliance" },
	[11866] = { "Darnassus", "Alliance" }, [11867] = { "Ventormenta", "Alliance" }, [16773] = { "El Exodar", "Alliance" } }

function T:Armas()
	local out = {}
	local fac = UnitFactionGroup("player")
	for _, id in ipairs(PUEDE[A.Clase()] or {}) do
		local donde = {}
		for _, m in ipairs(A.MaestrosArmas) do
			local c = CIUDAD[m.id]
			if c and c[2] == fac then
				for _, x in ipairs(m.armas) do if x == id then donde[#donde + 1] = m.nombre .. " (" .. c[1] .. ")"; break end end
			end
		end
		local _, _, icono = GetSpellInfo(id)
		out[#out + 1] = { id = id, nombre = T.ARMAS[id], icono = icono, sabe = IsSpellKnown(id) and true or false, donde = table.concat(donde, ", ") }
	end
	table.sort(out, function(a, b) if a.sabe ~= b.sabe then return not a.sabe end return a.nombre < b.nombre end)
	return out
end

-- ---------------------------------------------------------------- avisos

function T.Dinero(c) return GetCoinTextureString and GetCoinTextureString(c) or (math.floor(c / 10000) .. " oro") end

function T:Avisar()
	local l = self:Listas().ya
	if #l > 0 then
		A:Print(("tienes %d hechizo%s por aprender con tu instructor (%s). |cffd4a017/wrh entrenar|r para ver la lista."):format(#l, #l == 1 and "" or "s", T.Dinero(l.coste)))
	end
end

-- ---------------------------------------------------------------- «Aprender todo»

local comprando, ultimoIntento
local function Siguiente()
	if not comprando then return end
	if not (ClassTrainerFrame and ClassTrainerFrame:IsShown()) then comprando = nil; return end
	for i = 1, GetNumTrainerServices() or 0 do
		local n, r, cat = GetTrainerServiceInfo(i)
		if cat == "available" and not T:Ignorado(n, r) then
			local coste = GetTrainerServiceCost(i) or 0
			if coste <= GetMoney() and ultimoIntento ~= (n .. (r or "")) then
				ultimoIntento = n .. (r or "")
				BuyTrainerService(i)
				A:Despues(0.35, Siguiente)
				return
			end
		end
	end
	comprando, ultimoIntento = nil, nil
	T:PintarBoton()
end

-- Solo se compran hechizos de tu clase o armas: nunca equitación ni profesiones
local deClase
local function EsDeClase(nombre)
	if not deClase then
		deClase = {}
		for _, txt in pairs(A.Instructor[A.Clase()] or {}) do
			for id in txt:gmatch("(%d+):%d+") do local n = GetSpellInfo(tonumber(id)); if n then deClase[n] = true end end
		end
		for id in pairs(T.ARMAS) do local n = GetSpellInfo(id); if n then deClase[n] = true end end
	end
	return deClase[nombre]
end

function T:Ignorado(nombre, rango)
	if not EsDeClase(nombre) then return true end
	for id in pairs(A.db.entrenar.ignorar) do
		local n, r = GetSpellInfo(id)
		if n == nombre and Num(r) == Num(rango) then return true end
	end
	return false
end

local boton
function T:PintarBoton()
	if not boton then return end
	local n, coste = 0, 0
	if not (IsTradeskillTrainer and IsTradeskillTrainer()) and A.db.entrenar.todo then
		for i = 1, GetNumTrainerServices() or 0 do
			local nom, r, cat = GetTrainerServiceInfo(i)
			if cat == "available" and not T:Ignorado(nom, r) then n = n + 1; coste = coste + (GetTrainerServiceCost(i) or 0) end
		end
	end
	boton.n, boton.coste = n, coste
	boton.texto:SetText("Aprender todo (" .. n .. ")")
	A.Mostrar(boton, n > 0)
end

A:On("TRAINER_SHOW", function()
	A:Despues(0.05, function()
		if not ClassTrainerFrame then return end
		if not boton then
			boton = A.Tema:Boton(ClassTrainerFrame, "Aprender todo", 150, 22, "rojo")
			boton:SetPoint("BOTTOMLEFT", ClassTrainerFrame, "TOPLEFT", 70, -12)
			boton:SetFrameLevel(ClassTrainerFrame:GetFrameLevel() + 8)
			boton:SetScript("OnClick", function()
				if boton.coste > GetMoney() then A:Print("no te alcanza para todo: aprenderé lo que se pueda pagar.") end
				comprando, ultimoIntento = true, nil
				Siguiente()
			end)
			boton:HookScript("OnEnter", function(s)
				GameTooltip:SetOwner(s, "ANCHOR_TOP")
				GameTooltip:AddLine("Aprender todo", 1, 0.82, 0)
				GameTooltip:AddLine(("Compra los %d hechizos disponibles por %s, menos los que hayas ignorado."):format(s.n, T.Dinero(s.coste)), 1, 1, 1, true)
				GameTooltip:Show()
			end)
			boton:HookScript("OnLeave", function() GameTooltip:Hide() end)
		end
		T:PintarBoton()
	end)
end)
A:On("TRAINER_UPDATE", function() T:PintarBoton() end)
A:On("TRAINER_CLOSED", function() comprando = nil end)

-- ---------------------------------------------------------------- arranque

function T:Iniciar()
	A:On("PLAYER_LEVEL_UP", function() if A.db.entrenar.aviso then A:Despues(3, function() T:Avisar() end) end end)
	if A.db.entrenar.aviso and UnitLevel("player") < (MAX_PLAYER_LEVEL or 80) then A:Despues(8, function() T:Avisar() end) end
	-- botón en el libro de hechizos
	if SpellBookFrame then
		local b = A.Tema:Boton(SpellBookFrame, "Por aprender", 110, 20)
		b:SetPoint("TOPRIGHT", SpellBookFrame, "TOPRIGHT", -62, -50)
		b:SetFrameLevel(SpellBookFrame:GetFrameLevel() + 6)
		b:SetScript("OnClick", function() A:Abrir("entrenar") end)
		SpellBookFrame:HookScript("OnShow", function()
			local n = #T:Listas().ya
			b.texto:SetText(n > 0 and ("Por aprender: " .. n) or "Por aprender")
			A.Mostrar(b, A.db.entrenar.libro)
		end)
		T.botonLibro = b
	end
end
