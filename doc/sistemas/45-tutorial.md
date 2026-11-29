# Tutorial e `!help`

## Fluxo do primeiro login
Personagem novo (sem `firstitems`) vai ao labirinto, depois ao Guardian of Origins (idioma, lore, raça) e ao templo. A vocação já vem do account manager, então o tutorial só a **explica**.

Questlog "Tutorial" (storage `52211`, definido em `data/XML/quests.xml`):

| Passo | NPC / ação | Tópicos (em ordem natural, cada fala termina com a palavra da próxima) |
|---|---|---|
| 1 | Guardian of Origins: idioma, lore e raça | `world` > `night` > `called` > `peoples` > nome de uma raça (ele conta a parábola e pergunta `yes`/`no`) |
| 2 | Brannoc: treino e tasks | `learn` > `drill` > `task` > `points` |
| 3 | Durnok Runebrand: runas | `runes` > `enchantment` > `blank rune` > `respect` |
| 4 | Huntmaster Kael: prey, `!daily`, `!bestiary` | `advantage` abre três tópicos em qualquer ordem: `prey`, `contracts`, `bestiary` |
| 5 | Brannoc: explica a vocação do jogador | `calling` (ou `vocation`) |
| 6 | Primeira caçada: pega uma task com Brannoc e diz `reward`. Ele ensina `!autoloot` e oferece o tópico `dying` (morte e `!help`) | `reward`, `dying` |
| 7 | Rashid: compra equipamentos e ensina a lista do autoloot (`add`/`remove`/`list`/`clear`) | `trade` (`negociar`); depois `autoloot` repete a aula |
| 8 | Yasir: compra produtos de criaturas, ensina os filtros `rarity` e `unique` do autoloot e manda o jogador ao teleport em 143,52,7 (marca no mapa) | `trade`; depois `autoloot`, `rarity`, `unique`, `teleport` repetem |
| 9 | Mestre de glifos da vocação do jogador (`TUTORIAL_GLYPH_MASTERS`) | `basics` (`glyph`, `glifos`) |
| 10 | Durnok Runebrand (de novo, no subsolo abaixo do templo): runas, encantamento, raridade e itens únicos | `runes` > `enchantment` > `rarity` > `unique` |
| 11 | King Johnny: promoção e benefícios | `promotion` (`promocao`) |
| 12 | Fim: os NPCs do templo são marcados no mapa do jogador | |

**Passe de prey:** no passo 4, ao ouvir o tópico `prey`, Kael dá um passe (storage `52213`: -1 nunca, 1 com o jogador, 2 usado). Ele paga **uma** prey de força `weak` (`TUTORIAL_PREY_PASS_STRENGTH`), de qualquer monstro e bônus; as outras forças continuam custando ouro. `Prey.set(..., free)` em `data/lib/320-prey.lua` não cobra quando `free` é verdadeiro. `!resettutorial` zera o passe.

**Marcas no mapa:** ao concluir o passo 11, `doPlayerMarkTutorialNpcs` (`data/lib/201-tutorial.lua`) usa `doPlayerAddMapMark` (a marca fica no minimapa do cliente) para Brannoc, Durnok, Kael, Rashid, Yasir, King Johnny e o mestre de glifos da vocação. As posições estão em `TUTORIAL_MAP_MARKS` e `TUTORIAL_GLYPH_MASTERS` (copiadas de `Styller-spawn.xml`): se um NPC for movido no RME, atualize lá.

**Scripts:** Rashid e Yasir usam `data/npc/scripts/tutorial_shop.lua` (loja normal + gancho no `trade`); o rei usa `promotion.lua`; os 10 mestres de glifos (`glyphweaver.lua`, `glyphmaster_*.lua`) avançam o passo 9 no tópico `basics`.

**Experiência:** cada passo concluído dá experiência (`TUTORIAL_STEP_EXP`, chave = passo concluído, aplicada em `doPlayerAdvanceTutorialQuest`).

O jogador não precisa decorar palavra nenhuma: o NPC cumprimenta sugerindo o primeiro tópico e cada fala traz em `{chaves}` o que perguntar depois. A quest só avança quando **todos** os tópicos do passo foram ouvidos (controle em memória, `doPlayerTutorialHear` / `hasPlayerTutorialHeardAll` em `data/lib/201-tutorial.lua`; relogar no meio recomeça os tópicos daquele passo). Os antigos `basics` / `basico` continuam funcionando como atalho para o primeiro tópico. Em português valem os equivalentes (`aprender`, `exercicio`, `runas`, `vantagem`, `chamado`...).

Cada NPC só avança a quest a partir do passo anterior (`doPlayerAdvanceTutorialQuest`), mas a explicação pode ser ouvida de novo a qualquer hora. `!resettutorial` (access 5) recomeça tudo.

## Próxima etapa dita pelos NPCs
Quem está na quest ouve o próximo passo: o NPC fala logo depois de cumprimentar (Brannoc, Durnok e Kael) e quando o jogador diz `next` (ou `proximo`, `etapa`, `passo`). Se o próximo passo for com o próprio NPC ele diz "diga X para mim", senão diz com quem falar e o que dizer. Fora da quest ele não fala nada na saudação, e em `next` responde que o jogador não está no tutorial. O Guardian também diz o passo se o jogador falar com ele depois da raça.
Os textos ficam em `TUTORIAL_NEXT` (`data/lib/201-tutorial.lua`), com `getPlayerTutorialHint(cid, npc)` e `doNpcTutorialHintLater(npcHandler, cid, npc)`. Um passo novo precisa de uma entrada ali.

## Falas da vocação
`VOCATIONS` em `data/npc/scripts/trainer_tasks.lua`, indexado pela vocação **base** (as promovidas usam a da base). Duas falas por idioma. Para uma nova vocação, acrescente uma entrada.

## `!help`
`data/talkactions/scripts/help.lua`. `!help` lista os assuntos, `!help <assunto>` explica (aceita o nome em inglês e em português, tabela `WORDS`). Assuntos: tasks, prey, daily, bestiary, autoloot, items, enchant, glyphs, buffs, death, vocation, language. Os textos são bilíngues (`Language.text`). Para um assunto novo: entrada em `TOPICS`, na `ORDER` e em `WORDS`. O `!help` também está na mensagem de boas-vindas (`logincommands.lua`).

## Pendências
- Ainda não testado no jogo (passos 7 a 11, passe de prey e marcas no mapa incluídos).
- Lysander Lightbinder (mestre dos paladinos) não estava no mapa: foi adicionado um spawn em 132,35,7 em `Styller-spawn.xml`, confira no RME (salvar o mapa lá sobrescreve o arquivo).
- Quem já tinha terminado o tutorial (passo 7 antigo) volta a ter a quest em andamento no passo 7 (Rashid).
- Quem já tinha terminado o tutorial antigo (passo 4) volta a ter a quest em andamento.
- Fight mode e glifos por vocação a fundo ainda não têm assunto no `!help`.
