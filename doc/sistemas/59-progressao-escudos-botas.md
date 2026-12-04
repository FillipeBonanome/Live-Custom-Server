# Progressão de escudos e botas dropados pelos monstros dos dailys

Mesma ideia de `57-progressao-pernas.md` e `58-progressao-elmos-armaduras.md`, para **escudos** (`weaponType=shield`, força = defesa + extras) e **botas** (slot feet) dos 67 monstros de `DailyQuest.allowedMonsters`. Chances do XML (`rateLoot` 2.0 dobra na prática).

## Escudos
| Level do monstro | Escudo (defesa) | Quem dropa (chance) |
|---|---|---|
| 7–10 | studded (15), brass (16), plate (17), copper (19) | skeleton 5% · orc 10% · minotaur 10% · carrion worm 3% · rotworm e dwarf (copper, uniques *Slimebound/Prospector's Bulwark*) |
| 15–21 | wooden (14), black (18), copper (19), steel (21) | orc warrior · pirate cutthroat 4% (era steel) · minotaur guard 6% (era battle 10%) · dwarf soldier 3% · mummy · tortoise shield (26) 0,9% |
| 19–29 | battle (23, +80 vida) | cyclops · stone golem · dwarf guard · gargoyle 6% (era 19%) · cyclops drone 8% (era 33%) |
| 36–44 | dark (25), bone (20), scarab (25), dwarven (26), castle (28) | cyclops smith 2% · vampire 1,5% · bonebeast · ancient scarab · wyvern 1,2% · dragon castle 0,8% (era steel 1,8%) · vampire shield (34) 0,3% (era 0,5%) |
| 51–59 | castle (28), dwarven (26), crown (32, set) | lich · giant spider 1% · quara hydromancer 0,5% · renegade knight / vile grandmaster / hero |
| 67–89 | guardian (30), griffin (29), tower (32), medusa (33), dragon (31, set), amazon (32, set), honour (33), phoenix (34), eagle (30), tempest (36), corruption (36, lvl 80) | quara pincher 0,5% · wyrm 0,6% · dragon lord / frost dragon · hydra · destroyer · draken warmaster · infernalist 0,3% · sea serpent 0,3% · behemoth 0,2% · defiler 0,4% · war golem 0,25% |
| 104–171 | medusa (33), great (38), tempest (36), necromancer (37), nightmare (37), blessed (40), mastermind (37) | medusa 1% (era 8,6%) · grim reaper 0,3% (era dark shield 7,5%) · ghastly dragon · dark torturer 0,3% (era battle 10%) · blightwalker · undead elite gladiator 0,1% · hellhound mastermind 0,3% · undead dragon blessed 0,1% |
| 143–208 | mastermind (37, +extras), demon (35, set) | demon 0,67% / 0,05% · juggernaut 1,1% |

## Botas
| Level do monstro | Botas | Extras | Quem dropa (chance) |
|---|---|---|---|
| 9–17 | leather (1) | +40 vida, speed 5 | dwarf 3% · elf 10,7% · dwarf soldier 10% |
| 10–21 | sandals | dodge 2, speed 5 | elf 3,8% · elf scout 5,5% · elf arcanist 6% (era 20%) |
| 15–34 | pirate boots (2), traper boots (3) | — | pirate cutthroat / marauder 4% · pirate buccaneer 3% |
| 28–69 | steel boots (3) | physical 3%, +80 vida | gargoyle 3% · dwarf guard · cyclops smith · bonebeast 2% · dragon / wyvern 1,5% · giant spider / werewolf 1% · dragon lord 0,8% · destroyer 0,93% · behemoth · war golem |
| 47–130 | zaoan shoes | speed 10, dodge 2, cooldown 2 | lizard legionnaire 0,5% · lizard high guard 0,58% (unique) · draken warmaster 1,4% (unique) |
| 74–134 | boots of haste | speed 40, dodge 3, cooldown 3 | hydra 0,8% · dark torturer 0,5% (era steel 1,8%) |
| 78–89 | terra / magma / glacier / lightning boots (set) | elementais | infernalist · sea serpent · behemoth · war golem |
| 123 | golden boots (set) | armor 4 | grim reaper 0,15% |
| 130–169 | firewalker boots (lvl 130) | fogo 40% | ghastly dragon 0,3% (era zaoan shoes) · demon 0,2% · hellhound 0,3% (era steel) |
| 208 | draken boots (lvl 200) | speed 100, armor 5 | juggernaut 0,15% (era steel 0,67%) |

## O que foi mantido de propósito
Peças de set (brass, plate, crown, knight, amazon, demon, golden, terra/magma/glacier/lightning), os uniques de escudo e bota (conferidos por script: todo monstro de `uniques.xml` ainda dropa a base do seu unique; os dois `copper shield` do rotworm e do dwarf quase foram perdidos e foram restaurados), spellbooks de caster (`spellbook` do lich, `spellbook of mind control` dos asuras) e botas cosméticas (`crocodile boots`).

## Limites que sobraram
- Escudos clássicos e botas não têm `minlevel`; só os custom (firewalker 130, draken 200, `shield of corruption` 80, spellbooks).
- `dragon scale boots` e `guardian boots` (minlevel 250), `baiak shoes` (armor 25), `rainbow shields` (decaem em 20 min), `blessed shield` fora do 0,1% e a maior parte dos spellbooks de caster (enlightenment, warding, lost souls, dark mysteries) não caem de nenhum monstro dos dailys.
- Botas têm pouca variação de armor: a progressão é sobretudo de velocidade e elementos (haste → firewalker → draken).
