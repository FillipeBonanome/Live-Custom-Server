# Progressão de armas dropadas pelos monstros dos dailys

Mesma ideia de `57` (pernas), `58` (elmos/armaduras) e `59` (escudos/botas), para **armas** dos 67 monstros de `DailyQuest.allowedMonsters`. Diferente dos outros slots, as armas já têm escada própria no catálogo: ataque 7 a 55 e `level` mínimo (de `weapons.xml`) de 20 a 140. A revisão manteve essa escada e corrigiu só o que estava fora dela. Chances do XML (`rateLoot` 2.0 dobra na prática).

## Escada de melhor arma corpo a corpo por faixa de level do monstro
| Level do monstro | Armas (ataque, level da arma) | Quem dropa (chance) |
|---|---|---|
| 7–16 | sword, mace, sabre, axe, hatchet, machete, katana (7–16, sem level) | rotworm · skeleton · orc · dwarf · carrion worm · minotaur · orc spearman · pirate cutthroat · ghoul |
| 17–29 | battle hammer/axe, halberd, double axe, morning star (24–35, level 25) | tortoise · dwarf soldier · cyclops · minotaur guard · stone golem · dwarf guard · gargoyle · cyclops drone · pirate buccaneer |
| 36–47 | spike sword, wyvern fang, dragon hammer, fire sword, serpent sword, dragonbone staff (24–38, level 25–35) | vampire · cyclops smith · dragon · renegade knight · wyvern · lizard legionnaire (zaoan halberd 37, twin hooks 32) |
| 48–61 | sais (45), spiked squelcher (41), war hammer (45), lich staff (40), two handed sword (30), dreaded cleaver (40), relic sword (42) | lizard high guard · worker golem · lich · vile grandmaster · hero · werewolf |
| 67–89 | dragon slayer/lance (44–47), nightmare blade, giant sword (46), thaian sword (46), cranial basher (44), royal axe (47), justice seeker (47), drakinata (47), zaoan sword (46), berserker (48), jade hammer (46), stonecutter (50, lvl 90), executioner (51, lvl 85), ice rapier (50) | dragon lord · frost dragon · quara pincher · hydra · destroyer · draken warmaster · sea serpent · behemoth · defiler · war golem |
| 104–137 | titan/great/mythril axe, emerald sword (49, lvl 100), calamity (51, lvl 100), obsidian truncheon (50), hellforged axe (51, lvl 110), solar axe (52, lvl 130), dark trinity mace (51, lvl 120), warlord sword (53, lvl 120), demonwing axe (53, lvl 120), stomper (51) | medusa · grim reaper · ghastly dragon · dark torturer · blightwalker |
| 143–208 | magic longsword (55, lvl 140), flame blade (54, lvl 140), giant sword, ruthless axe (50, lvl 75), heavy mace | demon 0,1–0,15% · hellhound 0,15–0,2% · undead dragon (warlord) · juggernaut 0,25–0,3% |

## Distância, varinhas e rods
- **Arcos e bestas** já formavam escada (cada arco aparece com 0,2% em monstros do seu level): bow/elvish (21) → silkweaver (lvl 40) → composite hornbow (lvl 50) → chain bolter, yol's (lvl 60) → elethriel (70) → warsinger e ironworker (80) → devileye (50 de ataque, lvl 100) → royal crossbow (lvl 130). Não mexi.
- **Spears/estrelas:** `assassin star` (ataque 65, o maior do jogo, level 80) caía a 5–6,6% em hellspawn, midnight asura, dark torturer e predator. Agora 0,5–1%.
- **Varinhas e rods** (ataque 14 a 26, level 7 a 42) têm teto baixo por desenho. Preenchi os degraus: wand of voodoo (lich), hailstorm rod (quara hydromancer, sea serpent), wand of starstorm (wyrm, dawnfire asura), wand of inferno (infernalist). Os tops `underworld rod` já caíam no grim reaper e undead dragon.

## O que mudou
| Monstro (level) | Antes | Agora |
|---|---|---|
| dragon (44) | mace 90%, short sword 20% | mace 8%, short sword 5% |
| vampire (36) | ice rapier 0,5% (50 de ataque no level 36) | removido (vai para sea serpent 84, 0,4%) |
| demon (143) | double axe 32%, two handed sword 6,7% | double axe 3%, two handed 2%; + magic longsword 0,1%, flame blade 0,15% |
| behemoth (88) | two handed 4%, double axe 2% | 1,5% e 1%; + stonecutter axe 0,3% |
| blightwalker (137) | axe 2%, scythe 5% | demonwing axe 0,25%, stomper 0,3% |
| undead elite gladiator (143) | scimitar 0,5% | emerald sword 0,3% |
| juggernaut (208) | dragon hammer 5% | flame blade 0,3%; + magic longsword, dark trinity mace |
| quara pincher (67) | mace 5% | cranial basher 0,5% |
| quara hydromancer (59) | two handed 3,5% | 1,5%; + hailstorm rod 1% |
| dragon lord (69) | broadsword 5% | 2% |
| wyrm (70) | wand of draconia 2,1% | wand of starstorm 1% |
| *novos* | — | lizard legionnaire/high guard/draken warmaster (armas zaoan), hydra, defiler, medusa, grim reaper, ghastly dragon, dark torturer, hellhound, undead dragon, lich, infernalist, dawnfire asura |

## O que foi mantido de propósito
Todos os **uniques** de arma (conferido por script: cada monstro de `uniques.xml` ainda dropa a base do seu unique), os arcos 0,2%, as armas de set e as armas fracas de loot barato nos monstros de level baixo (crowbar, short sword, throwing knife, small stone), que são lixo de venda e não de progressão.

## Limites que sobraram
- Ataque base máximo que cai dos dailys: **55** (`magic longsword`) a 0,1–0,25%, só no level 140+. O resto do level 143+ depende de unique e raridade, como em `46`.
- Armas com level alto (`flame blade`, `magic longsword`, `solar axe`, `royal crossbow`) só ficam usáveis para quem já passou do level 130–140.
- Varinhas/rods param no level 42 (ataque 26) e não há arma de caster acima disso para dropar; `staff of baiak`, `snake god's wristguard` e os spellbooks de level 60+ ficam para bosses.
- Os pares com `decayTo` (versões elementais com cargas das armas, ex. `fire` e `ice` da `heroic axe`) não caem de nenhum monstro dos dailys, só os itens-base.

## Armas de fist
As armas de fist (patas, garras, sais, drachaku...) caem pela mesma escada de level dos monstros. Tabela de chances e uniques em [62-armas-de-fist.md](62-armas-de-fist.md).
