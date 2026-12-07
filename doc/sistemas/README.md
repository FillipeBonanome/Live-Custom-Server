# Documentação por sistema

| Arquivo | Sistema |
|---|---|
| [01-velocidade-ataque-dual-wield.md](01-velocidade-ataque-dual-wield.md) | Velocidade de ataque por fist skill e dual wield |
| [02-atributos.md](02-atributos.md) | Atributos de item/condição e `!attributes` |
| [03-regeneracao.md](03-regeneracao.md) | Regeneração por level |
| [04-bestiary.md](04-bestiary.md) | Bestiary |
| [05-monstros-epic.md](05-monstros-epic.md) | Monstros Epic |
| [06-spell-id-castforce.md](06-spell-id-castforce.md) | Spell Id, grupos/cooldowns e `doCreatureCastSpell` |
| [07-summon-teleport.md](07-summon-teleport.md) | Summon teleport |
| [08-autoloot.md](08-autoloot.md) | Autoloot |
| [09-raridade.md](09-raridade.md) | Raridade de itens |
| [10-item-sets.md](10-item-sets.md) | Item sets |
| [11-uniques.md](11-uniques.md) | Itens únicos |
| [12-encantamentos.md](12-encantamentos.md) | Encantamentos |
| [13-racas.md](13-racas.md) | Sistema de raças |
| [14-fight-mode.md](14-fight-mode.md) | `getPlayerFightMode` e callback `onChangeFightMode` |
| [15-perda-de-morte.md](15-perda-de-morte.md) | Perda de itens, experiência e skills na morte (Lua) |
| [16-daily-quests.md](16-daily-quests.md) | Contratos / Daily quests (`!daily`) |
| [17-criaturas-premiadas.md](17-criaturas-premiadas.md) | Criaturas premiadas (bônus de experiência e loot) |
| [18-prey.md](18-prey.md) | Prey (bônus temporário contra um monstro, via NPC) |
| [19-estatuas-ranking.md](19-estatuas-ranking.md) | Estátuas dos melhores jogadores de cada ranking |
| [20-tasks.md](20-tasks.md) | Tasks de matar criaturas dadas por NPC (1 por vez, progresso em azul) |
| [21-guild-levels.md](21-guild-levels.md) | Níveis de guild por doação de ouro, com bônus de atributos para os membros |
| [22-vfx.md](22-vfx.md) | Biblioteca de efeitos visuais (`VFX`): SkyFall, Rain, Lightning, Meteor, Storm etc. e o comando `/vfx` |
| [23-buffs.md](23-buffs.md) | Sistema de buffs com categorias, duração e eventos (`onActivate`, `onExpire`, `onRemove`), comando `!buffs` |
| [24-cleric.md](24-cleric.md) | Vocação Cleric (e promoção Hierophant): magias de holy com dano, cura e buffs |
| [25-necromancer.md](25-necromancer.md) | Vocação Necromancer (Lich reservado): invocações a partir de corpo e soul, magias de death e poison |
| [26-daily-login.md](26-daily-login.md) | Daily login: pilar com recompensa diária e streak |
| [27-assassin.md](27-assassin.md) | Vocação Assassin (e promoção Nightblade): dual wield, só espadas, Momentum e magias de rajada |
| [28-berserker.md](28-berserker.md) | Vocação Berserker (e promoção Warlord): armas de duas mãos com escudo, magias que custam vida, leech, Fúria e Rage |
| [34-archer.md](34-archer.md) | Vocação Archer (e promoção Ranger): só arco, encantamento elemental (fogo, veneno, gelo, raio) que muda todas as magias, reações elementais, Rain of Arrows e ricochete |
| [29-cooldowns-classes-antigas.md](29-cooldowns-classes-antigas.md) | Cooldowns individuais das magias fortes de Sorcerer, Druid, Paladin e Knight |
| [30-mass-challenge.md](30-mass-challenge.md) | Taunt em área do Elite Knight que mantém os monstros com range 1 |
| [31-nivel-dos-monstros.md](31-nivel-dos-monstros.md) | Level dos monstros calculado pela vida e pelo dano (média e burst) dos ataques |
| [32-planejamento-hunts.md](32-planejamento-hunts.md) | Proposta de hunts por nível dos monstros, incluindo os portados |
| [33-monstros-canary.md](33-monstros-canary.md) | Comparação com os monstros do Canary e port do grupo A (`Ported Monsters`) |
| [35-invasoes.md](35-invasoes.md) | Invasões a cada 2 horas pelo nível médio dos jogadores: ondas com eventos, boss com bônus para o servidor inteiro, score por dano e recompensa |
| [36-bosses.md](36-bosses.md) | IA de monstros e bosses no estilo do WoL: máquina de estados + árvore de decisão que escolhe magias do `spells.xml`, ataques telegrafados (`Telegraph`) e o Warlord Ruzad |
| [37-bosses-magias.md](37-bosses-magias.md) | Catálogo das magias dos 24 bosses de invasão (tiers I a V): o que cada uma faz, dano, cooldown, alcance, fases e como lidar |
| [38-runecarving.md](38-runecarving.md) | Runecarving: o runesmith Durnok Runebrand entalha as runas de encantamento a partir de blank runes, com respeito e missões |
| [39-deuses-e-estatuas.md](39-deuses-e-estatuas.md) | Os Onze deuses (lore) e as estátuas que dão bênçãos de 2 horas (resistência elemental, leech, magic level, skills) |
| [40-loot-dos-bosses.md](40-loot-dos-bosses.md) | Loot dos bosses de invasão: 48 uniques próprios (2 por boss) e runas de encantamento garantidas no corpo |
| [41-idiomas.md](41-idiomas.md) | Idiomas (English/Português): escolha no tutorial, `!language`, falas de NPC traduzíveis e mensagens de combate |
| [42-glifos.md](42-glifos.md) | Glifos das magias de ataque do sorcerer: pontos de bestiário, escolha A/B, troca por ouro, tudo configurável |
| [43-geomancer.md](43-geomancer.md) | Vocação Geomancer (e promoção Colossus): mago tank de pedra, gemas no slot da flecha, cristais, e a lib de tipos de ataque (`chainLightning`, `randomWalk`) |
| [44-museu.md](44-museu.md) | Salão de exposição dos uniques: gerado do zero a partir do `uniques.xml`, itens imóveis, `/museum` |
| [45-tutorial.md](45-tutorial.md) | Tutorial do primeiro login (quest de 7 passos) e comando `!help` |
| [46-progressao-loot-dailys.md](46-progressao-loot-dailys.md) | Progressão de força dos itens pelo loot dos monstros dos dailys: o que cada monstro dropa, teto dos itens base, uniques por faixa e pontos fracos |
| [47-achievements.md](47-achievements.md) | Achievements da conta (compartilhados entre os personagens): catalogo em XML, kill/level/custom, recompensas e `!achievements` |
| [48-titles.md](48-titles.md) | Títulos por personagem: desbloqueio por level/skill/kills ou script, buffs, look e troca com o King Johnny |
| [49-vocacoes-secretas.md](49-vocacoes-secretas.md) | Planejamento (não implementado) das vocações secretas: Chronomancer, Shaman, Monk, Dragon Knight, Bard, Illusionist e Blood Mage |
| [50-blood-mage.md](50-blood-mage.md) | Vocação secreta Blood Mage (e promoção Sanguinarch): caster físico que paga com vida, Sangramento, poças de sangue, Saciedade, 11 magias com glifos |
| [54-dungeons.md](54-dungeons.md) | Dungeons instanciadas com mapa gerado (árvore de salas, templates com marcadores), requisitos para liberar o boss, tiers, grupo/solo |
| [56-paladin.md](56-paladin.md) | Paladin e Royal Paladin (rework Cruzado): qualquer arma, estilos, Sacred Weapon (holy on hit), Fervor, 3 Aspectos, 10 magias novas e as antigas reescritas |
| [57-progressao-pernas.md](57-progressao-pernas.md) | Escada de força das pernas (legs) dropadas pelos monstros dos dailys, do leather legs ao golden legs, com chances e o que mudou |
| [58-progressao-elmos-armaduras.md](58-progressao-elmos-armaduras.md) | Escada de força dos elmos e armaduras dropados pelos monstros dos dailys, por faixa de level, com o que mudou e o que foi mantido |
| [59-progressao-escudos-botas.md](59-progressao-escudos-botas.md) | Escada de força dos escudos e botas dropados pelos monstros dos dailys, por faixa de level, com o que mudou |
| [60-progressao-armas.md](60-progressao-armas.md) | Escada de força das armas dropadas pelos monstros dos dailys (corpo a corpo, distância, varinhas e rods), por faixa de level, com o que mudou |
| [61-monk.md](61-monk.md) | Monk e Grandmaster (vocação secreta 27/28): mãos nuas, Combo, 3 posturas, 14 magias e 22 glifos, desbloqueio por fist fighting 50 |
| [62-armas-de-fist.md](62-armas-de-fist.md) | Armas de fist: garras e armas de artes marciais (patas, Holy Claw, Twin Hooks, Claw of the Noxious Spawn, Sais, Drachaku, Dragon Claw) só para a Monk |
| [63-bard.md](63-bard.md) | Bard e Maestro (vocação secreta 29/30): canções com pulso de dano, Tempo, 17 magias (físico, holy e death), instrumentos como armas, desbloqueio por magic level 50 |
| [64-spiritblade.md](64-spiritblade.md) | Spiritblade e Soulsworn (vocação secreta 31/32): espada com lâminas espirituais que golpeiam sozinhas, 14 magias, glifos, desbloqueio por sword fighting 60 |
| [65-calculadora-de-hunts.md](65-calculadora-de-hunts.md) | Calculadora de hunts (tools/hunt-calc): XP e gold por kill e por hora, por monstro e por hunt, para qualquer classe e level; página HTML e linha de comando |
| [66-hunts-fortes-e-fracas.md](66-hunts-fortes-e-fracas.md) | Análise das hunts mais fortes e mais fracas para o level que exigem (calculadora de hunts), hunts pedidas e spawns com respawn suspeito |
| [67-curva-de-progressao.md](67-curva-de-progressao.md) | Curva de progressão (horas por level com a melhor hunt segura), XP/h por faixa de level e hunts muito fracas |
| [68-sala-de-tp-494-374-10.md](68-sala-de-tp-494-374-10.md) | Hunts da sala de teleports em 494, 374, 10: fortes, fracas, progressão só com a sala e ajuste do loot da Stone Boys (Steel Boots do Gargoyle) |
| [69-balanceamento-de-classes.md](69-balanceamento-de-classes.md) | Quanto DPS cada classe precisa ganhar (ou perder) para chegar à média de XP/h e gold/h, com o multiplicador sugerido do SpellBalance |
| [70-cobertura-sugestoes-e-elementos.md](70-cobertura-sugestoes-e-elementos.md) | Faixas de level com poucas hunts, sugestões de hunts novas sem bosses (aba Sugestões) e dano por elemento de cada classe (aba Classes) |
| [71-arena-teste-vocacoes.md](71-arena-teste-vocacoes.md) | Conta 2/2 com um personagem "<Vocação> PVP" por vocação base (level 100, set de level 40, 100 poções, não morre e nunca é gravado) para testar as vocações |
| [72-hunter.md](72-hunter.md) | Hunter e Wildmaster (vocação secreta 33/34): 8 armadilhas, Marca da Presa e Foco, 1 pet domado com Tame (tabela `player_pets`, 548 espécies, 8 arquétipos), NPC Rorik, 24 magias, 42 glifos, desbloqueio por distance 50 |
| [73-balanceamento-ranged.md](73-balanceamento-ranged.md) | Rebalanceamento das armas de distância (arcos, bestas, spears) e da munição pela escada de level do melee; uniques de arco corrigidos |

Configurações globais ficam em `config.lua` (modelo em `config.lua.dist`). Mudanças em `config.lua` e no C++ exigem reiniciar/recompilar o servidor; XMLs e scripts Lua podem ser recarregados com os comandos de reload quando disponíveis.
