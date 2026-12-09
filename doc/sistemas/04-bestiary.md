# Bestiary

## O que faz
Conta as kills de cada monstro por jogador e libera níveis de conhecimento. Cada nível concluído dá xp extra ao matar aquele monstro.

## Comandos
- `!bestiary` explica o sistema.
- `!bestiary rotworm` mostra o progresso e o que o jogador já sabe do monstro.
- **God** (access 5 ou mais): `!bestiary <monstro>` mostra todos os valores (vida, xp, armor, defense, speed, resistências, loot e chances), mesmo sem kills. O progresso e o bônus de xp continuam os reais. Precisa recompilar.
- `!trackbestiary on/off` mostra o progresso a cada kill, ex.: `Rotworm [766/1000]`. A escolha fica salva em storage (`bestiaryTrackStorage`).

## Configuração (`config.lua`)
```lua
bestiaryKillsPerLevel = "10, 100, 500, 1000"  -- kills para cada nível
bestiaryExperiencePerLevel = 2                -- % de xp extra por nível concluído
bestiaryTrackStorage = 52000
```
Com os padrões, são 4 níveis: 100 kills de um Rotworm = nível 2 = +4% de xp nele.

## Por monstro
Todo monstro precisa do atributo `monsterId` no XML (já adicionado aos existentes). Para mudar as kills de um monstro:
```xml
<monster monsterId="44" name="Bones" bestiaryKills="5, 25, 100" ...>
```

## Lua
`doPlayerSendBestiary`, `getPlayerBestiaryKills`, `getPlayerBestiaryTracking`, `doPlayerSetBestiaryTracking`, `getMonsterBestiaryId`.

## Categorias do bestiário
Todo monstro do bestiário pertence a **uma categoria** (Undead, Demon, Dragon, Mammal, Human, Bosses, Other...), definida em `data/XML/bestiary_categories.xml`:
- `<category name="Undead" keywords="skeleton, ghoul, ..."/>`: as categorias, na ordem em que aparecem. O monstro vai para a **primeira** categoria (de cima para baixo) que tiver uma das palavras-chave como **palavra inteira** no nome ("giant spider" casa com `spider`; "elephant" não casa com `ant`).
- `<monster name="Zathroth" category="Bosses"/>`: força a categoria de um monstro (vale antes das palavras-chave).
- Quem não casa com nada vai para `Other`. O arquivo é lido ao iniciar o servidor; para corrigir a categoria de um monstro, basta uma linha `<monster .../>` nova.

No client próprio (`game_bestiary`) a lista aparece em **cards por categoria**: monstros **não descobertos** mostram a sprite como silhueta cinza, o nome `????` e não abrem detalhes; os descobertos mostram nome, nível e kills e abrem a ficha ao clicar. Dados por extended opcode 107 (`overview` e `category|Nome`); o client padrão continua com os comandos de texto.

Os títulos de categoria (`type="category"` em `titles.xml`) contam as kills de todos os monstros da categoria (ver [48-titles.md](48-titles.md)).

## Categorias grandes em páginas (opcode 107)
O servidor descarta uma string de opcode estendido acima de **8192 bytes** (`NetworkMessage::putString`), e o cliente falha com "InputMessage eof reached". A categoria **Bosses** (250 criaturas) passa disso, então o `data/creaturescripts/scripts/extendedopcode.lua` a envia em **páginas de até 7000 bytes**: a resposta é `L|Nome|página|páginas` e o módulo `game_bestiary` do cliente pede a próxima (`category|Nome|N`) até a última, montando a lista. Uma categoria que cabe numa mensagem é enviada como antes (sem número de página), então clientes antigos só quebram nas categorias grandes. **Qualquer dado novo enviado por opcode estendido deve ficar abaixo de 8192 bytes ou ser paginado.**

## Monstros do Canary
Os 259 monstros de `data/monster/Canary/` têm `monsterId` de **781 a 1039** (o `tools/monster-import/converter.py` mantém o id já gravado e dá o próximo livre aos novos). Categorias novas: **Insectoid**, **Spirit** e **Abomination**; os que nenhuma palavra-chave pegava foram atribuídos com `<monster name=... category=.../>` no fim de `bestiary_categories.xml`. Reinicie o servidor para valer.

## O que cada nível revela
| Nível de conhecimento | Informação |
|---|---|
| 1 | Vida, experiência, **nível sugerido**, armor, defense e speed |
| 2 | **Ataques** (tipo, elemento, dano mínimo e máximo, intervalo, chance, alcance) e resistências/fraquezas |
| 3 | Lista de loot |
| 4 (completo) | Chance de cada item do loot |

God (access 5+) vê tudo, sempre. Se o monstro tem menos níveis que o necessário, vale o último nível dele.
- Constantes `BESTIARY_REVEAL_*` em `src/bestiary.cpp`.
- **Nível sugerido:** o mesmo de contratos, prey e tasks (`MonsterLevels` em `data/lib/302-monsterlevels.lua`, ou a fórmula se o monstro ainda não estiver na tabela). Quem calcula é o talkaction `!bestiary`, que passa o número como 3º argumento de `doPlayerSendBestiary(cid, nome, nivelSugerido)`.
- **Ataques:** só os que têm dano no XML (`min`/`max`), com `rateMonsterAttack` aplicado. Scripts e magias nomeadas sem dano não entram. Linha do opcode 108: `B|kind|element|min|max|intervaloMs|chance|alcance` (`kind` = melee, ranged ou area); `N|nivel` traz o nível sugerido; o `V` ganhou um 5º campo (`attacksKnown`).
- O client (`modules/game_bestiary`) mostra a seção **Attacks** na ficha e o nível sugerido acima das estatísticas. Precisa recompilar o servidor e atualizar o módulo.
