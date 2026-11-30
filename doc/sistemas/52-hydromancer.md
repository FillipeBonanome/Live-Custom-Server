# Hydromancer (vocação secreta 25/26)

> **Status: implementado (vocação, desbloqueio, NPC, lib, 15 magias e 30 glifos); faltam balanceamento e teste no servidor** (só a sintaxe Lua foi checada).

## Resumo
Suporte de **controle** de água. É a **única** vocação com dano **drown** (afogamento). O dano é baixo (e escala com o **magic level**); o papel é mover os inimigos, exaustá-los, empilhar afogamento e curar de leve (aliados e o próprio Hydromancer).

- Vocações: **Hydromancer** (id 25, `secret="sea_serpent_pact"`) e **Tidecaller** (id 26, premium, promoção; usa todas as magias).
- Stats: os do Druid (mage). Itens iniciais: Snakebite Rod; rods de gelo e Snakebite liberados (`weapons.xml`); poções de mana liberadas.
- **Desbloqueio:** conquista oculta `sea_serpent_pact` ("Voice of the Tides") = matar **250 Sea Serpents** (só o monstro "Sea Serpent"), com qualquer personagem; vale para a conta. NPC **Aquorith the Tidebinder** (sprite do Massive Water Elemental, look type 11) explica a classe e mostra o progresso. Sem posição no mapa ainda (no RME aparece em `creatures.xml` de 854 e 860).

## Mecânica: Afogamento (Drowning)
- Cada magia de dano soma **1 carga** no alvo: máximo **3** (Hydromancer) ou **5** (Tidecaller), duração **6 s** renovada a cada carga.
- Cada carga: um tick de drown por segundo (`level/40 + magic level × 0.06`, mínimo 1, vezes as cargas) e o monstro recebe **+5% de dano drown** por carga.
- **Riptide Burst** causa +25% por carga existente; **Abyssal Torrent** causa +60% por carga e **gasta** as cargas.

## Controle e bosses
- **Bosses são imunes** a empurrar, puxar, trocar de lugar e exaustão (ainda recebem dano e afogamento). Conta como boss: nome em `BossTitles.bosses`, monstro de invasão marcado como boss, ou vida máxima ≥ 20000.
- **Exhaust:** em **jogador** (PvP) adiciona cooldown de grupo de magia (`CONDITION_SPELLGROUPCOOLDOWN`). **Monstros não têm grupos de magia**, então em monstro vira uma **lentidão forte** (decisão do usuário: "efeito equivalente").
- Empurrar/puxar usam `doCreaturePush` e são **graduais**: 1 sqm imediato e os seguintes a cada **150 ms** (`Hydromancer.moveInterval`). Param em paredes, PZ e tiles bloqueados. Um novo empurrão/puxão no mesmo alvo substitui o que está em andamento.

## Magias (ids 304-318, sem `needlearn`)
| Id | Magia | Palavras | Lvl | Mana | Efeito |
|---|---|---|---|---|---|
| 304 | Tidal Lash | `exori aqua` | 8 | 10 | Dano em 1 alvo (range 5), +1 carga |
| 305 | Soothing Tide | `exura aqua` | 8 | 25 | Cura leve em aliado alvo (até 7 sqm) ou em si |
| 306 | Tidal Shove | `exani aqua` | 10 | 30 | Empurra 3 sqm, +1 carga |
| 307 | Drag Down | `exani gran aqua` | 15 | 40 | Puxa até 5 sqm, +1 carga |
| 308 | Undertow Wave | `exevo aqua` | 20 | 50 | Cone de 4 sqm, +1 carga |
| 309 | Ebb and Flow | `exani tio aqua` | 25 | 60 | Troca de lugar com aliado ou inimigo (não boss) |
| 310 | Crashing Surge | `exori gran aqua` | 28 | 70 | Linha de 6 sqm: dano, empurra 2 sqm, +1 carga |
| 311 | Silencing Brine | `exana aqua` | 30 | 80 | Exhaust attack+special 4 s (monstro: lentidão 50%), +1 carga |
| 312 | Riptide Burst | `exori mas aqua` | 35 | 90 | 3x3 no alvo, +25% por carga, +1 carga |
| 313 | Healing Rain | `exura mas aqua` | 38 | 120 | Cura leve em você e party em 4 sqm |
| 314 | Current Rush | `utani gran aqua` | 40 | 100 | Desliza 5 sqm; você e a party próxima ganham haste 3 s |
| 315 | Maelstrom | `exevo mas aqua` | 45 | 200 | Redemoinho 4 s (raio 2): puxa 1 sqm por segundo, dano baixo, +1 carga por tick |
| 317 | Waterlogged | `exana mas aqua` | 50 | 200 | Raio 3: exhaust de todos os grupos 3 s (monstro: lentidão 60%) |
| 316 | Tide Veil | `utamo aqua` | 55 | 150 | -15% de dano drown e gelo em você e na party por 8 s |
| 318 | Abyssal Torrent | `exevo gran mas aqua` | 60 | 300 | Círculo (raio 4, 69 sqm) no alvo por 4,8 s: 1º golpe com +60% por carga (gasta as cargas), depois 8 ticks de dano a cada 0,6 s puxando 1 sqm para o centro; espiral de SMALLICE de fora para dentro |

