--[[ Wargames Rotation Helper - Motor/Simula.lua
     Para saber qué viene después, hace como si lanzara el hechizo recomendado: gasta el recurso, pone su efecto,
     empieza su reutilización y avanza el reloj. Con eso se vuelve a recorrer la rotación.
     Mientras S.on está puesto, Estado y Condiciones leen de aquí lo que cambia.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local E = A.E
local S = E.sim

-- puntos de combo que da cada hechizo, y remates que los gastan todos
local COMBO = { [48666] = 2, [48638] = 1, [48660] = 1, [48657] = 1, [48691] = 2, [48676] = 1, [14183] = 2, [48566] = 1, [48574] = 1, [48572] = 1, [49803] = 1 }
local REMATE = { 6774, 48672, 48668, 57993, 52610, 49800, 48577, 49802 }
-- runas: s = sangre, e = escarcha, p = profana
local RUNAS = { [49909] = "e", [49921] = "p", [49924] = "ep", [51425] = "ep", [55271] = "ep", [51411] = "ep", [55262] = "s", [49930] = "s", [50842] = "s", [49941] = "s", [49938] = "sep", [63560] = "p", [49222] = "p", [51271] = "e", [47476] = "s", [49016] = "p" }
local LETRA = { s = 1, p = 2, e = 3 }
-- no gastan tiempo global: salen con el próximo golpe
local FUERA = { 47450, 47520, 48480, 56815 }
-- comparten reutilización
local JUNTOS = { { 49233, 49231 }, { 49050, 49048 }, { 49045, 60053 } }
-- efectos de activación que no se gastan al lanzar
local DURADEROS = { [48518] = true, [48517] = true }

local combo, remate, runas, fuera, juntos, proc, explosion, limpia
local function Preparar()
	combo, remate, runas, fuera, juntos, proc = {}, {}, {}, {}, {}, {}
	local N = A.NombreHechizo
	for id, v in pairs(COMBO) do combo[N(id) or id] = v end
	for _, id in ipairs(REMATE) do remate[N(id) or id] = true end
	for id, v in pairs(RUNAS) do runas[N(id) or id] = v end
	for _, id in ipairs(FUERA) do fuera[N(id) or id] = true end
	for _, par in ipairs(JUNTOS) do local a, b = N(par[1]), N(par[2]); if a and b then juntos[a], juntos[b] = b, a end end
	for _, d in ipairs(A.Procs[A.Clase()] or {}) do if not DURADEROS[d[1]] then proc[N(d[1]) or d[1]] = true end end
	explosion = N(36032)
	limpia = { [N(42846) or 1] = true, [N(44781) or 2] = true }
end
function E.CostePorRunas(nombre) if not runas then Preparar() end; return runas[nombre] end

local pozo = {}
function S:Empezar()
	if not combo then Preparar() end
	self.on, self.t0 = true, E.espera
	for _, a in pairs(self.aura) do if a then pozo[#pozo + 1] = a end end
	wipe(self.gasto); wipe(self.aura); wipe(self.cd); wipe(self.lanzado)
	self.combo = GetComboPoints("player", "target") or 0
	self.ultimo = nil
	if A.Clase() == "DEATHKNIGHT" then
		for i = 1, 6 do
			local r = self.runas[i] or {}
			self.runas[i] = r
			local ini, dur, lista = GetRuneCooldown(i)
			r.tipo, r.resta = GetRuneType(i), (lista or not ini) and 0 or math.max(0, ini + dur - E.ahora)
		end
	end
end

-- Runas listas de un tipo en el momento simulado
function S:Runas(tipo)
	local n = 0
	for i = 1, 6 do local r = self.runas[i]; if r and r.tipo == tipo and r.resta <= E.espera then n = n + 1 end end
	return n
end
-- Gasta (o solo comprueba) las runas de un hechizo; las de muerte hacen de cualquiera
local usadas = {}
local function Pagar(coste, gastar)
	wipe(usadas)
	for l in coste:gmatch(".") do
		local cual
		for i = 1, 6 do local r = S.runas[i]; if r and not usadas[i] and r.tipo == LETRA[l] and r.resta <= E.espera then cual = i; break end end
		if not cual then for i = 1, 6 do local r = S.runas[i]; if r and not usadas[i] and r.tipo == 4 and r.resta <= E.espera then cual = i; break end end end
		if not cual then return false end
		usadas[cual] = true
	end
	if gastar then for i in pairs(usadas) do S.runas[i].resta = E.espera + 10 end end
	return true
end

local function Coste(nombre)
	local _, _, _, c, _, tipo, ms = GetSpellInfo(nombre)
	if (tipo == 1 or tipo == 6) and c and c >= 100 then c = c / 10 end   -- por si el juego da la ira multiplicada por diez
	return c or 0, tipo or 0, (ms or 0) / 1000
end

-- ¿se podrá lanzar entonces? devuelve sí/no y si le falta recurso
function S:Puede(nombre)
	local rc = runas[nombre]
	if rc then return Pagar(rc), false end
	if remate[nombre] and self.combo < 1 then return false end
	local usable, sin = IsUsableSpell(nombre)
	if not usable and not sin and not remate[nombre] then return false end
	local c, tipo = Coste(nombre)
	return true, c > 0 and E:Poder(tipo) < c
end

local function Aura(u, nombre, resta, cuenta)
	local a = table.remove(pozo) or {}
	a.resta, a.cuenta = resta, cuenta or 1
	S.aura[u .. nombre] = a
end

-- Hace como si se lanzara el paso x dentro de «resta» segundos
function S:Lanzar(x, resta)
	local n = x.nombre
	E.espera = math.max(E.espera, resta or 0)
	if x.tipo ~= "hechizo" then self.cd[n] = E.espera + 60; return end
	local c, tipo, ms = Coste(n)
	if c > 0 then
		local hay = E:Poder(tipo)
		if hay < c and tipo == 3 then E.espera = E.espera + (c - hay) / 10; hay = c end   -- espera a tener energía
		self.gasto[tipo] = (self.gasto[tipo] or 0) - math.min(c, hay)
	end
	local rc = runas[n]
	if rc then Pagar(rc, true); self.gasto[6] = (self.gasto[6] or 0) + (#rc > 1 and 15 or 10) end
	if combo[n] then self.combo = math.min(5, self.combo + combo[n]) elseif remate[n] then self.combo = 0 end
	self.lanzado[n], self.ultimo = E.espera, n
	local t = E.espera
	if E.cdMax[n] then self.cd[n] = t + E.cdMax[n]; if juntos[n] then self.cd[juntos[n]] = t + E.cdMax[n] end end
	if fuera[n] then self.cd[n] = t + 2.5
	else E.espera = t + math.max(ms, tipo == 3 and 1 or E.gcdBase or 1.5) end

	-- efectos: lo que el paso pedía que faltara ya está puesto, y la activación que aprovechaba se gasta
	for _, g in ipairs(x.cond) do
		for _, q in ipairs(g) do
			local d = q.d
			if d.aura then
				local nom = A.NombreHechizo(q.arg)
				if nom and nom ~= explosion and (q.neg or q.op == "<" or q.op == "<=") then
					local _, antes = E:Aura(d.u, nom, d.mia)
					Aura(d.u, nom, E.espera + 18, math.min(5, (antes or 0) + 1))
				elseif nom and d.u == "player" and proc[nom] then self.aura["player" .. nom] = false end
			end
		end
	end
	if explosion and A.Clase() == "MAGE" then
		if n == explosion then
			local _, antes = E:Aura("player", explosion)
			Aura("player", explosion, E.espera + 6, math.min(4, (antes or 0) + 1))
		elseif limpia[n] then self.aura["player" .. explosion] = false end
	end
end
