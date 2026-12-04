# Progressão de elmos e armaduras dropados pelos monstros dos dailys

Mesma ideia de `57-progressao-pernas.md`, agora para **elmos** (slot head) e **armaduras** (slot body) que caem dos 67 monstros de `DailyQuest.allowedMonsters`: do mais fraco ao mais forte conforme o level do monstro. Chances são as do XML (`rateLoot` 2.0 dobra na prática).

## Elmos (armor base; extras)
| Level do monstro | Elmo (armor) | Quem dropa (chance) |
|---|---|---|
| 7–10 | legion (4) | rotworm 1,5% · skeleton 6,7% · orc 10% · elf 4,3% |
| 10–19 | chain (2), brass (3), viking (4), soldier (5) | minotaur 10% · ghoul 3,6% (unique *Tattered Helm*) · minotaur archer · dwarf soldier · minotaur guard |
| 22–34 | iron (5, +80 vida), steel (6) | stone golem · dwarf guard · gargoyle · cyclops drone 3% · pirate buccaneer 3% |
| 36–44 | dark (6), strange (6), dwarven (6), beholder (7) | cyclops smith · vampire 4% · bonebeast 2% · ancient scarab 2% · dragon 3% · wyvern (steel) 3% |
| 44–69 | crown (7, set), zaoan (9), amazon (7), beholder (7) | renegade knight · vile grandmaster · hero · lizard legionnaire/high guard 0,6% · quara hydromancer 2% |
| 67–89 | warrior (8), crusader (8), royal (9), skull (9, +200 vida), zaoan (9) | quara pincher 0,5% · quara predator 1% · dragon lord / frost dragon / hydra (royal) · wyrm 0,5% · draken warmaster 0,8% · destroyer · sea serpent 0,4% · defiler 0,3% |
| 88–137 | winged (10), dragon scale (10), skull (9) | behemoth 0,3% · medusa 0,3% · grim reaper 0,35% · ghastly dragon 0,3% · dark torturer 0,3% · blightwalker 0,3% · crypt warrior 0,25% |
| 143–208 | demon (10, set), golden (12, set), horned (11), elite draken (12, lvl 100) | demon 0,15% · undead elite gladiator 0,15% · undead dragon horned 0,3% · hellhound / juggernaut dragon scale · juggernaut horned 0,2% e elite draken 0,15% |

## Armaduras (armor base; extras)
| Level do monstro | Armadura (armor) | Quem dropa (chance) |
|---|---|---|
| 7–10 | leather (4), studded (5) | rotworm 3% · skeleton 5% · orc 10% (unique *Tuskbound Mail*) · dwarf · elf |
| 10–19 | chain (6), brass (8) | minotaur · ghoul 5,4% · orc warrior · pirate cutthroat 8% · dwarf soldier · minotaur archer · cyclops 3% · minotaur guard 4% |
| 21–29 | scale (9, +80 vida) | mutated human 3% · stone golem · pirate marauder 4% · dwarf guard 8% · cyclops drone 3% |
| 34–43 | plate (10), dwarven (10), dark (10) | pirate buccaneer · cyclops smith 1,5% · vampire 2% · bonebeast · ancient scarab · carrion worm 0,3% (anchor do unique, era 1,2%) |
| 44–61 | noble (11), crown (13, set), zaoan (13, lvl 50), paladin (12) | dragon 1,5% · wyvern 1,5% · quara hydromancer 2% · lizard high guard 0,5% · bog raider paladin 0,4% (era 1,3%) · werewolf |
| 67–89 | crystalline (13, lvl 60), molten/divine plate (13, lvl 75), zaoan (13), frozen plate (13, lvl 75), tier 15 elementais (lvl 90) | quara predator 0,4% · destroyer molten 0,5% · behemoth divine 0,5% · draken warmaster zaoan 1% · sea serpent frozen 0,8% · infernalist (fireborn) / sea serpent (oceanborn) / defiler (earthborn) / war golem (windborn) 0,3% |
| 69–171 | dragon scale mail (15) | dragon lord · frost dragon · ghastly dragon · undead dragon (todos unique) |
| 123–144 | skullcracker (14, lvl 100), robe of the underworld (12, lvl 100) | grim reaper 1,1% · undead elite gladiator / crypt warrior / skeleton elite warrior 0,3% · dark torturer robe 0,4% |
| 143–208 | magic plate (17), demon armor (16), golden armor (14) | demon 0,07% · hellhound 0,1% · undead dragon 0,15% · juggernaut (golden 0,17% + magic plate 0,25%) |

## O que mudou
- **Corrigido (estava forte demais ou fora de lugar):** ghoul (scale → chain), minotaur archer (scale removido), pirate cutthroat (scale → chain), pirate marauder (chain → scale), mutated human (studded → scale), dwarf guard e giant spider (chances menores), carrion worm (plate 1,2% → 0,3%), bog raider (paladin armor 1,3% → 0,4%), quara hydromancer (knight armor 2% → noble armor 2%, skull helmet 1% → beholder 2%), quara pincher (warrior helmet 1,3% → 0,5%), quara predator (viking → crusader, scale → crystalline, glacier robe 1,7% → 0,25%), ghastly dragon (zaoan armor 6,8% removido), destroyer e behemoth (plate → molten/divine plate), undead elite gladiator (plate → skullcracker), undead dragon (royal helmet 3,3% → horned helmet 0,3%), sea serpent (frozen plate 1,5% → 0,8%), gargoyle (steel helmet 15% → 8%), cyclops (dark helmet 4% → 2%), giant spider (iron helmet 20% → 5%), dragon (steel → beholder helmet).
- **Preenchido (faixa sem nada):** os 70–140 agora têm elmo e armadura. O tier 15 elemental (fireborn, oceanborn, earthborn, windborn), divine/molten plate, skullcracker, robe of the underworld, horned helmet e elite draken helmet não caíam de nenhum monstro dos dailys.

## O que foi mantido de propósito
Peças de **item set** (`10-item-sets.md`) e **âncoras de unique** (o monstro precisa dropar o `id` do item base para o unique nascer). Conferido por script: todos os monstros de `uniques.xml` ainda dropam a base do seu unique. Armaduras de caster (blue robe, focus cape, green tunic, belted cape), cosméticos e lixo de crafting (`rusty armor`, `bandana`, `pirate shirt`) ficaram como estavam.

## Limites que sobraram
- Armaduras clássicas (leather a dragon scale mail, magic plate, golden) e quase todos os elmos não têm `minlevel`; só os itens custom (elementais, skullcracker etc.) têm.
- `royal draken mail` (20), `elite draken mail`, `yalahari armor`, `master archer's armor` e `coolie hat` não caem de nenhum monstro dos dailys; ficam livres para bosses.
- Acima do level ~140 o teto de base é magic plate (17) e demon armor (16); o resto vem de unique e raridade.