(Tabela por nível; ids em `spells.xml`.)

Dano das magias: `level/5 + magic level × fator`. Curas: o mesmo, com fatores menores (0,6 a 1,1).

## Glifos (implementados)
O **Aquorith** também é o mestre dos glifos (mesmo sistema do Vorgath: [42-glifos.md](42-glifos.md)): o primeiro glifo de uma magia custa pontos de bestiário, trocar custa só ouro. 15 magias x 2 glifos, sem glifos exclusivos do Tidecaller. Definidos em `data/lib/403-glyphs.lua` (chave `hydromancer/<magia>`, vocação base 25); cada script lê `Hydromancer.glyph(cid, "<magia>")`.

| Magia | A | B |
|---|---|---|
| Tidal Lash | Riptide Lash: +25% dano; alvo com 2+ cargas recebe +1 carga | Mana Tide: metade da mana volta |
| Soothing Tide | Lifeline: +30% de cura em alvo abaixo de 50% | Shared Tide: curando aliado, cura 50% em si |
| Tidal Shove | Strong Tide: empurra 4 sqm | Splash Wave: vizinhos do alvo empurrados 1 sqm |
| Drag Down | Heavy Drag: alvo puxado lento 30% por 3 s | Long Current: alcance 8 |
| Undertow Wave | Deep Current: cone de 6 sqm | Double Drown: 2 cargas |
| Ebb and Flow | Rising Tide: aliado trocado com haste 3 s | Undertow Snare: inimigo trocado lento 30% por 3 s |
| Crashing Surge | Mighty Surge: empurra 3 sqm | Long Surge: linha de 8 sqm |
| Silencing Brine | Lingering Brine: +2 s | Deep Brine: exausta todos os grupos; monstro lento 70% |
| Riptide Burst | Wide Burst: 5x5 | Heavy Burst: +40% por carga |
| Healing Rain | Great Rain: raio 6 | Gentle Rain: cura em 3 ticks e -10% de dano drown por 4 s |
| Current Rush | Long Haste: haste 5 s | Healing Wake: esteira que cura aliados por 4 s |
| Maelstrom | Long Vortex: 6 s | Crushing Vortex: puxa 2 sqm por tick |
| Waterlogged | Vast Flood: raio 5 | Cleansing Flood: limpa você e aliados (3 sqm) |
| Tide Veil | Deep Veil: 25% | Purifying Veil: limpa condições ruins |
| Abyssal Torrent | Crushing Depths: +35% dano | Lingering Depths: metade das cargas permanece |

Desvio do design combinado: o B do Tidal Lash devolve **50% da mana da magia** (e não 4%, que daria 0 de mana). O Drag Down passou a ter `range="8"` no `spells.xml` (o script limita a 6 sem o glifo B).

## Arquivos
| Arquivo | Função |
|---|---|
| `data/XML/vocations.xml`, `achievements.xml` | Vocação 25/26 e conquista `sea_serpent_pact` |
| `data/lib/383-hydromancer.lua` | Tabela `Hydromancer`: afogamento, hit, empurrar/puxar, exhaust, cura, geometria, boss |
| `data/spells/scripts/hydromancer/` | Uma magia por arquivo (15) |
| `data/spells/spells.xml` | Registro (ids 304 a 318) |
| `data/npc/Aquorith the Tidebinder.xml`, `data/npc/scripts/aquorith.lua` | NPC da classe |
| `weapons.xml`, `potions.lua`, `firstitems.lua`, `031-vocations.lua` | Integração |

## Pendente
- Posição do NPC no mapa, `!testvoc`.
- Balanceamento: todos os fatores são estimativas.
- Raça Quara: +10% de amplificação de drown e +5% de gelo (`200-races.lua`).
