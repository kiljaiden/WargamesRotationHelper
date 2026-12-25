--[[ Wargames Rotation Helper - Core/Perfiles.lua
     Perfiles de aspecto: posición, tamaños, barras, alertas y «¿Muere?». Cada personaje y especialización puede usar el suyo.
     Las rotaciones y las vigías no dependen del perfil: ya van por clase y talentos.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local F = { PARTES = { "pantalla", "barras", "alertas", "muere" } }
A.Perfil = F

local function Clave() return A.ClavePJ() .. " #" .. A.Spec() end
function F:Actual() return A.db.perfilDe[Clave()] or "General" end

-- A.db.pantalla, A.db.barras... apuntan siempre a las tablas del perfil en uso
function F:Enlazar()
	local p = A.db.perfiles
	if not p.General then
		p.General = {}
		for _, k in ipairs(self.PARTES) do p.General[k] = A.db[k] end
	end
	local n = self:Actual()
	if not p[n] then A.db.perfilDe[Clave()] = nil; n = "General" end
	for _, k in ipairs(self.PARTES) do
		p[n][k] = A.Rellenar(p[n][k] or {}, A.DEFAULTS[k])
		A.db[k] = p[n][k]
	end
end
function F:Usar(n)
	A.db.perfilDe[Clave()] = n ~= "General" and n or nil
	self:Enlazar(); A:Aplicar()
	if A.RefrescarVentana then A:RefrescarVentana() end
end
function F:Crear(n)
	n = A.Trim((n or ""):gsub("|", "")):sub(1, 30)
	if n == "" then return nil, "ponle un nombre" end
	if A.db.perfiles[n] then return nil, "ya hay un perfil con ese nombre" end
	local p = {}
	for _, k in ipairs(self.PARTES) do p[k] = A.Copiar(A.db[k]) end
	A.db.perfiles[n] = p
	self:Usar(n)
	return true
end
function F:Borrar(n)
	if n == "General" then return end
	A.db.perfiles[n] = nil
	for k, v in pairs(A.db.perfilDe) do if v == n then A.db.perfilDe[k] = nil end end
	self:Enlazar(); A:Aplicar()
end
function F:Lista()
	local l = {}
	for n in pairs(A.db.perfiles) do l[#l + 1] = n end
	table.sort(l, function(a, b) if (a == "General") ~= (b == "General") then return a == "General" end return a < b end)
	return l
end
function F:Cuantos(n)
	local c = 0
	for _, v in pairs(A.db.perfilDe) do if v == n then c = c + 1 end end
	return c
end
A:On("ACTIVE_TALENT_GROUP_CHANGED", function() if A.listo then F:Enlazar(); A:Aplicar(); if A.RefrescarVentana then A:RefrescarVentana() end end end)
