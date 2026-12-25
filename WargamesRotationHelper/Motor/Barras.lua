--[[ Wargames Rotation Helper - Motor/Barras.lua
     Busca cada hechizo en tus barras (Blizzard, ElvUI, Bartender4 y Dominos) para iluminar el botón y saber su tecla.
     Solo dibuja un marco encima: no toca los botones ni sus acciones, así que no bloquea nada en combate.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local B = { porNombre = {}, teclas = {}, halos = {} }
A.Barras = B

local lista
local function Botones()
	lista = {}
	local function Serie(pre, n) for i = 1, n do local b = _G[pre .. i]; if b then lista[#lista + 1] = b end end end
	for i = 1, 10 do Serie("ElvUI_Bar" .. i .. "Button", 12) end
	Serie("BT4Button", 120)
	Serie("DominosActionButton", 120)
	for _, p in ipairs({ "ActionButton", "BonusActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton", "MultiBarLeftButton" }) do Serie(p, 12) end
end

local function Ranura(b)
	if b._state_type then return b._state_type == "action" and tonumber(b._state_action) or nil end
	return tonumber(b.action) or (b.GetAttribute and tonumber(b:GetAttribute("action"))) or nil
end

local function NombreDe(r)
	local tipo, id, sub, idh = GetActionInfo(r)
	if tipo == "spell" then
		return (idh and idh > 0 and GetSpellInfo(idh)) or (id and id > 0 and GetSpellName(id, sub or "spell"))
	elseif tipo == "item" then return id and GetItemInfo(id)
	elseif tipo == "macro" then return id and (GetMacroSpell(id) or (GetMacroItem(id))) end
end

local function Tecla(b)
	local hk = _G[(b:GetName() or "") .. "HotKey"]
	local t = hk and hk:GetText()
	if not t or t == "" or t == RANGE_INDICATOR then return nil end
	return t
end

function B:Leer()
	Botones()
	for _, l in pairs(self.porNombre) do wipe(l) end
	wipe(self.teclas)
	for _, b in ipairs(lista) do
		local r = Ranura(b)
		if r and r > 0 and r <= 144 and HasAction(r) then
			local n = NombreDe(r)
			if n then
				self.porNombre[n] = self.porNombre[n] or {}
				table.insert(self.porNombre[n], b)
				if b:IsVisible() and not self.teclas[n] then self.teclas[n] = Tecla(b) end
			end
		end
	end
end

local pendiente
function B:Programar()
	if pendiente then return end
	pendiente = true
	A:Despues(0.3, function() pendiente = nil; B:Leer() end)
end
for _, e in ipairs({ "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_BINDINGS", "UPDATE_MACROS", "SPELLS_CHANGED",
	"PLAYER_ENTERING_WORLD", "ACTIVE_TALENT_GROUP_CHANGED", "UPDATE_SHAPESHIFT_FORM" }) do
	A:On(e, function() if A.listo then B:Programar() end end)
end

-- ---------------------------------------------------------------- halos

local function Halo(b, capa)
	local h = B.halos[b]
	if not h then h = {}; B.halos[b] = h end
	if not h[capa] then
		local f = CreateFrame("Frame", nil, b)
		f:SetFrameLevel(b:GetFrameLevel() + 6)
		f:SetPoint("CENTER", b, "CENTER", 0, 0)
		f.tex = f:CreateTexture(nil, "OVERLAY")
		f.tex:SetTexture(A.MEDIA .. "halo"); f.tex:SetBlendMode("ADD"); f.tex:SetAllPoints()
		f:Hide()
		h[capa] = f
	end
	return h[capa]
end

local pedidos, encendidos = {}, {}
-- Pide iluminar un hechizo en este refresco. capa: "rota" o "proc"
function B:Encender(nombre, capa, color, fuerza)
	local l = nombre and self.porNombre[nombre]
	if not l then return end
	for _, b in ipairs(l) do
		if b:IsVisible() then
			local f = Halo(b, capa)
			f.color, f.fuerza = color, fuerza or 1
			pedidos[f] = b
		end
	end
end

local BLANCO = { 1, 1, 1 }
function B:Pintar(s)
	local o = A.db.barras
	if o.activo and A.db.activo then
		if s.principal and s.principal.hechizo and (s.combate or s.enemigo) then self:Encender(s.principal.hechizo, "rota", o.color) end
		if s.corte then self:Encender(s.corte.hechizo, "rota", { 1, 0.25, 0.2 }, 1.2) end
		if s.disipa then self:Encender(s.disipa.hechizo, "rota", { 0.3, 0.7, 1 }) end
		if o.cds then for i = 1, s.cds.n or 0 do self:Encender(s.cds[i].hechizo, "rota", { 0.4, 0.8, 1 }, 0.7) end end
	end
	for f in pairs(encendidos) do if not pedidos[f] then f:Hide(); encendidos[f] = nil end end
	local pulso = 0.65 + 0.35 * math.sin(GetTime() * 6)
	for f, b in pairs(pedidos) do
		local w = b:GetWidth() * 1.42
		f:SetWidth(w); f:SetHeight(b:GetHeight() * 1.42)
		local c = f.color or BLANCO
		f.tex:SetVertexColor(c[1], c[2], c[3])
		f:SetAlpha(math.min(1, pulso * f.fuerza))
		f:Show()
		encendidos[f] = true
	end
	wipe(pedidos)
end
