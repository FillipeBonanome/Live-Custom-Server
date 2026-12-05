# Curva de progressão

Gerada por `tools/hunt-calc/hunt_progression.py` (console, `progression.csv`, `hunt_roles.csv`) e pela página `progressao.html` (`gerar_progressao.bat`, com gráficos e escolha de classe). Usa o modelo do doc 65: **tempos absolutos não calibrados** (um ponto real do usuário, Assassin lv 80 com 4M XP/h, ficou acima do estimado, então as horas abaixo tendem a estar superestimadas); a forma da curva e a comparação entre hunts são o que vale.

> **Revisão do modelo.** A primeira versão desta análise concluía que a Warlock x17 era a melhor hunt do level 180 ao 374 (um "platô" de conteúdo). Era um erro do modelo: ele ignorava as **imunidades** do Warlock (energia, fogo e gelo), a resistência de 90% a terra, a **fuga** com pouca vida e a **invisibilidade**, e o XP do Warlock parecia muito mais fácil do que é. Com isso lido dos XMLs (doc 65) a conclusão mudou, e os números `#` das hunts também.

## Método
Em cada level L a hunt é "segura" quando L >= level recomendado. A melhor hunt segura (maior XP/h, média geométrica das 16 classes, calculada numa grade de levels e interpolada) define o ritmo, e as horas para L -> L+1 são `(exp(L+1) - exp(L)) / XP por hora`, com a tabela `getExperienceForLevel` do servidor e a rate de XP (x5). Entram 307 hunts (8 spawns ou mais, sem hunts de boss, sem a área de teste).

## A curva (média das classes)
| Level | Melhor hunt | Lvl rec. | XP/h | Horas para o próximo | Acumulado |
|---|---|---|---|---|---|
| 10 | Snake/Spider | 10 | 61 mil | 0,06 | 0 h |
| 30 | Elf x79 | 29 | 248 mil | 0,16 | 3 h |
| 60 | Lizard Sentinel/Templar | 56 | 1,1 M | 0,16 | 7 h |
| 100 | Renegades | 98 | 2,3 M | 0,21 | 15 h |
| 150 | Asura | 133 | 4,5 M | 0,24 | 26 h |
| 200 | Grim Reaper x20 | 200 | 6,2 M | 0,32 | 40 h |
| 250 | Defiler, Behemoth, Betrayed Wraith | 228 | 8,6 M | 0,36 | 57 h |
| 300 | Defiler, Behemoth, Betrayed Wraith | 228 | 10,1 M | 0,44 | 77 h |
| 350 | Demon x17, Nightmare x13 | 350 | 12,0 M | 0,51 | 101 h |
| 399 | Defiler, War Golem, Dark Torturer | 360 | 14,6 M | 0,54 | 126 h |

- O tempo por level cresce de forma suave (0,16 h no level 30 para 0,54 h no 399): o XP exigido sobe com o cubo do level, o XP/h só com o DPS e as hunts novas.
- Os levels 1 a 7 não têm hunt segura (a mais fácil pede level 7).
- Cada queda do gráfico de "horas por level" é uma hunt nova liberada.

## O que cada faixa de level recomendado paga
XP/h de cada hunt no próprio level recomendado (média das classes):

| Level recomendado | Hunts | Mediana | Melhor | Melhor hunt |
|---|---|---|---|---|
| 0-50 | 53 | 0,27 M | 0,93 M | Lizard Templar/Sentinel (49) |
| 50-100 | 92 | 0,93 M | 2,3 M | Renegades (98) |
| 100-150 | 66 | 2,2 M | 4,1 M | Asura (133) |
| 150-200 | 34 | 3,5 M | 6,2 M | Grim Reaper x20 (200) |
| 200-250 | 27 | 3,6 M | 7,9 M | Defiler, Behemoth (228) |
| 250-300 | 18 | 5,4 M | 8,6 M | Demon, Fire Elemental (252) |
| 300-350 | 13 | 8,8 M | 12,0 M | Demon x17, Nightmare (350) |
| 350-500 | 4 | 12,0 M | 13,3 M | Defiler, War Golem, Dark Torturer (360) |

O melhor XP/h cresce em todas as faixas, sem platô. O que fica fraco é a **mediana**: de 150 a 250 a hunt típica paga 3,5 M, bem abaixo da melhor da faixa (6 a 8 M), ou seja, poucas hunts de level alto compensam.

## Hunts que lideram a progressão
Asura (133-171), Fire Elemental/Demon (172-199), Grim Reaper (200-236), Defiler/Behemoth (237-331), Hellhound/Demon (332-349) e Demon x17 (350-360). Nos levels 83 a 98 a "melhor" é uma hunt pequena de Fire Elemental (9 spawns, respawn de 10 s): o modelo favorece hunts de poucos spawns com respawn curto, que na prática limitam o jogador mais do que mostra a conta.

## Hunts muito fracas (44 de 308 nunca passam de 45% da melhor do mesmo level)
- **Magicthrower** em todas as hunts (level 180 a 283): 12 a 18% da melhor.
- **Yalahari x25** (level 25): 8%.
- Hunts pequenas ou de pouco loot: Water Elemental/Quara Scout, Terramite, Snake/Spider.

## Ajustes possíveis (sugestões, nada foi alterado)
1. Subir o XP, o loot ou o respawn das hunts mais fracas (Magicthrower, Yalahari) ou removê-las da lista de hunts úteis.
2. Dar mais conteúdo competitivo na faixa de level 150 a 250, onde a hunt típica paga bem menos que a melhor.
3. Revisar o gold das hunts com loot caro (Bonebeast, Worker Golem, Grim Reaper), que ficam 3 a 5 vezes acima do gold normal.
4. Conferir os 51 spawns com `spawntime` suspeito (doc 66) e hunts de poucos spawns com respawn de 10 s.
