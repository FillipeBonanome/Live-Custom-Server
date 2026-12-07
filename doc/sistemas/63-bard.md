# Bard (vocação secreta 29/30)

> **Status: implementada (vocação, desbloqueio, NPC, lib, 17 magias e 24 glifos, instrumentos como armas); falta o NPC no mapa e o teste no servidor.** Só a sintaxe Lua e o XML foram checados (não existe `lua` na máquina). O balanceamento foi simulado no artifact "Dano das Classes".

## Resumo
Suporte de **canções** que também causa dano. Ele mantém **uma canção** ligada (o Maestro, duas); ela fortalece o grupo, **fere os inimigos** com pulsos e acumula **Tempo**, que deixa as magias dele mais fortes. Dano em **físico, holy e death**. O instrumento (flauta, lira, alaúde, trompa...) é a varinha dele.

- Vocações: **Bard** (id 29, `secret="bard_pact"`) e **Maestro** (id 30, premium, promoção; usa todas as magias).
- Stats (`vocations.xml`): os de mage (vida 6, mana 26, cap 10, `manamultiplier` 1,1). Poder = **magic level**.
- **Desbloqueio:** conquista oculta `bard_pact` ("Song of the Arcane") = **magic level 50** com qualquer personagem da conta (tipo `skill` das conquistas); vale para a conta. NPC **Maestro Lysandre** (`data/npc/Maestro Lysandre.xml`, `data/npc/scripts/lysandre.lua`) explica a vocação e é o mestre dos glifos.
- Itens iniciais: wooden flute (e o resto como a Hydromancer). Poções de mana (força e grande) liberadas.

## Mecânica: canção + Tempo
- **Canção:** lançar liga, lançar de novo desliga. Custa **6 de mana por segundo** (3 a mais pela segunda canção do Maestro) e desliga sozinha se faltar mana ou se o Bard morrer.
- **Dom (buff):** o Bard e os membros da **party** em **5 sqm** (Maestro: 6) recebem o efeito, renovado a cada segundo (quem sai do raio perde em 3 s). Sem ninguém por perto, o Bard recebe **150%**.
- **Pulso:** a cada 2 s, todo inimigo no raio leva um golpe do tipo da canção (`level/5 + ML × 0,25 a 0,35`, vezes o balanceamento e o Tempo). É a fonte de dano em área do Bard sozinho.
- **Tempo:** 1 ponto por segundo de canção (máx. 10, Maestro 12). Cada ponto deixa os pulsos e as Estrofes 3% mais fortes. Parar a canção (ou trocar a primeira) zera. O buff "Tempo" aparece no `!buffs`.
- **Requiem:** por 8 s o dom e o pulso das canções valem o dobro.

| Canção | Dom (aliados e você) | Pulso nos inimigos |
|---|---|---|
| War March | +10% de dano e +5% de chance crítica | físico |
| Lullaby | regenera vida (`level/20 + ML × 0,25` por s) e mana (`level/50 + ML × 0,04`) | holy |
| Ballad of Iron | 10% de resistência a todo elemento | físico, metade da força |
| Dissonant Chant | inimigos: -10% de velocidade e 10% mais dano de todo elemento (monstros) | death |

Bosses são imunes a lentidão e a exaustão do Bard (o dano vale).

## Magias (ids 343-359, sem `needlearn`)
| Id | Magia | Palavras | Lvl | Mana | Efeito |
|---|---|---|---|---|---|
| 343 | Discordant Note | `exori son` | 8 | 10 | Estrofe: físico em 1 alvo (4 sqm), 0,9-1,3. +1 Tempo extra com canção. A spam |
| 348 | Soothing Verse | `exura son` | 10 | 25 | Cura leve em aliado (5 sqm) ou em você, 1,2-1,8 |
| 344 | War March | `utito son` | 12 | 20 | Canção |
| 345 | Radiant Hymn | `exori san son` | 16 | 25 | Estrofe: holy em 1 alvo, 1,0-1,5 |
| 346 | Lullaby | `utura son` | 18 | 30 | Canção |
| 347 | Dirge | `exori mort son` | 22 | 30 | Estrofe: death em 1 alvo, 1,0-1,5, +40% em 4 s |
| 349 | Resonance | `exevo son` | 26 | 50 | Estrofe: cone físico 3x3, 1,0-1,5 |
| 350 | Ballad of Iron | `utamo son` | 28 | 30 | Canção |
| 351 | Rally | `exana son` | 30 | 50 | Limpa condições ruins e dá 15% de resistência por 4 s (aliado ou você) |
| 352 | Choir of Light | `exevo san son` | 34 | 70 | Estrofe: holy ao redor (2 sqm), 1,0-1,5 |
| 353 | Dissonant Chant | `utana son` | 36 | 30 | Canção |
| 354 | Quickstep | `utani hur son` | 38 | 60 | Haste de 4 s em você e na party |
| 374 | Grand Verse | `exura gran son` | 40 | 90 | Cura forte em aliado (5 sqm) ou em você, 4,5-5,5 (perto do exura gran), cooldown 1 s; os mesmos 2 glifos do Soothing Verse |
| 355 | Funeral March | `exevo mort son` | 42 | 90 | Estrofe: death ao redor (2 sqm), 1,0-1,5, lentidão 20% por 3 s |
| 356 | Silencing Chord | `exana mort son` | 46 | 80 | Jogador: bloqueia attack e special por 4 s; monstro: lentidão 50% |
| 357 | Encore | `utevo son` | 50 | 40 | Repete a última Estrofe de alvo único (até 20 s antes) com 60% do efeito |
| 358 | Crescendo | `exevo gran son` | 55 | 120 | Gasta o Tempo: pulso de 3 sqm do tipo da canção, 0,8-1,2, +20% por ponto; cura 50% do dano nos aliados |
| 359 | Requiem | `exevo gran mas son` | 80 | 250 | 8 s com o dom e o pulso das canções em dobro |

