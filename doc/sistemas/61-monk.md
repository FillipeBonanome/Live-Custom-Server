# Monk (vocação secreta 27/28)

> **Status: implementada (vocação, desbloqueio, NPC, lib, 14 magias e 22 glifos); falta o NPC no mapa, balanceamento e teste no servidor.** Só a sintaxe Lua e o XML foram checados (não existe `lua` na máquina de desenvolvimento).

## Resumo
Lutador de **mãos nuas** (skill **fist**), técnico e baseado em **ritmo**. Luta com **armas de fist** ([62-armas-de-fist.md](62-armas-de-fist.md)) ou de mãos nuas; o poder das magias só conta o fist. **Atenção:** `itemVocationRestrictions = false` no `config.lua` desliga as listas de vocação do `weapons.xml`, então nada impede o Monk de equipar uma espada (só não ajuda) nem os outros de usar armas de fist. Paga as magias com **mana**, tem **Combo** e **3 posturas**. Veja o planejamento original em [49-vocacoes-secretas.md](49-vocacoes-secretas.md).

- Vocações: **Monk** (id 27, `secret="monk_pact"`) e **Grandmaster** (id 28, premium, promoção; usa todas as magias e guarda 6 pontos de Combo).
- Stats (`vocations.xml`): vida 11/nível, mana 14, cap 20, armor 0,9, fist 1,1 (as outras skills 4,0), shielding 1,5, ataque a cada 1,6 s.
- **Desbloqueio:** conquista oculta `monk_pact` ("Path of the Open Hand") = chegar a **fist fighting 50** com qualquer personagem da conta (qualquer vocação; tipo `skill` das conquistas); vale para a conta. NPC **Master Kaoru** (`data/npc/Master Kaoru.xml`, `data/npc/scripts/kaoru.lua`) explica a vocação e é o mestre dos glifos.
- Itens iniciais: sem arma (amuleto, anel, elmo, calças, botas). Poções: força de mana, de vida forte e de espírito liberadas.

## Poder
`poder = fist skill + max(15, ataque da arma de fist)` (15 = bônus das mãos nuas, `Monk.handsBonus`). Dano das magias: `level/5 + poder × fator`, vezes o balanceamento (`SpellBalance.vocation[27] = 0.7`, estimativa) e a postura. Curas: o mesmo sem balanceamento (`level/3 + poder × fator`).

## Mecânica 1: Combo
- Cada **golpe** (Jab, Cross, Rising Uppercut, Palm Wave, Whirling Kick, Pressure Point, Flying Step) soma **1 ponto** (máx. 5, Grandmaster 6), por 4 s, renovado a cada golpe.
- **Repetir o mesmo golpe** em seguida **não soma** (só renova o tempo): é preciso alternar.
- Os **finalizadores** (Dragon Fist, Hundred Fists) gastam **todos** os pontos: **+25% de dano por ponto**. Sem pontos funcionam, mais fracos.
- É o buff "Combo" (`!buffs`), com `stacks` = pontos. Some sozinho; não há estado a limpar no logout.

## Mecânica 2: Posturas
Uma por vez, trocadas por magia (4 s de cooldown). É o buff "Monk Stance" (6 h; sem postura ele luta a 100%, sem extras).

| Postura | Dano | Efeito |
|---|---|---|
| Tigre | +20% | os golpes empurram o alvo 1 sqm (30%; os finalizadores sempre); o Combo dura 3 s |
| Garça (Crane) | -10% | -15% de dano de todo elemento (condição 9300); finalizador dá o escudo "Crane Guard" (8% por ponto, máx. 40%, 4 s) |
| Dragão | 0% | finalizador cura 2% da vida máxima por ponto; o Combo dura 5 s |

Bosses são imunes a empurrar, lentidão e atordoamento (o dano vale). Conta como boss o mesmo que no Hydromancer (`Hydromancer.isBoss`).

