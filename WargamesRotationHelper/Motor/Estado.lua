--[[ Wargames Rotation Helper - Motor/Estado.lua
     Foto del juego que usan las condiciones: auras, reutilizaciones, recursos, enemigos y tiempo de vida del objetivo.
     Las auras se comparan por NOMBRE localizado: vale para cualquier rango e idioma.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local E = { espera = 0, gcd = 0, ahora = 0, auras = {}, cdMax = {}, lanzado = {}, visto = {}, enCombate = 0 }
A.E = E
-- Estado simulado para adelantar los siguientes hechizos (Motor/Simula.lua)
local S = { on = false, t0 = 0, combo = 0, gasto = {}, aura = {}, cd = {}, lanzado = {}, runas = {} }
E.sim = S

-- Recurso actual o simulado: 0 maná, 1 ira, 3 energía, 6 poder rúnico
function E:Poder(tipo)
	local v = UnitPower("player", tipo) or 0
	if S.on then
		v = v + (S.gasto[tipo] or 0)
		if tipo == 3 then v = v + (self.espera - S.t0) * 10 end
		v = math.max(0, math.min(UnitPowerMax("player", tipo) or v, v))
	end
	return v
end
function E:Combo() return S.on and S.combo or GetComboPoints("player", "target") or 0 end

-- ---------------------------------------------------------------- nombres

local nombres = {}
-- id de hechizo (o nombre tal cual) -> nombre localizado
function A.NombreHechizo(x)
	if not x then return nil end
	local n = tonumber(x)
	if not n then return x end
	if nombres[n] == nil then nombres[n] = GetSpellInfo(n) or false end
	return nombres[n] or nil
end

-- ¿lo tienes en el libro? (con un nombre, GetSpellInfo solo responde por hechizos conocidos)
local conocidos = {}
function A.Conocido(nombre)
	if not nombre then return false end
	if conocidos[nombre] == nil then conocidos[nombre] = GetSpellInfo(nombre) and true or false end
	return conocidos[nombre]
end
local function Olvidar() wipe(conocidos); E.talentos = nil; E.glifos = nil end
for _, e in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED",
	"GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "UPDATE_SHAPESHIFT_FORMS" }) do A:On(e, Olvidar) end

function E:Talento(nombre)
	if not self.talentos then
		self.talentos = {}
		for t = 1, GetNumTalentTabs() or 0 do
			for i = 1, GetNumTalents(t) or 0 do
				local n, _, _, _, r = GetTalentInfo(t, i, false, false, A.Spec())
				if n then self.talentos[n] = r or 0 end
			end
		end
	end
	return self.talentos[nombre or ""] or 0
end

function E:Glifo(nombre)
	if not self.glifos then
		self.glifos = {}
		for i = 1, 6 do
			local _, _, id = GetGlyphSocketInfo(i)
			local n = id and GetSpellInfo(id)
			if n then self.glifos[n] = true end
		end
	end
	return self.glifos[nombre or ""] or false
end

-- ---------------------------------------------------------------- auras

local UNIDADES = { player = true, target = true, pet = true, focus = true }
for u in pairs(UNIDADES) do E.auras[u] = { mias = {}, todas = {} } end

local reserva = {}
local function Nueva() return table.remove(reserva) or {} end
local function Vaciar(t) for k, v in pairs(t) do reserva[#reserva + 1] = v; t[k] = nil end end

local function Leer(u, filtro, ahora)
	local d = E.auras[u]
	for i = 1, 40 do
		local n, _, _, cuenta, tipo, _, fin, quien, robable = UnitAura(u, i, filtro)
		if not n then return end
		local resta = (fin and fin > 0) and fin - ahora or 9999
		if filtro == "HELPFUL" and u == "target" and (robable or tipo == "Magic") then E.robable = true end
		if filtro == "HELPFUL" and u == "target" and tipo == "" then E.enfurecido = true end
		local a = d.todas[n]
		if not a then a = Nueva(); d.todas[n] = a; a.resta, a.cuenta = -1, 0 end
		if resta > a.resta then a.resta = resta end
		if (cuenta or 0) > a.cuenta then a.cuenta = cuenta end
		if a.cuenta == 0 then a.cuenta = 1 end
		if quien == "player" or quien == "pet" or quien == "vehicle" then
			local m = d.mias[n]
			if not m then m = Nueva(); d.mias[n] = m end
			m.resta, m.cuenta = resta, math.max(1, cuenta or 0)
		end
		if u == "player" then E.visto[n] = ahora end
	end
end

function E:LeerAuras()
	local ahora = GetTime()
	self.robable, self.enfurecido = false, false
	for u in pairs(UNIDADES) do
		local d = self.auras[u]
		Vaciar(d.mias); Vaciar(d.todas)
		if UnitExists(u) then
			Leer(u, "HELPFUL", ahora)
			Leer(u, "HARMFUL", ahora)
		end
	end
end

-- segundos que le quedan (contando desde que puedas volver a lanzar) y acumulaciones
function E:Aura(u, nombre, mia)
	local d = self.auras[u]
	local a
	if S.on and nombre then a = S.aura[u .. nombre]; if a == false then return 0, 0 end end
	a = a or (d and nombre and (mia and d.mias or d.todas)[nombre])
	if not a then return 0, 0 end
	local r = a.resta - self.espera
	if r <= 0 then return 0, 0 end
	return r, a.cuenta
end

-- ---------------------------------------------------------------- reutilizaciones

local REF = { WARRIOR = 6673, PALADIN = 635, HUNTER = 1978, ROGUE = 1752, PRIEST = 585, DEATHKNIGHT = 45902, SHAMAN = 403, MAGE = 133, WARLOCK = 686, DRUID = 5176 }

function E:Resta(nombre)
	if S.on and S.cd[nombre] then return math.max(0, S.cd[nombre]) end
	local ini, dur = GetSpellCooldown(nombre)
	if not ini or ini == 0 or not dur or dur == 0 then return 0 end
	-- las cortas pueden ser de una runa o de que te han cortado: solo se aprenden si empiezan justo al lanzarlo
	local t = self.lanzado[nombre]
	if dur > 10.1 or (dur > 1.6 and t and math.abs(ini - t) < 1.5 and not self.CostePorRunas(nombre)) then self.cdMax[nombre] = dur end
	return math.max(0, ini + dur - self.ahora)
end

function E:RestaObjeto(tipo, n)
	local ini, dur, hab
	if tipo == "ran" then ini, dur, hab = GetInventoryItemCooldown("player", n) else ini, dur = GetItemCooldown(n); hab = 1 end
	if not ini or hab == 0 then return 9999 end
	if ini == 0 or dur == 0 then return 0 end
	return math.max(0, ini + dur - self.ahora)
end

-- ---------------------------------------------------------------- foto rápida (cada refresco)

function E:Actualizar()
	local ahora = GetTime()
	self.ahora = ahora
	local ref = A.NombreHechizo(REF[A.Clase()])
	local ini, dur = GetSpellCooldown(ref or "")
	self.gcdIni, self.gcdDur = nil, nil
	self.gcd = 0
	if ini and ini > 0 and dur and dur > 0 and dur <= 1.6 then
		self.gcd = math.max(0, ini + dur - ahora); self.gcdIni, self.gcdDur, self.gcdBase = ini, dur, dur
	end
	local n, _, _, _, _, fin = UnitCastingInfo("player")
	self.lanzando = n
	local resta = n and fin / 1000 - ahora or 0
	local c, _, _, _, _, cfin = UnitChannelInfo("player")
	self.canalizando = c
	self.restaCanal = c and cfin / 1000 - ahora or 0
	self.espera = math.max(0, self.gcd, resta)
	self.poder = UnitPower("player")
	-- vida del objetivo: cuánto le queda al ritmo actual
	local g = UnitGUID("target")
	if g ~= self.objGUID then self.objGUID, self.objT0, self.objV0, self.objRitmo = g, nil, nil, nil end
	if g and UnitCanAttack("player", "target") then
		local v = UnitHealth("target")
		if not self.objT0 or v > self.objV0 then self.objT0, self.objV0, self.objRitmo = ahora, v, nil
		elseif ahora - self.objT0 >= 2 then
			local r = (self.objV0 - v) / (ahora - self.objT0)
			self.objRitmo = self.objRitmo and (self.objRitmo * 0.6 + r * 0.4) or r
			self.objT0, self.objV0 = ahora, v
		end
	end
end

function E:Muere()
	local v = UnitHealth("target")
	if not v or v == 0 or not self.objRitmo or self.objRitmo <= 0 then return 999 end
	return math.min(999, v / self.objRitmo)
end

-- ---------------------------------------------------------------- enemigos cercanos (por el registro de combate)

-- Cuentan los que golpeas tú y los que pegan a quien tiene agarrado a tu objetivo: esos están juntos.
local enemigos, victima = {}, {}
local HOSTIL = 0x40
local DANO = { SWING_DAMAGE = true, RANGE_DAMAGE = true, SPELL_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true, SWING_MISSED = true, SPELL_MISSED = true, RANGE_MISSED = true }
A:On("COMBAT_LOG_EVENT_UNFILTERED", function(_, _, sub, og, _, of, dg, _, df)
	if sub == "UNIT_DIED" or sub == "PARTY_KILL" then enemigos[dg or ""], victima[dg or ""] = nil, nil; return end
	if not DANO[sub] or not of or not df then return end
	local yo = UnitGUID("player")
	if (og == yo or og == UnitGUID("pet")) and bit.band(df, HOSTIL) > 0 then enemigos[dg] = GetTime()
	elseif bit.band(of, HOSTIL) > 0 then
		if dg == yo then enemigos[og] = GetTime() end
		if sub == "SWING_DAMAGE" or sub == "SWING_MISSED" then
			local v = victima[og] or {}
			v.t, v.a = GetTime(), dg
			victima[og] = v
		end
	end
end)
A:On("PLAYER_REGEN_ENABLED", function() wipe(enemigos); wipe(victima); E.enCombate = 0 end)
A:On("PLAYER_REGEN_DISABLED", function() E.enCombate = GetTime() end)

function E:Enemigos()
	local n, lim = 0, GetTime() - 5
	for g, t in pairs(enemigos) do if t < lim then enemigos[g] = nil else n = n + 1 end end
	local tanque = UnitCanAttack("player", "target") and UnitGUID("targettarget")
	for g, v in pairs(victima) do
		if v.t < lim then victima[g] = nil
		elseif v.a == tanque and not enemigos[g] then n = n + 1 end
	end
	return math.max(n, UnitCanAttack("player", "target") and not UnitIsDead("target") and 1 or 0)
end

-- ---------------------------------------------------------------- últimos lanzamientos

A:On("UNIT_SPELLCAST_SUCCEEDED", function(_, u, nombre)
	if (u == "player" or u == "pet") and nombre then E.lanzado[nombre] = GetTime(); if u == "player" then E.ultimo = nombre end end
end)

-- ¿lo estás lanzando, o acaba de salir y su efecto todavía va de camino?
function E:EnCamino(nombre)
	return self.lanzando == nombre or (self.lanzado[nombre] and self.ahora - self.lanzado[nombre] < 1) or false
end

-- ---------------------------------------------------------------- aliados (sanadores)

local vidas = {}
local function Mirar(u)
	if not UnitExists(u) or UnitIsDeadOrGhost(u) or not UnitIsConnected(u) or UnitIsCharmed(u) then return end
	if u ~= "player" and not UnitInRange(u) then return end
	local m = UnitHealthMax(u)
	if m and m > 0 then vidas[#vidas + 1] = UnitHealth(u) / m * 100
		if vidas[#vidas] < E.vidaMin then E.vidaMin, E.herido = vidas[#vidas], u end
	end
end
function E:Aliados()
	wipe(vidas)
	self.vidaMin, self.herido = 101, nil
	Mirar("player")
	local r = GetNumRaidMembers()
	if r > 0 then for i = 1, r do if not UnitIsUnit("raid" .. i, "player") then Mirar("raid" .. i) end end
	else for i = 1, GetNumPartyMembers() do Mirar("party" .. i) end end
	self.vidaMin = math.min(100, self.vidaMin)
end
function E:Heridos(pct)
	local n = 0
	for _, v in ipairs(vidas) do if v < pct then n = n + 1 end end
	return n
end
