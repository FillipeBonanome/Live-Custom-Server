# Spiritblade (vocação secreta 31/32)

> **Status: implementada (vocação, desbloqueio, NPC, lib, 14 magias e 22 glifos); falta o NPC no mapa e o teste no servidor.** Só a sintaxe Lua e o XML foram checados (não existe `lua` na máquina). O balanceamento foi simulado no artifact "Dano das Classes".

## Resumo
Espadachim que luta ao lado de **lâminas espirituais**: espadas flutuantes que golpeiam **sozinhas**. Ele bate com a espada e usa magias que **comandam as lâminas**: lançar, atravessar, girar, defender e estilhaçar. Dano **físico** e **holy** (quando as lâminas estão consagradas).

- Vocações: **Spiritblade** (id 31, `secret="spiritblade_pact"`) e **Soulsworn** (id 32, premium, promoção; usa todas as magias).
- Stats (`vocations.xml`): vida 11, mana 14, cap 20, `manamultiplier` 2,0 (como o Monk e o Assassin); sword 1,1, shielding 1,5, as outras skills 4,0. Usa **espada** (qualquer uma) e pode usar escudo.
- **Poder** = skill de espada + ataque da espada nas mãos (7 sem espada).
- **Desbloqueio:** conquista oculta `spiritblade_pact` ("Blade of the Spirit") = **sword fighting 60** em qualquer personagem da conta (tipo `skill`); vale para a conta. NPC **Master Valen** (`data/npc/Master Valen.xml`, `data/npc/scripts/valen.lua`) explica a vocação e é o mestre dos glifos.
- Itens iniciais: espada e escudo (como o Dragon Knight). Poções de vida forte, mana forte e espírito liberadas.

## Mecânica: as lâminas
- Até **3** (Soulsworn **5**). É um contador por jogador (`Spiritblade.states`), limpo na morte e na saída. Não são criaturas: são efeitos visuais e dano aplicado por um tick de 1 s (globalevent `spiritblade`), então ninguém as ataca, não ocupam sqm e não pesam no servidor.
- Começa com todas as lâminas. Uma lâmina que falta **volta sozinha a cada 8 s** (Quick Return: 3 s). O **Bind Blade** traz uma na hora.
- **Ataque automático:** cada lâmina golpeia **a cada 2 s** (1 s com o Spirit Surge) o seu alvo (até 4 sqm), ou o inimigo mais próximo em 3 sqm, com `level/5 + poder × 0,25 a 0,35`. Soulsworn: +5% nesse golpe. É o dano constante da vocação e rende igual contra 1 ou 5 inimigos.
- Buff "Spirit Blades" no `!buffs` mostra quantas há. Spirit Surge, Consecrate e Spectral Legion têm buff próprio.
- **Consecrate:** por 12 s, as lâminas e as magias dele (menos as de espada) causam **holy** em vez de físico.
- Bosses são imunes a empurrão (o dano vale).

## Magias (ids 360-373, sem `needlearn`)
| Id | Magia | Palavras | Lvl | Mana | Efeito |
|---|---|---|---|---|---|
| 360 | Spirit Slash | `exori gladi` | 8 | 10 | Golpe de espada adjacente, 0,7-1,1, e uma lâmina golpeia junto. A spam |
| 361 | Bind Blade | `utevo gladi` | 10 | 25 | Traz uma lâmina na hora |
| 362 | Blade Volley | `exori mas gladi` | 16 | 40 | As lâminas voam ao alvo (4 sqm): um golpe de 0,5-0,75 por lâmina |
| 363 | Orbit Guard | `utamo gladi` | 20 | 50 | 8 s: cada lâmina dá 3% de resistência a todo elemento (máx. 30%) |
| 364 | Spirit Lance | `exori ico gladi` | 24 | 55 | Duas lâminas atravessam uma linha de 5 sqm, 0,9-1,4 (com 1 lâmina, metade) |
| 365 | Cleaving Arc | `exori hur gladi` | 26 | 60 | Arco de espada 3x2 na frente, 1,0-1,5, físico |
| 366 | Blade Dance | `exevo gladi` | 30 | 80 | 4 s: as lâminas giram ao redor (1 sqm), 0,35-0,5 por segundo × lâminas/3 |
| 367 | Consecrate | `utito san gladi` | 34 | 60 | 12 s de holy nas lâminas e nas magias |
| 368 | Sheathe | `exura gladi` | 38 | 40 | Recolhe todas as lâminas: cura 5% da vida máxima por lâmina |
| 369 | Piercing Flurry | `exori gran gladi` | 42 | 90 | Estocada adjacente, 0,9-1,4, seguida de um golpe de cada lâmina |
| 370 | Soulbind | `utamo san gladi` | 46 | 70 | 10 s: um aliado da party (5 sqm) recebe 6% de resistência a todo elemento |
| 371 | Spirit Surge | `utito gladi` | 50 | 100 | 8 s: +20% de dano e as lâminas golpeiam duas vezes mais rápido |
| 372 | Shatter | `exevo gran gladi` | 60 | 200 | Gasta as lâminas: explosão (raio 3), 0,8-1,2, +35% por lâmina |
| 373 | Spectral Legion | `exevo gran mas gladi` | 80 | 300 | 10 s com 3 lâminas extras (Soulsworn 5) |

