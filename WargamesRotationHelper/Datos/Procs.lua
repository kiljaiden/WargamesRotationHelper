--[[ Wargames Rotation Helper - Datos/Procs.lua
     Alertas en pantalla: { id del beneficio, lugar, dibujo, color, brillo = { hechizos que se iluminan en tus barras }, min = acumulaciones }
     Lugar: "lados" | "izq" | "der" | "arriba". Dibujo: fuego, hielo, sombra, luz, natura, acero, arcano.
     Reacciones: hechizos que solo se iluminan cuando se pueden usar.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A

A.Procs = {
	WARRIOR = {
		{ 52437, "lados", "acero", { 1, 0.25, 0.15 }, brillo = { 47471 } },           -- Muerte súbita
		{ 46916, "arriba", "acero", { 1, 0.45, 0.2 }, brillo = { 47475 } },           -- ¡Embate!
		{ 50227, "lados", "acero", { 1, 0.85, 0.3 }, brillo = { 47488 } },            -- Espada y tabla
	},
	PALADIN = {
		{ 59578, "lados", "luz", { 1, 0.85, 0.35 }, brillo = { 48801, 48785 } },      -- El arte de la guerra
		{ 54149, "lados", "luz", { 1, 0.95, 0.6 }, brillo = { 48785, 48782 } },       -- Infusión de Luz
	},
	HUNTER = {
		{ 56453, "lados", "natura", { 0.5, 1, 0.4 }, brillo = { 60053, 49045 } },     -- Bloquear y cargar
		{ 53220, "arriba", "natura", { 0.9, 0.8, 0.3 }, brillo = { 49050, 49045, 53209 } }, -- Disparo firme mejorado
	},
	ROGUE = {},
	PRIEST = {
		{ 33151, "lados", "luz", { 1, 0.95, 0.7 }, brillo = { 48071, 48123 } },       -- Oleada de luz
		{ 63734, "arriba", "luz", { 0.7, 0.85, 1 }, brillo = { 48063, 48072 }, min = 3 }, -- Serendipia
	},
	DEATHKNIGHT = {
		{ 51124, "lados", "hielo", { 0.45, 0.85, 1 }, brillo = { 55268, 51411, 49909 } }, -- Máquina de matar
		{ 59052, "arriba", "hielo", { 0.8, 0.95, 1 }, brillo = { 51411 } },           -- Niebla congelante
	},
	SHAMAN = {
		{ 53817, "lados", "natura", { 0.4, 0.7, 1 }, brillo = { 49238, 49271 }, min = 5 }, -- Arma vorágine
		{ 16246, "arriba", "natura", { 0.6, 0.9, 1 } },                               -- Lanzamiento libre
		{ 53390, "arriba", "hielo", { 0.4, 0.8, 1 }, brillo = { 49273, 49276 } },     -- Maremotos
	},
	MAGE = {
		{ 48108, "lados", "fuego", { 1, 0.55, 0.15 }, brillo = { 42891 } },           -- Buena racha
		{ 44401, "lados", "arcano", { 0.85, 0.5, 1 }, brillo = { 42846 } },           -- Tromba de misiles
		{ 57761, "arriba", "fuego", { 1, 0.5, 0.2 }, brillo = { 42833, 47610 } },     -- ¡Bola de Fuego!
		{ 74396, "lados", "hielo", { 0.5, 0.85, 1 }, brillo = { 44572, 42914 } },     -- Dedos de Escarcha
		{ 54741, "arriba", "fuego", { 1, 0.7, 0.2 }, brillo = { 42926 } },            -- Acelerador de ignición
		{ 12536, "arriba", "arcano", { 0.7, 0.75, 1 } },                              -- Lanzamiento libre
	},
	WARLOCK = {
		{ 17941, "lados", "sombra", { 0.7, 0.35, 1 }, brillo = { 47809 } },           -- Trance de las Sombras
		{ 71165, "lados", "fuego", { 1, 0.45, 0.1 }, brillo = { 47838, 47825 } },     -- Núcleo de magma
		{ 63167, "arriba", "fuego", { 0.6, 1, 0.3 }, brillo = { 47825 } },            -- Exterminación
		{ 34936, "arriba", "fuego", { 1, 0.35, 0.35 }, brillo = { 47809, 47838 } },   -- Latigazo
		{ 47283, "izq", "sombra", { 1, 0.4, 0.5 } },                                  -- Diablillo potenciado
	},
	DRUID = {
		{ 48518, "izq", "arcano", { 0.5, 0.65, 1 }, brillo = { 48465 } },             -- Eclipse (Lunar)
		{ 48517, "der", "luz", { 1, 0.75, 0.25 }, brillo = { 48461 } },               -- Eclipse (Solar)
		{ 16870, "arriba", "natura", { 0.5, 1, 0.5 }, brillo = { 48572 } },           -- Lanzamiento libre
		{ 69369, "lados", "natura", { 0.6, 1, 0.3 }, brillo = { 48378, 50464, 48443, 48461 } }, -- Presteza del depredador
	},
}

-- Se iluminan en tus barras solo cuando se pueden usar. cond = condición extra (mismo texto que en las rotaciones)
A.Reacciones = {
	WARRIOR = { { 7384 }, { 57823 }, { 47471, cond = "vida_obj<20" }, { 34428 } },    -- Abrumar, Revancha, Ejecutar, Victoria
	PALADIN = { { 48806 } },                                                          -- Martillo de cólera
	HUNTER = { { 61006 }, { 48996 }, { 48999 } },                                     -- Disparo mortal, Mordedura de mangosta, Contraataque
	ROGUE = { { 14251 } },                                                            -- Estocada
	DEATHKNIGHT = { { 56815 } },                                                      -- Golpe con runa
	WARLOCK = { { 47855, cond = "vida_obj<25 & enemigo" } },                          -- Drenar alma
}