## Magias (ids 329-342, sem `needlearn`)
| Id | Magia | Palavras | Lvl | Mana | Efeito |
|---|---|---|---|---|---|
| 329 | Jab | `exori pug` | 8 | 8 | Soco em alvo adjacente, 0,9-1,3. +1 Combo. CD 1,5 s |
| 335-337 | Tiger / Crane / Dragon Stance | `utito pug tigris / grus / draco` | 10 | 0 | Troca de postura |
| 330 | Cross | `exori pug dex` | 12 | 20 | Soco forte adjacente, 1,1-1,6. +1 Combo. CD 3 s |
| 338 | Meditation | `exura pug` | 14 | 40 | Cura em 4 s (level/3 + poder × 1,6-2,2). CD 15 s |
| 331 | Rising Uppercut | `exori gran pug` | 18 | 35 | Adjacente, 1,5-2,0. +1 Combo. CD 6 s |
| 339 | Flying Step | `exani hur pug` | 20 | 35 | Salta ao lado do alvo (até 5 sqm), sem dano. +1 Combo. CD 10 s |
| 332 | Palm Wave | `exevo pug` | 22 | 45 | Onda 3 de largura × 2 na frente **e** o 3x3 ao redor (a mesma área do Whirling Kick), 1,0-1,5. +1 Combo. CD 6 s |
| 333 | Whirling Kick | `exori mas pug` | 28 | 60 | 3x3 ao seu redor, 1,0-1,5. +1 Combo. CD 8 s |
| 334 | Pressure Point | `exana pug` | 32 | 50 | Adjacente, 0,8-1,2; o monstro recebe +15% de dano físico por 6 s. +1 Combo. CD 14 s |
| 340 | Inner Focus | `utori pug` | 36 | 80 | +20 fist por 12 s e 2 pontos de Combo. CD 40 s |
| 341 | Dragon Fist | `exori pug draco` | 40 | 90 | **Finalizador** adjacente, 1,8-2,4 × (1 + 0,25 × pontos). CD 10 s |
| 342 | Hundred Fists | `exevo gran pug` | 55 | 160 | **Finalizador**: 6 socos em 1,5 s ao redor, 0,5-0,8 cada × (1 + 0,25 × pontos). CD 20 s |

## Glifos (implementados)
O **Master Kaoru** é o mestre dos glifos (mesmo sistema do Vorgath e do Aquorith: [42-glifos.md](42-glifos.md)). 11 magias × 2 glifos; as posturas não têm glifo. Definidos em `data/lib/403-glyphs.lua` (chave `monk/<magia>`).

| Magia | A | B |
|---|---|---|
| Jab | Rapid Jab: 20% de um segundo soco (60%) | Steady Breath: metade da mana volta |
| Cross | Piercing Cross: o inimigo atrás leva 60% | Dizzying Cross: alvo -30% de velocidade 3 s |
| Rising Uppercut | Skyward: +50% contra alvo abaixo de 40% | Juggle: atordoa 1,5 s |
| Palm Wave | Thunder Palm: +25% e empurra | Wide Palm: 5 sqm de largura |
| Whirling Kick | Spinning Wind: raio 2 | Hurricane Kick: 3 chutes de 50% |
| Pressure Point | Deep Point: +20% por 10 s | Nerve Strike: lentidão 40% por 4 s |
| Meditation | Deep Breath: +40% de cura | Still Mind: +5% de mana e limpa condições |
| Flying Step | Long Stride: alcance 7 | Swift Landing: haste 3 s |
| Inner Focus | Lasting Focus: 18 s | Ki Surge: começa com 4 pontos |
| Dragon Fist | Roaring Fist: o de trás leva 50% | Final Blow: +50% contra alvo abaixo de 30% |
| Hundred Fists | Endless Flurry: 9 socos | Iron Rain: raio 2 |

**Armazenamento dos glifos:** com mais de 200 magias com glifo, o slot dos pontos de teste do `/glyph` passou de `glyphStorageBase + 200` para `+ 400` (`403-glyphs.lua`, `glyphadmin.lua`). Pontos de teste dados antes ficam perdidos.

## Arquivos
| Arquivo | Função |
|---|---|
| `data/XML/vocations.xml`, `achievements.xml` | Vocação 27/28 e conquista `monk_pact` |
| `data/lib/385-monk.lua` | Tabela `Monk`: poder, Combo, posturas, acerto, empurrar/lentidão |
| `data/spells/scripts/monk/` | Uma magia por arquivo (14) |
| `data/spells/spells.xml` | Registro (ids 329 a 342) |
| `data/npc/Master Kaoru.xml`, `data/npc/scripts/kaoru.lua` | NPC da classe e dos glifos |
| `031-vocations.lua`, `firstitems.lua`, `potions.lua`, `vocation.lua` (`!vocations`), `402-spell-balance.lua`, `404-spell-info.lua` | Integração |

## Pendente
- **Posição do NPC no mapa** (para testar: `/n Master Kaoru` na posição desejada).
- Balanceamento: todos os fatores e o 0,7 são estimativas; falta simular (como em `53-sim-paladin.lua`).
- Armas de fist: feitas ([62-armas-de-fist.md](62-armas-de-fist.md)); faltam degraus de level e drops.
- Teste no servidor: o Combo, as posturas, o push do Tigre, o salto do Flying Step.
