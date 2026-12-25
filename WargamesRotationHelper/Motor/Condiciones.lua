--[[ Wargames Rotation Helper - Motor/Condiciones.lua
     Condiciones de las rotaciones. Se guardan como texto corto, fácil de leer y de compartir:
         debuff(47465)<3 & rabia>=50 / buff(52437)
     "&" = además, "/" = o bien, "!" delante = lo contrario. Dentro de buff(), cd()... vale el id o el nombre.
     No se ejecuta código ajeno: una rotación importada solo puede usar las condiciones de esta lista.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local E = A.E
local K = { tipos = {}, orden = {} }
A.Cond = K

K.CATEGORIAS = { "Beneficios y perjuicios", "Hechizos", "Recursos", "Objetivo", "Tú y tu grupo", "Modo y otros" }

-- def = { cat, "nombre para la lista", arg = "hechizo"|"numero"|"objeto"|"runa"|"texto", valor = true (admite < > =), txt = "frase con %s", no = "frase negada" }
local function Def(clave, cat, nombre, d, fn)
	d.clave, d.cat, d.nombre, d.fn = clave, cat, nombre, fn
	K.tipos[clave] = d
	K.orden[#K.orden + 1] = d
end

local function Aura(clave, u, mia, nombre, txt, no)
	Def(clave, 1, nombre, { arg = "hechizo", valor = true, unidad = "s", txt = txt, no = no, aura = true, u = u, mia = mia },
		function(n) return (E:Aura(u, n, mia)) end)
	Def(clave .. "n", 1, nombre .. ": acumulaciones", { arg = "hechizo", valor = true, oblig = true, txt = "acumulaciones de %s", aura = true, u = u, mia = mia, pila = true },
		function(n) local _, c = E:Aura(u, n, mia); return c end)
end
Aura("buff", "player", false, "Efecto en ti", "tienes %s", "no tienes %s")
Aura("debuff", "target", true, "Perjuicio tuyo en el objetivo", "el objetivo tiene tu %s", "falta tu %s en el objetivo")
Aura("debuffx", "target", false, "Efecto de cualquiera en el objetivo", "el objetivo tiene %s", "el objetivo no tiene %s")
Aura("petbuff", "pet", false, "Efecto en tu mascota", "tu mascota tiene %s", "tu mascota no tiene %s")
Aura("focobuff", "focus", true, "Efecto tuyo en tu foco", "tu foco tiene tu %s", "tu foco no tiene tu %s")
Def("visto", 1, "Hace cuánto perdiste un efecto", { arg = "hechizo", valor = true, oblig = true, unidad = "s", txt = "tiempo desde que tuviste %s" },
	function(n) return E.visto[n] and E.ahora - E.visto[n] or 9999 end)

Def("cd", 2, "Reutilización que le queda", { arg = "hechizo", valor = true, oblig = true, unidad = "s", txt = "reutilización de %s" },
	function(n) return A.Conocido(n) and math.max(0, E:Resta(n) - E.espera) or 9999 end)
Def("listo", 2, "Hechizo listo", { arg = "hechizo", txt = "%s está listo", no = "%s no está listo" },
	function(n) return A.Conocido(n) and E:Resta(n) <= E.espera + 0.1 end)
Def("conocido", 2, "Sabes el hechizo", { arg = "hechizo", txt = "sabes %s", no = "no sabes %s" }, function(n) return A.Conocido(n) end)
Def("usable", 2, "Hechizo utilizable", { arg = "hechizo", txt = "puedes usar %s", no = "no puedes usar %s" },
	function(n) return A.Conocido(n) and IsUsableSpell(n) and true or false end)
Def("lanzando", 2, "Estás lanzando", { arg = "hechizo", txt = "estás lanzando %s", no = "no estás lanzando %s" },
	function(n) return E.lanzando == n or E.canalizando == n end)
Def("lanzado", 2, "Segundos desde que lo lanzaste", { arg = "hechizo", valor = true, oblig = true, unidad = "s", txt = "tiempo desde que lanzaste %s" },
	function(n)
		if E.sim.on and E.sim.lanzado[n] then return E.espera - E.sim.lanzado[n] end
		return E.lanzado[n] and E.ahora - E.lanzado[n] or 9999
	end)
Def("ultimo", 2, "Último hechizo lanzado", { arg = "hechizo", txt = "lo último fue %s", no = "lo último no fue %s" }, function(n) return (E.sim.on and E.sim.ultimo or E.ultimo) == n end)
Def("alcance", 2, "El objetivo está a su alcance", { arg = "hechizo", txt = "el objetivo está al alcance de %s", no = "el objetivo está lejos para %s" },
	function(n) return IsSpellInRange(n, "target") == 1 end)
Def("talento", 2, "Puntos en un talento", { arg = "hechizo", valor = true, txt = "talento %s", no = "sin el talento %s" }, function(n) return E:Talento(n) end)
Def("glifo", 2, "Glifo puesto", { arg = "hechizo", txt = "llevas %s", no = "no llevas %s" }, function(n) return E:Glifo(n) end)

local function Pct(u, vida)
	local v, m
	if vida then v, m = UnitHealth(u), UnitHealthMax(u) else v, m = UnitPower(u, 0), UnitPowerMax(u, 0) end
	return m and m > 0 and v / m * 100 or 100
end
local function Num(clave, cat, nombre, unidad, fn) Def(clave, cat, nombre, { valor = true, oblig = true, unidad = unidad, txt = nombre:lower() }, fn) end
Num("mana", 3, "Maná", "%", function() return Pct("player") end)
Num("rabia", 3, "Ira", "", function() return E:Poder(1) end)
Num("energia", 3, "Energía", "", function() return E:Poder(3) end)
Num("runico", 3, "Poder rúnico", "", function() return E:Poder(6) end)
Num("combo", 3, "Puntos de combo", "", function() return E:Combo() end)
Num("fragmentos", 3, "Fragmentos de alma", "", function() return GetItemCount(6265) or 0 end)
local RUNA = { sangre = 1, profana = 2, escarcha = 3, muerte = 4 }
K.RUNAS = { "sangre", "profana", "escarcha", "muerte" }
Def("runas", 3, "Runas listas", { arg = "runa", valor = true, oblig = true, txt = "runas listas (%s)" }, function(_, tipo)
	local n, q = 0, RUNA[tipo]
	if E.sim.on then return E.sim:Runas(q) end
	for i = 1, 6 do
		if GetRuneType(i) == q then
			local ini, dur, lista = GetRuneCooldown(i)
			if lista or (ini and ini + dur - E.ahora <= E.espera) then n = n + 1 end
		end
	end
	return n
end)

local function Si(clave, cat, nombre, txt, no, fn) Def(clave, cat, nombre, { txt = txt, no = no }, fn) end
Num("vida_obj", 4, "Vida del objetivo", "%", function() return Pct("target", true) end)
Num("muere", 4, "Tiempo de vida del objetivo", "s", function() return E:Muere() end)
Si("dot_mata", 4, "Tus daños lo van a matar", "tus daños con el tiempo bastan para matarlo", "tus daños con el tiempo no bastan para matarlo",
	function() K.usaMuerte = true; return A.Muerte.mata and true or false end)
Num("enemigos", 4, "Enemigos cerca", "", function() return E:Enemigos() end)
Si("enemigo", 4, "Tienes un enemigo de objetivo", "tienes un enemigo de objetivo", "no tienes un enemigo de objetivo",
	function() return UnitCanAttack("player", "target") and not UnitIsDead("target") and true or false end)
Si("jefe", 4, "Es un jefe", "el objetivo es un jefe", "el objetivo no es un jefe",
	function() return UnitClassification("target") == "worldboss" or UnitLevel("target") == -1 end)
Si("jugador", 4, "Es un jugador", "el objetivo es un jugador", "el objetivo no es un jugador", function() return UnitIsPlayer("target") and true or false end)
Si("corte", 4, "Lanza algo que se puede cortar", "el objetivo lanza algo que se puede cortar", "el objetivo no lanza nada que cortar", function()
	local n, _, _, _, _, _, _, _, fijo = UnitCastingInfo("target")
	if n then return not fijo end
	n, _, _, _, _, _, _, fijo = UnitChannelInfo("target")
	return n and not fijo or false
end)
Si("robable", 4, "Tiene magia que quitar", "el objetivo tiene magia que quitar", "el objetivo no tiene magia que quitar",
	function() return E.robable and UnitCanAttack("player", "target") and true or false end)
Si("enfurecido", 4, "Está enfurecido", "el objetivo está enfurecido", "el objetivo no está enfurecido",
	function() return E.enfurecido and UnitCanAttack("player", "target") and true or false end)
Def("amenaza", 4, "Nivel de amenaza (0-3)", { valor = true, oblig = true, txt = "nivel de amenaza (3 = te pega a ti)" },
	function() return UnitThreatSituation("player", "target") or 0 end)

Num("vida", 5, "Tu vida", "%", function() return E.vidaForzada or Pct("player", true) end)
Num("vida_masc", 5, "Vida de tu mascota", "%", function() return UnitExists("pet") and Pct("pet", true) or 100 end)
Num("vida_min", 5, "Vida del aliado más herido", "%", function() return E.vidaMin or 100 end)
Def("heridos", 5, "Aliados por debajo de un % de vida", { arg = "numero", valor = true, oblig = true, txt = "aliados por debajo del %s%%" },
	function(_, n) return E:Heridos(tonumber(n) or 80) end)
Si("mascota", 5, "Tienes mascota", "tienes mascota", "no tienes mascota", function() return UnitExists("pet") and not UnitIsDead("pet") and true or false end)
Si("grupo", 5, "Estás en grupo", "estás en grupo", "no estás en grupo", function() return GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0 end)
Si("banda", 5, "Estás en banda", "estás en banda", "no estás en banda", function() return GetNumRaidMembers() > 0 end)
Si("foco", 5, "Tienes un aliado en el foco", "tienes un aliado en el foco", "no tienes un aliado en el foco",
	function() return UnitExists("focus") and UnitIsFriend("player", "focus") and not UnitIsDeadOrGhost("focus") and true or false end)
Si("combate", 5, "Estás en combate", "estás en combate", "no estás en combate", function() return UnitAffectingCombat("player") and true or false end)
Num("tiempo", 5, "Tiempo en combate", "s", function() return E.enCombate > 0 and E.ahora - E.enCombate or 0 end)
Si("movimiento", 5, "Te estás moviendo", "te estás moviendo", "estás quieto", function() return (GetUnitSpeed("player") or 0) > 0 end)
Si("sigilo", 5, "Estás en sigilo", "estás en sigilo", "no estás en sigilo", function() return IsStealthed() and true or false end)
Def("forma", 5, "Forma, actitud o presencia", { arg = "hechizo", txt = "estás en %s", no = "no estás en %s" }, function(n)
	for i = 1, GetNumShapeshiftForms() or 0 do
		local _, nf, activa = GetShapeshiftFormInfo(i)
		if activa and nf == n then return true end
	end
	return false
end)

Def("arma", 6, "Veneno o mejora del arma (16 principal, 17 secundaria)", { arg = "numero", valor = true, unidad = "s", txt = "mejora del arma %s", no = "sin mejora en el arma %s" }, function(_, r)
	local m, mt, _, o, ot = GetWeaponEnchantInfo()
	if tonumber(r) == 17 then
		if not OffhandHasWeapon() then return 9999 end
		return o and (ot or 0) / 1000 or 0
	end
	if not GetInventoryItemLink("player", 16) then return 9999 end
	return m and (mt or 0) / 1000 or 0
end)
Def("totem", 6, "Tótem puesto (1 fuego, 2 tierra, 3 agua, 4 aire)", { arg = "numero", valor = true, unidad = "s", txt = "tótem %s puesto", no = "sin tótem %s" }, function(_, r)
	local hay, n, ini, dur = GetTotemInfo(tonumber(r) or 1)
	return hay and n ~= "" and math.max(0, ini + dur - E.ahora) or 0
end)
Def("objeto", 6, "Objeto en la bolsa y listo", { arg = "objeto", txt = "tienes listo %s", no = "no tienes listo %s" }, function(_, id)
	id = tonumber(id)
	return id and (GetItemCount(id) or 0) > 0 and E:RestaObjeto("obj", id) <= 0 or false
end)
Def("equipado", 6, "Objeto equipado", { arg = "objeto", txt = "llevas puesto %s", no = "no llevas puesto %s" }, function(_, id) return IsEquippedItem(tonumber(id) or id) and true or false end)
Si("heroismo", 6, "Heroísmo o Ansia de sangre", "tienes Heroísmo", "no tienes Heroísmo", function() return A.Motor:Heroismo() end)
Si("ventana", 6, "Momento bueno (Heroísmo o abalorio activo)", "es el momento bueno", "no es el momento bueno", function() return A.Motor:Ventana() end)
local pieza, puestas
local function Piezas(nivel)
	if not pieza then
		pieza = {}
		for t, l in pairs(A.Conjuntos) do
			for s, ids in pairs(l) do for id in ids:gmatch("%d+") do pieza[tonumber(id)] = { tonumber(t:match("%d+")), s } end end
		end
	end
	if not puestas then
		-- cuenta por conjunto: las piezas de otra rama no suman
		puestas = {}
		local n = {}
		for _, r in ipairs({ 1, 3, 5, 7, 10 }) do
			local p = pieza[GetInventoryItemID("player", r) or 0]
			if p then n[p[2]] = (n[p[2]] or 0) + 1; puestas[p[1]] = math.max(puestas[p[1]] or 0, n[p[2]]) end
		end
	end
	return puestas[nivel] or 0
end
A:On("PLAYER_EQUIPMENT_CHANGED", function() puestas = nil end)
Def("conjunto", 6, "Piezas de conjunto puestas (9 o 10)", { arg = "numero", valor = true, oblig = true, txt = "piezas del conjunto T%s" }, function(_, n) return Piezas(tonumber(n) or 10) end)
Num("penetracion", 6, "Penetración de armadura", "%", function() return GetCombatRatingBonus(25) or 0 end)
Num("celeridad", 6, "Celeridad con hechizos", "%", function() return GetCombatRatingBonus(20) or 0 end)
Num("critico", 6, "Crítico cuerpo a cuerpo", "%", function() return GetCritChance() or 0 end)
Si("rafaga", 6, "Reutilizaciones encendidas", "las reutilizaciones están encendidas", "las reutilizaciones están apagadas", function() return A.db.rafaga end)
Def("macro", 6, "Condicional de macro, p. ej. [mod:shift]", { arg = "texto", txt = "se cumple %s", no = "no se cumple %s" },
	function(_, t) return SecureCmdOptionParse(t .. "1;0") == "1" end)

-- ---------------------------------------------------------------- leer el texto

-- Parte "s" por el carácter "c" sin tocar lo que va entre paréntesis
local function Partir(s, c)
	local out, prof, ini = {}, 0, 1
	for i = 1, #s do
		local x = s:sub(i, i)
		if x == "(" then prof = prof + 1 elseif x == ")" then prof = prof - 1
		elseif x == c and prof == 0 then out[#out + 1] = s:sub(ini, i - 1); ini = i + 1 end
	end
	out[#out + 1] = s:sub(ini)
	return out
end

local OPS = { ["<"] = true, [">"] = true, ["<="] = true, [">="] = true, ["="] = true }

local function Una(s)
	s = A.Trim(s)
	local neg, resto = s:match("^(!?)%s*(.+)$")
	if not resto then return nil, "hay una condición vacía" end
	local clave, cola = resto:match("^([%a_]+)(.*)$")
	local d = clave and K.tipos[clave:lower()]
	if not d then return nil, "no conozco la condición «" .. resto .. "»" end
	local arg
	if cola:sub(1, 1) == "(" then
		arg, cola = cola:match("^%((.*)%)(.-)$")
		if not arg then return nil, "falta cerrar un paréntesis en «" .. resto .. "»" end
		arg = A.Trim(arg)
	end
	if d.arg and (not arg or arg == "") then return nil, "a «" .. d.nombre .. "» le falta el dato entre paréntesis" end
	cola = A.Trim(cola)
	local op, v
	if cola ~= "" then
		op, v = cola:match("^([<>=]+)%s*(%-?%d+%.?%d*)$")
		if not op or not OPS[op] then return nil, "no entiendo «" .. cola .. "»" end
		if not d.valor then return nil, "«" .. d.nombre .. "» no lleva número" end
		v = tonumber(v)
	elseif d.oblig then return nil, "a «" .. d.nombre .. "» le falta comparar con un número" end
	if d.arg == "runa" and not RUNA[arg] then return nil, "la runa tiene que ser sangre, profana, escarcha o muerte" end
	return { d = d, clave = d.clave, neg = neg == "!", arg = arg, op = op, v = v }
end

-- Texto -> { grupo, grupo... } (cada grupo es una lista que se tiene que cumplir entera). Vacío = siempre.
function K.Leer(texto)
	texto = A.Trim(texto or "")
	if texto == "" then return {} end
	local out = {}
	for _, g in ipairs(Partir(texto, "/")) do
		local grupo = {}
		for _, s in ipairs(Partir(g, "&")) do
			local c, err = Una(s)
			if not c then return nil, err end
			grupo[#grupo + 1] = c
		end
		out[#out + 1] = grupo
	end
	return out
end

function K.UnaATexto(c)
	return (c.neg and "!" or "") .. c.clave .. (c.arg and "(" .. c.arg .. ")" or "") .. (c.op and c.op .. c.v or "")
end
function K.ATexto(grupos)
	local g = {}
	for _, l in ipairs(grupos) do
		local t = {}
		for _, c in ipairs(l) do t[#t + 1] = K.UnaATexto(c) end
		if #t > 0 then g[#g + 1] = table.concat(t, " & ") end
	end
	return table.concat(g, " / ")
end

-- Frase en español de una condición
local SIGNO = { ["<"] = "menos de", [">"] = "más de", ["<="] = "como mucho", [">="] = "al menos", ["="] = "exactamente" }
function K.Frase(c)
	local d, arg = c.d, c.arg
	if d.arg == "hechizo" then arg = A.NombreHechizo(arg) or ("hechizo " .. arg)
	elseif d.arg == "objeto" then arg = GetItemInfo(tonumber(arg) or arg) or ("objeto " .. arg) end
	local base = (c.neg and d.no or d.txt or d.nombre)
	base = base:find("%%") and base:format(arg or "") or base
	if c.op then
		base = ((d.aura or d.clave == "arma" or d.clave == "totem") and d.txt:format(arg or "") or base) .. ": " .. SIGNO[c.op] .. " " .. c.v .. (d.unidad == "%" and "%" or d.unidad == "s" and " s" or "")
		if c.neg then base = "NO (" .. base .. ")" end
	elseif c.neg and not d.no then base = "NO " .. base end
	return base
end
function K.Describir(texto)
	local gr = K.Leer(texto)
	if not gr then return "|cffff5040condición con errores|r" end
	if #gr == 0 then return "siempre que esté listo" end
	local t = {}
	for _, g in ipairs(gr) do
		local l = {}
		for _, c in ipairs(g) do l[#l + 1] = K.Frase(c) end
		t[#t + 1] = table.concat(l, " y ")
	end
	return table.concat(t, "  |cffd4a017o bien|r  ")
end

-- ---------------------------------------------------------------- comprobar

local function Cumple(c, paso)
	local d = c.d
	local x = d.arg == "hechizo" and A.NombreHechizo(c.arg) or nil
	local r
	if d.arg == "hechizo" and not x then r = d.valor and 0 or false
	else r = d.fn(x, c.arg) end
	-- el efecto de este mismo paso ya va de camino: no lo pidas otra vez
	if d.aura and not d.pila and paso and (c.neg or c.op == "<" or c.op == "<=") and E:EnCamino(paso) then r = 9999 end
	local ok
	if c.op then
		r = tonumber(r) or 0
		if c.op == "<" then ok = r < c.v elseif c.op == ">" then ok = r > c.v elseif c.op == "<=" then ok = r <= c.v
		elseif c.op == ">=" then ok = r >= c.v else ok = r == c.v end
	elseif type(r) == "number" then ok = r > 0
	else ok = r and true or false end
	if c.neg then return not ok end
	return ok
end

function K.Cumple(grupos, paso)
	if #grupos == 0 then return true end
	for _, g in ipairs(grupos) do
		local todo = true
		for _, c in ipairs(g) do if not Cumple(c, paso) then todo = false; break end end
		if todo then return true end
	end
	return false
end

function K.Jefe() return UnitCanAttack("player", "target") and K.tipos.jefe.fn() or false end

-- Frase con lo primero que falla (para explicar por qué no toca un paso)
function K.Falla(grupos, paso)
	for _, g in ipairs(grupos) do
		for _, c in ipairs(g) do if not Cumple(c, paso) then return "hace falta: " .. K.Frase(c) end end
	end
end
