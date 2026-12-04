# Títulos (por personagem)

## O que faz
Cada **personagem** desbloqueia títulos pelo próprio progresso (level, skills, kills) ou por scripts. O personagem usa **um título por vez**: ele dá bônus (buffs) e aparece quando alguém dá look no jogador (`... Title: Dragon Slayer.`). É independente das conquistas, que são da conta: um personagem novo precisa conquistar tudo de novo.

## Como o jogador usa
- **King Johnny** (templo): fale `hi` e depois
  - `titles`: lista os seus títulos numerados, com o bônus de cada um;
  - `title 3` (número) ou `title dragon slayer` (nome): passa a usar o título;
  - `remove title`: tira o título.
  - Em português: `titulos`, `titulo 3`, `remover titulo`.
- `!titles [página]`: lista todos os títulos, mostrando os que o personagem tem, o requisito e o bônus dos que faltam (hidden aparece como `???`).
- Títulos novos são concedidos na hora, quando o requisito é cumprido, e no **login** (quem já passou do level/skill/kills ganha no login, em uma mensagem só).

## Catálogo (`data/XML/titles.xml`)
```xml
<title id="dragon_slayer" name="Dragon Slayer" type="kill" monster="Dragon" goal="500" buff="melee:2;criticalchance:1"/>
```
| Atributo | Significado |
|---|---|
| `id` | Único, minúsculo, até 60 caracteres. **Não mude depois que houver jogadores com ele** (é a chave no banco). |
| `name` | Nome mostrado. |
| `type` | `level`, `skill`, `kill` ou `custom` (padrão `custom`). |
| `goal` | level/skill: o level. kill: nº de kills. |
| `skill` | só `skill`: `fist`, `club`, `sword`, `axe`, `distance`, `shield`, `fishing` ou `magic`. Usa o valor real (buffs não contam). |
| `monster` | só `kill`: nome do monstro (precisa ter `monsterId`, ou seja, estar no bestiary). Conta as kills do bestiary **do personagem**, então kills antigas valem. |
| `buff` | Bônus do título: `chave:valor;chave:valor`. |
| `description` | Texto do requisito no `!titles` (use em `custom`). |
| `hidden` | `1` mostra `???` até desbloquear. |

Chaves de buff (valor fixo, ou **%** onde indicado): `melee fist club sword axe distance shield fishing maxhealth maxmana soul magic armor defense soulamount`, e em %: `armorpercent defensepercent lifeleech manaleech experience loot dodge criticalchance criticaldamage cooldownreduction ampphysical ampenergy ampearth ampfire ampice ampholy ampdeath ampdrown`. O bônus não depende de vocação.

Recarregar sem reiniciar: `/reload items`. O jogador online não recebe o buff novo até relogar ou trocar de título.

## Lista completa dos títulos

Total: **90 títulos** (9 de level, 9 de skill, 42 de kills, 24 de bosses e 6 de coleção). Os bônus são de quem está **usando** o título.

### Level
| Título | Como conseguir | Bônus |
|---|---|---|
| Apprentice | Chegar ao level 20 | +1% dodge |
| Seasoned | Chegar ao level 50 | +50 vida máxima |
| Wanderer | Chegar ao level 75 | +50 vida máxima, +50 mana máxima |
| Veteran | Chegar ao level 100 | +100 vida máxima, +100 mana máxima |
| Elite | Chegar ao level 150 | +1% experiência, +150 vida máxima |
| Champion | Chegar ao level 200 | +2% experiência, +1% chance de crítico |
| Legend | Chegar ao level 300 | +3% experiência, +2% chance de crítico, +300 vida máxima |
| Hero of the Realm | Chegar ao level 400 | +4% experiência, +3% chance de crítico, +5% dano crítico |
| Mythic | Chegar ao level 500 | +5% experiência, +4% chance de crítico, +10% dano crítico, +500 vida máxima |

