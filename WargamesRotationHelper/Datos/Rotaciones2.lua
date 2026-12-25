--[[ Wargames Rotation Helper - Datos/Rotaciones2.lua
     Rotaciones de fábrica para WotLK 3.3.5a (caballero de la muerte, chamán, mago, brujo y druida).
     El formato se explica en Datos/Rotaciones.lua.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local F = ns.A.Rot.Fabrica

-- =============================================================== CABALLERO DE LA MUERTE

F({ uid = "DEATHKNIGHT1T", clase = "DEATHKNIGHT", arbol = 1, nombre = "Sangre (tanque)", cuando = "forma(48263)", aoe = 3 }, [[
B 57623 | !buff(57623) & !buff(58643) -- Cuerno del invierno
P 56222 | amenaza<2 & grupo & !jugador -- Orden oscura
P 56815 -- Golpe con runa
P 49909 | debuff(55095)<2 -- Toque helado
P 49921 | debuff(55078)<2 -- Golpe de peste
P 49924 | vida<85 -- Golpe letal
P 49938 | !movimiento -- Muerte y descomposición
P 55262 -- Golpe en el corazón
P 49924
P 49895 | runico>=60 -- Espiral de la muerte
P 57623
A 49909 | debuff(55095)<2
A 49921 | debuff(55078)<2
A 50842 | debuff(55095) & debuff(55078) & lanzado(50842)>14 -- Pestilencia
A 49938
A 49941 | debuff(55095) -- Hervor de sangre
A 55262
A 56815
A 49924
C 49028 -- Arma de runa danzante
C 45529 | runas(sangre)<1 -- Transfusión de sangre
C 47568 | runas(escarcha)<1 & runas(profana)<1 -- Potenciar arma de runa
C ran:13
C ran:14
I 47528 | corte -- Helada mental
I 47476 | corte -- Estrangular
D 55233 | vida<45 -- Sangre vampírica
D 48792 | vida<40 -- Entereza ligada al hielo
D 48982 | vida<50 -- Transferencia de runa
D 48743 | vida<30 & mascota -- Pacto de la muerte
]])

F({ uid = "DEATHKNIGHT1", clase = "DEATHKNIGHT", arbol = 1, nombre = "Sangre (daño)", inicio = true, aoe = 3 }, [[
B 57623 | !buff(57623) & !buff(58643)
P 49909 | debuff(55095)<2
P 49921 | debuff(55078)<2
P 55262 | runas(sangre)>=1
P 49924
P 55262
P 49930 | !conocido(55262) -- Golpe sangriento
P 49895 | runico>=40
P 57623
A 49909 | debuff(55095)<2
A 49921 | debuff(55078)<2
A 50842 | debuff(55095) & debuff(55078) & lanzado(50842)>14
A 49938
A 49941 | debuff(55095) & enemigos>=4
A 55262
A 49924
A 49895 | runico>=40
C 49028
C 49016 | !grupo -- Histeria
C 47568 | runas(escarcha)<1 & runas(profana)<1 & runas(sangre)<1
C 45529 | runas(sangre)<1
C ran:13
C ran:14
I 47528 | corte
I 47476 | corte
D 48792 | vida<35
D 48982 | vida<45
D 48707 | corte & vida<60 -- Caparazón antimagia
]])

F({ uid = "DEATHKNIGHT2T", clase = "DEATHKNIGHT", arbol = 2, nombre = "Escarcha (tanque)", cuando = "forma(48263)", aoe = 3 }, [[
B 57623 | !buff(57623) & !buff(58643)
P 56222 | amenaza<2 & grupo & !jugador
P 56815
P 49909 | debuff(55095)<2
P 49921 | debuff(55078)<2
P 51411 | buff(59052) -- Ráfaga aullante con Niebla helada
P 51425 | debuff(55095) & debuff(55078) -- Asolar
P 49930
P 55268 | runico>=40 -- Golpe de Escarcha
P 57623
A 51411
A 49909 | debuff(55095)<2
A 49921 | debuff(55078)<2
A 50842 | debuff(55095) & debuff(55078) & lanzado(50842)>14
A 49938
A 49941
A 51425
A 55268 | runico>=40
C 51271 -- Armadura inquebrantable
C 45529 | runas(sangre)<1
C 47568 | runas(escarcha)<1 & runas(profana)<1
C ran:13
C ran:14
I 47528 | corte
I 47476 | corte
D 48792 | vida<45
D 49039 | vida<40 -- Transfiguración
]])

F({ uid = "DEATHKNIGHT2", clase = "DEATHKNIGHT", arbol = 2, nombre = "Escarcha (daño)", aoe = 3 }, [[
B 57623 | !buff(57623) & !buff(58643)
P 49909 | debuff(55095)<2 & !glifo(63334)
P 49909 | debuff(55095)<0.5
P 49921 | debuff(55078)<0.5
P 50842 | debuff(55095)<4 & debuff(55078) & glifo(63334) -- Pestilencia renueva (glifo de enfermedad)
P 55268 | buff(51124) & runico>=40 -- Golpe de Escarcha con Máquina de matar
P 51425 | debuff(55095) & debuff(55078)
P 51411 | buff(59052)
P 49930 | runas(sangre)>=1
P 55268 | runico>=40
P 57623
A 49909 | debuff(55095)<2
A 49921 | debuff(55078)<2
A 50842 | debuff(55095) & debuff(55078) & lanzado(50842)>14
A 51411
A 49938
A 51425
A 49941 | enemigos>=4
A 55268 | runico>=40
C 51271
C 45529 | runas(sangre)<1
C 47568 | runas(escarcha)<1 & runas(profana)<1 & runico<60
C 46584 | !mascota -- Levantar a los muertos
C ran:13
C ran:14
I 47528 | corte
I 47476 | corte
D 48792 | vida<35
D 49039 | vida<35
D 48707 | corte & vida<60
]])

F({ uid = "DEATHKNIGHT3", clase = "DEATHKNIGHT", arbol = 3, nombre = "Profano", aoe = 2 }, [[
B 57623 | !buff(57623) & !buff(58643)
B 49222 | !buff(49222) -- Escudo óseo
B 46584 | !mascota
P 49909 | debuff(55095)<2
P 49921 | debuff(55078)<2
P 63560 | mascota & petbuff(63560)<2 -- Frenesí de necrófago
P 49938 | !movimiento & muere>8
P 49930 | talento(66799) & buff(66803)<2 -- Golpe sangriento (Desolación)
P 55271 | debuff(55095) & debuff(55078) -- Golpe de la Plaga
P 49930 | runas(sangre)>=1
P 49895 | runico>=40 & cd(49206)>8 / runico>=90
P 57623
A 49909 | debuff(55095)<2
A 49921 | debuff(55078)<2
A 50842 | debuff(55095) & debuff(55078) & lanzado(50842)>14
A 49938
A 49941 | enemigos>=3
A 55271
A 49930 | runas(sangre)>=1
A 49895 | runico>=60
C 49206 | muere>20 -- Invocar gárgola
C 47568 | runas(escarcha)<1 & runas(profana)<1 & runas(sangre)<1
C 45529 | runas(sangre)<1
C ran:13
C ran:14
I 47528 | corte
I 47476 | corte
D 49222 | !buff(49222) & vida<70
D 48792 | vida<35
D 48707 | corte & vida<60
]])

-- =============================================================== CHAMÁN

F({ uid = "SHAMAN1", clase = "SHAMAN", arbol = 1, nombre = "Elemental", inicio = true, aoe = 3 }, [[
B 57960 | !buff(57960) & !buff(49281) -- Escudo de agua
B 58790 | arma(16)<120 -- Arma Lengua de Fuego
P 57722 | totem(1)<1 & !movimiento & muere>15 -- Tótem de cólera
P 49233 | debuff(49233)<1.5 & muere>8 -- Choque de llamas
P 60043 | debuff(49233)>1.5 & !movimiento -- Ráfaga de lava
P 49271 | enemigos>=2 & !movimiento -- Cadena de relámpagos
P 49238 | !movimiento -- Descarga de relámpagos
P 49231 | movimiento & debuff(49233)>6 -- Choque de tierra
A 57722 | totem(1)<1
A 49271 | !movimiento
A 61657 | totem(1) -- Nova de Fuego
A 49233 | debuff(49233)<1.5
A 60043 | debuff(49233)>1.5 & !movimiento
A 49238 | !movimiento
C 16166 -- Maestría elemental
C 59159 | mana<85 & !grupo / enemigos>=4 -- Tormenta de truenos
C 2894 | jefe & muere>60 -- Tótem de elemental de fuego
C ran:13
C ran:14
I 57994 | corte -- Corte de viento
I 8012 | robable -- Purgar
D 49273 | vida<35 & !movimiento -- Ola de sanación
]])

F({ uid = "SHAMAN2", clase = "SHAMAN", arbol = 2, nombre = "Mejora", aoe = 3 }, [[
B 49281 | !buff(49281) & !buff(57960) -- Escudo de relámpagos
B 58804 | arma(16)<120 -- Arma Viento Furioso
B 58790 | arma(17)<120
P 58734 | totem(1)<1 & muere>10 -- Tótem Magma
P 49271 | buffn(53817)>=5 & enemigos>=2
P 49238 | buffn(53817)>=5
P 17364 | debuff(17364)<1 -- Golpe de tormenta
P 49233 | debuff(49233)<1 & muere>10
P 17364
P 49231 | debuff(49233)>5
P 60103 -- Latigazo de lava
P 61657 | totem(1)>2
P 49281 | !buff(49281) & !buff(57960)
A 58734 | totem(1)<1
A 49271 | buffn(53817)>=5
A 61657 | totem(1)>2
A 17364
A 49233 | debuff(49233)<1
A 49231 | debuff(49233)>5
A 60103
C 51533 | muere>25 -- Espíritu feral
C 30823 | mana<60 -- Ira del chamán
C 2894 | jefe & muere>60
C ran:13
C ran:14
I 57994 | corte
I 8012 | robable
D 30823 | vida<45
D 49276 | vida<50 & buffn(53817)>=5 -- Ola de sanación inferior instantánea
]])

F({ uid = "SHAMAN3", clase = "SHAMAN", arbol = 3, nombre = "Restauración", cura = true }, [[
B 57960 | !buff(57960)
B 51994 | arma(16)<120 -- Arma Vida terrestre
P 61301 | vida_min<92 -- Mareas Vivas
P 55459 | heridos(80)>=3 & !movimiento -- Sanación en cadena
P 49276 | vida_min<50 & !movimiento
P 49273 | vida_min<70 & !movimiento
P 49276 | vida_min<88 & !movimiento
P 49284 | foco & focobuff(49284)<1 & vida_min>60 -- Escudo de tierra (en tu foco)
P 57960 | !buff(57960)
P 49238 | enemigo & vida_min>95 & mana>70 & !movimiento
C 16188 | vida_min<35 -- Presteza de la Naturaleza
C 55198 | heridos(70)>=3 -- Fuerza de las mareas
C 16190 | mana<60 -- Tótem de marea de maná
C ran:13
C ran:14
I 57994 | corte
I 8012 | robable
]])

-- =============================================================== MAGO

F({ uid = "MAGE1", clase = "MAGE", arbol = 1, nombre = "Arcano", aoe = 4 }, [[
B 43046 | !buff(43046) & !buff(43024) & !buff(43008) -- Armadura de arrabio
B 42995 | !buff(42995) & !buff(43002) & !buff(61316) & !buff(61024) -- Intelecto Arcano
P 42846 | buff(44401) & buffn(36032)>=4 & !movimiento -- Misiles Arcanos con Tromba de misiles
P 42897 | buffn(36032)<4 & !movimiento -- Explosión Arcana
P 42897 | mana>60 & buff(12042) & !movimiento
P 44781 | movimiento / buffn(36032)>=4 -- Tromba Arcana
P 42846 | buffn(36032)>=4 & !movimiento
P 42897 | !movimiento
P 42873 | movimiento -- Explosión de Fuego
P 42914 | movimiento -- Lanza de hielo
A 42921 | enemigos>=4 -- Deflagración Arcana
A 42940 | !movimiento -- Ventisca
A 44781
C 12042 | muere>12 -- Poder Arcano
C 12472 | !buff(12042) -- Venas heladas
C 55342 | muere>25 -- Reflejo exacto
C 12043 | buffn(36032)>=2 -- Presencia mental
C obj:33312 | mana<75 -- Zafiro de maná
C 12051 | mana<20 & !movimiento -- Evocación
C ran:13
C ran:14
I 2139 | corte -- Contrahechizo
I 30449 | robable -- Robar hechizo
D 45438 | vida<20 -- Bloque de hielo
D 43020 | vida<50 & mana>50 & !buff(43020) -- Escudo de maná
D 66 | amenaza>=2 & grupo -- Invisibilidad
]])

F({ uid = "MAGE2", clase = "MAGE", arbol = 2, nombre = "Fuego", inicio = true, aoe = 3 }, [[
B 43046 | !buff(43046) & !buff(43024) & !buff(43008)
B 42995 | !buff(42995) & !buff(43002) & !buff(61316) & !buff(61024)
P 42859 | talento(11095) & debuffx(22959)<2 & debuffx(17800)<2 & debuffx(12579)<2 & muere>10 & !movimiento -- Agostar (Agostar mejorado)
P 42891 | buff(48108) -- Piroexplosión con Buena racha
P 55360 | debuff(55360)<0.2 & muere>12 -- Bomba viva
P 42833 | !movimiento -- Bola de Fuego
P 42859 | movimiento
P 42873 | movimiento
A 55360 | debuff(55360)<0.2
A 42926 | buff(54741) / !movimiento & debuff(42926)<1 -- Fogonazo
A 42950 -- Aliento de dragón
A 42945 -- Ola explosiva
A 42891 | buff(48108)
A 42940 | !movimiento
C 11129 | !buff(11129) -- Combustión
C 55342 | muere>25
C obj:33312 | mana<75
C 12051 | mana<15 & !movimiento
C ran:13
C ran:14
I 2139 | corte
I 30449 | robable
D 45438 | vida<20
D 66 | amenaza>=2 & grupo
]])

F({ uid = "MAGE3", clase = "MAGE", arbol = 3, nombre = "Escarcha", aoe = 4 }, [[
B 43046 | !buff(43046) & !buff(43024) & !buff(43008)
B 42995 | !buff(42995) & !buff(43002) & !buff(61316) & !buff(61024)
P 44572 | buff(74396) -- Congelación profunda
P 42833 | buff(57761) -- Bola de Fuego con Congelación cerebral
P 42914 | buff(74396) & movimiento
P 42842 | !movimiento -- Descarga de Escarcha
P 42914 | movimiento
P 42873 | movimiento
A 42940 | !movimiento
A 42931 -- Cono de frío
A 42921 | movimiento
C 31687 | !mascota -- Elemental de agua
C 12472
C 55342 | muere>25
C 11958 | cd(12472)>60 & cd(31687)>60 -- Escalofrío
C obj:33312 | mana<75
C 12051 | mana<15 & !movimiento
C ran:13
C ran:14
I 2139 | corte
I 30449 | robable
D 43039 | vida<70 & !buff(43039) -- Barrera de hielo
D 45438 | vida<20
D 66 | amenaza>=2 & grupo
]])

-- =============================================================== BRUJO

F({ uid = "WARLOCK1", clase = "WARLOCK", arbol = 1, nombre = "Aflicción", aoe = 4 }, [[
B 47893 | !buff(47893) -- Armadura vil
B obj:41196 | arma(16)<120 -- Piedra de hechizo
B 691 | !mascota & fragmentos>=1 -- Invocar manáfago
P 57946 | glifo(63320) & buff(63321)<1 & vida>40 -- Transfusión de vida (glifo)
P 47809 | talento(17793) & debuffx(17800)<1 & debuffx(22959)<1 & !movimiento -- Descarga de las Sombras (Maestría)
P 59164 | debuff(59164)<2 & !movimiento -- Poseer
P 47813 | debuff(47813)<1 & muere>8 -- Corrupción
P 47843 | debuff(47843)<1.5 & muere>8 & !movimiento -- Aflicción inestable
P 47864 | !debuff(47864) & !debuff(47865) & !debuff(47867) & !debuff(11719) & muere>15 -- Maldición de agonía
P 47809 | buff(17941) -- con Trance de las Sombras
P 47855 | vida_obj<25 & !movimiento -- Drenar alma
P 57946 | mana<25 & vida>45
P 47809 | !movimiento
P 57946 | movimiento & mana<80 & vida>60
A 47836 | !movimiento -- Semilla de Corrupción
A 57946 | mana<25 & vida>45
C ran:13
C ran:14
C 29858 | amenaza>=2 & grupo -- Despedazar alma
I 19647 | corte & mascota -- Bloqueo de hechizo
D 47860 | vida<35 -- Espiral de la muerte
D obj:36894 | vida<35 -- Piedra de salud vil
]])

F({ uid = "WARLOCK2", clase = "WARLOCK", arbol = 2, nombre = "Demonología", inicio = true, aoe = 4 }, [[
B 47893 | !buff(47893)
B obj:41196 | arma(16)<120
B 30146 | !mascota & fragmentos>=1 -- Invocar guardia vil
B 688 | !mascota & !conocido(30146) -- Invocar diablillo
P 57946 | glifo(63320) & buff(63321)<1 & vida>40
P 47809 | talento(17793) & debuffx(17800)<1 & debuffx(22959)<1 & !movimiento
P 47813 | debuff(47813)<1 & muere>8
P 47811 | debuff(47811)<1.5 & muere>8 & !movimiento -- Inmolar
P 47867 | !debuff(47864) & !debuff(47865) & !debuff(47867) & !debuff(11719) & muere>60 -- Maldición de fatalidad
P 47864 | !debuff(47864) & !debuff(47865) & !debuff(47867) & !debuff(11719) & muere>15
P 47825 | buff(63167) & !movimiento -- Fuego de alma con Aniquilación
P 47838 | buff(71165) & !movimiento -- Incinerar con Núcleo de magma
P 57946 | mana<25 & vida>45
P 47809 | !movimiento
P 57946 | movimiento & mana<80 & vida>60
A 50589 | buff(47241) -- Aura de inmolación
A 47836 | !movimiento
A 61290 -- Llama de las Sombras
A 57946 | mana<25 & vida>45
C 47241 | muere>15 -- Metamorfosis
C 47193 | mascota -- Potenciación demoníaca
C ran:13
C ran:14
I 19647 | corte & mascota
D 47860 | vida<35
D obj:36894 | vida<35
]])

F({ uid = "WARLOCK3", clase = "WARLOCK", arbol = 3, nombre = "Destrucción", aoe = 4 }, [[
B 47893 | !buff(47893)
B obj:41174 | arma(16)<120 -- Piedra de fuego
B 688 | !mascota
P 57946 | glifo(63320) & buff(63321)<1 & vida>40
P 47811 | debuff(47811)<1.5 & muere>8 & !movimiento
P 17962 | debuff(47811) -- Conflagrar
P 59172 | !movimiento -- Descarga del caos
P 47867 | !debuff(47864) & !debuff(47865) & !debuff(47867) & !debuff(11719) & muere>60
P 47864 | !debuff(47864) & !debuff(47865) & !debuff(47867) & !debuff(11719) & muere>15
P 47827 | vida_obj<10 & fragmentos>=2 -- Quemadura de las Sombras
P 57946 | mana<20 & vida>45
P 47838 | !movimiento
P 47809 | !movimiento & !conocido(47838)
P 57946 | movimiento & mana<80 & vida>60
A 47847 -- Furia de las Sombras
A 47820 | !movimiento -- Lluvia de Fuego
A 61290
A 57946 | mana<20 & vida>45
C ran:13
C ran:14
D 47860 | vida<35
D obj:36894 | vida<35
]])

-- =============================================================== DRUIDA

F({ uid = "DRUID1", clase = "DRUID", arbol = 1, nombre = "Equilibrio", inicio = true, aoe = 4 }, [[
B 24858 | !forma(24858) -- Forma de lechúcico lunar
B 48469 | !buff(48469) & !buff(48470) -- Marca de lo Salvaje
P 770 | debuffx(770)<1 & debuffx(16857)<1 & muere>15 -- Fuego feérico
P 48465 | buff(48518) & !movimiento -- Fuego estelar en Eclipse lunar
P 48461 | buff(48517) & !movimiento -- Cólera en Eclipse solar
P 48468 | debuff(48468)<1 & muere>10 -- Enjambre de insectos
P 48463 | debuff(48463)<1 & muere>10 -- Fuego lunar
P 48465 | visto(48518)<30 & !movimiento -- el lunar ya salió, busca el solar
P 48461 | !movimiento
P 48463 | movimiento
A 48467 | !movimiento -- Huracán
A 61384 | !jefe -- Tifón
C 53201 | muere>10 -- Lluvia de estrellas
C 33831 | muere>25 -- Fuerza de la Naturaleza
C 29166 | mana<35 -- Estimular
C ran:13
C ran:14
D 22812 | vida<45 -- Piel de corteza
]])

F({ uid = "DRUID2O", clase = "DRUID", arbol = 2, nombre = "Feral (oso)", cuando = "forma(9634) / forma(5487)", aoe = 3 }, [[
B 48469 | !buff(48469) & !buff(48470)
P 6795 | amenaza<2 & grupo & !jugador -- Bramido
P 16857 | debuffx(16857)<2 & debuffx(770)<2 -- Fuego feérico (feral)
P 48564 -- Destrozar (oso)
P 48568 | debuffn(48568)<5 / debuff(48568)<4 -- Lacerar
P 48560 | debuffx(48560)<2 & debuffx(47437)<2 -- Rugido desmoralizador
P 16857
P 48562 -- Flagelo (oso)
P 48480 | rabia>=45 -- Magullar
A 48562
A 48564
A 48480 | rabia>=45
A 48560 | debuffx(48560)<2 & debuffx(47437)<2
C 5229 | rabia<30 -- Enfurecer
C 50334 -- Rabia
C ran:13
C ran:14
I 8983 | corte & !jefe -- Azote
D 22812 | vida<55
D 61336 | vida<35 -- Instintos de supervivencia
D 22842 | vida<50 -- Regeneración frenética
]])

F({ uid = "DRUID2", clase = "DRUID", arbol = 2, nombre = "Feral (felino)", aoe = 4 }, [[
B 768 | !forma(768) & !forma(9634) & !forma(5487) -- Forma felina
B 48469 | !buff(48469) & !buff(48470)
P 49803 | sigilo -- Abalanzarse
P 16857 | debuffx(16857)<1 & debuffx(770)<1
P 50213 | energia<35 & !buff(50334) -- Furia del tigre
P 52610 | buff(52610)<1 & combo>=1 -- Rugido salvaje
P 48572 | buff(16870) -- Triturar con Lanzamiento libre
P* 49800 | debuff(49800)<1 & combo>=5 & muere>8 -- Destripar
P* 48566 | debuffx(48566)<1 & debuffx(48564)<1 & debuffx(46857)<1 -- Destrozar (felino)
P* 48574 | debuff(48574)<0.5 & muere>8 -- Arañazo
P 48577 | combo>=5 & debuff(49800)>8 & buff(52610)>8 -- Mordedura feroz
P 48577 | combo>=5 & muere<7
P 16857 | energia<60 & !buff(50334) & !buff(16870)
P* 48572
A 52610 | buff(52610)<1 & combo>=1
A 50213 | energia<35 & !buff(50334)
A* 62078 -- Flagelo (felino)
C 50334 | cd(50213)>1 & energia>50
C ran:13
C ran:14
I 49802 | corte & combo>=1 & !jefe -- Mutilar
D 22812 | vida<35
D 61336 | vida<30
D 48575 | amenaza>=2 & grupo -- Agazapar
]])

F({ uid = "DRUID3", clase = "DRUID", arbol = 3, nombre = "Restauración", cura = true }, [[
B 33891 | !forma(33891) -- Árbol de vida
B 48469 | !buff(48469) & !buff(48470)
P 18562 | vida_min<55 -- Alivio presto
P 53251 | heridos(85)>=3 -- Crecimiento salvaje
P 48441 | vida_min<92 & !debuff(48441) -- Rejuvenecimiento
P 48443 | vida_min<50 & !debuff(48443) & !movimiento -- Recrecimiento
P 50464 | vida_min<80 & !movimiento -- Nutrir
P 48451 | foco & focobuff(48451)<2 & vida_min>70 -- Flor de vida (en tu foco)
C 17116 | vida_min<35 -- Presteza de la Naturaleza
C 48378 | vida_min<35 & buff(17116) -- Toque de sanación
C 48447 | heridos(50)>=5 & !movimiento -- Tranquilidad
C 29166 | mana<40
C ran:13
C ran:14
D 22812 | vida<50
]])
