--[[ Wargames Rotation Helper - Motor/Resumen.lua
     Apunta cómo fue cada combate: huecos sin lanzar, efectos mantenidos, reutilizaciones, cortes y consejos seguidos.
     Todo se queda en tu cliente.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local E = A.E
local Z = {}
A.Resumen = Z
local MAX, MINIMO = 25, 20
local c

local function Guardados()
	local k = A.ClavePJ()
	A.db.resumenes[k] = A.db.resumenes[k] or {}
	return A.db.resumenes[k]
end
Z.Guardados = Guardados

-- Efectos que la rotación pide mantener: los que aparecen en «falta» o «menos de» en la lista principal
local function Mantener(comp)
	local l, visto = {}, {}
	for _, x in ipairs(comp.P) do
		for _, g in ipairs(x.cond) do
			for _, q in ipairs(g) do
				local d = q.d
				if d.aura and (d.u == "player" or (d.u == "target" and d.mia)) and (q.neg or ((q.op == "<" or q.op == "<=") and d.clave:sub(-1) ~= "n")) then
					local n = A.NombreHechizo(q.arg)
					-- solo lo que pone tu propio hechizo, y si lo sabes; las enfermedades del caballero también
					if n and not visto[d.u .. n] and A.Conocido(x.nombre or A.Rot.InfoPaso(x.p)) and (A.Conocido(n) or A.Clase() == "DEATHKNIGHT") then
						visto[d.u .. n] = true
						l[#l + 1] = { u = d.u, n = n, s = 0 }
					end
				end
			end
		end
	end
	return l
end

function Z:Empezar()
	local comp = A.Rot:Activa()
	if not comp then c = nil; return end
	c = { t0 = GetTime(), t = 0, conObj = 0, hueco = 0, ok = 0, total = 0, usos = {}, mant = Mantener(comp), cortes = 0, cortables = 0, comp = comp, cura = comp.rot.cura, nombre = nil, vidaObj = 0, enLista = {} }
	for _, s in ipairs({ "P", "A", "C", "D", "I" }) do for _, x in ipairs(comp[s]) do if x.tipo == "hechizo" then c.enLista[A.Rot.InfoPaso(x.p)] = true end end end
end

local ultimoCorte
-- Se llama en cada refresco del motor
function Z:Mirar(s, dt)
	if not c then return end
	c.t = c.t + dt
	if s.corte then
		local n = UnitCastingInfo("target") or UnitChannelInfo("target")
		local k = n and n .. (UnitGUID("target") or "")
		if k and k ~= ultimoCorte then c.cortables = c.cortables + 1 end
		ultimoCorte = k
	elseif not UnitCastingInfo("target") and not UnitChannelInfo("target") then ultimoCorte = nil end
	if not s.enemigo then return end
	c.conObj = c.conObj + dt
	-- el combate se llama como el enemigo con más vida que hayas tenido de objetivo
	local v = UnitHealthMax("target") or 0
	if v > c.vidaObj then c.vidaObj, c.nombre = v, UnitName("target") end
	for _, m in ipairs(c.mant) do
		local a = m.u == "player" and E.auras.player.todas[m.n] or m.u == "target" and E.auras.target.mias[m.n]
		if a then m.s = m.s + dt end
	end
	-- hueco: podías lanzar algo y no estabas haciendo nada
	if E.gcd == 0 and not E.lanzando and not E.canalizando and s.principal and not s.principal.falta and (s.principal.resta or 0) <= 0.1 then c.hueco = c.hueco + dt end
end

local pedido
A:On("UNIT_SPELLCAST_SENT", function(_, u, n)
	if not c or u ~= "player" then return end
	local s = A.Motor.salida
	pedido = nil
	if s.principal and s.principal.nombre == n then pedido = n
	else for _, l in ipairs({ s.cds, s.def }) do for i = 1, l.n or 0 do if l[i].nombre == n then pedido = n end end end end
	if s.corte and s.corte.nombre == n then pedido = n end
	if s.disipa and s.disipa.nombre == n then pedido = n end
end)
A:On("UNIT_SPELLCAST_SUCCEEDED", function(_, u, n)
	if not c or u ~= "player" or not n then return end
	c.usos[n] = (c.usos[n] or 0) + 1
	if c.enLista[n] then c.total = c.total + 1; if pedido == n then c.ok = c.ok + 1 end end
	pedido = nil
end)
A:On("COMBAT_LOG_EVENT_UNFILTERED", function(_, _, sub, og)
	if c and sub == "SPELL_INTERRUPT" and (og == UnitGUID("player") or og == UnitGUID("pet")) then c.cortes = c.cortes + 1 end
end)

function Z:Acabar()
	local x = c
	c = nil
	if not x or x.t < MINIMO or x.conObj < 5 then return end
	local r = { cuando = time(), t = math.floor(x.t), obj = x.nombre or "?", rot = x.comp.rot.nombre, hueco = x.hueco, conObj = x.conObj, ok = x.ok, total = x.total,
		cortes = x.cortes, cortables = math.max(x.cortables, x.cortes), mant = {}, cds = {}, cura = x.cura }
	for _, m in ipairs(x.mant) do r.mant[#r.mant + 1] = { m.n, math.min(100, math.floor(m.s / x.conObj * 100 + 0.5)) } end
	local visto = {}
	for _, p in ipairs(x.comp.C) do
		local n = A.Rot.InfoPaso(p.p)
		if p.tipo == "hechizo" and not visto[n] and A.Conocido(n) and (E.cdMax[n] or 0) >= 20 then
			visto[n] = true
			r.cds[#r.cds + 1] = { n, x.usos[n] or 0, math.max(x.usos[n] or 0, math.floor(x.t / E.cdMax[n]) + 1) }
		end
	end
	local l = Guardados()
	table.insert(l, 1, r)
	l[MAX + 1] = nil
	if A.db.resumenChat then
		A:Print(("%s, %d:%02d · actividad %d%% · consejos seguidos %d%%. |cffd4a017/wrh resumen|r para verlo entero."):format(r.obj, r.t / 60, r.t % 60, Z.Actividad(r), Z.Seguidos(r)))
	end
	if A.RefrescarVentana then A:RefrescarVentana() end
end

function Z.Actividad(r) return math.max(0, math.floor(100 - r.hueco / math.max(1, r.conObj) * 100 + 0.5)) end
function Z.Seguidos(r) return r.total > 0 and math.floor(r.ok / r.total * 100 + 0.5) or 0 end

-- Hasta tres consejos, de lo que más pesa a lo que menos
function Z.Consejos(r)
	local l = {}
	if Z.Actividad(r) < 88 and not r.cura then l[#l + 1] = ("Estuviste %d s pudiendo lanzar algo sin hacerlo. Pulsa el siguiente hechizo un poco antes de acabar el anterior."):format(r.hueco) end
	local peor
	for _, m in ipairs(r.mant) do if m[2] < 85 and (not peor or m[2] < peor[2]) then peor = m end end
	if peor then l[#l + 1] = ("%s estuvo puesto solo el %d%% del tiempo. Una vigía que parpadee al faltar te ayudará."):format(peor[1], peor[2]) end
	local menos
	for _, d in ipairs(r.cds) do local f = d[3] - d[2]; if f > 0 and (not menos or f > menos[3] - menos[2]) then menos = d end end
	if menos then l[#l + 1] = ("%s: lo usaste %d de %d veces posibles."):format(menos[1], menos[2], menos[3]) end
	if r.cortables - r.cortes > 0 then l[#l + 1] = ("Se te escaparon %d lanzamientos que podías cortar."):format(r.cortables - r.cortes) end
	if #l == 0 then l[1] = "Muy bien jugado: nada destacable que corregir." end
	return l
end

A:On("PLAYER_REGEN_DISABLED", function() if A.listo then Z:Empezar() end end)
A:On("PLAYER_REGEN_ENABLED", function()
	-- en banda sales de combate al morir: el resumen se cierra igualmente
	if A.listo then Z:Acabar() end
end)
