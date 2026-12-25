--[[ Wargames Rotation Helper - Datos/Rotaciones.lua
     Rotaciones de fábrica para WotLK 3.3.5a (guerrero, paladín, cazador, pícaro y sacerdote). Una línea por paso:
         sección id | condición -- nombre
     P un objetivo · A varios · C reutilizaciones · I cortar · D supervivencia · B preparación. "*" = espera a tener el recurso.
     Los pasos que no sabes (nivel bajo, otro talento) se saltan solos.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local F = ns.A.Rot.Fabrica

-- =============================================================== GUERRERO

F({ uid = "WARRIOR1", clase = "WARRIOR", arbol = 1, nombre = "Armas", inicio = true, aoe = 2 }, [[
B 47436 | !buff(47436) & !buff(48932) & !buff(48934) -- Grito de batalla
P 100 | !combate -- Cargar
P 47465 | debuff(47465)<1 & muere>10 -- Desgarrar
P 7384 -- Abrumar
P 47471 | buff(52437) / vida_obj<20 -- Ejecutar
P 47486 -- Golpe mortal
P 47475 | !movimiento & rabia>=25 -- Embate
P 47450 | rabia>=65 -- Golpe heroico
P 47436 | !buff(47436) & !buff(48932) & !buff(48934)
P 34428 -- Ataque de la victoria
A 12328 | !buff(12328) -- Golpes de barrido
A 46924 -- Filotormenta
A 47465 | debuff(47465)<1 & muere>10
A 7384
A 47471 | buff(52437)
A 47486
A 47520 | rabia>=45 -- Rajar
A 47502 | debuffx(47502)<2 -- Atronar
A 47475 | !movimiento & rabia>=25
C 46924 | !buff(12328) & debuff(47465)>6
C 1719 | jefe & muere>12 -- Temeridad
C 2687 | rabia<40 -- Ira sangrienta
C ran:13
C ran:14
I 6552 | corte -- Zurrar
I 72 | corte -- Azote de escudo
D 55694 | vida<50 -- Regeneración enfurecida
D 20230 | vida<30 -- Represalias
]])

F({ uid = "WARRIOR2", clase = "WARRIOR", arbol = 2, nombre = "Furia", aoe = 2 }, [[
B 47436 | !buff(47436) & !buff(48932) & !buff(48934)
P 23881 -- Sed de sangre
P 1680 -- Torbellino
P 47475 | buff(46916) -- Embate con Oleada de sangre
P 47471 | vida_obj<20 & rabia>=30
P 47450 | rabia>=50
P 34428
P 47436 | !buff(47436) & !buff(48932) & !buff(48934)
A 1680
A 23881
A 47520 | rabia>=35
A 47475 | buff(46916)
C 12292 | !buff(12292) -- Deseo de la muerte
C 1719 | jefe & muere>12
C 2687 | rabia<40
C 18499 | rabia<60 -- Ira rabiosa
C ran:13
C ran:14
I 6552 | corte
D 55694 | vida<45
]])

F({ uid = "WARRIOR3", clase = "WARRIOR", arbol = 3, nombre = "Protección", aoe = 3 }, [[
B 47440 | !buff(47440) & !buff(47982) -- Grito de orden
B 71 | !forma(71) -- Actitud defensiva
P 355 | amenaza<2 & grupo & !jugador -- Provocar
P 47488 -- Embate con escudo
P 57823 -- Revancha
P 47502 | debuffx(47502)<2
P 47437 | debuffx(47437)<2 & debuffx(48560)<2 -- Grito desmoralizador
P 46968 -- Ola de choque
P 47498 -- Devastar
P 12809 | !jefe -- Golpe conmocionador
P 47450 | rabia>=45
A 47502
A 46968
A 57823
A 47488
A 47498
A 47520 | rabia>=35
C 2565 -- Bloquear con escudo
C 2687 | rabia<40
C ran:13
C ran:14
I 72 | corte
I 12809 | corte & !jefe
D 871 | vida<35 -- Muro de escudo
D 12975 | vida<30 -- Última carga
D 55694 | vida<50
]])

-- =============================================================== PALADÍN

F({ uid = "PALADIN1", clase = "PALADIN", arbol = 1, nombre = "Sagrado", cura = true }, [[
B 20166 | !buff(20166) & !buff(20165) & !buff(31801) & !buff(53736) & !buff(21084) -- Sello de sabiduría
B 54428 | mana<70 -- Súplica divina
P 48788 | vida_min<15 -- Imposición de manos
P 48825 | vida_min<55 -- Choque Sagrado
P 48785 | buff(54149) & vida_min<85 -- Destello de Luz con Infusión de Luz
P 48782 | vida_min<75 & !movimiento -- Luz Sagrada
P 48785 | vida_min<92 & !movimiento
P 48825 | vida_min<90 & movimiento
P 53408 | enemigo & buff(53655)<5 & talento(53671) -- Sentencia (mantiene Sentencias de los puros)
C 20216 | vida_min<40 -- Favor divino
C 31884 | heridos(60)>=3 -- Cólera vengativa
C 31842 | vida_min<60 -- Iluminación divina
C 54428 | mana<60 & vida_min>70
C ran:13
C ran:14
I 10308 | corte & !jefe -- Martillo de Justicia
D 642 | vida<20 -- Escudo divino
D 498 | vida<40 -- Protección divina
]])

F({ uid = "PALADIN2", clase = "PALADIN", arbol = 2, nombre = "Protección (969)", aoe = 3 }, [[
B 25780 | !buff(25780) -- Furia recta
B 31801 | !buff(31801) & !buff(53736) & !buff(20166) & !buff(20165) & !buff(21084) -- Sello de venganza
B 53736 | !buff(31801) & !buff(53736) & !buff(20166) & !buff(20165) & !buff(21084) -- Sello de corrupción
P 62124 | amenaza<2 & grupo & !jugador -- Mano de expiación
P 53595 -- Martillo del honrado
P 61411 -- Escudo de rectitud
P 48806 | vida_obj<20 -- Martillo de cólera
P 53408 -- Sentencia de sabiduría
P 48952 | buff(48952)<1 -- Escudo Sagrado
P 48819 | !movimiento -- Consagración
P 48827 -- Escudo de vengador
A 48827
A 53595
A 48819
A 48952 | buff(48952)<1
A 61411
A 53408
A 48817 -- Cólera Sagrada
C 31884
C 54428 | !buff(54428)
C ran:13
C ran:14
I 48827 | corte
I 10308 | corte & !jefe
D 498 | vida<45
D 48788 | vida<20
]])

F({ uid = "PALADIN3", clase = "PALADIN", arbol = 3, nombre = "Reprensión", inicio = true, aoe = 3 }, [[
B 31801 | !buff(31801) & !buff(53736) & !buff(20375) & !buff(21084) & !buff(20166)
B 53736 | !buff(31801) & !buff(53736) & !buff(20375) & !buff(21084) & !buff(20166)
B 21084 | !buff(31801) & !buff(53736) & !buff(20375) & !buff(21084) & !buff(20166) -- Sello de rectitud
P 53408 -- Sentencia
P 48806 | vida_obj<20
P 53385 | conjunto(10)>=2 -- el T10 la reinicia
P 35395 -- Golpe de cruzado
P 53385 -- Tormenta divina
P 48801 | buff(59578) -- Exorcismo con El arte de la guerra
P 48819 | !movimiento & muere>6
P 48817
A 53385
A 48819
A 53408
A 35395
A 48801 | buff(59578)
A 48817
C 31884 | muere>15
C 54428 | mana<50
C ran:13
C ran:14
I 10308 | corte & !jefe
D 642 | vida<15
D 498 | vida<35
D 48785 | vida<60 & buff(59578)
]])

-- =============================================================== CAZADOR

F({ uid = "HUNTER1", clase = "HUNTER", arbol = 1, nombre = "Bestias", inicio = true, aoe = 4 }, [[
B 61847 | !buff(61847) & !buff(34074) & mana>30 -- Aspecto del dracohalcón
B 27044 | !conocido(61847) & !buff(27044) & !buff(34074) -- Aspecto del halcón
B 48990 | vida_masc<70 & !petbuff(48990) -- Aliviar mascota
P 34074 | mana<8 & !buff(34074) -- Aspecto de la víbora
P 61847 | buff(34074) & mana>70
P 53338 | debuffx(53338)<2 & muere>15 -- Marca del cazador
P 61006 -- Disparo mortal
P 49001 | debuff(49001)<1 & muere>10 -- Picadura de serpiente
P 49050 -- Disparo de puntería
P 49045 -- Disparo arcano
P 49048 | !conocido(49050) -- Multidisparo
P 49052 | !movimiento -- Disparo firme
A 49048
A 58434 | enemigos>=5 & !movimiento -- Salva
A 61006
A 49001 | debuff(49001)<1
A 49045
A 49052 | !movimiento
C 34026 | mascota -- Matar
C 19574 | mascota -- Cólera de las bestias
C 3045 -- Fuego rápido
C ran:13
C ran:14
I 19801 | robable / enfurecido -- Disparo tranquilizante
D 5384 | amenaza>=2 & grupo -- Fingir muerte
D 19263 | vida<30 -- Disuasión
D 48990 | vida_masc<50 & mascota & !petbuff(48990)
]])

F({ uid = "HUNTER2", clase = "HUNTER", arbol = 2, nombre = "Puntería", aoe = 4 }, [[
B 19506 | !buff(19506) & !buff(53138) & !buff(30809) -- Aura de disparo certero
B 61847 | !buff(61847) & !buff(34074) & mana>30
P 34074 | mana<8 & !buff(34074)
P 61847 | buff(34074) & mana>70
P 53338 | debuffx(53338)<2 & muere>15
P 61006
P 49001 | debuff(49001)<1 & muere>10
P 53209 | debuff(49001) -- Disparo de quimera
P 49050
P 49045 | movimiento
P 49052 | !movimiento
A 49048
A 58434 | enemigos>=5 & !movimiento
A 49001 | debuff(49001)<1
A 53209 | debuff(49001)
A 61006
A 49052 | !movimiento
C 3045
C 23989 | cd(53209)>5 & cd(3045)>60 -- Prontitud
C 34026 | mascota
C ran:13
C ran:14
I 34490 | corte -- Disparo silenciador
I 19801 | robable / enfurecido
D 5384 | amenaza>=2 & grupo
D 19263 | vida<30
]])

F({ uid = "HUNTER3", clase = "HUNTER", arbol = 3, nombre = "Supervivencia", aoe = 4 }, [[
B 61847 | !buff(61847) & !buff(34074) & mana>30
P 34074 | mana<8 & !buff(34074)
P 61847 | buff(34074) & mana>70
P 53338 | debuffx(53338)<2 & muere>15
P 61006
P 60053 | debuff(60053)<0.5 -- Disparo explosivo
P 63672 | debuff(63672)<1 & muere>10 -- Flecha negra
P 49001 | debuff(49001)<1 & muere>10
P 49050
P 49048 | !conocido(49050)
P 49052 | !movimiento
P 49045 | movimiento & !buff(56453)
A 49048
A 49067 | enemigos>=3 -- Trampa explosiva
A 58434 | enemigos>=5 & !movimiento
A 60053 | debuff(60053)<0.5
A 49052 | !movimiento
C 3045
C 34026 | mascota
C ran:13
C ran:14
I 19801 | robable / enfurecido
D 5384 | amenaza>=2 & grupo
D 19263 | vida<30
]])

-- =============================================================== PÍCARO

F({ uid = "ROGUE1", clase = "ROGUE", arbol = 1, nombre = "Asesinato", aoe = 4 }, [[
B obj:43231 | arma(16)<120 -- Veneno instantáneo IX
B obj:43233 | arma(17)<120 -- Veneno mortal IX
P 48676 | sigilo -- Garrote
P* 51662 | buff(51662)<3 & usable(51662) -- Hambre de sangre
P* 6774 | buff(6774)<1 & combo>=1 -- Hacer picadillo
P* 48672 | debuff(48672)<1 & combo>=4 & muere>12 & !talento(51667) -- Ruptura
P 57993 | combo>=4 & energia>=55 -- Envenenar
P 57993 | combo>=4 & buff(57993)<0.5
P* 48666 | combo<4 -- Mutilar
A 6774 | buff(6774)<1 & combo>=1
A* 51723 -- Abanico de cuchillos
C 14177 | combo>=4 -- Sangre fría
C 26889 | !sigilo & talento(58426) & !buff(58427) -- Esfumarse (Matanza)
C 57934 | grupo -- Secretos del oficio
C ran:13
C ran:14
I 1766 | corte -- Patada
D 31224 | vida<35 -- Capa de las Sombras
D 26669 | vida<40 -- Evasión
D 48659 | amenaza>=2 & grupo -- Amago
]])

F({ uid = "ROGUE2", clase = "ROGUE", arbol = 2, nombre = "Combate", inicio = true, aoe = 4 }, [[
B obj:43231 | arma(16)<120
B obj:43233 | arma(17)<120
P 48691 | sigilo -- Emboscada
P* 6774 | buff(6774)<2 & combo>=1
P* 48672 | debuff(48672)<1 & combo>=5 & muere>14 & buff(6774)>4 & penetracion<70 -- con mucha penetración rinde más Eviscerar
P* 48668 | combo>=5 & buff(6774)>3 -- Eviscerar
P* 48638 | combo<5 -- Golpe siniestro
A 6774 | buff(6774)<1 & combo>=1
A* 51723
C 13877 | enemigos>=2 & !buff(13877) -- Aluvión de acero
C 13750 | energia<50 & buff(6774) -- Subidón de adrenalina
C 51690 | energia<40 & buff(6774) & !buff(13750) -- Asesinato múltiple
C 57934 | grupo
C ran:13
C ran:14
I 1766 | corte
D 31224 | vida<35
D 26669 | vida<40
D 48659 | amenaza>=2 & grupo
]])

F({ uid = "ROGUE3", clase = "ROGUE", arbol = 3, nombre = "Sutileza", aoe = 4 }, [[
B obj:43231 | arma(16)<120
B obj:43233 | arma(17)<120
P 14183 | sigilo & combo<4 / buff(51713) & combo<4 -- Premeditación
P* 48691 | sigilo / buff(51713) & combo<5 -- Emboscada
P* 6774 | buff(6774)<2 & combo>=1
P* 48672 | debuff(48672)<1 & combo>=5 & muere>12
P* 48668 | combo>=5
P* 48660 | combo<5 -- Hemorragia
P* 48657 | combo<5 & !conocido(48660) -- Puñalada
A 6774 | buff(6774)<1 & combo>=1
A* 51723
C 51713 | energia>=60 & !sigilo -- Danza de las Sombras
C 36554 | !sigilo -- Paso de las Sombras
C 14185 | cd(26889)>30 -- Preparación
C ran:13
C ran:14
I 1766 | corte
D 31224 | vida<35
D 26669 | vida<40
]])

-- =============================================================== SACERDOTE

F({ uid = "PRIEST1", clase = "PRIEST", arbol = 1, nombre = "Disciplina", cura = true }, [[
B 48168 | !buff(48168) -- Fuego interno
B 48161 | !buff(48161) & !buff(48162) -- Palabra de poder: entereza
P 33206 | vida_min<25 -- Supresión de dolor
P 48066 | vida_min<70 & !debuffx(6788) / vida_min<95 & movimiento & !debuffx(6788) -- Palabra de poder: escudo
P 53007 | vida_min<75 -- Penitencia
P 48113 | vida_min<95 -- Rezo de alivio
P 48071 | vida_min<65 & !movimiento -- Sanación relámpago
P 48072 | heridos(70)>=4 & !movimiento -- Rezo de sanación
P 48068 | vida_min<85 & movimiento -- Renovar
P 48071 | vida_min<85 & !movimiento
P 48135 | enemigo & vida_min>95 & mana>60 & !movimiento -- Fuego Sagrado
P 48123 | enemigo & vida_min>95 & mana>60 & !movimiento -- Punición
C 10060 | mana<95 & !buff(10060) -- Infusión de poder
C 14751 | vida_min<60 -- Enfoque interno
C 34433 | mana<60 & enemigo -- Maligno de las Sombras
C ran:13
C ran:14
D 48173 | vida<40 -- Rezo desesperado
D 586 | amenaza>=2 & grupo -- Desvanecerse
]])

F({ uid = "PRIEST2", clase = "PRIEST", arbol = 2, nombre = "Sagrado", cura = true }, [[
B 48168 | !buff(48168)
B 48161 | !buff(48161) & !buff(48162)
P 47788 | vida_min<20 -- Espíritu guardián
P 48089 | heridos(85)>=3 -- Círculo de sanación
P 48113 | vida_min<95
P 48071 | buff(33151) & vida_min<90 -- Sanación relámpago con Oleada de Luz
P 48063 | vida_min<60 & buffn(63734)>=2 & !movimiento -- Sanación superior con Serendipia
P 48072 | heridos(75)>=4 & !movimiento
P 48071 | vida_min<65 & !movimiento
P 48120 | vida_min<80 & vida<85 & !movimiento -- Sanación conjunta
P 48068 | vida_min<90
P 48063 | vida_min<80 & !movimiento
C 64843 | heridos(50)>=4 -- Himno divino
C 14751 | vida_min<60
C 34433 | mana<60 & enemigo
C ran:13
C ran:14
D 48173 | vida<40
D 586 | amenaza>=2 & grupo
]])

F({ uid = "PRIEST3", clase = "PRIEST", arbol = 3, nombre = "Sombras", inicio = true, aoe = 5 }, [[
B 15473 | !buff(15473) -- Forma de las Sombras
B 48168 | !buff(48168)
B 15286 | !buff(15286) -- Abrazo vampírico
B 48161 | !buff(48161) & !buff(48162)
P 48160 | debuff(48160)<1 & muere>8 & !movimiento -- Toque vampírico
P 48300 | debuff(48300)<1 & muere>8 -- Peste devoradora
P 48127 | !movimiento -- Explosión mental
P 48125 | debuff(48125)<1 & buffn(15258)>=5 & muere>10 -- Palabra de las Sombras: dolor
P 48125 | debuff(48125)<1 & !talento(15257)
P 48158 | movimiento & vida>50 / vida_obj<5 & vida>60 -- Palabra de las Sombras: muerte
P 48156 | !movimiento -- Tortura mental
P 48123 | !conocido(48156) & !movimiento
A 53023 | !movimiento -- Abrasamiento mental
A 48125 | debuff(48125)<1
A 48300 | debuff(48300)<1
C 34433 | mana<85
C 14751
C ran:13
C ran:14
I 15487 | corte -- Silencio
D 47585 | vida<25 / mana<15 -- Dispersión
D 586 | amenaza>=2 & grupo
]])