### Skills e magic level
Usam o valor real da skill (buffs e equipamentos não contam).

| Título | Como conseguir | Bônus |
|---|---|---|
| Iron Fist | Chegar a fist fighting 60 | +2 fist fighting |
| Crusher | Chegar a club fighting 60 | +2 club fighting |
| Swordmaster | Chegar a sword fighting 60 | +2 sword fighting |
| Axe Master | Chegar a axe fighting 60 | +2 axe fighting |
| Sharpshooter | Chegar a distance fighting 60 | +2 distance fighting |
| Unbreakable | Chegar a shielding 60 | +3 shielding |
| Angler | Chegar a fishing 30 | +3 fishing |
| Apprentice of the Arcane | Chegar a magic level 20 | +1 magic level |
| Archmage | Chegar a magic level 60 | +2 magic level, +100 mana máxima |

### Kills
Contam as kills de **cada personagem** no bestiary, inclusive as de antes de o título existir.

| Título | Como conseguir | Bônus |
|---|---|---|
| Rotworm Bane | Matar 1000 Rotworm (kills do bestiary do personagem) | +40 vida máxima |
| Troll Hunter | Matar 1000 Troll (kills do bestiary do personagem) | +2% loot |
| Cyclops Breaker | Matar 500 Cyclops (kills do bestiary do personagem) | +2 shielding |
| Minotaur Bane | Matar 500 Minotaur (kills do bestiary do personagem) | +1 armor |
| Ghoul Reaper | Matar 500 Ghoul (kills do bestiary do personagem) | +1% life leech |
| Spider Crusher | Matar 300 Giant Spider (kills do bestiary do personagem) | +1 defense |
| Wyvern Hunter | Matar 300 Wyvern (kills do bestiary do personagem) | +2 distance fighting |
| Hydra Slayer | Matar 300 Hydra (kills do bestiary do personagem) | +2% dodge |
| Behemoth Slayer | Matar 300 Behemoth (kills do bestiary do personagem) | +200 vida máxima |
| Dragon Slayer | Matar 500 Dragon (kills do bestiary do personagem) | +2 melee skills, +1% chance de crítico |
| Dragon Lord Slayer | Matar 500 Dragon Lord (kills do bestiary do personagem) | +3 melee skills, +150 vida máxima |
| Demon Hunter | Matar 500 Demon (kills do bestiary do personagem) | +1 magic level, +2% chance de crítico |
| Orc Breaker | Matar 1000 Orc Berserker (kills do bestiary do personagem) | +1 club fighting |
| Gargoyle Smasher | Matar 500 Gargoyle (kills do bestiary do personagem) | +1 armor |
| Frost Giant Slayer | Matar 500 Frost Giant (kills do bestiary do personagem) | +2% dano de gelo |
| Arcanist Hunter | Matar 500 Elf Arcanist (kills do bestiary do personagem) | +60 mana máxima |
| Vampire Hunter | Matar 500 Vampire (kills do bestiary do personagem) | +80 vida máxima, +1% dodge |
| Bonebreaker | Matar 500 Bonebeast (kills do bestiary do personagem) | +1 club fighting, +50 vida máxima |
| Lich Bane | Matar 500 Lich (kills do bestiary do personagem) | +1 magic level |
| Banshee Silencer | Matar 500 Banshee (kills do bestiary do personagem) | +100 mana máxima |
| Eye Gouger | Matar 500 Elder Bonelord (kills do bestiary do personagem) | +2 distance fighting |
| Golem Breaker | Matar 500 Stone Golem (kills do bestiary do personagem) | +1 armor, +60 vida máxima |
| Flame Quencher | Matar 500 Fire Elemental (kills do bestiary do personagem) | +2% dano de gelo |
| Werewolf Hunter | Matar 500 Werewolf (kills do bestiary do personagem) | +2% dodge |
| Wyrm Slayer | Matar 300 Wyrm (kills do bestiary do personagem) | +1 melee skills, +100 vida máxima |
| Golem Wrecker | Matar 300 War Golem (kills do bestiary do personagem) | +2 armor |
| Hellhound Tamer | Matar 300 Hellhound (kills do bestiary do personagem) | +1 defense, +100 vida máxima |
| Frost Dragon Slayer | Matar 300 Frost Dragon (kills do bestiary do personagem) | +3% dano de gelo, +100 vida máxima |
| Serpent Slayer | Matar 300 Serpent Spawn (kills do bestiary do personagem) | +3% dano de terra |
| Nightmare Slayer | Matar 300 Nightmare (kills do bestiary do personagem) | +3% dano de morte |
| Crypt Cleanser | Matar 300 Crypt Warrior (kills do bestiary do personagem) | +2 armor, +100 vida máxima |
| Sea Serpent Hunter | Matar 200 Sea Serpent (kills do bestiary do personagem) | +3% dano de afogamento |
| Hellspawn Purger | Matar 200 Hellspawn (kills do bestiary do personagem) | +3% dano sagrado |
| Destroyer Slayer | Matar 200 Destroyer (kills do bestiary do personagem) | +2 melee skills |
| Defiler Purger | Matar 200 Defiler (kills do bestiary do personagem) | +3% dano de terra, +100 vida máxima |
| Fury Tamer | Matar 200 Fury (kills do bestiary do personagem) | +3% dano de fogo |
| Reaper's Bane | Matar 200 Grim Reaper (kills do bestiary do personagem) | +3% dano de morte, +1% dodge |
| Ghastly Slayer | Matar 200 Ghastly Dragon (kills do bestiary do personagem) | +3% dano de morte, +150 vida máxima |
| Undead Dragon Slayer | Matar 200 Undead Dragon (kills do bestiary do personagem) | +4% dano sagrado, +200 vida máxima |
| Gorgon's Bane | Matar 100 Medusa (kills do bestiary do personagem) | +1 magic level, +2% dodge |
| Fate Breaker | Matar 100 Hand Of Cursed Fate (kills do bestiary do personagem) | +2% chance de crítico |
| Juggernaut Breaker | Matar 100 Juggernaut (kills do bestiary do personagem) | +3 melee skills, +200 vida máxima, +1% chance de crítico |

