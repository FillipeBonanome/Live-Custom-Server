# Hunter (vocação secreta 33/34)

> **Status: implementada (vocação, desbloqueio, 26 magias, 8 armadilhas, pets no banco, 548 espécies, NPC Rorik, 42 glifos); falta testar no servidor.** Só a sintaxe Lua e o XML foram checados, e as libs e magias foram rodadas num harness com mocks (python + lupa): tiros, marca, armadilhas, captura, pet, habilidades de todos os arquétipos, XP, banco, NPC e os 42 glifos executam sem erro. O balanceamento é uma estimativa (`SpellBalance.vocation[33] = 0.9`), não simulada. O NPC está em 149,55,6 (Styller-spawn.xml), posição escolhida pelo usuário.

## Resumo
Caçador de **armadilhas, marca e um pet**. Ganha as lutas preparando o terreno: armadilhas que disparam quando um monstro pisa, uma **Marca** que faz a presa levar mais dano (e dá **Foco** para os tiros fortes) e **um pet** domado que cresce e usa habilidades por comando.

- Vocações: **Hunter** (id 33, `secret="hunter_pact"`) e **Wildmaster** (id 34, premium, promoção; usa todas as magias).
- **Desbloqueio:** conquista oculta `hunter_pact` ("Call of the Wild") = **distance 50** com qualquer personagem da conta (vale para a conta). NPC **Huntsman Rorik** (`data/npc/Huntsman Rorik.xml`, `data/npc/scripts/rorik.lua`).
- **Poder = distance skill + ataque da arma de distância na mão** (`Archer.power`): arco, besta, lança ou arremesso. Dano = `level/5 + poder × fator`, vezes o multiplicador de classe.
- Stats (`vocations.xml`): como o Archer (vida 9, mana 18, cap 18, `manamultiplier` 1,4). Itens iniciais: os do Archer (arco + 300 flechas). Poções fortes liberadas (como o Paladin).

## Mecânicas

### Armadilhas
- Cada magia joga **2 armadilhas** em tiles **aleatórios** a até 3 sqm de você (nunca parede nem protection zone, e com linha de visão), com a animação de projétil do tipo da armadilha. Arma em **1 s**, dura **10 s**, dispara quando um **monstro** pisa (não dispara em jogadores nem em summons de amigos).
- Limite: **4** (Wildmaster **6**); passou do limite, a mais antiga some. A armadilha armada pisca a cada 1 s (visível para todos).
- Cada armadilha é uma magia que só a coloca; o efeito está em `data/lib/389-hunter-traps.lua` (`Hunter.defineTrap`).

| Armadilha | Lvl | Efeito |
|---|---|---|
| Snare Trap | 12 | segura o monstro 3 s (boss: só lentidão) + golpe pequeno (0,5-0,8) |
| Spike Trap | 16 | físico alto (1,6-2,4) + sangramento |
| Frost Trap | 24 | gelo em 1 sqm (1,0-1,5) + lentidão de 50% por 5 s |
| Fire Trap | 30 | queima o chão por 4 s (pulso por segundo, 0,6-0,9) |
| Poison Trap | 34 | nuvem de 1 sqm: golpe (0,5-0,8) + veneno de 150% em 6 s |
| Shock Trap | 38 | energia (1,4-2,0), paralisa 1,5 s e salta para 2 inimigos a 3 sqm (60%) |
| Lure Trap | 42 | todo monstro a 5 sqm é forçado a atacar o **pet** (ou você, sem pet); bosses não |
| Blast Trap | 50 | explosão de 2 sqm (2,8-4,0) e detona as armadilhas a 4 sqm que tenham inimigo a 3 sqm delas |

### Marca da Presa e Foco
- **Mark Prey**: a presa leva **+10% de dano de todos os elementos** por 15 s (resistência negativa: vale também para o pet e para a party). Uma marca por vez (Wildmaster 2).
- Acertar uma presa marcada com **Swift Shot** gera **Foco** (máx. 5). **Impaling Shot, Hail of Bolts e Kill Shot** gastam todo o Foco: +10% de dano por ponto.
- Quando a presa marcada morre: **+4% da mana máxima e 2 de Foco**.
- **Eagle Eye** (20 s): +2 sqm de alcance nas magias do Hunter, +5% de dano e +8% de crítico.

