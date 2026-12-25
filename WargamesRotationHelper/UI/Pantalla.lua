--[[ Wargames Rotation Helper - UI/Pantalla.lua
     Los iconos del juego: el hechizo que toca, los siguientes, reutilizaciones, corte, defensas y preparación.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local P = {}
A.Pantalla = P

local function Icono(padre)
	local f = CreateFrame("Frame", nil, padre)
	f:SetBackdrop({ bgFile = T.WHITE, edgeFile = T.WHITE, edgeSize = 1 })
	f:SetBackdropColor(0, 0, 0, 0.7); f:SetBackdropBorderColor(0, 0, 0, 1)
	f.tex = f:CreateTexture(nil, "ARTWORK")
	f.tex:SetPoint("TOPLEFT", 1, -1); f.tex:SetPoint("BOTTOMRIGHT", -1, 1)
	f.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	f.cd = CreateFrame("Cooldown", nil, f)
	f.cd:SetAllPoints(f.tex)
	f.cd.noCooldownCount = true
	f.over = CreateFrame("Frame", nil, f)
	f.over:SetAllPoints(); f.over:SetFrameLevel(f.cd:GetFrameLevel() + 2)
	f.tecla = f.over:CreateFontString(nil, "OVERLAY"); f.tecla:SetPoint("TOPRIGHT", -2, -2); f.tecla:SetJustifyH("RIGHT")
	f.num = f.over:CreateFontString(nil, "OVERLAY"); f.num:SetPoint("CENTER")
	f:Hide()
	return f
end

local function Medir(f, tam)
	f:SetWidth(tam); f:SetHeight(tam)
	f.tecla:SetFont("Fonts\\ARIALN.TTF", math.max(9, tam * 0.26), "OUTLINE")
	f.num:SetFont("Fonts\\FRIZQT__.TTF", math.max(10, tam * 0.36), "OUTLINE")
end

function P:Crear()
	if self.f then return end
	local f = CreateFrame("Frame", "WargamesRHPantalla", UIParent)
	f:SetFrameStrata("MEDIUM"); f:SetClampedToScreen(true); f:SetMovable(true)
	self.f = f
	self.cont = CreateFrame("Frame", nil, f); self.cont:SetAllPoints()
	self.main = Icono(self.cont); self.main:SetPoint("CENTER")
	self.main.tecla:SetTextColor(1, 0.82, 0)
	self.halo = self.main.over:CreateTexture(nil, "BACKGROUND")
	self.halo:SetTexture(A.MEDIA .. "halo"); self.halo:SetBlendMode("ADD"); self.halo:SetPoint("CENTER")
	self.modo = self.main.over:CreateFontString(nil, "OVERLAY"); self.modo:SetPoint("BOTTOMLEFT", 2, 2)
	self.nombre = T:Texto(self.cont, 12); self.nombre:SetPoint("TOP", self.main, "BOTTOM", 0, -3); self.nombre:SetJustifyH("CENTER")
	self.motivo = T:Texto(self.cont, 10, "tenue"); self.motivo:SetPoint("TOP", self.main, "BOTTOM", 0, -18); self.motivo:SetJustifyH("CENTER"); self.motivo:SetWidth(260)
	self.dis = Icono(self.cont); self.dis:SetBackdropBorderColor(0.3, 0.7, 1, 1)
	self.dis.txt = T:Texto(self.dis.over, 10); self.dis.txt:SetPoint("BOTTOM", self.dis, "TOP", 0, 2); self.dis.txt:SetJustifyH("CENTER")
	self.sig, self.cds, self.def, self.prep = {}, {}, {}, {}
	for i = 1, 2 do self.sig[i] = Icono(self.cont); self.sig[i]:SetAlpha(0.8) end
	for i = 1, 4 do self.cds[i] = Icono(self.cont); self.prep[i] = Icono(self.cont) end
	for i = 1, 3 do self.def[i] = Icono(self.cont) end
	self.corte = Icono(self.cont)
	self.corte.halo = self.corte.over:CreateTexture(nil, "BACKGROUND")
	self.corte.halo:SetTexture(A.MEDIA .. "halo"); self.corte.halo:SetBlendMode("ADD"); self.corte.halo:SetPoint("CENTER"); self.corte.halo:SetVertexColor(1, 0.2, 0.15)
	self.corte.txt = T:Texto(self.corte.over, 11, "aviso"); self.corte.txt:SetPoint("BOTTOM", self.corte, "TOP", 0, 3); self.corte.txt:SetText("¡Ahora!")
	self.prepTxt = T:Texto(self.cont, 11, "oro"); self.prepTxt:SetText("Te falta"); self.prepTxt:Hide()

	-- marco para moverlo
	local m = CreateFrame("Frame", nil, f)
	m:SetAllPoints(); m:SetFrameLevel(f:GetFrameLevel() + 12)
	m:EnableMouse(true); m:RegisterForDrag("LeftButton")
	T:Panel(m, "panel", "oro", 0.35)
	m.txt = T:Texto(m, 11, "oro"); m.txt:SetPoint("BOTTOM", m, "TOP", 0, 4); m.txt:SetText("Arrástrame · /wrh mover para fijar")
	m:SetScript("OnDragStart", function() f:StartMoving() end)
	m:SetScript("OnDragStop", function()
		f:StopMovingOrSizing()
		local p, _, rp, x, y = f:GetPoint()
		A.db.pantalla.pos = { p, rp, x, y }
	end)
	m:Hide()
	self.marco = m
	self:Aplicar()
end

function P:Aplicar()
	if not self.f then return end
	local o = A.db.pantalla
	self.f:SetWidth(o.tam + 8); self.f:SetHeight(o.tam + 8)
	self.f:ClearAllPoints(); self.f:SetPoint(o.pos[1], UIParent, o.pos[2], o.pos[3], o.pos[4])
	self.f:SetAlpha(o.alfa)
	Medir(self.main, o.tam)
	self.halo:SetWidth(o.tam * 1.42); self.halo:SetHeight(o.tam * 1.42)
	self.modo:SetFont("Fonts\\ARIALN.TTF", math.max(9, o.tam * 0.2), "OUTLINE"); self.modo:SetTextColor(0.5, 0.9, 1)
	for i, f in ipairs(self.sig) do
		Medir(f, o.tamSig); f:ClearAllPoints()
		f:SetPoint("BOTTOMLEFT", self.main, "BOTTOMRIGHT", 5 + (i - 1) * (o.tamSig + 4), 0)
	end
	Medir(self.corte, math.floor(o.tam * 0.8))
	self.corte:ClearAllPoints(); self.corte:SetPoint("RIGHT", self.main, "LEFT", -12, 0)
	self.corte.halo:SetWidth(o.tam * 0.8 * 1.42); self.corte.halo:SetHeight(o.tam * 0.8 * 1.42)
	Medir(self.dis, math.floor(o.tam * 0.7))
	self.dis:ClearAllPoints(); self.dis:SetPoint("LEFT", self.main, "RIGHT", 14 + (A.db.modo == "sencillo" and 0 or o.siguientes) * (o.tamSig + 4), 0)
	for _, l in ipairs({ self.cds, self.def, self.prep }) do l.n = nil; for _, f in ipairs(l) do Medir(f, o.tamCD) end end
end

-- Centra una fila de n iconos respecto al principal
local function Centrar(l, n, tam, punto, ref, refPunto, y)
	if l.n == n then return end
	l.n = n
	local ancho = n * tam + (n - 1) * 4
	for i = 1, n do
		l[i]:ClearAllPoints()
		l[i]:SetPoint(punto .. "LEFT", ref, refPunto, -ancho / 2 + (i - 1) * (tam + 4), y)
	end
end

local function Llenar(f, d, barrido)
	f.tex:SetTexture(d.tex)
	local E = A.E
	local t = A.db.pantalla.atajo and A.Barras.teclas[d.nombre] or nil
	f.tecla:SetText(t or "")
	if d.resta and d.resta > E.espera + 0.3 and d.resta < 9000 then
		f.num:SetText(d.resta >= 10 and ("%d"):format(d.resta) or ("%.1f"):format(d.resta))
		f.tex:SetDesaturated(true); f.tex:SetVertexColor(0.7, 0.7, 0.7)
	else
		f.num:SetText("")
		f.tex:SetDesaturated(false)
		if d.falta then f.tex:SetVertexColor(0.45, 0.5, 1)                                    -- esperando energía, ira...
		elseif d.hechizo and IsSpellInRange(d.hechizo, "target") == 0 then f.tex:SetVertexColor(1, 0.35, 0.3) -- lejos
		else f.tex:SetVertexColor(1, 1, 1) end
	end
	if barrido then
		if A.db.pantalla.barrido and E.gcdIni then
			if f.gcdIni ~= E.gcdIni then f.gcdIni = E.gcdIni; f.cd:SetCooldown(E.gcdIni, E.gcdDur) end
			f.cd:Show()
		else f.gcdIni = nil; f.cd:Hide() end
	end
	f:Show()
end

local function Vaciar(l, desde) for i = desde, #l do l[i]:Hide() end end

local habiaCorte
function P:Pintar(s)
	local o, f = A.db.pantalla, self.f
	if not f then return end
	if self.moviendo and s.comp and not s.principal then
		-- colocando: enseña los primeros pasos de tu rotación
		local d, l = { sig = { n = 0 }, cds = { n = 0 }, def = { n = 0 }, prep = { n = 0 }, combate = true, enemigo = true }, s.comp.P
		for i = 1, math.min(3, #l) do
			local n, tex = A.Rot.InfoPaso(l[i].p)
			local x = { nombre = n, tex = tex, resta = 0 }
			if i == 1 then d.principal = x else d.sig[i - 1] = x; d.sig.n = i - 1 end
		end
		s = d
	end
	local ver = A.db.activo and (self.moviendo or o.mostrar == "siempre" or (o.mostrar == "combate" and s.combate) or (o.mostrar == "enemigo" and (s.enemigo or s.combate)))
	local p = ver and s.principal
	local todo = A.db.modo ~= "sencillo"
	if p then
		Llenar(self.main, p, true)
		self.halo:SetVertexColor(1, 0.82, 0.3)
		self.halo:SetAlpha(p.falta and 0.15 or 0.45 + 0.25 * math.sin(GetTime() * 5))
		self.modo:SetText(s.aoe and "VARIOS" or "")
		local n = o.nombre and p.nombre or ""
		if s.herido then n = (n ~= "" and n .. " - " or "") .. A.ColorClase(select(2, UnitClass(s.herido))) .. (UnitName(s.herido) or "") .. "|r " .. math.floor(A.E.vidaMin) .. "%" end
		self.nombre:SetText(s.golpe and (s.def.n or 0) > 0 and ("|cffff6050" .. s.golpe .. ": defiéndete|r") or n)
		-- la condición en palabras solo se rehace cuando cambia el paso
		local paso = o.porque and p.x and p.x.p or nil
		if paso ~= self.pasoMotivo then self.pasoMotivo = paso; self.motivo:SetText(paso and A.Cond.Describir(paso.cond) or "") end
	else self.main:Hide(); self.nombre:SetText(""); self.motivo:SetText(""); self.pasoMotivo = nil end
	self:Explicar(p)
	local n = p and math.min(s.sig.n or 0, o.siguientes) or 0
	for i = 1, n do Llenar(self.sig[i], s.sig[i]) end
	Vaciar(self.sig, n + 1)

	n = (ver and todo and o.cds) and s.cds.n or 0
	Centrar(self.cds, n, o.tamCD, "BOTTOM", self.main, "TOP", 8)
	for i = 1, n do Llenar(self.cds[i], s.cds[i]) end
	Vaciar(self.cds, n + 1)

	n = (ver and todo and o.defensa) and s.def.n or 0
	Centrar(self.def, n, o.tamCD, "TOP", self.main, "BOTTOM", o.porque and -44 or -20)
	for i = 1, n do Llenar(self.def[i], s.def[i]); self.def[i]:SetBackdropBorderColor(0.3, 1, 0.4, 1) end
	Vaciar(self.def, n + 1)

	-- el corte sale siempre que haga falta, aunque el resto esté oculto
	local c = A.db.activo and o.corte and s.corte
	if c then
		Llenar(self.corte, c)
		-- corte prioritario: dorado y más grande
		self.corte.halo:SetVertexColor(1, c.grande and 0.75 or 0.2, 0.15)
		self.corte:SetScale(c.grande and 1.3 or 1)
		self.corte.txt:SetText(c.grande and "¡Corta esto!" or "¡Ahora!")
		self.corte.halo:SetAlpha(0.6 + 0.4 * math.sin(GetTime() * 12))
		if not habiaCorte and o.sonidoCorte then PlaySoundFile("Sound\\Interface\\RaidWarning.wav") end
	else self.corte:Hide() end
	habiaCorte = c and true or false

	local d = A.db.activo and todo and s.disipa
	if d then
		Llenar(self.dis, d)
		self.dis.txt:SetText(A.ColorClase(select(2, UnitClass(d.u))) .. (UnitName(d.u) or "") .. "|r")
	else self.dis:Hide() end

	n = (A.db.activo and todo and o.preparar and not s.combate and not IsResting()) and s.prep.n or 0
	Centrar(self.prep, n, o.tamCD, "TOP", self.main, "BOTTOM", -34)
	for i = 1, n do Llenar(self.prep[i], s.prep[i]) end
	Vaciar(self.prep, n + 1)
	if n > 0 then self.prepTxt:ClearAllPoints(); self.prepTxt:SetPoint("BOTTOM", self.main, "BOTTOM", 0, -30); self.prepTxt:Show() else self.prepTxt:Hide() end
end

-- Con Alt y el ratón encima del icono: por qué sale este hechizo y no los de antes
function P:Explicar(p)
	if p and p.x and IsAltKeyDown() and MouseIsOver(self.main) then
		local x, l = A.Motor:Porque()
		if not x then return end
		GameTooltip:SetOwner(self.main, "ANCHOR_RIGHT")
		GameTooltip:AddLine(p.nombre, 1, 0.82, 0)
		GameTooltip:AddLine("Toca porque: " .. A.Cond.Describir(x.p.cond), 1, 1, 1, true)
		if #l > 0 then
			GameTooltip:AddLine(" "); GameTooltip:AddLine("Van antes, pero ahora no:", 0.83, 0.63, 0.09)
			for i, q in ipairs(l) do if i <= 10 then GameTooltip:AddLine(q[1] .. " - " .. q[2], 0.75, 0.75, 0.75, true) end end
		end
		GameTooltip:Show()
		self.explicando = true
	elseif self.explicando then self.explicando = nil; GameTooltip:Hide() end
end

function P:Mover()
	if not self.f then return end
	self.moviendo = not self.moviendo
	A.Mostrar(self.marco, self.moviendo)
	A.Vigia:Aplicar(); A.Muerte:Aplicar()
	if self.moviendo then A:Print("arrastra cada recuadro a su sitio y escribe |cffd4a017/wrh mover|r otra vez para fijarlo.") end
	if A.RefrescarVentana then A:RefrescarVentana() end
end