### Bosses de invasão
Ganho ao matar o boss de uma invasão causando pelo menos 2% da vida dele (`BossTitles.minDamagePercent` em `data/lib/407-boss-titles.lua`), então não basta um golpe. Quem participou da luta ganha, mesmo sem dar o último hit.

| Título | Como conseguir | Bônus |
|---|---|---|
| Bane of Chief Grumbak | Derrotar Chief Grumbak (boss de invasão tier 1) causando pelo menos 2% da vida dele | +3% dano de gelo, +100 vida máxima |
| Bane of Fenrak Moonfang | Derrotar Fenrak Moonfang (boss de invasão tier 1) causando pelo menos 2% da vida dele | +3% dano físico, +100 vida máxima |
| Bane of Queen Silkara | Derrotar Queen Silkara (boss de invasão tier 1) causando pelo menos 2% da vida dele | +3% dano de terra, +100 vida máxima |
| Bane of Warlord Ruzad | Derrotar Warlord Ruzad (boss de invasão tier 1) causando pelo menos 2% da vida dele | +3% dano físico, +100 vida máxima |
| Bane of Captain Blackreef | Derrotar Captain Blackreef (boss de invasão tier 2) causando pelo menos 2% da vida dele | +4% dano de fogo, +150 vida máxima, +1% dodge |
| Bane of Empress Aethra | Derrotar Empress Aethra (boss de invasão tier 2) causando pelo menos 2% da vida dele | +4% dano físico, +150 vida máxima, +1% dodge |
| Bane of Forgemaster Brokk | Derrotar Forgemaster Brokk (boss de invasão tier 2) causando pelo menos 2% da vida dele | +4% dano físico, +150 vida máxima, +1% dodge |
| Bane of Hexlord Mokthar | Derrotar Hexlord Mokthar (boss de invasão tier 2) causando pelo menos 2% da vida dele | +4% dano de energia, +150 vida máxima, +1% dodge |
| Bane of Hierarch Ssurrak | Derrotar Hierarch Ssurrak (boss de invasão tier 2) causando pelo menos 2% da vida dele | +4% dano de terra, +150 vida máxima, +1% dodge |
| Bane of Titan Korg | Derrotar Titan Korg (boss de invasão tier 2) causando pelo menos 2% da vida dele | +4% dano físico, +150 vida máxima, +1% dodge |
| Bane of Vizier Khalzar | Derrotar Vizier Khalzar (boss de invasão tier 2) causando pelo menos 2% da vida dele | +4% dano de energia, +150 vida máxima, +1% dodge |
| Bane of Glaciarch Vorthrax | Derrotar Glaciarch Vorthrax (boss de invasão tier 3) causando pelo menos 2% da vida dele | +5% dano de gelo, +250 vida máxima, +1% chance de crítico |
| Bane of Iron Overseer Kragmor | Derrotar Iron Overseer Kragmor (boss de invasão tier 3) causando pelo menos 2% da vida dele | +5% dano de energia, +250 vida máxima, +1% chance de crítico |
| Bane of Necrarch Mortheus | Derrotar Necrarch Mortheus (boss de invasão tier 3) causando pelo menos 2% da vida dele | +5% dano de morte, +250 vida máxima, +1% chance de crítico |
| Bane of Nightmare Weaver Syrelith | Derrotar Nightmare Weaver Syrelith (boss de invasão tier 3) causando pelo menos 2% da vida dele | +5% dano de morte, +250 vida máxima, +1% chance de crítico |
| Bane of Pyrothane the Cinderlord | Derrotar Pyrothane the Cinderlord (boss de invasão tier 3) causando pelo menos 2% da vida dele | +5% dano de fogo, +250 vida máxima, +1% chance de crítico |
| Bane of Countess Sanguessa | Derrotar Countess Sanguessa (boss de invasão tier 4) causando pelo menos 2% da vida dele | +7% dano de morte, +400 vida máxima, +2% chance de crítico, +1% experiência |
| Bane of Forgelord Vexmar | Derrotar Forgelord Vexmar (boss de invasão tier 4) causando pelo menos 2% da vida dele | +7% dano de terra, +400 vida máxima, +2% chance de crítico, +1% experiência |
| Bane of Matriarch Ignaria | Derrotar Matriarch Ignaria (boss de invasão tier 4) causando pelo menos 2% da vida dele | +7% dano de fogo, +400 vida máxima, +2% chance de crítico, +1% experiência |
| Bane of Warlord Zhardakkan | Derrotar Warlord Zhardakkan (boss de invasão tier 4) causando pelo menos 2% da vida dele | +7% dano de fogo, +400 vida máxima, +2% chance de crítico, +1% experiência |
| Bane of Wyrmlord Azhrakar | Derrotar Wyrmlord Azhrakar (boss de invasão tier 4) causando pelo menos 2% da vida dele | +7% dano de morte, +400 vida máxima, +2% chance de crítico, +1% experiência |
| Bane of Archfiend Zulkarath | Derrotar Archfiend Zulkarath (boss de invasão tier 5) causando pelo menos 2% da vida dele | +10% dano de fogo, +700 vida máxima, +3% chance de crítico, +5% dano crítico, +2% experiência |
| Bane of Deathwyrm Nekhrazul | Derrotar Deathwyrm Nekhrazul (boss de invasão tier 5) causando pelo menos 2% da vida dele | +10% dano de morte, +700 vida máxima, +3% chance de crítico, +5% dano crítico, +2% experiência |
| Bane of Hellforged Overlord Malgorath | Derrotar Hellforged Overlord Malgorath (boss de invasão tier 5) causando pelo menos 2% da vida dele | +10% dano de energia, +700 vida máxima, +3% chance de crítico, +5% dano crítico, +2% experiência |

