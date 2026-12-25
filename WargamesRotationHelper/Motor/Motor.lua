--[[ Wargames Rotation Helper - Motor/Motor.lua
     Recorre la rotación activa 10 veces por segundo y deja en M.salida lo que hay que enseñar:
         principal, siguientes, cds, corte, defensa, disipa, preparar
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local E, R, K = A.E, A.Rot, A.Cond
local S = E.sim
local M = { salida = { sig = {}, cds = {}, def = {}, prep = {} } }
A.Motor = M

-- Estado de un paso: segundos que faltan (0 = ya), si le falta recurso, o nil si no se puede
local function Estado(x)
	local nombre, tex, tipo, n = R.InfoPaso(x.p)
	x.nombre, x.tex = nombre, tex
	if tipo == "hechizo" then
		if not A.Conocido(nombre) then return nil end
		if S.on then
			local ok, falta = S:Puede(nombre)
			if not ok or (falta and not x.esp) then return nil end
			return E:Resta(nombre), falta
		end
		-- ya está puesto para el próximo golpe (Golpe heroico, Magullar...)
		if IsCurrentSpell(nombre) and E.lanzando ~= nombre then return nil end
		-- lo estás lanzando y tiene reutilización: no lo repitas
		if E.lanzando == nombre and E.cdMax[nombre] then return nil end
		local usable, sinRecurso = IsUsableSpell(nombre)
		if not usable and not (sinRecurso and x.esp) then return nil end
		return E:Resta(nombre), not usable
	elseif tipo == "ran" then
		if S.on and S.cd[nombre] then return S.cd[nombre] end
		local link = GetInventoryItemLink("player", n)
		if not link or not GetItemSpell(link) then return nil end
		return E:RestaObjeto("ran", n)
	elseif tipo == "obj" then
		if S.on and S.cd[nombre] then return S.cd[nombre] end
		if (GetItemCount(n) or 0) == 0 then return nil end
		return E:RestaObjeto("obj", n)
	end
end

local function Poner(d, x, resta, falta)
	d.x, d.nombre, d.tex, d.resta, d.falta = x, x.nombre, x.tex, resta or 0, falta or false
	d.hechizo = x.tipo == "hechizo" and x.nombre or nil
	return d
end

local HUECOS = { {}, {}, {} }

local function Elegir(lista)
	for _, x in ipairs(lista) do
		local resta, falta = Estado(x)
		if resta and resta <= E.espera + 0.2 and K.Cumple(x.cond, x.nombre) then return x, resta, falta end
	end
end

local function Principal(lista, cuantos)
	local x, resta, falta = Elegir(lista)
	if not x then
		-- nada listo: enseña lo próximo que se pueda usar, con su espera
		local mejor
		for _, y in ipairs(lista) do
			local r, f = Estado(y)
			if r and r < 9000 and (not mejor or r < mejor) and K.Cumple(y.cond, y.nombre) then mejor, x, resta, falta = r, y, r, f end
		end
		if not x then return 0 end
	end
	Poner(HUECOS[1], x, resta, falta)
	local n, e0 = 1, E.espera
	if cuantos > 1 then
		S:Empezar()
		S:Lanzar(x, resta)
		for h = 2, cuantos do
			-- si en ese momento no hay nada listo, adelanta el reloj un poco
			local y, r
			for _ = 1, 8 do
				y, r = Elegir(lista)
				if y then break end
				E.espera = E.espera + 0.4
			end
			if not y then break end
			n = n + 1
			Poner(HUECOS[h], y, 0, false)
			S:Lanzar(y, r)
		end
		S.on, E.espera = false, e0
	end
	return n
end

-- ---------------------------------------------------------------- el momento bueno para las reutilizaciones

local internos, heroismo
function M:Heroismo()
	if not heroismo then heroismo = { A.NombreHechizo(2825), A.NombreHechizo(32182) } end
	for _, n in ipairs(heroismo) do if E.auras.player.todas[n] then return true end end
	return false
end
function M:Ventana()
	if self:Heroismo() then return true end
	if not internos then internos = {}; for id in pairs(A.Internos) do local n = A.NombreHechizo(id); if n then internos[n] = true end end end
	for n in pairs(E.auras.player.todas) do if internos[n] then return true end end
	return false
end

-- Guarda las habilidades grandes hasta la ventana, el final del jefe o un máximo de espera
local function Guardar(x)
	local o = A.db.guardar
	if not o.activo or not K.Jefe() then return false end
	local largo = x.tipo == "ran" or (E.cdMax[x.nombre] or 0) >= 90
	if not largo or M:Ventana() or E:Muere() < 35 then return false end
	x.desde = x.desde or E.ahora
	return E.ahora - x.desde < o.max
end

local function Fila(lista, destino, max, grandes)
	local n = 0
	for _, x in ipairs(lista) do
		if n >= max then break end
		local resta = Estado(x)
		local vale = resta and resta <= E.espera + 0.1 and K.Cumple(x.cond, x.nombre)
		if not vale then x.desde = nil end
		if vale and not (grandes and Guardar(x)) then
			local repetido
			for i = 1, n do if destino[i].nombre == x.nombre then repetido = true end end
			if not repetido then
				n = n + 1
				destino[n] = destino[n] or {}
				Poner(destino[n], x, resta)
			end
		end
	end
	destino.n = n
end

-- ---------------------------------------------------------------- golpes de jefe y disipar

local function Nombres(t) local o = {}; for id, v in pairs(t) do local n = A.NombreHechizo(id); if n then o[n] = v end end; return o end
local golpes, peligro, prioridad, nodisipar
local function Preparar()
	if not golpes then golpes, peligro, prioridad, nodisipar = Nombres(A.GolpesJefe), Nombres(A.PeligroEnTi), Nombres(A.CortePrioritario), Nombres(A.NoDisipar) end
end
local JEFES = { "target", "focus", "boss1", "boss2", "boss3", "boss4" }
local function GolpeFuerte()
	for n in pairs(peligro) do if E.auras.player.todas[n] then return n end end
	for _, u in ipairs(JEFES) do
		local n = UnitExists(u) and (UnitCastingInfo(u) or UnitChannelInfo(u))
		local q = n and golpes[n]
		if q and UnitCanAttack("player", u) and (q == "todos" or UnitIsUnit(u .. "target", "player")) then return n end
	end
end

local disT, dis = 0, {}
local function Mirar(u, l)
	if not UnitExists(u) or UnitIsDeadOrGhost(u) or not UnitIsConnected(u) or (u ~= "player" and not UnitInRange(u)) then return end
	for i = 1, 40 do
		local n, _, tex, _, tipo = UnitAura(u, i, "HARMFUL")
		if not n then return end
		if tipo and not nodisipar[n] then
			for _, d in ipairs(l) do
				local h = d[tipo] and A.NombreHechizo(d[1])
				if h and A.Conocido(h) then
					dis.u, dis.que, dis.nombre, dis.hechizo, dis.resta, dis.tex = u, n, h, h, 0, select(3, GetSpellInfo(h)) or tex
					return true
				end
			end
		end
	end
end
local function Disipar()
	local l = A.Disipar[A.Clase()]
	if not l or not A.db.pantalla.disipar then return nil end
	if GetTime() - disT > 0.4 then
		disT = GetTime()
		dis.u = nil
		local r = GetNumRaidMembers()
		if not Mirar("player", l) then
			if r > 0 then for i = 1, r do if Mirar("raid" .. i, l) then break end end
			else for i = 1, GetNumPartyMembers() do if Mirar("party" .. i, l) then break end end end
		end
	end
	if dis.u and E:Resta(dis.nombre) <= E.gcd + 0.1 then return dis end
end

-- ---------------------------------------------------------------- cálculo

function M:EsAoE(rot)
	if A.db.aoe == "uno" then return false elseif A.db.aoe == "varios" then return true end
	return E:Enemigos() >= (rot.aoe or 3)
end

function M:Calcular()
	local s = self.salida
	S.on, E.vidaForzada = false, nil
	s.principal, s.sig.n, s.cds.n, s.def.n, s.prep.n, s.corte, s.disipa, s.golpe, s.enemigo, s.combate = nil, 0, 0, 0, 0, nil, nil, nil, false, false
	Preparar()
	E:Actualizar()
	E:LeerAuras()
	local comp = R:Activa()
	s.comp = comp
	if not comp or UnitIsDeadOrGhost("player") or UnitInVehicle("player") or UnitOnTaxi("player") then return end
	local rot, completo = comp.rot, A.db.modo ~= "sencillo"
	local combate = UnitAffectingCombat("player")
	local enemigo = UnitCanAttack("player", "target") and not UnitIsDead("target")
	if rot.cura then E:Aliados() else E.vidaMin, E.herido = 100, nil end
	s.combate, s.enemigo = combate, enemigo
	s.aoe = self:EsAoE(rot)
	if not IsMounted() and not IsFlying() then
		if enemigo or (rot.cura and combate) then
			local lista = (s.aoe and #comp.A > 0) and comp.A or comp.P
			s.lista = lista
			local n = Principal(lista, 1 + (completo and A.db.pantalla.siguientes or 0))
			if n > 0 then
				s.principal = HUECOS[1]
				for i = 2, n do s.sig[i - 1] = HUECOS[i] end
				s.sig.n = n - 1
			end
			if combate and A.db.rafaga then Fila(comp.C, s.cds, 4, true) end
			if enemigo then
				for _, x in ipairs(comp.I) do
					local resta = Estado(x)
					if resta and resta <= 0.1 and K.Cumple(x.cond, x.nombre) then
						self.ic = self.ic or {}
						s.corte = Poner(self.ic, x, resta)
						s.corte.grande = prioridad[UnitCastingInfo("target") or UnitChannelInfo("target") or ""]
						break
					end
				end
			end
		end
		if combate then
			-- ante un golpe de jefe, las defensas salen como si estuvieras al 35% de vida
			s.golpe = completo and A.db.pantalla.golpes and GolpeFuerte() or nil
			E.vidaForzada = s.golpe and math.min(35, UnitHealth("player") / math.max(1, UnitHealthMax("player")) * 100) or nil
			Fila(comp.D, s.def, 3)
			E.vidaForzada = nil
		else Fila(comp.B, s.prep, 4) end
		s.disipa = completo and Disipar() or nil
	end
	s.herido = rot.cura and E.vidaMin < 100 and E.herido or nil
end

-- Por qué sale este hechizo: su condición y qué les falta a los que van antes. Lo usa la ayuda del icono.
function M:Porque()
	local s = self.salida
	local p = s.principal
	if not p or not s.lista then return end
	local l = {}
	for _, x in ipairs(s.lista) do
		if x == p.x then break end
		local nombre = R.InfoPaso(x.p)
		if x.tipo ~= "hechizo" or A.Conocido(nombre) then
			local resta = Estado(x)
			local por
			if not resta then por = "no se puede usar ahora"
			elseif resta > E.espera + 0.2 then por = ("listo en %d s"):format(math.ceil(resta))
			else por = K.Falla(x.cond, x.nombre) end
			l[#l + 1] = { nombre, por or "ya no toca" }
		end
	end
	return p.x, l
end

local previo
function M:Iniciar()
	local f = CreateFrame("Frame")
	local t, ya = 0, false
	local VACIAS = { "sig", "cds", "def", "prep" }
	f:SetScript("OnUpdate", function(_, dt)
		t = t + dt
		if t < 0.1 and not ya then return end
		local paso = math.min(t, 0.5)
		t, ya = 0, false
		local s = M.salida
		if A.db.activo then M:Calcular()
		else
			s.principal, s.corte, s.disipa = nil, nil, nil
			for _, k in ipairs(VACIAS) do s[k].n = 0 end
			E:Actualizar(); E:LeerAuras()
		end
		A.Pantalla:Pintar(s)
		if A.db.activo then A.Resumen:Mirar(s, paso) end
		A.Alertas:Mirar()
		if E.quiereAliados then E:Aliados() end
		A.Muerte:Mirar()
		A.Vigia:Mirar()
		A.Barras:Pintar(s)
		-- la página abierta enseña qué rotación manda ahora
		local uid = s.comp and s.comp.rot.uid
		if uid ~= previo then previo = uid; if A.RefrescarVentana then A:RefrescarVentana() end end
	end)
	-- respuesta inmediata al lanzar o cambiar de objetivo
	local function Ya() ya = true end
	for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "SPELL_UPDATE_COOLDOWN", "UNIT_SPELLCAST_START", "PLAYER_REGEN_DISABLED" }) do A:On(e, Ya) end
end