### Pets
- **Um** pet em campo. Guardados: até **100** (Hunter e Wildmaster).
- **Tame**: em monstro abaixo de **30% da vida**; chance 30% a 30% de vida, subindo até 100% perto de 0%. Não vale para boss, summon nem monstro de **level maior que o seu** (`MonsterLevels`). O primeiro pet vira o ativo.
- **Banco**: tabela `player_pets` (`id`, `player_id`, `monster`, `level`, `experience`, `active`, `revive`, `created`), criada sozinha no primeiro uso (`HunterPets.createTables`) e também em `schemas/mysql.sql` e `sqlite.sql`. Nome e habilidades vêm do Lua (nada em storage de jogador).
- **O pet é uma versão do monstro com só o ataque básico** (`data/monster/Hunter Pets/<nome>.xml`, "<Nome> Pet"), gerada por `tools/hunter-pets/generate_pets.py`: vida, visual, velocidade e resistências do original, sem loot, sem experiência, sem magias. O ataque básico é um script (`hunter/pet bite.lua`), então **todo o dano do pet vem do dono** (level, poder e nível do pet).
  - Mordida (2 s): `(level/5 + poder×0,22 + nível do pet×1,0) × (0,8 + nível do monstro/150, máx. 1,4) × balanceamento`, ±15%, no elemento do arquétipo.
  - Vida: `vida do monstro × (0,6 + 0,04×nível) + 20×nível`.
  - Dá para trocar a lista de espécies rodando o script de novo (reescreve `data/lib/389-hunter-species.lua` e o bloco "HUNTER PETS" do `monsters.xml`). Hoje: 548 espécies (bosses, vida ≥ 20000 e monstros sem experiência ficam fora).
- **Nível 1 a 50**, nunca acima do nível do dono. Ganha **30% da experiência** do monstro que morre enquanto o pet o ataca (até 6 s depois da última mordida). XP do nível L para L+1 = `20 × L²`. O XP vai para o banco ao subir de nível, a cada 30 s se mudou, ao sumir o pet e quando o dono sai.
- **Habilidades** (Pet Skill 1, 2, 3; do pet nível 1, 20 e 40), por **arquétipo** da espécie (palavras-chave do nome, depois ataques e raça):

| Arquétipo | Skill 1 | Skill 2 (nível 20) | Skill 3 (nível 40) |
|---|---|---|---|
| Beast | Savage Bite (sangra) | Roar (provoca + escudo) | Rending Charge |
| Fire | Flame Breath (queima) | Ember Aura | Inferno Burst |
| Ice | Frost Breath (lentidão) | Frozen Hide (escudo) | Blizzard |
| Earth | Venom Spit (veneno) | Web (prende) | Toxic Nest |
| Energy | Discharge (lentidão) | Static Field | Chain Bolt |
| Death | Life Drain (cura você) | Necrotic Touch (maldição) | Terror Aura |
| Holy | Healing Light (cura você e o pet) | Blinding Light | Sacred Ward |
| Winged | Swoop | Gale | Dive |

  O dano da habilidade é seu: `poder × fatores × (0,8 + 0,012 × nível do pet) × 0,75` (`HunterPets.abilityScale`).
- **Morte**: o pet que cai **desmaia por 5 min** (`revive`) ou até o NPC reviver por ouro (150 de gold × nível do pet). Se o **dono** morre, o pet some e também desmaia.
- **Call Pet**: invoca o pet ativo; se está longe vem para o seu lado; se está colado, é mandado embora (e salvo). O pet também volta sozinho se ficar a mais de 12 sqm ou em outro andar (dungeons). O pet **não volta sozinho no login**: use Call Pet.
- **Pet: Attack / Pet: Heel**: ataca a presa marcada, o seu alvo ou o inimigo mais próximo / fica passivo (sem mordida).

