--[[ Wargames Rotation Helper - UI/Vigia.lua
     Dibuja los grupos de vigías en pantalla: barras que se vacían e iconos con su tiempo.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T, V = A.Tema, A.Vigia
local Mostrar = A.Mostrar
local marcos = {}

local COLORES = { { 0.85, 0.3, 0.2 }, { 0.3, 0.65, 0.95 }, { 0.45, 0.8, 0.3 }, { 0.95, 0.7, 0.2 }, { 0.7, 0.45, 0.95 }, { 0.25, 0.8, 0.75 }, { 0.95, 0.5, 0.75 }, { 0.7, 0.7, 0.7 } }
function V.ColorDe(it, i) return it.color or COLORES[(i - 1) % #COLORES + 1] end

local function Tiempo(s)
	if s >= 3600 then return ("%dh"):format(s / 3600 + 0.5) elseif s >= 60 then return ("%d:%02d"):format(s / 60, s % 60)
	elseif s >= 5 then return ("%d"):format(s) end
	return ("%.1f"):format(s)
end

-- ---------------------------------------------------------------- piezas

local function Pieza(m)
	local f = CreateFrame("Frame", nil, m.cont)
	f.r = {}
	f:SetBackdrop({ bgFile = T.WHITE, edgeFile = T.WHITE, edgeSize = 1 })
	f:SetBackdropColor(0, 0, 0, 0.6); f:SetBackdropBorderColor(0, 0, 0, 1)
	f.ico = f:CreateTexture(nil, "ARTWORK"); f.ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	f.bar = CreateFrame("StatusBar", nil, f); f.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	f.cast = f.bar:CreateTexture(nil, "OVERLAY"); f.cast:SetTexture(T.WHITE); f.cast:SetVertexColor(1, 1, 1, 0.28); f.cast:SetPoint("TOPLEFT"); f.cast:SetPoint("BOTTOMLEFT")
	f.chispa = f.bar:CreateTexture(nil, "OVERLAY"); f.chispa:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark"); f.chispa:SetBlendMode("ADD"); f.chispa:SetWidth(14)
	f.cd = CreateFrame("Cooldown", nil, f); f.cd.noCooldownCount = true
	f.over = CreateFrame("Frame", nil, f); f.over:SetAllPoints(); f.over:SetFrameLevel(f:GetFrameLevel() + 4)
	f.txt = f.over:CreateFontString(nil, "OVERLAY"); f.tiempo = f.over:CreateFontString(nil, "OVERLAY"); f.cuenta = f.over:CreateFontString(nil, "OVERLAY")
	f:Hide()
	return f
end

local function Fuente(fs, tam) A.Fuente(fs, "Fonts\\FRIZQT__.TTF", tam); fs:SetTextColor(1, 1, 1) end

local function Vestir(f, g)
	f.txt:ClearAllPoints(); f.tiempo:ClearAllPoints(); f.cuenta:ClearAllPoints(); f.ico:ClearAllPoints()
	if g.forma == "barras" then
		f:SetWidth(g.ancho); f:SetHeight(g.alto)
		local izq = g.icono and g.alto or 1
		Mostrar(f.ico, g.icono)
		f.ico:SetPoint("TOPLEFT", 1, -1); f.ico:SetWidth(g.alto - 2); f.ico:SetHeight(g.alto - 2)
		f.bar:ClearAllPoints(); f.bar:SetPoint("TOPLEFT", izq, -1); f.bar:SetPoint("BOTTOMRIGHT", -1, 1); f.bar:Show()
		f.anchoBarra = g.ancho - izq - 1
		do local r, v, b = f.bar:GetStatusBarColor(); f.bar:SetStatusBarTexture(A.TexBarra()); f.bar:SetStatusBarColor(r, v, b) end
		f.chispa:SetHeight(g.alto * 1.8)
		f.cd:Hide()
		local h = math.max(8, math.min(16, g.alto * 0.6))
		Fuente(f.txt, h); Fuente(f.tiempo, h); Fuente(f.cuenta, h)
		f.tiempo:SetPoint("RIGHT", f, "RIGHT", -4, 0); f.tiempo:SetJustifyH("RIGHT")
		f.txt:SetPoint("LEFT", f, "LEFT", izq + 4, 0); f.txt:SetPoint("RIGHT", f.tiempo, "LEFT", -4, 0); f.txt:SetJustifyH("LEFT"); f.txt:SetHeight(h + 2)
		f.cuenta:SetPoint("CENTER", f.ico, "CENTER", 0, 0)
	else
		f:SetWidth(g.tam); f:SetHeight(g.tam)
		f.ico:Show(); f.ico:SetPoint("TOPLEFT", 1, -1); f.ico:SetPoint("BOTTOMRIGHT", -1, 1)
		f.cd:ClearAllPoints(); f.cd:SetAllPoints(f.ico); f.cd:Show()
		f.bar:Hide()
		Fuente(f.txt, math.max(8, g.tam * 0.24)); Fuente(f.tiempo, math.max(9, g.tam * 0.38)); Fuente(f.cuenta, math.max(8, g.tam * 0.3))
		f.tiempo:SetPoint("CENTER"); f.tiempo:SetJustifyH("CENTER")
		f.cuenta:SetPoint("BOTTOMRIGHT", -2, 2)
		f.txt:SetPoint("TOP", f, "BOTTOM", 0, -1); f.txt:SetWidth(g.tam + 12); f.txt:SetHeight(10); f.txt:SetJustifyH("CENTER")
	end
	f.cdFin = nil
end

local function Colocar(f, m, g, n)
	if f.sitio == n and f.version == m.version then return end
	f.sitio, f.version = n, m.version
	f:ClearAllPoints()
	if g.forma == "barras" then
		local y = (n - 1) * (g.alto + g.sep)
		if g.sube then f:SetPoint("BOTTOMLEFT", m, "BOTTOMLEFT", 0, y) else f:SetPoint("TOPLEFT", m, "TOPLEFT", 0, -y) end
	else
		local fila, col = math.floor((n - 1) / g.cols), (n - 1) % g.cols
		local paso = g.tam + g.sep + (g.rotulo and 10 or 0)
		f:SetPoint(g.sube and "BOTTOMLEFT" or "TOPLEFT", m, g.sube and "BOTTOMLEFT" or "TOPLEFT", col * (g.tam + g.sep), (g.sube and 1 or -1) * fila * paso)
	end
end

-- ---------------------------------------------------------------- grupos

local function Marco(i)
	local m = marcos[i]
	if m then return m end
	m = CreateFrame("Frame", "WargamesRHVigia" .. i, UIParent)
	m:SetFrameStrata("MEDIUM"); m:SetClampedToScreen(true); m:SetMovable(true)
	m.cont = CreateFrame("Frame", nil, m); m.cont:SetAllPoints()
	m.p, m.version = {}, 0
	local c = CreateFrame("Frame", nil, m); c:SetAllPoints(); c:SetFrameLevel(m:GetFrameLevel() + 14)
	c:EnableMouse(true); c:RegisterForDrag("LeftButton")
	T:Panel(c, "panel", "oro", 0.25)
	c.txt = T:Texto(c, 11, "oro"); c.txt:SetPoint("BOTTOM", c, "TOP", 0, 3)
	c:SetScript("OnDragStart", function() m:StartMoving() end)
	c:SetScript("OnDragStop", function()
		m:StopMovingOrSizing()
		-- se guarda respecto al centro: así también vale al compartirlo
		local x, y = m:GetCenter(); local ux, uy = UIParent:GetCenter()
		m.g.pos = { "CENTER", "CENTER", math.floor(x - ux + 0.5), math.floor(y - uy + 0.5) }
		m:ClearAllPoints(); m:SetPoint("CENTER", UIParent, "CENTER", m.g.pos[3], m.g.pos[4])
	end)
	c:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then V.elegido = m.g; A:Abrir("vigias") end end)
	c:Hide()
	m.mover = c
	marcos[i] = m
	return m
end

function V:Aplicar()
	if not A.listo then return end
	self:Vigilar()
	local l = self:Grupos()
	for i, g in ipairs(l) do
		local m = Marco(i)
		m.g = g
		m.version = m.version + 1
		local n = math.max(1, #g.items)
		if g.forma == "barras" then m:SetWidth(g.ancho); m:SetHeight(n * (g.alto + g.sep) - g.sep)
		else
			local filas, cols = math.ceil(n / g.cols), math.min(n, g.cols)
			m:SetWidth(cols * (g.tam + g.sep) - g.sep); m:SetHeight(filas * (g.tam + g.sep + (g.rotulo and 10 or 0)) - g.sep)
		end
		m:ClearAllPoints(); m:SetPoint(g.pos[1], UIParent, g.pos[2], g.pos[3], g.pos[4])
		m.cont:SetAlpha(g.alfa or 1)
		m.mover.txt:SetText(g.nombre .. " · clic derecho: editar")
		Mostrar(m.mover, A.Pantalla.moviendo)
		local k = 0
		for j, it in ipairs(g.items) do
			m.p[j] = m.p[j] or Pieza(m)
			local w = m.p[j]
			if it.tipo == "interno" and #V.Partes(it) == 0 then k = k + 1; w.k = k end
			w.vivo, w.tex, w.it = nil, nil, it
			Vestir(w, g)
		end
		for j = #g.items + 1, #m.p do m.p[j]:Hide(); m.p[j].it = nil end
		m:Show()
	end
	for i = #l + 1, #marcos do marcos[i].g = nil; marcos[i]:Hide() end
end

-- Aviso al aparecer: sonido y mensaje grande
local function Avisar(it, r)
	if it.sonido and it.sonido ~= "" then PlaySoundFile(it.sonido) end
	if it.mensaje and it.mensaje ~= "" then RaidNotice_AddMessage(RaidWarningFrame, it.mensaje, ChatTypeInfo["RAID_WARNING"]) end
end

local function Pintar(w, it, r, g, i)
	local c = V.ColorDe(it, i)
	w.ico:SetTexture(r.tex)
	w.ico:SetDesaturated(r.gris and true or false)
	if r.falta and it.cuando == "no" then w.ico:SetVertexColor(1, 0.45, 0.4) elseif r.lejos then w.ico:SetVertexColor(1, 0.4, 0.35)
	elseif r.sinRecurso then w.ico:SetVertexColor(0.5, 0.55, 1) elseif r.gris then w.ico:SetVertexColor(0.65, 0.65, 0.65) else w.ico:SetVertexColor(1, 1, 1) end
	w.cuenta:SetText(r.cuenta and r.cuenta > 1 and r.cuenta or "")
	w.txt:SetText(g.rotulo and (r.nombre .. (r.nota and " (" .. r.nota .. ")" or "")) or "")
	w.fin = r.fin and r.fin > 0 and r.fin or nil
	w.dur = r.dur and r.dur > 0 and r.dur or nil
	w.parpadea = it.parpadea
	if g.forma == "barras" then
		if r.falta then w.bar:SetStatusBarColor(0.55, 0.1, 0.08) else w.bar:SetStatusBarColor(c[1], c[2], c[3]) end
		-- marca del tiempo de lanzamiento: si la barra entra ahí, lánzalo ya para no perder el efecto
		local ms = 0
		if g.casteo and w.fin and w.dur and (it.tipo == "debuff" or it.tipo == "buff") and it.mia then ms = select(7, GetSpellInfo(r.nombre)) or 0 end
		local max = g.max and g.max > 0 and g.max or w.dur
		if ms > 0 and max then w.cast:SetWidth(math.max(1, math.min(1, ms / 1000 / max) * w.anchoBarra)); w.cast:Show() else w.cast:Hide() end
		w.max = max
	else
		w:SetBackdropBorderColor(c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, it.color and 1 or 0)
		if w.fin and w.dur then
			if w.cdFin ~= w.fin then w.cdFin = w.fin; w.cd:SetCooldown(w.fin - w.dur, w.dur) end
			w.cd:Show()
		else w.cdFin = nil; w.cd:Hide() end
	end
end

local function Animar(w, g, ahora)
	local resta = w.fin and w.fin - ahora
	if resta and resta < 0 then resta = 0 end
	w.tiempo:SetText(resta and g.tiempo and Tiempo(resta) or "")
	if g.forma == "barras" then
		if resta and w.max then
			local v = math.min(1, resta / w.max)
			w.bar:SetMinMaxValues(0, 1); w.bar:SetValue(v)
			w.chispa:ClearAllPoints(); w.chispa:SetPoint("CENTER", w.bar, "LEFT", v * w.anchoBarra, 0); Mostrar(w.chispa, v < 1 and v > 0)
		else w.bar:SetMinMaxValues(0, 1); w.bar:SetValue(1); w.chispa:Hide() end
	end
	w:SetAlpha(w.parpadea and 0.55 + 0.45 * math.sin(ahora * 8) or 1)
end

-- Ejemplo para colocar y configurar
local demo = {}
local function Demo(w, it, i, ahora)
	local p = V.Partes(it)[1]
	local d = 4 + (i * 5) % 14
	demo.tex = (p and p.nombre and not V.CRUDO[it.tipo] and select(3, GetSpellInfo(p.id or p.nombre))) or (it.tipo == "objeto" and p and p.id and (p.id <= 19 and GetInventoryItemTexture("player", p.id) or GetItemIcon(p.id)))
		or "Interface\\Icons\\INV_Misc_QuestionMark"
	demo.nombre = (it.texto and it.texto ~= "" and it.texto) or (p and not tonumber(p.nombre) and p.nombre) or V.TIPO[it.tipo][2]
	demo.dur = d + 4
	demo.fin = w.demoFin and w.demoFin > ahora and w.demoFin or ahora + demo.dur
	w.demoFin = demo.fin
	return demo
end

-- Cada 0,1 s: qué se ve
function V:Mirar()
	local ahora = GetTime()
	for _, m in ipairs(marcos) do
		local g = m.g
		if g then
			local ver = A.Pantalla.moviendo or self:GrupoVisible(g)
			local n = 0
			for i, it in ipairs(g.items) do
				local w = m.p[i]
				if w and w.it == it then
					local r = ver and (A.Pantalla.moviendo and Demo(w, it, i, ahora) or self:Estado(it, w))
					if r then
						n = n + 1
						Colocar(w, m, g, g.compacto and n or i)
						Pintar(w, it, r, g, i)
						if not A.Pantalla.moviendo then
							if w.vivo == false then Avisar(it, r) end
							w.vivo = true
						end
						Animar(w, g, ahora); w:Show()
					else
						w:Hide()
						if ver then w.vivo = false else w.vivo = nil end
					end
				end
			end
		end
	end
end

function V:Crear()
	local f = CreateFrame("Frame")
	f:SetScript("OnUpdate", function()
		local ahora = GetTime()
		for _, m in ipairs(marcos) do
			if m.g then for _, w in ipairs(m.p) do if w:IsShown() then Animar(w, m.g, ahora) end end end
		end
	end)
	for _, e in ipairs({ "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_ENTERING_WORLD" }) do A:On(e, function() V:Aplicar() end) end
	self:Aplicar()
end
