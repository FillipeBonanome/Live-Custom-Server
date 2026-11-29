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
