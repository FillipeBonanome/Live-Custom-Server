# Progressão das pernas (legs) dropadas pelos monstros dos dailys

Escada de força das **pernas** que caem dos 67 monstros de `DailyQuest.allowedMonsters`, do mais fraco ao mais forte. Antes dessa revisão ela estava fora de ordem (o `elf` lvl 10 dropava `brass legs`, o `blightwalker` lvl 137 dropava `leather legs`, o `giant spider` lvl 54 dropava brass a 10%) e havia faixas inteiras sem fonte. Complementa `46-progressao-loot-dailys.md`.

## A escada (armor base; chance do XML, `rateLoot` 2.0 dobra na prática)
| Degrau | Perna | Armor / extras | Level do monstro | Quem dropa (chance) |
|---|---|---|---|---|
| 1 | leather legs | 1, speed 5 | 9–10 | dwarf 1,6% · elf 1,7% · minotaur 10% |
| 2 | studded legs | 2, cooldown -1 | 11–15 | orc spearman 10% (unique *Spearhead Greaves*) · orc warrior 4% |
| 3 | chain legs | 3, dodge 2 | 15–19 | minotaur archer 3,7% · dwarf soldier 3% · cyclops 2,5% · minotaur guard 5% |
| 4 | ranger legs | 4 | 16–21 | elf scout 4% · elf arcanist 2,5% |
| 5 | brass legs | 5, bonus armor 1 | 21–37 | mutated human 3% · pirate marauder 3% · cyclops drone 3% · vampire 4% · bonebeast 3% |
| 6 | dwarven legs | 7, physical 3% | 28–36 | dwarf guard 2% · pirate buccaneer 1,5% · cyclops smith 1,5% |
| 7 | plate legs | 7, bonus armor 1 | 44–61 | dragon 2,2% · wyvern 2% · giant spider 3% · werewolf 3% (unique *Moonfang Greaves*) |
| 8 | crown / zaoan / knight / elementais | 8 + bônus | 44–89 | ver abaixo |
| 9 | dragon scale legs | 10 | 104–208 | medusa 0,4% · grim reaper 0,3% · ghastly dragon 0,5% · blightwalker 0,4% · undead elite gladiator 0,4% · hellhound 0,4% · juggernaut 0,4% |
| 10 | golden legs | 9, death 12%, penetração 8, bonus armor 3, speed 20 | 134–208 | dark torturer 0,2% · demon 0,035% · undead dragon 0,1% · juggernaut 0,083% |

**Degrau 8 (armor 8 com bônus, level 44–89):**
- crown legs: renegade knight 0,11% · vile grandmaster 0,11% · hero 0,6%
- zaoan legs (fire 8%, dodge 3, +130 vida): lizard legionnaire 1,3% (unique *Legion Greaves*) · lizard high guard 1,5% · dragon lord 1,2% · wyrm 1,5% · draken warmaster 2,9%
- elementais (minlevel 40): lich (lightning) 0,3% · infernalist (magma) 0,25% · sea serpent (glacier) 0,25% · defiler (terra, unique *Corroded Greaves*) 0,25%
- knight legs (+130 vida): giant spider 0,15% · hellspawn 0,2%

Também ficam: `demon legs` (armor 9, Demon Set) no crypt warrior e skeleton elite warrior 0,15%, `rusty legs` (lixo de crafting) no worker golem e peças cosméticas (`bast skirt`, `pirate knee breeches`).

## O que mudou
| Monstro (level) | Antes | Agora |
|---|---|---|
| elf (10) | brass legs 1,7% | leather legs 1,7% |
| minotaur guard (19) | leather 10% + chain 5% | chain 5% |
| vampire (36) | leather 8% | brass 4% |
| giant spider (54) | brass 10% | plate 3% |
| wyrm (70) | plate 2,2% | zaoan 1,5% |
| ghastly dragon (130) | zaoan 6,8% | dragon scale 0,5% |
| blightwalker (137) | leather 2,5% | dragon scale 0,4% |
| undead elite gladiator (143) | plate 0,25% | dragon scale 0,4% |
| *novos* | — | orc warrior, dwarf soldier, cyclops, elf scout, elf arcanist, mutated human, pirate marauder, cyclops drone, dwarf guard, pirate buccaneer, cyclops smith, bonebeast, lizard high guard, dragon lord, grim reaper, undead dragon |

## O que foi mantido de propósito
- Peças de **item set** (crown, lightning, terra, glacier, magma, knight, golden, demon): chances e donos iguais aos de `10-item-sets.md`. Só se somou golden legs no undead dragon (0,1%, junto do armor que ele já dá).
- **Âncoras de unique:** orc spearman (studded), lizard legionnaire (zaoan), werewolf (plate) e defiler (terra) continuam dropando a base do unique. Um unique só nasce se o monstro dropa o `id` do item.
- As chances caem conforme a perna fica mais forte (10% no degrau 1, 0,1–0,5% no topo).

## Limites que sobraram
- O teto de perna base é `golden legs` (e `dragon scale legs`, armor 10 puro). Acima do level ~140 só unique e raridade melhoram, como no resto do loot (ver `46`).
- Sem `minlevel` no `items.xml` as pernas clássicas (leather a dragon scale, golden) podem ser vestidas por qualquer level; só os elementais (40) e `yalahari leg piece` (80, ninguém dropa) têm.
- `elven legs` (10) e `yalahari leg piece` não caem de nenhum monstro dos dailys.