### Estado e loop
O estado (marcas, foco, armadilhas, pet) fica no Lua dos **spells** (outro estado Lua não enxerga, como no Bard). O loop de 0,5 s (`Hunter.loop`) é uma cadeia de `addEvent` iniciada pelas magias e que **para sozinha** quando não há armadilha, marca nem pet.

## NPC Huntsman Rorik
Explica a vocação e o desbloqueio, é o **mestre dos glifos** e o **guardião dos pets**: `pets` (lista numerada), número (escolhe), `activate` (torna ativo), `release` (solta, com confirmação) e `revive` (acorda um pet desmaiado por ouro). Trocar o ativo ou soltar o ativo exige o pet **fora de campo** (Call Pet). Só Hunter/Wildmaster (e staff) usam os pets.

## Magias (ids 382-407, sem `needlearn`)
O Hunter tem duas curas próprias (só em si mesmo), mais fracas que a do Archer (2,0-2,8) de propósito.
| Id | Magia | Palavras | Lvl | Mana | Efeito |
|---|---|---|---|---|---|
| 382 | Swift Shot | `exori vena` | 8 | 10 | tiro em 1 alvo (7 sqm), 0,9-1,3; gera Foco na presa marcada |
| 383 | Mark Prey | `utevo nota` | 10 | 25 | marca a presa 15 s |
| 384 | Snare Trap | `exeta laqueus` | 12 | 30 | armadilha |
| 385 | Tame | `exeta domus` | 12 | 60 | doma o monstro (6 sqm) |
| 386 | Call Pet | `utevo bestia` | 12 | 30 | invoca / traz / dispensa o pet |
| 387 | Pet Attack | `exeta impetus` | 12 | 10 | o pet ataca |
| 388 | Pet Heel | `utani sequi` | 12 | 5 | o pet fica passivo |
| 389 | Eagle Eye | `utito aquila` | 14 | 50 | +2 sqm de alcance, +5% dano, +8% crítico, 20 s |
| 390 | Spike Trap | `exeta spina` | 16 | 40 | armadilha |
| 391 | Pet Skill 1 | `exori bestia` | 16 | 40 | habilidade 1 do pet |
| 392 | Pet Heal | `exura bestia` | 20 | 60 | cura 60% da vida do pet |
| 393 | Impaling Shot | `exori venabulum` | 20 | 70 | linha de 6 sqm, 1,0-1,6 em cada; gasta Foco |
| 394 | Frost Trap | `exeta glacies` | 24 | 60 | armadilha |
| 395 | Hail of Bolts | `exevo mas venabulum` | 26 | 110 | área de 2 sqm no alvo, 1,2-1,8; gasta Foco |
| 396 | Pet Skill 2 | `exori mas bestia` | 28 | 80 | habilidade 2 do pet |
| 397 | Fire Trap | `exeta ignis` | 30 | 80 | armadilha |
| 398 | Poison Trap | `exeta venenum` | 34 | 90 | armadilha |
| 399 | Pack Tactics | `utamo grex` | 36 | 100 | você e o pet levam 20% menos dano, 8 s |
| 400 | Shock Trap | `exeta fulgur` | 38 | 100 | armadilha |
| 401 | Kill Shot | `exori occido` | 40 | 130 | 2,2-3,2, dobra abaixo de 30% da vida; gasta Foco |
| 402 | Lure Trap | `exeta esca` | 42 | 80 | armadilha |
| 403 | Pet Skill 3 | `exevo mas bestia` | 45 | 150 | habilidade 3 do pet |
| 404 | Wild Bond | `utito vinculum` | 48 | 150 | +20% de dano e haste para você e o pet, 8 s |
| 405 | Blast Trap | `exeta bomba` | 50 | 180 | armadilha |
| 406 | Field Dressing | `exura vena` | 9 | 35 | cura você: level/5 + poder × 0,9-1,3, CD 1 s |
| 407 | Healing Salve | `exura gran vena` | 28 | 90 | cura você: level/5 + poder × 1,6-2,2, CD 1 s |