### Coleções de boss
Concedidas automaticamente quando o personagem completa os títulos de boss do tier.

| Título | Como conseguir | Bônus |
|---|---|---|
| Warband Breaker | Ter os 4 títulos de boss do tier 1 | +200 vida máxima, +1% experiência |
| Siege Breaker | Ter os 7 títulos de boss do tier 2 | +300 vida máxima, +2% dodge, +1% experiência |
| Calamity Breaker | Ter os 5 títulos de boss do tier 3 | +500 vida máxima, +2% chance de crítico, +2% experiência |
| Legion Breaker | Ter os 5 títulos de boss do tier 4 | +800 vida máxima, +3% chance de crítico, +2% experiência, +5% dano crítico |
| Hellbreaker | Ter os 3 títulos de boss do tier 5 | +1200 vida máxima, +4% chance de crítico, +10% dano crítico, +3% experiência |
| Bane of Invasions | Ter todos os 24 títulos de boss (escondido até desbloquear) | +1500 vida máxima, +5% experiência, +5% chance de crítico, +15% dano crítico, +3% redução de cooldown |

## Como o buff funciona
O título equipado vira uma `CONDITION_ATTRIBUTES` permanente (subid `8300`), recriada no login e ao trocar de título. Soma com buffs de comida, itens e raças. É a mesma condição dos outros atributos, então aparece no `!attributes`.

