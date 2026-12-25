--[[ Wargames Rotation Helper - Datos/Jefes.lua
     Golpes de jefe ante los que conviene una defensa, cortes que no se pueden escapar y qué disipa cada clase.
     Los avisos de cada jefe los da Centinela; aquí solo sirven para elegir qué hechizo enseñarte.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A

-- "tanque" = solo si el jefe te tiene de objetivo; "todos" = a toda la banda
A.GolpesJefe = {
	[69649] = "tanque",  -- Aliento de Escarcha (Sindragosa y vermis)
	[74525] = "tanque",  -- Aliento de llamas (Halion)
	[74806] = "tanque",  -- Aliento oscuro (Halion)
	[69195] = "todos",   -- Añublo acre (Panzachancro)
	[72039] = "todos",   -- Vórtice de choque potenciado (Consejo de Sangre)
	[66689] = "todos",   -- Aliento ártico (Aullahielo)
}
-- Perjuicios que, si los tienes tú, piden defensa
A.PeligroEnTi = { [69409] = true, [74562] = true }   -- Segador de almas, Combustión ígnea

-- Cortes prioritarios: el aviso sale más grande y en dorado
A.CortePrioritario = { [71420] = true, [70759] = true, [70594] = true }   -- Lady Susurramuerte, archimagos de Valithria, adeptos

-- Hechizos con los que quitas cosas a tus aliados, por orden de preferencia
A.Disipar = {
	PRIEST = { { 988, Magic = true }, { 552, Disease = true }, { 528, Disease = true } },
	PALADIN = { { 4987, Magic = true, Poison = true, Disease = true } },
	SHAMAN = { { 51886, Curse = true, Poison = true, Disease = true }, { 526, Poison = true, Disease = true } },
	DRUID = { { 2782, Curse = true }, { 2893, Poison = true } },
	MAGE = { { 475, Curse = true } },
}
-- Nunca se recomienda quitar esto: explota, salta o hay que hacerlo en su sitio
A.NoDisipar = { [70337] = true, [30108] = true, [34914] = true, [69674] = true }   -- Peste necrótica, Aflicción inestable, Toque vampírico, Infección mutada
