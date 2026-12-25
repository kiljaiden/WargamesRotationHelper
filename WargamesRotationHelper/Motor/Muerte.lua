--[[ Wargames Rotation Helper - Motor/Muerte.lua
     «¿Muere?»: suma el daño que les queda por hacer a tus efectos sobre el objetivo y lo marca en su barra de vida.
     Si con eso basta para matarlo, sale una calavera: puedes cambiar de objetivo.
     Aprende lo que pega cada golpe periódico en tu registro de combate; hasta entonces usa la descripción del efecto.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local E = A.E
local M = { dano = 0, vida = 0, max = 0, efectos = {} }
A.Muerte = M

-- Remates cuyo daño depende de los puntos de combo, y la maldición que va a más
local REMATE, AGONIA = { 48672, 49800 }, 47864
local esRemate, agonia, yo
local cp, cpDe, golpes = 0, {}, {}

local function Preparar()
	esRemate = {}
	for _, id in ipairs(REMATE) do esRemate[A.NombreHechizo(id) or id] = true end
	agonia = A.NombreHechizo(AGONIA)
	yo = UnitGUID("player")
	A.db.aprendido[A.ClavePJ()] = A.db.aprendido[A.ClavePJ()] or {}
	M.sabe = A.db.aprendido[A.ClavePJ()]
end

local function Clave(g, nombre) return esRemate[nombre] and nombre .. (cpDe[g .. nombre] or 5) or nombre end
-- peso del golpe número i de Maldición de agonía: primer tercio la mitad, último tercio la mitad más
local function Peso(i) return i <= 4 and 0.5 or i <= 8 and 1 or 1.5 end

A:On("UNIT_SPELLCAST_SENT", function(_, u) if u == "player" then local n = GetComboPoints("player", "target"); if n and n > 0 then cp = n end end end)
A:On("COMBAT_LOG_EVENT_UNFILTERED", function(_, _, sub, og, _, _, dg, _, _, _, nombre, _, cant, _, _, resist, _, absor, crit)
	if not A.listo then return end
	if not esRemate then Preparar() end
	if sub == "UNIT_DIED" then for k in pairs(golpes) do if k:sub(1, #dg) == dg then golpes[k], cpDe[k] = nil, nil end end; return end
	if og ~= yo then return end
	if sub == "SPELL_AURA_APPLIED" or sub == "SPELL_AURA_REFRESH" then
		golpes[dg .. nombre] = nil
		if esRemate[nombre] then cpDe[dg .. nombre] = math.max(1, cp) end
		if dg == UnitGUID("target") then M.nuevo = GetTime() end
	elseif sub == "SPELL_PERIODIC_DAMAGE" and dg == UnitGUID("target") then
		local ahora, k = GetTime(), Clave(dg, nombre)
		local s = M.sabe[k] or {}
		M.sabe[k] = s
		local g = golpes[dg .. nombre]
		if g then
			local p = ahora - g.t
			if p > 0.3 and p <= 6.5 then s.p = s.p and s.p * 0.7 + p * 0.3 or p end
		else g = {}; golpes[dg .. nombre] = g end
		g.t = ahora
		-- solo se aprende de golpes limpios: sin resistir ni absorber; de un crítico, la mitad
		local e = M.efectos[nombre]
		if (resist or 0) == 0 and (absor or 0) == 0 and e then
			local v = cant / math.max(1, e.cuenta)
			if nombre == agonia then v = v / Peso(math.max(1, math.floor((ahora - e.ini) / 2 + 0.3))) end
			if crit then if not s.t then s.t = v / 2 end
			else g.v = v; s.t = s.t and s.t * 0.5 + v * 0.5 or v end
		end
	end
end)
A:On("PLAYER_REGEN_ENABLED", function() wipe(golpes); wipe(cpDe) end)

-- Primera estimación: «... 1.080 p. de daño ... cada 3 s»
local tip
local leido = {}
local function Descripcion(i, nombre, k)
	if leido[k] ~= nil then return leido[k] end
	if not tip then tip = CreateFrame("GameTooltip", "WargamesRHTip", nil, "GameTooltipTemplate") end
	tip:SetOwner(UIParent, "ANCHOR_NONE")
	tip:SetUnitAura("target", i, "HARMFUL|PLAYER")
	local t = _G.WargamesRHTipTextLeft2 and _G.WargamesRHTipTextLeft2:GetText()
	tip:Hide()
	leido[k] = false
	if t then
		t = t:gsub("(%d)%.(%d%d%d)", "%1%2")
		local v, medio, p = t:match("(%d+)([^%d]-)cada (%d+) s")
		if not v then v, medio, p = t:match("(%d+)([^%d]-)every (%d+) s") end
		if v and medio:sub(1, 1) ~= "%" and (medio:find("da\195\177o") or medio:find("damage")) then leido[k] = { t = tonumber(v), p = tonumber(p), duda = true } end
	end
	return leido[k]
end

local libres, ticks = {}, {}
function M:Calcular()
	if not esRemate then Preparar() end
	for k, e in pairs(self.efectos) do libres[#libres + 1] = e; self.efectos[k] = nil end
	self.dano, self.mata, self.duda, self.en = 0, false, false, nil
	local guid = UnitGUID("target")
	self.vale = guid and UnitCanAttack("player", "target") and not UnitIsDead("target")
	if not self.vale then return end
	self.vida, self.max = UnitHealth("target"), UnitHealthMax("target")
	-- si el servidor solo da porcentajes no se puede comparar con el daño
	if self.max <= 100 and UnitLevel("target") > 12 then self.vale = false; return end
	local ahora, n = GetTime(), 0
	for i = 1, 40 do
		local nombre, _, _, cuenta, _, dur, fin = UnitAura("target", i, "HARMFUL|PLAYER")
		if not nombre then break end
		if dur and dur > 0 and fin and nombre ~= E.canalizando then
			local e = table.remove(libres) or {}
			e.cuenta, e.ini, e.dur = math.max(1, cuenta or 1), fin - dur, dur
			self.efectos[nombre] = e
			local k = Clave(guid, nombre)
			local s = self.sabe[k]
			if not (s and s.t) then s = Descripcion(i, nombre, k) end
			if s and s.t then
				local p = s.p or 3
				local g = golpes[guid .. nombre]
				local golpe = (g and g.v or s.t) * e.cuenta
				local quedan = math.min(math.floor(dur / p + 0.2), math.ceil((fin - ahora) / p - 0.05))
				if s.duda then self.duda = true end
				for j = 1, quedan do
					local v = golpe
					if nombre == agonia then v = v * Peso(math.floor(dur / p + 0.2) - quedan + j) end
					self.dano = self.dano + v
					n = n + 1
					ticks[n] = ticks[n] or {}
					ticks[n].t, ticks[n].v = fin - (quedan - j) * p, v
				end
			end
		end
	end
	self.mata = self.vida > 0 and self.dano >= self.vida
	if self.mata then
		-- cuándo: se van sumando los golpes por orden
		for i = n + 1, #ticks do ticks[i] = nil end
		table.sort(ticks, function(a, b) return a.t < b.t end)
		local suma = 0
		for i = 1, n do suma = suma + ticks[i].v; if suma >= self.vida then self.en = math.max(0, ticks[i].t - ahora); break end end
	end
end

-- ================================================================= dibujo

M.CALAVERAS = { { "banda", "Calavera" }, { "jefe", "Calavera de jefe" }, { "x", "X roja" } }
local CALAVERA = { banda = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", jefe = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull", x = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7" }
local capas = {}

-- Barra de vida del objetivo que se esté usando: ElvUI, EllesmereUI, la de Blizzard (también la que adorna Centinela) y otras
local function BarraObjetivo()
	for _, n in ipairs({ "ElvUF_Target", "EllesmereUIUnitFrames_Target", "oUF_Target", "SUFUnittarget", "PitBull4_Frames_target" }) do
		local f = _G[n]
		local b = f and (f.Health or f.healthBar or f.HealthBar)
		if b and b.IsVisible and b:IsVisible() and b.GetWidth then return b, f.Portrait end
	end
	if XPerl_TargetstatsFramehealthBar and XPerl_TargetstatsFramehealthBar:IsVisible() then return XPerl_TargetstatsFramehealthBar end
	if TargetFrameHealthBar and TargetFrameHealthBar:IsVisible() then return TargetFrameHealthBar, TargetFramePortrait end
end

local function Capa(b)
	local c = capas[b]
	if c then return c end
	c = CreateFrame("Frame", nil, b)
	c:SetFrameLevel(b:GetFrameLevel() + 2)
	c:SetAllPoints(b)
	c.m = CreateFrame("Frame", nil, c)
	c.tex = c.m:CreateTexture(nil, "ARTWORK"); c.tex:SetAllPoints()
	c.over = CreateFrame("Frame", nil, c); c.over:SetAllPoints(); c.over:SetFrameLevel(b:GetFrameLevel() + 8)
	c.txt = c.over:CreateFontString(nil, "OVERLAY")
	c.cal = c.over:CreateTexture(nil, "OVERLAY")
	c.x0, c.x1 = 0, 0
	capas[b] = c
	return c
end

local function Vestir(c, o)
	if c.vestida then return end
	c.vestida = true
	local r, g, b = o.color[1], o.color[2], o.color[3]
	c.m:SetBackdrop({ bgFile = o.relleno == "rayas" and A.MEDIA .. "rayas" or nil, tile = true, tileSize = 16, edgeFile = o.borde and T.WHITE or nil, edgeSize = 1 })
	if o.relleno == "rayas" then c.m:SetBackdropColor(r, g, b, o.alfa); c.tex:Hide()
	else
		c.tex:Show(); c.tex:SetTexture(T.WHITE)
		if o.relleno == "degradado" then c.tex:SetGradientAlpha("HORIZONTAL", r, g, b, 0, r, g, b, o.alfa) else c.tex:SetGradientAlpha("HORIZONTAL", r, g, b, o.alfa, r, g, b, o.alfa) end
	end
	if o.borde then c.m:SetBackdropBorderColor(o.colorBorde[1], o.colorBorde[2], o.colorBorde[3], 1) end
	A.Fuente(c.txt, "Fonts\\FRIZQT__.TTF", o.tamTexto); c.txt:SetTextColor(1, 0.9, 0.5)
	c.cal:SetTexture(CALAVERA[o.calavera] or CALAVERA.banda)
end

local function K(v) return v >= 1e6 and ("%.1fM"):format(v / 1e6) or v >= 1e4 and ("%.1fk"):format(v / 1e3) or ("%d"):format(v) end

local function Pintar(c, w, h, retrato, o, d)
	Vestir(c, o)
	local x1 = d.vida / d.max * w
	local x0 = math.max(0, (d.vida - d.dano) / d.max * w)
	if o.suave and c.guid == d.guid then x0 = c.x0 + (x0 - c.x0) * 0.35; x1 = c.x1 + (x1 - c.x1) * 0.35 end
	c.x0, c.x1, c.guid = x0, x1, d.guid
	local ancho = x1 - x0
	if d.dano > 0 and ancho >= 1 then
		c.m:ClearAllPoints(); c.m:SetPoint("LEFT", c, "LEFT", x0, 0); c.m:SetWidth(ancho); c.m:SetHeight(h)
		-- destello al poner un efecto nuevo
		local nuevo = o.destello and M.nuevo and GetTime() - M.nuevo < 0.5 and 1 - (GetTime() - M.nuevo) / 0.5 or 0
		c.m:SetAlpha(d.mata and 0.75 + 0.25 * math.sin(GetTime() * 6) or 0.8 + 0.2 * nuevo)
		c.m:Show()
	else c.m:Hide() end
	if o.texto and d.dano > 0 then
		c.txt:ClearAllPoints()
		if o.ladoTexto == "izq" then c.txt:SetPoint("RIGHT", c, "LEFT", -4, 0) elseif o.ladoTexto == "dentro" then c.txt:SetPoint("CENTER", c, "CENTER", 0, 0) else c.txt:SetPoint("LEFT", c, "RIGHT", 4, 0) end
		c.txt:SetText((d.duda and "~" or "") .. K(d.dano) .. (d.mata and d.en and (" |cffff6050%ds|r"):format(d.en + 0.5) or ""))
	else c.txt:SetText("") end
	if d.mata and o.craneo then
		local s = o.tamCraneo * (o.pulso and 1 + 0.12 * math.sin(GetTime() * 7) or 1)
		c.cal:SetWidth(s); c.cal:SetHeight(s); c.cal:ClearAllPoints()
		if retrato and o.enRetrato then c.cal:SetPoint("CENTER", retrato, "CENTER", o.cx, o.cy) else c.cal:SetPoint("CENTER", c, "CENTER", o.cx, o.cy) end
		c.cal:Show()
	else c.cal:Hide() end
	c:Show()
end

-- Barra propia, para quien no quiera tocar el marco del objetivo
function M:Crear()
	local f = CreateFrame("Frame", "WargamesRHMuerte", UIParent)
	f:SetMovable(true); f:SetClampedToScreen(true)
	T:Panel(f, "fondo", "bordeSuave", 0.85)
	f.bar = CreateFrame("StatusBar", nil, f); f.bar:SetPoint("TOPLEFT", 1, -1); f.bar:SetPoint("BOTTOMRIGHT", -1, 1)
	f.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); f.bar:SetMinMaxValues(0, 1)
	f.nombre = f.bar:CreateFontString(nil, "OVERLAY"); A.Fuente(f.nombre, "Fonts\\FRIZQT__.TTF", 10); f.nombre:SetPoint("LEFT", 4, 0)
	local c = CreateFrame("Frame", nil, f); c:SetAllPoints(); c:SetFrameLevel(f:GetFrameLevel() + 14); c:EnableMouse(true); c:RegisterForDrag("LeftButton")
	T:Panel(c, "panel", "oro", 0.2)
	local t = T:Texto(c, 11, "oro"); t:SetPoint("BOTTOM", c, "TOP", 0, 3); t:SetText("¿Muere?")
	c:SetScript("OnDragStart", function() f:StartMoving() end)
	c:SetScript("OnDragStop", function() f:StopMovingOrSizing(); local p, _, rp, x, y = f:GetPoint(); A.db.muere.pos = { p, rp, x, y } end)
	f.mover = c
	self.f = f
	self:Aplicar()
end

function M:Aplicar()
	local f, o = self.f, A.db.muere
	if not f then return end
	f:SetWidth(o.ancho); f:SetHeight(o.alto)
	A.Fuente(f.nombre, "Fonts\\FRIZQT__.TTF", 10)
	do local r, g, b = f.bar:GetStatusBarColor(); f.bar:SetStatusBarTexture(A.TexBarra()); f.bar:SetStatusBarColor(r, g, b) end
	f:ClearAllPoints(); f:SetPoint(o.pos[1], UIParent, o.pos[2], o.pos[3], o.pos[4])
	for _, c in pairs(capas) do c.vestida = nil end
	A.Mostrar(f.mover, A.Pantalla.moviendo and o.propia)
end

local prueba = { vida = 35, max = 100, dano = 40, mata = true, en = 6, guid = "p" }
function M:Probar() self.hasta = GetTime() + 5 end

function M:Mirar()
	local o, f = A.db.muere, self.f
	if not f then return end
	local d = self
	if (self.hasta and GetTime() < self.hasta) then d = prueba
	elseif o.activo or A.Cond.usaMuerte then self:Calcular(); self.guid = UnitGUID("target") else self.vale = false end
	local ver = d == prueba or (o.activo and self.vale and self.max > 0)
	local b, retrato
	if ver and o.marco then b, retrato = BarraObjetivo() end
	for q, c in pairs(capas) do if q ~= b and q ~= f.bar then c:Hide() end end
	if b then Pintar(Capa(b), b:GetWidth(), b:GetHeight(), retrato, o, d) end
	if o.propia and (ver or A.Pantalla.moviendo) then
		local x = ver and d or prueba
		f.bar:SetValue(x.vida / x.max); f.bar:SetStatusBarColor(0.2, 0.6, 0.2)
		f.nombre:SetText(UnitName("target") or "")
		Pintar(Capa(f.bar), o.ancho - 2, o.alto - 2, nil, o, x)
		f:Show()
	else f:Hide() end
end

function M:Olvidar()
	A.db.aprendido[A.ClavePJ()] = {}
	self.sabe = A.db.aprendido[A.ClavePJ()]
	wipe(leido); wipe(golpes)
	A:Print("daños aprendidos borrados: se volverán a aprender peleando.")
end
