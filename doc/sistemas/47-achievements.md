# Achievements (conquistas da conta)

## O que faz
Conquistas que pertencem à **conta**: todos os personagens da conta compartilham o progresso e as conquistas já desbloqueadas. Quem desbloqueia recebe mensagem, efeito e a recompensa (uma vez por conta).

## Comandos
- `!achievements` lista as conquistas (12 por página). `!achievements 2` abre a página 2.
- `!achievements dragon killer` mostra detalhes, progresso e recompensa (aceita o nome ou o `id`).
- `!rank achievements` mostra o ranking das contas por **pontos de achievement** (top 20, com a sua posição). Cada conta aparece pelo personagem de maior level; staff não entra.
- Conquistas `hidden` aparecem como `???` até serem desbloqueadas.

## Catálogo (`data/XML/achievements.xml`)
Adicionar uma conquista é só uma linha nova:
```xml
<achievement id="dragon_killer" name="Dragon Killer" type="kill" monster="dragon" goal="50" points="5" description="Kill 50 dragons." gold="5000"/>
```
| Atributo | Significado |
|---|---|
| `id` | Único, minúsculo, até 60 caracteres. **Nunca mude depois que jogadores a tiverem** (é a chave no banco). |
| `name`, `description`, `category` | Texto mostrado ao jogador (`category` é só informativo). |
| `type` | `kill`, `level`, `skill` ou `custom` (padrão `custom`). |
| `skill` | só `skill`: `fist`, `club`, `sword`, `axe`, `distance`, `shield`, `fishing` ou `magic` (magic level). |
| `goal` | kill: nº de kills. level/skill: o level/skill. custom: progresso necessário (padrão 1). |
| `vocation` | Opcional: só vale para essa vocação base (nomes separados por `;`). A promoção conta como a base (Master Sorcerer = Sorcerer). Funciona em `kill`, `level` e `skill`. |
| `monster` | só `kill`: nomes separados por `;`. Vazio = qualquer monstro. |
| `points` | Pontos de achievement dados à conta (padrão 1: toda conquista dá ao menos 1 ponto). |
| `hidden` | `1` esconde nome e descrição até desbloquear. |
| `gold`, `exp`, `item` + `count` | Recompensa, dada uma vez por conta. |

Recarregar sem reiniciar: `/reload items`.

O catálogo inclui as conquistas de **level por vocação** (20, 50, 75, 100, 150, 200, 250, 300, 400 e 500) para as 10 vocações, de 1 a 30 pontos cada, sem recompensa em gold (só pontos).

## Tipos
- **kill**: conta toda kill de qualquer personagem da conta (summons de jogadores não contam).
- **level**: desbloqueia ao atingir o level. Também é concedida no login para quem já passou do level quando a conquista foi criada.
- **skill**: skills e magic level usam o valor real (buffs e equipamentos não contam). Checado a cada avanço e no login, então conquistas novas são concedidas retroativamente.
- **custom**: o script do evento chama a Lua (quests, bosses, museu, invasões...).

## Lua
| Função | Descrição |
|---|---|
| `doPlayerAddAchievement(cid, id)` | Desbloqueia. `false` se não existe ou já foi desbloqueada. |
| `doPlayerAddAchievementProgress(cid, id[, n])` | Soma `n` (padrão 1) ao progresso; desbloqueia ao chegar no `goal`. Retorna `true` quando desbloqueou. |
| `hasPlayerAchievement(cid, id)` | Se a conta já tem. |
| `getPlayerAchievementProgress(cid, id)` | Progresso atual. |
| `getPlayerAchievementPoints(cid)` | Pontos das conquistas desbloqueadas da conta. |
| `getAchievementRanking(cid)` | Texto do `!rank achievements`. |
| `doPlayerSendAchievements(cid, param)` | O que o `!achievements` usa. |

Exemplo (em um creaturescript de morte de boss):
```lua
doPlayerAddAchievement(cid, "first_boss")
```

## Banco de dados
Tabela `account_achievements (account_id, achievement, progress, unlocked_at, player_id)`, criada pela migração para a versão 32 (SQLite e MySQL). `player_id` é o personagem que desbloqueou.

- Desbloqueios são gravados na hora.
- O progresso parcial (kills) fica em memória e é gravado quando qualquer personagem da conta é salvo (logout e save periódico). Uma queda do servidor perde só o progresso parcial desde o último save.
- Se mexer na tabela direto no banco com o servidor ligado, o cache em memória não percebe até reiniciar.

## Código
`src/achievements.cpp/.h`. Ganchos: `creature.cpp` (kill), `player.cpp` (level, skills, magic level e login), `iologindata.cpp` (save).

## Pontos de achievement
Cada conquista soma seus `points` ao total da **conta** (`getPlayerAchievementPoints`). Esse total aparece no `!achievements` e define o `!rank achievements`.

## Vocações e raças secretas
Uma conquista pode liberar uma vocação ou uma raça que ninguém mais vê. Não há nenhuma dica no jogo: para quem não tem a conquista, o conteúdo secreto simplesmente não existe.

**Vocação secreta** (`data/XML/vocations.xml`): acrescente `secret="id_da_conquista"` na vocação base (a que tem `id == fromvoc`).
- O **Account Manager** só lista a vocação e só reconhece o nome dela quando a **conta** tem a conquista. Quem digitar o nome sem tê-la recebe a mesma resposta de "não entendi" de qualquer palavra inválida.
- `IOLoginData::createCharacter` também recusa a criação sem a conquista (trava no servidor, não só na conversa).
- Promoções da vocação secreta não precisam do atributo (só se chega a elas pela promoção).
- O id da conquista é comparado em minúsculas. Use uma conquista `custom` (ou `hidden="1"`) para que o nome nem apareça no `!achievements` antes de desbloquear.
- Com isso a vocação aparece na lista **apenas para contas que a desbloquearam**: o personagem é criado novo, já com ela (não há troca de vocação de personagem existente).

**Raça secreta** (`data/lib/200-races.lua`): na entrada de `RACES`, acrescente `achievement = "id_da_conquista"` (mais lore em `RACE_LORE`, parábola em `data/npc/scripts/tutorial.lua` e bônus/outfits como as demais).
- O **Guardian of Origins** e o **Magister Cassian Vael** só listam e só reconhecem a raça para quem tem a conquista na conta. Para os outros, falar o nome dela cai no "não entendo essas palavras" (Guardian) ou é ignorado (Cassian).
- Funções: `isRaceAvailable(cid, race)`, `getAvailableRaces(cid)` e `getRaceByName(nome, cid)` (sem `cid` devolve todas, como no `!race` de god).
- A raça não é entregue sozinha: quem a desbloqueia precisa descobri-la falando o nome com um dos dois NPCs.

Já existem 4 raças secretas (Djinn, Quara, Elemental e Ape, [13-racas.md](13-racas.md)) e 1 vocação secreta: o Blood Mage (conquista `blood_moon_pact`, ter um Necromancer e um Berserker nível 50+; [50-blood-mage.md](50-blood-mage.md)).

## Pendências / próximos passos
- Títulos por personagem (a fazer, separado deste sistema).