## Glifos (implementados)
Mestre: **Master Valen** (mesmo sistema do Vorgath: [42-glifos.md](42-glifos.md)). 11 magias × 2 glifos (Bind Blade, Soulbind e Spectral Legion não têm). Chave `spiritblade/<magia>` em `data/lib/403-glyphs.lua`.

| Magia | A | B |
|---|---|---|
| Spirit Slash | Echo Slash: 30% de um segundo golpe (60%) | Blade Burst: todas as lâminas golpeiam (70% cada) |
| Blade Volley | Seeking Volley: alcance 6 | Returning Volley: as lâminas acertam de novo na volta (50%) |
| Orbit Guard | Long Guard: 12 s | Heavy Guard: 5% por lâmina |
| Spirit Lance | Long Lance: 7 sqm | Heavy Lance: +30% |
| Cleaving Arc | Wide Arc: 5 sqm de largura | Shock Arc: empurra 1 sqm |
| Blade Dance | Long Dance: 6 s | Wide Dance: raio 2 |
| Consecrate | Lasting Blessing: 20 s | Radiant Blades: +25% de dano |
| Sheathe | Deep Sheathe: 8% por lâmina | Quick Return: as lâminas voltam a cada 3 s |
| Piercing Flurry | Wide Flurry: cada golpe de lâmina também atinge outro inimigo (50%) | Finishing Flurry: +40% abaixo de 40% de vida |
| Spirit Surge | Long Surge: 12 s | Frenzied Blades: 3 vezes mais rápido |
| Shatter | Grand Shatter: +50% por lâmina | Mending Shatter: cura 3% por lâmina |

## Balanceamento (simulado)
`SpellBalance.vocation[31] = 0.7`. No artifact "Dano das Classes" (nível 100, sem ataques básicos): **235 de DPS em 1 alvo e 552 em 5**, contra 207 e 580 do Monk e 283 e 734 do Archer. As lâminas rendem o mesmo com qualquer número de alvos, por isso o multiplicador é baixo. Não entram Spirit Surge, Consecrate, Orbit Guard e Soulbind.

## Arquivos
| Arquivo | Função |
|---|---|
| `data/XML/vocations.xml`, `achievements.xml` | Vocação 31/32 e conquista `spiritblade_pact` |
| `data/lib/387-spiritblade.lua` | Tabela `Spiritblade`: lâminas, estado, dano, tick |
| `data/globalevents/scripts/spiritblade.lua` + `globalevents.xml` | O tick de 1 s |
| `data/spells/scripts/spiritblade/` | Uma magia por arquivo (14) |
| `data/spells/spells.xml` | Registro (ids 360 a 373) |
| `data/npc/Master Valen.xml`, `data/npc/scripts/valen.lua` | NPC da classe e dos glifos |
| `031-vocations.lua`, `firstitems.lua`, `potions.lua`, `vocation.lua` (`!vocations`), `402-spell-balance.lua`, `404-spell-info.lua` | Integração |

## Pendente
- **Posição do NPC no mapa** (para testar: `/n Master Valen`).
- Teste no servidor: o tick, o retorno das lâminas, o alvo automático, Blade Dance, Shatter e a duração dos buffs.
- Visual das lâminas: hoje só aparece o golpe (uma espada voando até o alvo); não há lâminas desenhadas orbitando.
