--[[ Wargames Rotation Helper - UI/Alertas.lua
     Alertas de activación alrededor del personaje y brillo del botón que se beneficia.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local E = A.E
local L = { libres = {}, vivas = {} }
A.Alertas = L

local TAM = 256
-- Coordenadas para girar el mismo dibujo: lado izquierdo, derecho (espejo) y arriba (90 grados)
local COORD = { izq = { 0, 0, 0, 1, 1, 0, 1, 1 }, der = { 1, 0, 1, 1, 0, 0, 0, 1 }, arriba = { 0, 0, 1, 0, 0, 1, 1, 1 } }

function L:Crear()
	if self.f then return end
	local f = CreateFrame("Frame", "WargamesRHAlertas", UIParent)
	f:SetWidth(2); f:SetHeight(2); f:SetFrameStrata("LOW")
	self.f = f
	self:Aplicar()
end

function L:Aplicar()
	if not self.f then return end
	local o = A.db.alertas
	self.f:ClearAllPoints(); self.f:SetPoint("CENTER", UIParent, "CENTER", 0, o.y)
	self.f:SetScale(o.escala); self.f:SetAlpha(o.alfa)
	self.lista, self.reac = nil, nil
	for k, v in pairs(self.vivas) do self:Soltar(k) end
end

local function Pieza(self)
	local t = table.remove(self.libres)
	if not t then t = self.f:CreateTexture(nil, "ARTWORK"); t:SetBlendMode("ADD"); t:SetWidth(TAM); t:SetHeight(TAM) end
	return t
end

function L:Soltar(clave)
	local v = self.vivas[clave]
	if not v then return end
	for _, t in ipairs(v.piezas) do t:Hide(); self.libres[#self.libres + 1] = t end
	self.vivas[clave] = nil
end

local function Poner(self, v, lugar, d)
	local t = Pieza(self)
	t:SetTexture(A.MEDIA .. d[3])
	t:SetTexCoord(unpack(COORD[lugar]))
	t:SetVertexColor(d[4][1], d[4][2], d[4][3])
	t.lugar = lugar
	t:Show()
	v.piezas[#v.piezas + 1] = t
end

function L:Mostrar(clave, d)
	local v = { piezas = {}, ini = GetTime(), d = d }
	if d[2] == "lados" then Poner(self, v, "izq", d); Poner(self, v, "der", d) else Poner(self, v, d[2], d) end
	self.vivas[clave] = v
	if A.db.alertas.sonido then PlaySoundFile("Sound\\Interface\\MapPing.wav") end
end

-- Animación: entra creciendo, respira, y parpadea cuando está a punto de acabar
local function Animar(v, resta, i, ahora)
	local o = A.db.alertas
	local e = math.min(1, (ahora - v.ini) / 0.2)
	local alfa = e * (0.8 + 0.2 * math.sin((ahora - v.ini) * 4))
	if resta < 3 then alfa = alfa * (0.55 + 0.45 * math.sin(ahora * 14)) end
	local tam = TAM * (1.25 - 0.25 * e) * (1 + 0.02 * math.sin((ahora - v.ini) * 4))
	for _, t in ipairs(v.piezas) do
		t:SetAlpha(alfa); t:SetWidth(tam); t:SetHeight(tam)
		t:ClearAllPoints()
		-- si coinciden dos alertas en el mismo sitio, la segunda se separa un poco
		local sep = o.separacion + (i - 1) * 34
		if t.lugar == "izq" then t:SetPoint("CENTER", L.f, "CENTER", -sep, 0)
		elseif t.lugar == "der" then t:SetPoint("CENTER", L.f, "CENTER", sep, 0)
		else t:SetPoint("CENTER", L.f, "CENTER", 0, sep * 0.95) end
	end
end

local function Preparar(self)
	self.lista, self.reac = {}, {}
	local no = A.db.alertas.no
	for _, d in ipairs(A.Procs[A.Clase()] or {}) do
		if not no[d[1]] then self.lista[#self.lista + 1] = d end
	end
	for _, d in ipairs(A.Reacciones[A.Clase()] or {}) do
		if not no[d[1]] then self.reac[#self.reac + 1] = { nombre = A.NombreHechizo(d[1]), cond = A.Cond.Leer(d.cond) or {} } end
	end
end

local CUENTA = {}
local COLOR_REAC = { 0.5, 1, 0.5 }
function L:Mirar()
	if not self.f then return end
	if not self.lista then Preparar(self) end
	local o, ahora = A.db.alertas, GetTime()
	local ver = o.activo and not UnitIsDeadOrGhost("player") and (not o.soloCombate or UnitAffectingCombat("player"))
	wipe(CUENTA)
	if self.prueba then
		if ahora > self.prueba then self.prueba = nil; for k in pairs(self.vivas) do self:Soltar(k) end
		else for _, v in pairs(self.vivas) do Animar(v, 99, v.i or 1, ahora) end; return end
	end
	for _, d in ipairs(self.lista) do
		local aura = E.auras.player.todas[A.NombreHechizo(d[1]) or ""]
		local activa = ver and aura and aura.resta > 0 and aura.cuenta >= (d.min or 1)
		if activa then
			if not self.vivas[d[1]] then self:Mostrar(d[1], d) end
			CUENTA[d[2]] = (CUENTA[d[2]] or 0) + 1
			Animar(self.vivas[d[1]], aura.resta, CUENTA[d[2]], ahora)
			if o.brillo and d.brillo then for _, h in ipairs(d.brillo) do A.Barras:Encender(A.NombreHechizo(h), "proc", d[4], 1.1) end end
		elseif self.vivas[d[1]] then self:Soltar(d[1]) end
	end
	if ver and o.brillo and UnitCanAttack("player", "target") and not UnitIsDead("target") then
		for _, r in ipairs(self.reac) do
			if r.nombre and A.Conocido(r.nombre) and IsUsableSpell(r.nombre) and E:Resta(r.nombre) <= E.gcd + 0.1 and A.Cond.Cumple(r.cond) then
				A.Barras:Encender(r.nombre, "proc", COLOR_REAC)
			end
		end
	end
end

-- Enseña las alertas de tu clase unos segundos
function L:Probar(id)
	if not self.f then return end
	if not self.lista then Preparar(self) end
	for k in pairs(self.vivas) do self:Soltar(k) end
	self.prueba = GetTime() + 5
	local l = A.Procs[A.Clase()] or {}
	if #l == 0 then
		-- clases sin alertas laterales: un ejemplo para poder colocarlas
		self:Mostrar("ej", { 0, "lados", "acero", { 1, 0.85, 0.3 } })
		return
	end
	local n = {}
	for _, d in ipairs(l) do
		if not id or d[1] == id then self:Mostrar(d[1], d); n[d[2]] = (n[d[2]] or 0) + 1; self.vivas[d[1]].i = n[d[2]] end
	end
end