Dano das Estrofes: `level/5 + magic level × fator`. Curas sem balanceamento. Os fatores são os da tabela (min-max).

## Instrumentos (armas)
São varinhas físicas (`weaponType wand`, `shootType holy`, alcance 4) e dão ML nos de cima. Ladder: wooden flute 2374 (ataque 10, level 1) · flute 2070 (14, lvl 8) · panpipes 2074 (17, lvl 14) · lyre 2071 (20, lvl 22) · lute 2072 (23, lvl 30, ML +1) · horn 2079 (26, lvl 38, ML +1) · war horn 3957 (28, lvl 45, ML +2) · royal fanfare 2077 (31, lvl 55, ML +2). O uso do item (música) continua funcionando. Como `itemVocationRestrictions = false`, qualquer vocação pode equipá-los.

## Glifos (implementados)
Mestre: **Maestro Lysandre**, mesmo sistema ([42-glifos.md](42-glifos.md)). 12 magias × 2 glifos; as canções e o Requiem não têm. Chave `bard/<magia>` em `data/lib/403-glyphs.lua`.

| Magia | A | B |
|---|---|---|
| Discordant Note | Piercing Note: 30% de acertar outro inimigo (50%) | Tempo Note: 2 pontos de Tempo |
| Resonance | Wide Chord: 5 sqm de largura | Shockwave: empurra 1 sqm |
| Radiant Hymn | Healing Hymn: cura o aliado mais ferido em 30% do dano | Twin Hymn: segundo hino (50%) |
| Choir of Light | Grand Choir: raio 3 | Healing Choir: cura os aliados em 35% do dano |
| Dirge | Lingering Dirge: 70% em 6 s | Soul Siphon: cura 20% do dano |
| Funeral March | Mournful March: lentidão 40% por 4 s | Grave Echo: raio 3 |
| Soothing Verse | Lifeline Verse: +30% abaixo de 50% | Shared Verse: cura 50% em você |
| Rally | Long Rally: 8 s | Rally Cry: todos os aliados |
| Quickstep | Long Step: 6 s | Gust: remove paralisia |
| Silencing Chord | Lingering Chord: 6 s | Heavy Chord: alcance 6 e 70% |
| Encore | Strong Encore: 80% | Double Encore: duas repetições de 40% |
| Crescendo | Grand Finale: +30% | Echoing Finale: guarda metade do Tempo |

## Balanceamento (simulado)
`SpellBalance.vocation[29] = 1.15`. Na simulação do artifact "Dano das Classes" (nível 100, sem ataques básicos, com Tempo médio de 5): **158 de DPS em 1 alvo e 594 em 5**, contra 141 e 691 do Cleric; Druid 170 e 851, Sorcerer 232 e 1046. Com 1,0 o Bard ficava abaixo do Cleric. Não entram o custo de 6 de mana por segundo, os buffs do grupo, as curas e as outras canções. O Monk do mesmo artifact faz 207 e 580.

## Arquivos
| Arquivo | Função |
|---|---|
| `data/XML/vocations.xml`, `achievements.xml` | Vocação 29/30 e conquista `bard_pact` |
| `data/lib/386-bard.lua` | Tabela `Bard`: canções, Tempo, pulsos, dano, cura |
| `data/globalevents/scripts/bard.lua` + `globalevents.xml` | O tick de 1 s das canções |
| `data/spells/scripts/bard/` | Uma magia por arquivo (17) |
| `data/spells/spells.xml` | Registro (ids 343 a 359) |
| `data/npc/Maestro Lysandre.xml`, `data/npc/scripts/lysandre.lua` | NPC da classe e dos glifos |
| `items.xml`, `weapons.xml` | Instrumentos como varinhas |
| `031-vocations.lua`, `firstitems.lua`, `potions.lua`, `vocation.lua` (`!vocations`), `402-spell-balance.lua`, `404-spell-info.lua` | Integração |

## Pendente
- **Posição do NPC no mapa** (para testar: `/n Maestro Lysandre`).
- Teste no servidor: o tick de 1 s, os pulsos, o Tempo, o Encore, a lentidão e a exaustão.
- Contar o custo de mana por segundo (6) e os buffs do grupo no balanceamento.