## Lua
| Função | Descrição |
|---|---|
| `doPlayerAddTitle(cid, id)` | Desbloqueia o título para o personagem (`true` se era novo). Use em `custom`: bosses, quests, eventos. |
| `hasPlayerTitle(cid, id)` | Se o personagem tem. |
| `getPlayerTitle(cid)` | Id do título em uso (`""` se nenhum). |
| `doPlayerSetTitle(cid, param)` | Usa o título (número, nome ou id; `""` remove). Retorna o nome, `""` se removeu ou `false` se o jogador não o tem. |
| `getPlayerTitlesText(cid)` | `[1] Nome (bônus), [2] ...` |
| `doPlayerSendTitles(cid, param)` | O que o `!titles` usa. |

## Banco de dados
Tabela `player_titles (player_id, title_id, unlocked_at, equipped)`, criada pela migração para a versão 33 (SQLite e MySQL). É salva junto com o personagem.

## Código
`src/titles.cpp/.h`. Ganchos: `player.cpp` (login, level, skills, look), `creature.cpp` (kills), `iologindata.cpp` (load/save). NPC: `data/npc/scripts/king_johnny.lua` (copia a promoção do `promotion.lua` e acrescenta os títulos).

Títulos de boss: `data/lib/407-boss-titles.lua` + evento `BossTitleKill` (`data/creaturescripts/scripts/boss_title_kill.lua`, registrado no `login.lua` e no `creaturescripts.xml`). Para dar título a um novo boss, crie o título `custom` no XML e acrescente o nome do boss em `BossTitles.bosses`.

## Títulos por categoria do bestiário
`type="category"` no `titles.xml`: `<title id="category_undead_1" name="Grave Warden" type="category" category="Undead" goal="100" buff="ampholy:2"/>`. Conta as kills **do personagem** (do bestiário) em todos os monstros da categoria (`data/XML/bestiary_categories.xml`). São 3 títulos por categoria (100, 500 e 2000 kills; 50, 200 e 750 nas categorias pequenas: Lycanthrope, Slime, Plant, Extra Dimensional e Bosses), todos na categoria **Bestiary** da janela de títulos do client. Concedidos na hora e no login, como os de kill.
