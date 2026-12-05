# Hunts fortes e fracas

Análise feita com a calculadora de hunts (doc 65, `tools/hunt-calc/hunt_balance.py`; tabela completa em `tools/hunt-calc/hunt_balance.csv`). Os números vêm do modelo (DPS simulado, rota estimada) e **não foram medidos no servidor**; um ponto real do usuário (Assassin lv 80 nos Lizards Medium: 4M XP/h contra 1,7M a 1,85M estimados antes desta revisão) mostra que o modelo subestima o ritmo absoluto, então vale a **posição relativa** das hunts, não o valor.

> **Revisão do modelo.** A primeira versão ignorava as imunidades e a fuga/invisibilidade dos monstros e punha as hunts de **Warlock** no topo. O Warlock é imune a energia, fogo e gelo (`<immunity ... ="1"/>`), resiste 90% a terra, foge com 1000 de 3500 de vida e fica invisível; o modelo agora lê isso dos XMLs (doc 65). Todas as listas abaixo foram recalculadas e os números `#` das hunts mudaram.

## Método
- Só entram hunts com 8 spawns ou mais e sem muitos bosses (308 hunts).
- Cada hunt é avaliada no seu próprio **level recomendado**, como a média geométrica das 16 classes, para não depender de uma classe.
- O XP/h e o gold/h são comparados com a tendência de todas as hunts (ajuste log-log contra o level recomendado). O **índice** é 1,0 para o normal naquele level, 2,0 para o dobro e 0,5 para a metade; o índice final é a média geométrica dos índices de XP e de gold.
- A tendência do XP/h é razoável (R² = 0,77) e a do gold/h é mais solta (R² = 0,36), porque o loot varia muito.

## Mais fortes (índice final)
| # | Hunt | Level rec. | Índice | XP / gold |
|---|---|---|---|---|
| 298 | Bonebeast x75, Blue Djinn x20, Green Djinn x15 | 90 | 2.84 | 1.65 / 4.89 |
| 296 | Bonebeast x27, Blue Djinn x11, Mummy x9 | 75 | 2.71 | 1.67 / 4.40 |
| 273 | Worker Golem x3, Undead Gladiator x3, Scorpion x | 114 | 2.62 | 2.12 / 3.24 |
| 144 | Grim Reaper 2 | 221 | 2.56 | 1.75 / 3.75 |
| 158 | Grim Reaper x20 | 200 | 2.37 | 1.65 / 3.40 |
| 251 | Dwarf x43, Dwarf Soldier x36, Dwarf Guard x22 | 41 | 2.17 | 0.88 / 5.36 |
| 233 | Mummy x4, Ghost x3, Bonebeast x3 | 52 | 2.16 | 1.52 / 3.07 |
| 141 | Dragon Lord x12 | 109 | 2.10 | 1.75 / 2.51 |

O ponto em comum é o **gold**: Bonebeast e Djinns, Worker Golem/Undead Gladiator, Grim Reaper e Dwarf pagam 3 a 5 vezes o gold normal do level. Hunts de XP forte e gold normal (Asura, Dragon Lord) ficam logo abaixo.

## Mais fracas
- #109 Wolf x3, Deer x2, Bear x2 (lvl 17, índice 0.00)
- #303 Magicthrower x14 (lvl 221, índice 0.00)
- #240 Terramite x18, Wailing Widow x15, Gnarlhound x6 (lvl 62, índice 0.10)
- #242 Magicthrower x6, Rahemos x2, Warlock x1 (lvl 195, índice 0.12)
- #243 Magicthrower x16, Morguthis x2 (lvl 283, índice 0.12)
- #247 Magicthrower x14, Stalker x4, Omruc x3 (lvl 248, índice 0.15)
- #248 Magicthrower x13, Beholder x6, Dipthrah x2 (lvl 244, índice 0.15)
- #6 Magicthrower x6, Demon x3, Ferumbras x1 (lvl 180, índice 0.18)

- A hunt de **Magicthrower** aparece várias vezes (level 180 a 283, gold quase zero, XP de 0,2 a 0,4 do normal).
- Outras fracas: Terramite, Yalahari (lvl 25), Snake/Spider (lvl 10), Water Elemental/Quara Scout.

## Warlock depois da revisão
As hunts de Warlock caíram para o meio da tabela: Warlock x6, Demon x6, Dragon L (índice 1.57); Warlock x5, Black Knight x4 (índice 1.25); Warlock x8, Demon x5, Behemoth (índice 1.21); Warlock (índice 1.01). Só as com Demon ou Dragon Lord (que dão o XP) continuam acima do normal.

## As hunts pedidas
Veja `hunt_balance.csv` (procure por Asura, Serpent Spawn, Giant Spider e Dragon) e o doc 68 para as hunts da sala de TP: Asura tem XP muito acima do normal (2,0) e gold abaixo (0,8); Wyrm, Dragon e Giant Spider ficam entre 1,3 e 1,5.

## Erros de dados achados (spawntime)
51 spawns têm `spawntime` acima de 600 s, a maioria claramente erro de digitação (valores como 768, 1024, 1280, 1536, 14592, 33554432 ou 84600 em vez de 60):
- 13 Wolf/Deer a 84600 s (um dia) em x 164 a 211, y 718 a 770, z 7;
- Frost Dragon (766,570,8) e Fire Elemental (1338,811,8) a 33554432 s;
- 8 Hellhound e 4 Apocalypse a 1280 s em x 1322 a 1352, y 1464 e 1468, z 7;
- outros com 768/1024 s (Frost Dragon, Dragon Lord, Infernalist, Serpent Spawn, Nightmare, medusa, Ghastly Dragon, Lost Soul) e 14592 s (dois Dragon Lord em 365-394, 1688-1707, z 11-12);
- 3600 s em Dracola, The Imperor, The Plasmother, Phantasm e The Handmaiden (z 11, provavelmente bosses de propósito).
A calculadora ignora esses spawns na conta (respawn mais de 10 vezes acima da mediana). O mapa **não foi alterado**.