## Glifos
42 glifos (A/B) em 21 magias (todas, menos Call Pet, Pet Attack e Pet Heel), chaves `hunter/<magia>` em `data/lib/403-glyphs.lua`. Exemplos: Swift Shot (tiro gêmeo / marca), Mark Prey (mais longa / mais forte), armadilhas (área, duração, veneno, sangramento, saltos...), habilidades do pet (+25% de força / eco / vampirismo), Kill Shot (execução em 45% / mana ao matar).

## Arquivos
- Libs: `data/lib/388-hunter.lua` (poder, marca, Foco, armadilhas, loop), `389-hunter-traps.lua` (efeito de cada armadilha), `389-hunter-pets.lua` (banco, captura, pet, arquétipos, comandos), `389-hunter-species.lua` (**gerado**).
- Magias: `data/spells/scripts/hunter/*` (+ `pet bite.lua`, o ataque básico dos pets).
- Pets: `data/monster/Hunter Pets/` (548 arquivos, **gerados**) e o bloco "HUNTER PETS" no fim de `data/monster/monsters.xml`; gerador `tools/hunter-pets/generate_pets.py`.
- Registro: `vocations.xml`, `achievements.xml`, `031-vocations.lua` (`isHunter`), `firstitems.lua`, `potions.lua`, `402-spell-balance.lua`, `404-spell-info.lua`, `403-glyphs.lua`, `vocation.lua` (!vocations), `414-pvp-test.lua`, `schemas/*.sql`.

## Balanceamento (2026-12-06)
Simulado no artifact "Dano das Classes" (https://claude.ai/artifact/QmCdYdt1wpUXtUS9B1ryUp), com a rotação gulosa de 180 s e mana infinita das outras classes. Entram os tiros, as armadilhas (2 por lançamento, 75% disparam), as Pet Skills, a mordida do pet (pet no nível 50 ou no do dono) e a Marca (+10%; uma marca, duas no Wildmaster). O Foco entra como +25% nos tiros fortes. Ficam de fora a execução do Kill Shot, lentidões e prisões, a Lure Trap, as curas, o Pack Tactics e o Wild Bond.

- Primeira estimativa (`SpellBalance.vocation[33] = 0,9`, sem outros ajustes): **810 de DPS em 1 alvo e 2142 em 5 no nível 100**, quase o triplo do Archer (283 e 734), porque o Hunter lança magias de três grupos ao mesmo tempo (ataque, armadilhas e pet).
- Ajustes: `SpellBalance.vocation[33] = 0,42`, dano das armadilhas ×0,7 (`Hunter.trapDamage`), Pet Skills ×0,75 (`HunterPets.abilityScale`) e mordida do pet 0,22 × poder + 1,0 por nível do pet (era 0,30 e 1,5).
- Resultado no nível 100: **295 / 580 / 764 de DPS em 1 / 3 / 5 alvos** (Archer 283 / 530 / 734, Sorcerer 232 / 696 / 1046, Assassin 372 / 622 / 921). Nível 60: 202 em 1 alvo e 515 em 5. Nível 150: 398 e 1041. Nível 250: 451 e 1183. Mana: cerca de 100 por segundo (Archer 92, Sorcerer 108).
- É o teto de uma rotação perfeita. No jogo as armadilhas dependem de o monstro pisar nelas e o pet depende de estar vivo e perto, então o valor real fica abaixo.

## Pendências
- Testar no servidor (nenhuma linha rodou no jogo). Pontos mais prováveis de dar problema: `doMonsterSetName` nos pets, `doCreateMonster` dos "<Nome> Pet" e o loop do spell.
- Rever o balanceamento depois de testar no servidor (principalmente quanto das armadilhas dispara de fato).
- Arena de teste (doc 71): criar o personagem "Hunter PVP" (a definição já está em `414-pvp-test.lua`).
- Se uma espécie nova for adicionada ao `monsters.xml`, rodar o gerador de novo.
