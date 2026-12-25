--[[ Wargames Rotation Helper - Compartir/Envio.lua
     Enviar una rotación o un grupo de vigías a otros jugadores con el addon. Quien envía solo anuncia;
     el contenido viaja cuando la otra persona pulsa el enlace, y se revisa antes de poder guardarlo.
     Mensajes: O:número:tipo:nombre (oferta) · P:número (petición) · D:número:i:n:trozo (datos)
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local N = { ofertas = {}, pedidas = {}, n = 0 }
A.Envio = N
local PRE, TROZO, MAXTROZOS = "WRH1", 200, 80

-- cola de salida: como mucho 8 mensajes por segundo para no desconectarse
local cola = {}
local f = CreateFrame("Frame")
f:Hide()
local t = 0
f:SetScript("OnUpdate", function(s, dt)
	t = t + dt
	if t < 0.125 then return end
	t = 0
	local m = table.remove(cola, 1)
	if not m then s:Hide(); return end
	SendAddonMessage(PRE, m[1], m[2], m[3])
end)
local function Mandar(texto, canal, a) cola[#cola + 1] = { texto, canal, a }; f:Show() end

-- canal: "GRUPO", "GUILD" o el nombre de alguien
function N:Ofrecer(texto, tipo, nombre, canal)
	if #texto > TROZO * MAXTROZOS then A:Print("es demasiado grande para enviarlo: copia el texto."); return end
	local a
	if canal == "GRUPO" then
		canal = GetNumRaidMembers() > 0 and "RAID" or GetNumPartyMembers() > 0 and "PARTY" or nil
		if not canal then A:Print("no estás en grupo."); return end
	elseif canal == "GUILD" then if not IsInGuild() then A:Print("no estás en una hermandad."); return end
	else a, canal = canal, "WHISPER"; if not a or a == "" then A:Print("elige a un jugador de objetivo."); return end end
	self.n = self.n + 1
	self.ofertas[self.n] = texto
	nombre = nombre:gsub("[:|]", ""):sub(1, 40)
	Mandar(("O:%d:%s:%s"):format(self.n, tipo, nombre), canal, a)
	A:Print("«" .. nombre .. "» ofrecida" .. (a and " a " .. a or "") .. ". La recibirán quienes tengan el addon y pulsen el enlace.")
end

local ultima, envios = {}, {}
A:On("CHAT_MSG_ADDON", function(_, pre, msg, canal, de)
	if pre ~= PRE or not A.listo or not msg or de == UnitName("player") then return end
	local tipo, resto = msg:match("^(%u):(.*)$")
	if tipo == "O" then
		if not A.db.recibir then return end
		local n, clase, nombre = resto:match("^(%d+):(%a+):(.+)$")
		-- una oferta cada 5 segundos por persona, para que nadie llene el chat
		if not n or (ultima[de] and GetTime() - ultima[de] < 5) then return end
		ultima[de] = GetTime()
		nombre = nombre:gsub("|", ""):sub(1, 40)
		A:Print(("%s te ofrece %s |cff66ccff|Hwrh:%s:%s|h[%s]|h|r. Pulsa el enlace para verla."):format(de, clase == "vigia" and "el grupo de vigías" or "la rotación", de, n, nombre))
	elseif tipo == "P" and canal == "WHISPER" then
		local n = tonumber(resto)
		local x = n and N.ofertas[n]
		local k = de .. (n or "")
		if not x or (envios[k] and GetTime() - envios[k] < 20) then return end
		envios[k] = GetTime()
		local total = math.ceil(#x / TROZO)
		for i = 1, total do Mandar(("D:%d:%d:%d:%s"):format(n, i, total, x:sub((i - 1) * TROZO + 1, i * TROZO)), "WHISPER", de) end
	elseif tipo == "D" and canal == "WHISPER" then
		local n, i, total, trozo = resto:match("^(%d+):(%d+):(%d+):(.*)$")
		i, total = tonumber(i), tonumber(total)
		local p = n and N.pedidas[de .. ":" .. n]   -- solo se acepta lo que se ha pedido
		if not p or total > MAXTROZOS or i < 1 or i > total then return end
		if not p[i] then p[i] = trozo; p.n = (p.n or 0) + 1 end
		if p.n == total then
			N.pedidas[de .. ":" .. n] = nil
			local texto = table.concat(p, "", 1, total)
			A:Print("recibido de " .. de .. ": revísalo y guárdalo si te gusta.")
			A.porImportar = texto
			A:Abrir("compartir")
		end
	end
end)

local orig = SetItemRef
SetItemRef = function(link, texto, boton, ...)
	local de, n = (link or ""):match("^wrh:([^:]+):(%d+)$")
	if not de then return orig(link, texto, boton, ...) end
	if N.pedidas[de .. ":" .. n] and GetTime() - N.pedidas[de .. ":" .. n].t < 20 then return end
	N.pedidas[de .. ":" .. n] = { t = GetTime() }
	Mandar("P:" .. n, "WHISPER", de)
	A:Print("pidiéndoselo a " .. de .. "...")
end
