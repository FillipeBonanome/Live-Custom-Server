# Skill tree das magias

## O que faz
Cada magia pode ter uma árvore de nodes. O **glifo** (ver [42-glifos.md](42-glifos.md)) é o node grande do meio, com duas cores (A e B); os outros nodes se compram com os mesmos **pontos de bestiário**. Depois do glifo a árvore abre um ramo próprio da versão escolhida (A ou B).

Magias com árvore hoje (sorcerer): Flame, Energy, Terra, Ice e Death Strike, Fire Wave, Energy Beam, Thunderstorm, Great Energy Beam, Great Fireball e Energy Wave. Rage of the Skies e Hells Core (as duas "ultimates", com chuva de bolts, buff e invocação, também pelo motor de área). Para o jogador: botão **Skill tree** do menu superior (cards das magias) ou o botão da janela do `!spell`.

## Layout de cada árvore
| Linha | Nodes | Requisito |
|---|---|---|
| Tier 1 | status do elemento, +8% de dano (2 ranks), redução de resistência | nenhum |
| Tier 2 | haste ao matar, execute (+40% abaixo de 30%), bônus contra o status | 2 nodes do tier 1 |
| Glifo | A ou B (comprado no NPC mestre, como antes) | 3 nodes no total na primeira compra |
| Ramo A / B | 2 nodes + 1 keystone | o glifo da letra; o keystone pede 2 nodes do ramo |

Custos: tier 1 = 10 a 15, tier 2 = 30, ramo = 40, keystone = 100 pontos (valores provisórios). Trocar o glifo desativa os nodes do ramo antigo (não se perdem). `SpellTree.respec` devolve os pontos e cobra 25% do ouro da troca de glifo.

## Como funciona no servidor
- `data/lib/403-spelltree.lua`: `SpellTree.define(key, nodes, {icon})`, compra, respec e as linhas enviadas ao client. Cada node é uma tabela com `apply(t, rank)`, que escreve campos numa **cópia do glifo**; `Glyphs.get` passa a devolver o glifo + os campos dos nodes, então os scripts não mudam. Storage: `60500 + índice da magia`, 2 bits por node na posição do `slot` dele (1 a 15, até 15 nodes).
- `data/lib/403-strike.lua`: **motor genérico** dos Strikes (um script de magia é só configuração). Os campos que ele entende estão no topo do arquivo (`multi`, `chain`, `pierce`, `dot`, `resist`, `splash`, `focus`, `leech`, `detonate`...).
- `data/lib/403-wave.lua`: **motor de área** (ondas, feixes, círculos). Aplica os efeitos em cada criatura atingida (`onTarget`) e depois do cast, com a lista de atingidos (empurrão, mana, cadeia, eco...); os campos estão no topo do arquivo. `403-wave-trees.lua` tem as 8 árvores. A chuva de `Glyphs.rain` tem o gancho `config.landed`, que o motor usa para aplicar os nodes por criatura em cada bolt (escalados pela parte do dano do bolt).
- `data/lib/403-strikes-trees.lua`: as 4 árvores dos Strikes. A da Flame Strike está em `403-spelltree.lua` e o script dela é independente (`attack/flame strike.lua`).
- Comandos: `!trees` (lista para o client), `!tree list|buy|reset <magia> [node]`; staff tem `/tree` (reset grátis) e `/glyph points <n>` para ganhar pontos de teste.

## Slots e validação (importante)
- Cada node tem um **`slot`** escrito à mão: é a posição dele no storage de **todos** os jogadores. **Nunca mude o slot de um node nem reaproveite o de um node removido**, senão os jogadores passam a ter outros nodes.
- `data/lib/403-spelltree-slots.lua` guarda o `id = slot` de todos os nodes que já existem. O `SpellTree.define` compara cada árvore com essa tabela e **recusa** a árvore (ela não é registrada; a magia continua funcionando sem árvore) se um node mudou de slot, sumiu ou foi renomeado. Para um node novo: use um slot livre e acrescente `id = slot` na tabela (até lá sai um aviso). Para tirar um node: `pending = true`, ou `false` na tabela para aposentar o slot.
- A validação ao carregar também confere: ids e slots repetidos, tier/ramo/keystone (um por ramo), ícone existente, custo, `max` de 1 a 3, textos, e **roda o `apply` de cada node** numa cópia de cada glifo (pega erro de execução, campo que nenhum motor lê, e node que **edita** uma tabela do glifo em vez de substituí-la). Erros saem no console (`[SpellTree] ...`); `/tree check` (staff) roda tudo de novo e lista erros e avisos.
- Os campos que os motores leem estão em `SpellTree.knownFields`; quando um motor aprender um campo novo, acrescente o nome lá.
- `python tools/spelltree-icons/check_icons.py "<client>"` confere se a lista de ícones do servidor, o gerador e os arquivos do client batem.

## Armadilhas
- Os scripts dos motores não trazem a fórmula de dano no texto, então o `!spell` (linha "Your damage") a recebe por `SpellInfo.register` (cada motor registra a magia).
- O `SpellBalance` descobre a magia **subindo a pilha** até o script. Por isso o script não pode terminar com `return motor.cast(...)` (chamada final apaga o frame) e os combates são criados dentro do cast, nunca dentro de um `addEvent`.
- Um alvo que morre deixa de existir: pegue a posição antes do golpe e trate "matou" como `not isCreature(alvo)` ou vida 0.
- `!trees` precisa vir antes de `!tree` em `talkactions.xml` (as palavras casam como prefixo).

## Client (otclientv8, pasta fora do repositório)
- `modules/game_spelltree`: lista de cards, janela da árvore (nodes redondos com ícone, painel de descrição dentro da janela) e o botão do menu.
- `modules/game_spellinfo`: ganhou o botão **Skill tree**; o texto do `!spell` traz as linhas `N|id|tier|glifo|flags|rank|max|custo|estado|ícone|motivo|nome|descrição`.
- Imagens: `data/images/game/spelltree`, geradas por `tools/spelltree-icons/make_icons.py` (para um ícone novo, escreva uma função e use o nome em `icon` do node).

## Testes (staff)
`/glyph points 1000`, `/tree list <magia>`, `/tree buy <magia> <id>`, `/glyph give <magia> a|b`, `/tree reset <magia>`. Depois de editar libs: `/reload libs`; scripts de magia: `/reload spells`.

## Árvores do Berserker (14 magias)
Mesmo esqueleto (tier 1, tier 2, glifo A/B, ramo de 2 nodes + keystone, custos iguais), mas o conteúdo gira em torno do que o Berserker tem de único. Definidas em `data/lib/403-trees-berserker.lua`, que escreve **campos genéricos** no glifo; eles são lidos pelo motor em `data/lib/375-berserker.lua` (`multiplier`, `cast`, `strike`, `duration`), então quase nenhum script mudou além de chamar `Berserker.strike(cid, alvos)` e `Berserker.cast(cid)` perto do fim.

| Eixo | Campos | Nodes |
|---|---|---|
| Preço de sangue | `refund`, `risk` | gastar menos vida (devolve 25% do custo) ou pagar mais vida por mais dano |
| Rage | `lastStand`, `surrounded` | mais dano com sua vida baixa / por inimigo ao redor (2 sqm) |
| Sede | `sede`, `mend`, `slain.heal` | cura por inimigo atingido, ao usar ou por kill |
| Fúria | `furyGain`, `slain.fury` | stacks extras por cast ou por kill |
| Sangramento | `hemorrhage`, `cull` | mais dano em alvo sangrando / com pouca vida |
| **Anti-cura** | `wound`, `healLock`, `woundPlus`, `healLockPlus` | Ferida Mortal e trava de cura (ver [28-berserker.md](28-berserker.md)); keystones de Crippling Impact, Hemophilia, Silencing Roar, Meteor Strike, Seismic Cascade, Crushing Despair, Hobbled |
| Controle | `slowAll`, `stunAll` | lentidão / paralisia nos atingidos |
| Buffs | `lengthen`, `bloodlust`, `bulwark`, `warband`, `heart` | duração +25%, dano/crítico, redução de dano, party (Warband) |

Detalhes do motor:
- `Berserker.glyph(cid, nome)` guarda o glifo (já com os nodes) da última magia do jogador; `Berserker.multiplier(cid, alvo)` lê dele (os scripts com `doCombat`, Cleave e Ground Slam, multiplicam o callback por ele; `Berserker.hit/area` já multiplicam). A fórmula do `!spell` (`Berserker.values`) **não** inclui os nodes.
- O custo de vida da magia (`healthpercent`) é cobrado **depois** do script; por isso cura, `refund` e o custo extra do `risk` são acertados 400 ms depois por `Berserker.settle` (o `risk` nunca mata: deixa 1 de vida).
- `Berserker.strike` recebe a lista de inimigos pega **antes** do dano (quem morreu deixa de existir = kill). Rampage e Titan's Wrath chamam no último golpe.
- Buffs: `Berserker.duration(cid, chave)` devolve a duração com `lengthen` (o Fury nunca é alongado). Novas subIds de buff: 8456 Bloodlust, 8457 Bulwark, 8458 Warband.
- Os 168 nodes (14 × 12) estão registrados em `403-spelltree-slots.lua`.

## Árvores do Assassin (16 magias)
Mesmo esqueleto, definidas em `data/lib/403-trees-assassin.lua` sobre o que é do Assassin: **Momentum**, **Marca**, sangramento/veneno, furtividade e **mana** (ele gasta mana, não vida). O motor está em `data/lib/374-assassin.lua` (seção "Tree: generic fields"): `Assassin.multiplier` (usado por `Assassin.hit`), `Assassin.cast(cid)` (uma vez por cast, antes do `Assassin.momentum`) e `Assassin.strike(cid, inimigos, {fmin, fmax})` (depois do dano).

| Eixo | Campos | Nodes |
|---|---|---|
| Momentum | `perStack`, `momentumGain`, `keep`, `slain.momentum` | +4% de dano por stack que você tinha ao lançar, stacks extras, finalizadores que devolvem metade dos stacks gastos, stacks por kill |
| **Marca** | `mark = {percent, duration}` | os atingidos recebem +X% de dano **seu** (só do dono da marca) por alguns segundos |
| Posição/alvo | `ambush`, `opener`, `cull`, `rot`, `dual`, `surrounded` | +dano por trás/lado, contra alvo com 90%+ de vida, com pouca vida, sangrando/envenenado, com duas espadas, cercado |
| DoTs | `bleedOn`, `poisonOn`, `dotPlus`, `doubleAt` | sangramento/veneno em todo atingido e ajustes dos DoTs das magias |
| Mana | `refund`, `manaHit`, `slain.mana` | devolve 25% do custo, mana por inimigo atingido ou por kill |
| Furtividade | `cloakCast`, `cloak`, `dodgeBuff`, `edgeBuff`, `hasteCast` | invisibilidade, esquiva, crítico/dano e haste depois de lançar |
| Buffs | `lengthen` | buffs da magia +25% (nunca o Momentum) |

Detalhes: `Assassin.glyph` também guarda os stacks de Momentum de quando a magia foi lançada (o `perStack` conta mesmo nos finalizadores, que gastam os stacks antes do golpe); a Marca fica em `Assassin.marks`; o reembolso de mana e a cura voltam 400 ms depois (o custo é cobrado depois do script). Os nodes de alvo (`ambush`, `opener`, `cull`, `rot`) só valem nas magias de alvo único; nas de área, só edge/surrounded/perStack/dual.
Buffs de ids 8409 (Evasion) e 8410 (Killer's Edge). Os 192 nodes (16 × 12) estão em `403-spelltree-slots.lua`.

## Árvores do Archer (14 magias)
Mesmo esqueleto, em `data/lib/403-trees-archer.lua`, sobre o que é do Archer: os **status elementais** (queimadura, veneno, gelo, choque), as **marcas e reações** elementares, **distância** e mana. Funcionam com qualquer encantamento. Motor em `data/lib/376-archer.lua` (seção "Tree: generic fields"): `Archer.multiplier` (usado por `Archer.hit`), `Archer.cast(cid)` (uma vez por cast) e `Archer.strike(cid, inimigos)` (depois do dano; o ricochete do Arrow Tempest chama sozinho quando a flecha para).

| Eixo | Campos | Nodes |
|---|---|---|
| Status | `statusPower`, `statusLong`, `extraStack`, `shockPlus` | queimadura/veneno mais fortes e mais longos, +1 stack de todo status |
| Reações e marcas | `reaction`, `exploit = {burn, poison, chill, mark}` | reações causam +40/50% a mais; +dano contra alvo queimando, com stacks de veneno, com gelo ou com marca elemental |
| Distância | `sniper = {distance, damage}`, `cull` | +dano a 5+ sqm, +dano em alvo com pouca vida |
| Controle | `shred`, `slowAll`, `freezeAll` | resistência reduzida, lentidão, congelar (com a imunidade de congelamento que já existe) |
| Mana | `thrift`, `manaHit`, `slain.mana` | devolve 25% do custo, mana por inimigo atingido ou por kill |
| Caster | `mend`, `screen`, `tempoBuff`, `hasteCast`, `lengthen` | cura, redução de dano, dano/crítico, haste, buffs +25% (nunca o Enchant, que é permanente) |

Detalhes: os campos `refund` e `veil` já existiam nos glifos (Elemental Shot / Disengage), por isso os genéricos se chamam `thrift` e `screen`. Os efeitos de status (`burn`/`poison`) leem o glifo da **última magia lançada**; o Spirit Falcon chama `Archer.glyph` a cada golpe para manter os nodes dele. Subids novas: 8717 (Smoke Screen) e 8718 (Hunter's Focus). Os 168 nodes (14 × 12) estão em `403-spelltree-slots.lua`.

## Árvores do Geomancer (21 magias)
Mesmo esqueleto, em `data/lib/403-trees-geomancer.lua`, sobre o que é do Geomancer: o **mage tanque**. **Gema** (metade do dano no elemento dela), **cristais**, ficar **inabalável** (dano com a vida alta), inimigos **presos**, ficar **cercado**, armor e mana. Motor em `data/lib/378-geomancer.lua` (seção "Tree: generic fields"): `Geomancer.multiplier` (usado por `Geomancer.hit`), `Geomancer.cast(cid)` (uma vez por cast) e `Geomancer.strike(cid, inimigos, {fmin, fmax})` (depois do dano).

| Eixo | Campos | Nodes |
|---|---|---|
| Dano | `edge`, `gemmed`, `steady`, `held`, `besieged` | +dano com gema no slot, com vida acima de 70%, contra alvo lento/atordoado/preso, por inimigo a 3 sqm |
| Nos atingidos | `crumble`, `shred`, `slowAll`, `stunAll` | dano ao longo do tempo (% do dano da magia), resistência reduzida, lentidão, atordoamento |
| Defesa | `aegis`, `plating`, `mend` | menos dano de todo elemento, +armor/defense, cura ao lançar |
| Cristais e buffs | `crystalLife`, `lengthen` | cristais duram +30%, buffs +25% |
| Mana | `thrift`, `manaHit`, `slain` | devolve 25% do custo, mana por inimigo, mana e vida por kill |

Detalhes:
- `Stone Aura`, `Pebble Orbit` e o golpe do `Stone Golem` rodam em loop e chamavam `Geomancer.glyph` a cada tick, o que trocaria o contexto da magia lançada. Eles agora usam `Geomancer.peek` (lê sem guardar) e `Geomancer.run(cid, nome, fn)` (guarda só durante os golpes e devolve o anterior); o `titanChain` também usa `peek`.
- `held` vê `CONDITION_PARALYZE` ou `CONDITION_ROOT` no alvo (cobre lento, stun e Entomb).
- O campo genérico do escudo se chama `aegis` porque o glifo de Titan's Resonance já tem `ward`. Subids novas: 8920 (Stone Aegis) e 8921 (Stone Plating).
- Nas magias de buff o `lengthen` age dentro de `Geomancer.statBuff` (os buffs da própria árvore usam `noLengthen`). Os 252 nodes (21 × 12) estão em `403-spelltree-slots.lua`.

## Árvores da Necromancer (23 magias)
Mesmo esqueleto, em `data/lib/403-trees-necromancer.lua`, sobre o que é da Necromancer: os **summons** (o exército), o **soul**, os **corpos** e morte/veneno. Motor em `data/lib/373-necromancer.lua` (seção "Tree: generic fields"): `Necro.cast(cid, key)` (uma vez por cast), `Necro.strike(cid, key, inimigos, {fmin, fmax})` (depois do dano) e `Necro.afterSummonHit` (depois de cada golpe de um summon). Como os scripts da Necromancer já leem o glifo com `Glyphs.get(cid, KEY)`, os campos dos nodes chegam neles sem mudança.

| Eixo | Campos | Nodes |
|---|---|---|
| Dano (dinâmico) | `damage`, `legion`, `soulful`, `lone` | +8% por rank; +4% por summon vivo; +3% a cada 5 soul; +30% sem summon. `Glyphs.multiplier` é estendido no arquivo da árvore, então vale para todas as magias de dano |
| Soul e corpos | `soulSave`, `corpseSave`, `soulHit`, `soulCast`, `slain.soul` | menos soul gasto, o corpo não some, soul ao acertar, ao lançar ou ao matar |
| Summons | `vitality`, `regen`, `summonDamage`, `pack`, `summonArmor`, `bornGuard`, `bornHaste` | mais vida, cura, dano, dano por outro summon, resistência e haste ao nascer |
| Golpes dos summons | `summonSlow`, `summonPoison`, `summonLeech`, `summonShred` | lentidão, veneno, cura e resistência reduzida em cada golpe |
| Nos inimigos | `shred`, `slowAll`, `stunAll`, `poisonOn` | resistência a morte/veneno/físico reduzida, lentidão, parar, veneno |
| Suporte | `feedAll`, `summonMend`, `summonGuard`, `summonHaste`, `mend`, `thrift`, `manaHit`, `sede`, `lengthen` | cura os summons, protege-os, haste, cura, mana, buffs +25% |

Detalhes: `Necro.addBuff` lê o `lengthen` do glifo guardado por `Necro.cast`; a explosão do Bone Shell B lê `burstDamage`; o Dragon Skeleton não é curado por `summonLeech` (ele nunca cura). Os campos dos summons valem para o summon levantado pela magia da árvore (`Necro.ownerGlyph`). Buffs novos: 8341 (guarda ao nascer) e 8342 (guarda ao lançar). Os 276 nodes (23 × 12) estão em `403-spelltree-slots.lua`.

## Árvores do Druid (10 magias)
As árvores das magias que o Druid divide com o sorcerer (os Strikes) já existiam. As 10 magias exclusivas dele (`attack/ice wave`, `stone shower`, `avalanche`, `terra wave`, `wrath of nature`, `eternal winter`, `healing/heal friend`, `mass healing`, `summon/undead legion`, `support/wild growth rune`) ganharam árvore em `data/lib/403-trees-druid.lua`, sobre o que é do Druid: a **party**, a **natureza** (raízes, espinhos, regrowth) e **gelo/terra**. Motor em `data/lib/403-druid.lua` (arquivo novo, a classe não tinha lib): `Druid.cast(cid, key)` (uma vez por cast) e `Druid.strike(cid, key, inimigos)` (depois do dano). Como os scripts já liam o glifo com `Glyphs.get(cid, KEY)`, os campos dos nodes chegam neles sem contexto global.

| Eixo | Campos | Nodes |
|---|---|---|
| Party (dinâmico) | `grove`, `solo` | +4% de dano e cura por outro membro da party a 5 sqm (até 5); +25% quando ninguém da party está por perto. `Glyphs.multiplier` é estendido no arquivo da árvore (kinds `damage` e `healing`) |
| Cura e proteção da party | `partyMend`, `partyWard`, `partyHaste`, `leechParty`, `hotAll`, `cleanseHealed`, `hasteHealed` | cura, protege e dá haste à party; Mass Healing cura ao longo do tempo, limpa condições e dá haste a quem curou |
| Natureza | `rootAll`, `thornSlow`, `thornHeal`, `renews` | monstros presos (não andam, ainda atacam), espinhos que retardam e curam você, vegetação renovada mais vezes |
| Gelo e terra | `shred`, `slowAll`, `stunAll` | resistência a gelo e terra reduzida, lentidão, parar |
| Caster | `thrift`, `mend`, `aegis`, `manaHit`, `sede`, `slain` | mana de volta, cura, redução de dano, mana e vida por acerto e por kill |
| Summons | `vitality`, `bornGuard`, `bornHaste` | as criaturas do Undead Legion nascem mais fortes, protegidas e com haste |

Detalhes: as magias de dano coletam os inimigos atingidos no callback de alvo que já existia; Stone Shower e Avalanche são runas (o mesmo script serve a runa e à magia); o Wild Growth não tem mana, então não tem nodes de `thrift`. Subids novas: 8813 (Nature's Ward), 8814 (Nature's Aegis) e 8343 (guarda dos mortos-vivos). Os 120 nodes (10 × 12) estão em `403-spelltree-slots.lua`.

## Árvores do Cleric (19 magias)
Mesmo esqueleto, em `data/lib/403-trees-cleric.lua`, sobre o que é do Cleric: a **Faith** (os stacks que as magias sagradas acumulam), a **party** e o dano sagrado que também cura. Motor em `data/lib/403-cleric.lua` (estende a tabela `Cleric` de `372-cleric.lua`): `Cleric.cast(cid, key)` (uma vez por cast, **antes** do `Cleric.faith` de cada script), `Cleric.strike(cid, key, inimigos)` (depois do dano) e `Cleric.enemiesAround`. Como os scripts já liam o glifo com `Glyphs.get(cid, KEY)`, os campos dos nodes chegam neles sem contexto por jogador.

| Eixo | Campos | Nodes |
|---|---|---|
| Faith | `faithGain`, `faithLong`, `faithMax` | +1 stack por cast, Faith dura 50% mais, até 2 stacks a mais (o `Cleric.addBuff` e o `Cleric.faith` leem `Cleric.current`, o glifo da magia que está sendo lançada) |
| Dano e cura (dinâmico) | `devotion`, `fellowship`, `damage`, `healing` | +2% de dano e cura por stack de Faith; +4% por outro membro da party a 5 sqm. `Glyphs.multiplier` é estendido no arquivo da árvore (kinds `damage` e `healing`) |
| Party | `partyMend`, `partyWard`, `partyHaste`, `partyMana`, `smite` | cura, protege, dá haste e mana à party; `smite`: a party recupera vida por inimigo atingido |
| Você | `selfMend`, `aegis`, `thrift`, `manaHit`, `sede`, `slain`, `lengthen` | cura, redução de dano, mana de volta, buffs +25% |
| Nos inimigos | `shred`, `slowAll`, `stunAll` | resistência sagrada reduzida, lentidão, parar |

Detalhes: o campo `mend` já existe no glifo do Holy Ray, por isso a cura própria genérica se chama `selfMend`. Para os nodes de `healing` valerem, Rain of Light, Judgment, Pillar of Light, Final Prayer e Shield of Faith passaram a multiplicar a cura por `Glyphs.multiplier(cid, KEY, "healing")` (e o dano do Final Prayer por `damage`). Subids novas: 8835 (Holy Ward) e 8836 (Holy Aegis). Os 228 nodes (19 × 12) estão em `403-spelltree-slots.lua`.


## Árvores do Blood Mage (11 magias)
Mesmo esqueleto, em `data/lib/403-trees-bloodmage.lua`, sobre o que é do Blood Mage: **pagar com vida** (a magia custa % da vida, então os nodes devolvem sangue e transformam as feridas em dano), o **Sangramento**, a **Saciedade** (poças), o **Frenesi** (vida baixa) e a vulnerabilidade física dos inimigos. Motor em `data/lib/403-bloodmage.lua` (estende a tabela `BloodMage` de `379-bloodmage.lua`): `BloodMage.cast(cid, nome)` (uma vez por cast, **depois** de validar o alvo), `BloodMage.strike(cid, nome, inimigos)` (depois do dano), `BloodMage.debuff`, `BloodMage.select` (os pulsos do Blood Rain rodam em `addEvent`) e `BloodMage.duration` (lengthen). O `cast` guarda o glifo em `BloodMage.current` (é apagado 1 ms depois), e `BloodMage.values/hit/leech/heal/addBleed/frenzy` leem os campos dos nodes dali.

| Eixo | Campos | Nodes |
|---|---|---|
| Custo em vida | `rebate`, `selfMend` | 25% da vida gasta na magia volta (`BloodMage.costs` espelha o `healthpercent` do `spells.xml`); cura % da vida ao lançar. Voltam 300 ms depois, como no Cleric (o custo é cobrado depois do script) |
| Dano (dinâmico) | `damage`, `gorge`, `desperation` | +1,5% por 10 pontos de Saciedade (até +15%); +2% por 10% de vida perdida (até +18%). `Glyphs.multiplier` é estendido no arquivo da árvore |
| Dano por alvo | `rending`, `scent` | +8% por stack de Sangramento no alvo (até 5); +30% em alvo com 30% de vida ou menos. Só valem nas magias que causam o golpe por `BloodMage.hit` (Bolt, Hemorrhage, Burst, Last Rite) |
| Frenesi | `frenzyEdge`, `frenzyBoost` | começa com 50% de vida em vez de 40%; +10% de dano no Frenesi (só durante o cast da magia) |
| Sangramento | `bleedLong`, `bleedMax`, `bleedPower`, `bleedAll` | +segundos, +stacks máximos, +% de dano, todo inimigo atingido ganha stacks |
| Saciedade | `taste`, `feed`, `soak`, `slain` | pontos ao lançar, por inimigo atingido (até 4), por pulso da chuva, por morte |
| Cura | `healing`, `sede`, `slain`, `siphon`... | `BloodMage.leech` e `BloodMage.heal` multiplicam por `healing`; `sede` cura % por inimigo atingido |
| Inimigos | `shred`, `slowAll`, `stunAll`, `contagion`, `thorns` | resistência **física** reduzida, lentidão, parar; Bloodletting contagia os vizinhos com metade da força; `thorns`: o Sanguine Shield sangra os inimigos a 3 sqm |
| Buffs | `lengthen`, `aegis`, `rush`, `pactAmp`, `pactLeech`, `feastMagic`, `feastRegen` | buffs +25%; redução de dano depois do cast; haste; nodes próprios do Crimson Pact e do Blood Feast |
| Blood Rain | `rainBleed`, `rainPulses` | +15% de chance de Sangramento por pulso; +2 pulsos |

Detalhes e armadilhas:
- **Blood Lance e Blood Wave** passam por `setCombatCallback`, então o `SpellBalance` já multiplica o dano pelo glifo (e pelos nodes `damage`, `gorge`, `desperation`). Por isso o callback delas chama `BloodMage.values(..., nil, true)` (o último argumento pula o `Glyphs.multiplier`). As outras magias usam `BloodMage.values` direto, que aplica o multiplicador.
- **Last Rite**: o `damage` do glifo A (×1,25) deixou de ser passado ao `BloodMage.hit` pelo script; agora é aplicado em `BloodMage.values` (o resultado é o mesmo, e os nodes de dano passam a valer).
- **Crimson Pact** guarda o leech extra em `BloodMage.pactBonus[cid]` (expira com o buff), porque o `bonusLeech` é lido fora do cast. Subid nova: 8954 (Blood Aegis).
- Os 132 nodes (11 × 12) estão em `403-spelltree-slots.lua`. Sem warning nem erro no `SpellTree.checkAll` do harness.
- Achado antigo (não mexido): como Lance e Wave passam pelo wrapper do `SpellBalance` **e** `BloodMage.values` chama `SpellBalance.classDamage`, o multiplicador da vocação (1,4) e o `playerDamage` (1,3) valem duas vezes nessas duas magias. Se não for proposital, é só tirar o `classDamage` do caminho `skipGlyph`.

## Árvores do Dragon Knight (15 magias)
Mesmo esqueleto, em `data/lib/403-trees-dragonknight.lua`, sobre o que é do Dragon Knight: o **Vínculo** (o status do elemento: queimadura, gelo, veneno, decomposição), a **Fúria** (sobe ao bater e ao apanhar, gasta pelo Finisher e pela Forma), a **Forma de Dragão**, as curas ao longo do tempo e o escudo. Motor em `data/lib/403-dragonknight.lua` (estende a tabela `DragonKnight` de `382-dragonknight.lua`): `DragonKnight.cast(cid, nome)` (uma vez por cast, **depois** de validar o alvo), `DragonKnight.strike(cid, nome, inimigos)` (depois do dano), `DragonKnight.select/restore` (timers) e `DragonKnight.duration` (lengthen). O `cast` guarda o glifo em `DragonKnight.current` (apagado 1 ms depois) e `values`, `hit`, `applyStatus`, `burn/poison/decay`, `heal` e `zone` leem os campos dali. Como o mana é fixo por magia, `thrift` devolve 25% de `DragonKnight.costs` (espelha o `spells.xml`).

| Eixo | Campos | Nodes |
|---|---|---|
| Dano (dinâmico) | `damage`, `furor`, `dominion`, `formMight` | +1,5% por 10 de fúria (até +15%); +3% por inimigo a 2 sqm (até 5); +12% na Forma. `Glyphs.multiplier` é estendido no arquivo da árvore |
| Dano por alvo | `exploit`, `hunger` | +8% por status no alvo (até 3, `DragonKnight.statusCount`); +30% em alvo com 30% de vida ou menos. Valem em todo golpe por `DragonKnight.hit` |
| Status do vínculo | `statusAll`, `dotPower`, `dotLong`, `poisonMax` | +1 stack em todo golpe (com vínculo); +20% de dano; +2 s; +stacks máximos de veneno |
| Fúria | `furyGain`, `slain` | fúria ao lançar; por morte |
| Cura | `healing`, `regen`, `sede`, `purge`, `reflectHeal` | `DragonKnight.heal` multiplica o total por `healing`; cura % em 3 s; limpa condições; cura parte do dano refletido (`dragonstats.lua`) |
| Inimigos | `shred`, `expose`, `slowAll`, `stunAll` | resistência ao elemento do vínculo, +% de dano de todo elemento, lentidão, parar |
| Você | `thrift`, `aegis`, `rush`, `lengthen` | mana de volta, redução de dano (subid 9111 Dragon Aegis), haste, buffs +25% |
| Próprios | `scaleGuard`, `rageFist`, `rageBond` | Dragon Scales e Dragonrage |

Detalhes e armadilhas:
- O dano do Dragon Knight não passa por `setCombatCallback` (tudo é `DragonKnight.hit`), então o `Glyphs.multiplier` é aplicado só em `DragonKnight.values`, sem risco de contar em dobro.
- Os pulsos de `DragonKnight.zone` (nuvens, crateras, Cataclysm) rodam em `addEvent`: a zona guarda o `current` do cast e o restaura a cada pulso. O Tail Sweep (explosão de fogo atrasada) chama `DragonKnight.select` dentro do evento. O Dragon Hide guarda o `healing` no cast, porque a cura volta num `addEvent`.
- **Dragon Breath** (poison/death) e **Wyrmfang Finisher** chamam `cast` só depois de o alvo/golpe valer (o Finisher usa `select` antes do golpe para os nodes de dano contarem, e o `cast` depois de gastar a fúria).
- Os 180 nodes (15 × 12) estão em `403-spelltree-slots.lua`. Validado no harness (lupa): 0 erros/warnings, as 15 magias rodam nos 5 vínculos (físico, fogo, gelo, veneno, morte), com e sem nodes.

## Árvores do Hydromancer (15 magias)
Mesmo esqueleto, em `data/lib/403-trees-hydromancer.lua`, sobre o que é do Hydromancer: o **Afogamento** (as cargas: quantas, por quanto tempo, com que força), o **controle** (empurrar, puxar, lentidão, exhaust, parar), a **party** (cura, proteção, haste, mana, inimigos que apanham mais de todos) e a **mana** (suporte que vive dela). Motor em `data/lib/403-hydromancer.lua` (estende a tabela `Hydromancer` de `383-hydromancer.lua`): `Hydromancer.cast(cid, nome)` (uma vez por cast, **depois** de validar o alvo), `Hydromancer.strike(cid, nome, inimigos)` (depois do dano), `Hydromancer.select/restore` (timers) e `Hydromancer.duration` (lengthen). O `cast` guarda o glifo em `Hydromancer.current` (apagado 1 ms depois) e `values`, `hit`, `addStacks`, `limit` e `exhaust` leem os campos dali. `thrift` devolve 25% de `Hydromancer.costs` (espelha o `spells.xml`).

| Eixo | Campos | Nodes |
|---|---|---|
| Afogamento | `stackPlus`, `stackMax`, `stackLong`, `tickPower`, `drown` | +1 carga em toda carga que a magia dá; +1 carga máxima; +2 s; +% do tick; magias sem dano (Waterlogged) dão 2 cargas |
| Dano | `damage`, `drench`, `ebb`, `fellowship` | +4% por carga no alvo (até 5); +30% em alvo com 30% de vida ou menos; +4% de dano **e cura** por outro membro da party a 5 sqm (até 5, `Glyphs.multiplier` estendido) |
| Cura | `healing`, `selfMend`, `sede` | `Hydromancer.values(raw)` aplica o `healing` do glifo/nodes nas curas (antes só o dano passava pelo glifo) |
| Party | `partyMend`, `partyWard`, `partyHaste`, `partyMana` | você e a party a 5 sqm (subids novas 9203 Tide Ward e 9204 Tide Aegis) |
| Inimigos | `slowAll`, `stunAll`, `expose`, `exhaustLong` | lentidão, parar, +8% de dano de todo elemento **menos drown** (vale para a party toda; o drown usa a condição de resistência do afogamento), exhaust +2 s |
| Você | `thrift`, `manaHit`, `aegis`, `purge`, `slain`, `lengthen` | mana de volta (e 1% por inimigo atingido), redução de dano, limpeza, buffs +25% |

Detalhes e armadilhas:
- O dano do Hydromancer não passa por `setCombatCallback` (tudo é `Hydromancer.hit`), então o `Glyphs.multiplier` é aplicado só em `Hydromancer.values`.
- Maelstrom e Abyssal Torrent pulsam em `addEvent`: a magia guarda o `current` e o restaura a cada pulso (o Current Rush faz o mesmo com a esteira). Como pulsam, os nodes delas só debuffam por pulso (nada de mana ou vida por acerto) e trocam `manaHit` por `stackLong`.
- Shove, Drag Down e Brine não causam dano, então não têm nodes de dano; Waterlogged não dava carga, por isso o node `drown`.
- A resistência de drown dos monstros (5% por carga) usa o mesmo subId do `Glyphs.reduceResistance`, então nenhum node mexe nela (o `expose` usa `Archer.weaken`, que não inclui drown). O `addStacks` agora renova essa resistência pelo tempo restante da carga (`stackLong`).
- Os 180 nodes (15 × 12) estão em `403-spelltree-slots.lua`. Validado no harness (lupa): 0 erros/warnings e as 15 magias rodam com e sem nodes, glifo A e B.

## Árvores do Monk (11 magias)
Mesmo esqueleto, em `data/lib/403-trees-monk.lua`, sobre o que é do Monk: o **Combo** (pontos, quanto dura, quantos o finalizador mantém e o quanto bate), as **posturas** (Tigre empurra, Garça protege, Dragão cura), o ritmo dos golpes e o ki (Inner Focus). As 3 posturas não têm glifo, então não têm árvore. Motor em `data/lib/403-monk.lua` (estende a tabela `Monk` de `385-monk.lua`): `Monk.cast(cid, nome)` (uma vez por cast, **depois** de validar o alvo), `Monk.strike(cid, nome, inimigos)` (depois do dano), `Monk.select/restore` (timers), `Monk.duration` (lengthen) e `Monk.healing`. O `cast` guarda o glifo em `Monk.current` (apagado 1 ms depois) e `values`, `hit`, `gain`, `consume`, `finisherMult`, `maxCombo` e o Combo leem os campos dali. `thrift` devolve 25% de `Monk.costs` (espelha o `spells.xml`).

| Eixo | Campos | Nodes |
|---|---|---|
| Combo | `comboBonus`, `comboLong`, `comboMax`, `comboKeep`, `comboStart`, `finisherPower` | 25%/40% de chance de 1 ponto extra; +1 s de duração; o finalizador mantém 1 ponto; a magia dá pontos ao ser lançada; +5% por ponto nos finalizadores (`Monk.finisherMult(pontos, cid)`) |
| Dano (dinâmico) | `damage`, `rhythm`, `poise`, `kiBurn` | +3% por ponto de Combo; +8% com uma postura; +10% com o Inner Focus ativo. `Glyphs.multiplier` é estendido no arquivo da árvore |
| Dano por alvo | `breaker` | +30% em alvo com 30% de vida ou menos |
| Posturas | `pushPlus`, `craneShield`, `dragonHeal` | prontos nos ganchos de `Monk.consume`/`tigerPush` (nenhum node os usa ainda: as posturas não têm glifo) |
| Controle | `slowAll`, `stunAll` | lentidão e parar (via `Monk.slow`: **bosses são imunes**) |
| Você | `thrift`, `selfMend`, `purge`, `aegis`, `rush`, `lengthen`, `focusSkill`, `sede`, `slain` | mana de volta, cura, limpeza, redução de dano (subid nova 9303 Monk Aegis), haste, fist skill do Inner Focus |

Detalhes e armadilhas:
- **Palm Wave** passa por `setCombatCallback`, então o `SpellBalance` já aplica o glifo (e os nodes `damage`/`rhythm`/`poise`/`kiBurn`); o callback dela usa `Monk.valuesNoBalance`, que não chama `Glyphs.multiplier`. Já Whirling Kick e Hundred Fists usam `Monk.area` (`doAreaCombatHealth` direto), que passa por `Monk.values`.
- Os chutes do Whirling Kick, os socos do Hundred Fists e o segundo soco do Jab rodam em `addEvent`: a magia guarda o `current` e o restaura em cada um.
- Sem `shred`/`expose` físico: o Pressure Point já usa `Glyphs.reduceResistance(físico)`, que tem o mesmo subId, e um node mais fraco sobrescreveria a marca de 15%.
- O Flying Step tem `range=7` no `spells.xml` e o glifo A já chega a 7, então os nodes dele não aumentam o alcance.
- Os nodes `pushPlus`, `craneShield` e `dragonHeal` existem no motor mas ficaram sem node, porque as posturas não têm glifo (e portanto árvore); servem para quando elas ganharem.
- Os 132 nodes (11 × 12) estão em `403-spelltree-slots.lua`. Validado no harness (lupa): 0 erros/warnings e as 11 magias rodam com e sem nodes, nos glifos A e B e nas 3 posturas.

## Árvores do Bard (13 magias)
Mesmo esqueleto, em `data/lib/403-trees-bard.lua`, sobre o que é do Bard: o **Tempo** (os pontos que as canções acumulam e deixam os versos mais fortes), as **canções** (um verso tocado com uma canção ativa bate mais), o **conjunto** (cura, proteção, haste e mana para os aliados no raio das canções) e o **Encore** (repete versos). As 4 canções e o Requiem não têm glifo, então não têm árvore. Motor em `data/lib/403-bard.lua` (estende a tabela `Bard` de `386-bard.lua`): `Bard.cast(cid, nome)` (uma vez por cast, **depois** de validar o alvo), `Bard.strike(cid, nome, inimigos)` (depois do dano), `Bard.select/restore` e `Bard.duration` (lengthen). O `cast` guarda o glifo em `Bard.current` (apagado 1 ms depois) e `values`, `hit` e `maxTempo` leem os campos dali. `thrift` devolve 25% de `Bard.costs` (espelha o `spells.xml`).

| Eixo | Campos | Nodes |
|---|---|---|
| Tempo | `tempoGain`, `tempoMax` | pontos de Tempo a mais quando há canção tocando; +2 no máximo de Tempo durante o cast |
| Dano (dinâmico) | `damage`, `cadence`, `accompany`, `ensemble` | +2% por ponto de Tempo (além dos 3% do Tempo); +8% com canção tocando; +4% de dano **e cura** por outro aliado no raio das canções (até 5). `Glyphs.multiplier` é estendido no arquivo da árvore |
| Dano por alvo | `breaker` | +30% em alvo com 30% de vida ou menos |
| Conjunto | `partyMend`, `partyWard`, `partyHaste`, `partyMana` | você e os aliados no raio das canções (`Bard.allies`); subids novas 9403 (Bard Aegis) e 9404 (Bard Ward) |
| Controle | `slowAll`, `stunAll` | lentidão e parar via `Bard.slow` (**bosses são imunes**) |
| Você | `thrift`, `selfMend`, `purge`, `aegis`, `rush`, `lengthen`, `manaHit`, `sede`, `slain` | mana de volta, cura, limpeza, redução de dano, haste, buffs +25% |
| Próprios | `rallyGuard`, `finale`, `replayPlus` | escudo do Rally, Tempo do Crescendo e efeito do Encore |

Detalhes e armadilhas:
- **Encore**: `Bard.remember` guarda também o `current` do verso e `Bard.replay` o restaura antes de repetir, então o verso repetido usa os **nodes do verso** (dano, cura, slow...), e os nodes do Encore só mudam a força da repetição (`replayPlus`) e o que acontece ao lançá-lo. O Encore agora checa `Bard.hasReplay` antes do `cast`, para não gastar nodes de custo sem ter o que repetir.
- **Resonance** passa por `setCombatCallback`, então o `SpellBalance` já aplica o glifo e os nodes de dano; o callback dela usa `Bard.valuesNoBalance`, que não chama `Glyphs.multiplier`. Os demais danos passam por `Bard.hit`/`Bard.area`.
- As canções e os pulsos (`Bard.tick`) rodam fora de qualquer cast, então não recebem nodes (`Bard.current` é `nil` ali).
- Sem `shred`/`expose`: a Dissonant Chant já usa `Glyphs.reduceResistance` em todos os elementos, com o mesmo subId, e um node mais fraco a sobrescreveria.
- Os 156 nodes (13 × 12) estão em `403-spelltree-slots.lua`. Validado no harness (lupa): 0 erros/warnings e as 13 magias rodam com e sem nodes, nos glifos A e B, com e sem canção tocando.

## Árvores do Spiritblade (11 magias)
Mesmo esqueleto, em `data/lib/403-trees-spiritblade.lua`, sobre o que é do Spiritblade: as **lâminas** (quantas, quão rápido voltam, o quanto os golpes batem, as que Sheathe e Shatter gastam), a **Investida Espiritual** (Spirit Surge), a **consagração** (lâminas sagradas) e a espada. Bind Blade, Soulbind e Spectral Legion não têm glifo, então não têm árvore. Motor em `data/lib/403-spiritblade.lua` (estende a tabela `Spiritblade` de `387-spiritblade.lua`): `Spiritblade.cast(cid, nome)` (uma vez por cast, **depois** de validar o alvo), `Spiritblade.afterHit(cid, nome, inimigos)` (depois do dano; `Spiritblade.strike` já é o golpe de UMA lâmina), `Spiritblade.select/restore` (timers), `Spiritblade.duration`, `Spiritblade.healing` e `Spiritblade.keep`. O `cast` guarda o glifo em `Spiritblade.current` (apagado 1 ms depois) e `values`, `hit` e `strike` leem os campos dali. `thrift` devolve 25% de `Spiritblade.costs` (espelha o `spells.xml`).

| Eixo | Campos | Nodes |
|---|---|---|
| Lâminas | `bladeBoost`, `bladeGain`, `bladeKeep`, `quickRegen` | +15% nos golpes das lâminas da magia; uma lâmina volta na hora; Sheathe/Shatter deixam 1 lâmina; as que faltam voltam a cada 3 s |
| Dano (dinâmico) | `damage`, `bladestorm`, `surgeBurn`, `holyFury` | +3% por lâmina; +8% com a Investida ativa; +8% com as lâminas consagradas. `Glyphs.multiplier` é estendido no arquivo da árvore |
| Dano por alvo | `breaker` | +30% em alvo com 30% de vida ou menos |
| Inimigos | `slowAll`, `stunAll`, `shred` | lentidão e parar (bosses imunes); resistência ao tipo de dano das lâminas (físico ou sagrado) reduzida |
| Você | `thrift`, `selfMend`, `purge`, `aegis`, `rush`, `lengthen`, `manaHit`, `sede`, `slain` | mana de volta, cura, limpeza, redução de dano (subid nova 9503 Spirit Aegis), haste, buffs +25% |
| Próprios | `guardPlus`, `guardLong`, `holyPlus`, `surgePlus` | Orbit Guard (% por lâmina e duração), Consecrate (+ do bônus), Spirit Surge (+10% = 30% em vez de 20%, via `st.surgeBonus`) |

Detalhes e armadilhas:
- **Golpes passivos das lâminas** (`Spiritblade.tick`, 1 vez por segundo) rodam fora de qualquer cast, então **não recebem nodes**; só os golpes disparados pelas magias (Spirit Slash, Blade Volley, Piercing Flurry) recebem.
- **Cleaving Arc** passa por `setCombatCallback`, então o `SpellBalance` já aplica o glifo e os nodes de dano; o callback dela usa `Spiritblade.valuesNoBalance`, que não chama `Glyphs.multiplier`.
- Os golpes de lâmina em `addEvent` (Slash, Volley, Flurry) e os giros do Blade Dance restauram o `current` da magia.
- `Spiritblade.state(cid).surgeBonus` (novo) guarda o bônus do Surge; `multiplier()` o usa no lugar do 1,2 fixo.
- O `shred` usa o tipo de dano das lâminas (`Spiritblade.combat`); nenhuma outra magia do Spiritblade mexe na resistência, então não há conflito.
- Os 132 nodes (11 × 12) estão em `403-spelltree-slots.lua`. Validado no harness (lupa): 0 erros/warnings e as 11 magias rodam com e sem nodes, nos glifos A e B, com e sem Surge/Consagração.

## Árvores do Hunter (21 magias)
Mesmo esqueleto, em `data/lib/403-trees-hunter.lua`, sobre o que é do Hunter: as **armadilhas** (quantas, quanto duram, como disparam), a **marca** e o **Focus** (a presa que apanha mais, os pontos que os tiros grandes gastam) e o **pet**. Call Pet, Pet: Attack, Pet: Heel, Field Dressing e Healing Salve não têm glifo, então não têm árvore. Motor em `data/lib/403-hunter.lua` (estende a tabela `Hunter` de `388-hunter.lua`): `Hunter.cast(cid, nome)` (uma vez por cast, **depois** de validar o alvo), `Hunter.strike(cid, nome, inimigos)` (depois do dano), `Hunter.select/restore` (timers), `Hunter.duration`, `Hunter.healing` e `Hunter.afterSpring`. O `cast` guarda o glifo em `Hunter.current` (apagado 1 ms depois) e `values`, `hit`, `addFocus`, `focusMult`, `mark`, `maxTraps`, `placeTrap` e `placeTraps` leem os campos dali. `thrift` devolve 25% de `Hunter.costs` (espelha o `spells.xml`).

| Eixo | Campos | Nodes |
|---|---|---|
| Armadilhas | `trapMore`, `trapMax`, `trapLong`, `trapQuick`, `salvage`, `slowAll`/`stunAll` | +1 armadilha por magia; +2 no chão; +5 s de duração; armada na hora; 1,5% de mana por armadilha que dispara; os monstros ao lado dela ficam lentos ou parados |
| Marca e Focus | `markPlus`, `markLong`, `markMax`, `markHit`, `focusPlus`, `focusCap`, `focusPower`, `focusStart` | +% e +segundos da marca, marcas ao mesmo tempo, marca a presa que você atinge; +1 Focus por acerto (e no máximo); +5% por ponto nos tiros grandes; Focus ao lançar |
| Dano (dinâmico) | `damage`, `focusFire`, `packFury`, `ambush` | +2% por ponto de Focus; +8% com o pet em campo; +3% por armadilha no chão (até 4). `Glyphs.multiplier` é estendido no arquivo da árvore |
| Dano por alvo | `markHunter`, `hunger` | +8% contra presa marcada; +30% em alvo com 30% de vida ou menos |
| Pet | `petMend`, `petAegis`, `petHaste` | cura, proteção (subid nova 9611) e haste do pet ao lançar |
| Você | `thrift`, `selfMend`, `aegis`, `rush`, `lengthen`, `manaHit`, `sede`, `slain` | mana de volta, cura, redução de dano (subid nova 9610 Hunter Aegis), haste, buffs +25% |
| Próprios | `eagleAmp`, `bondBonus`, `tameBonus` | Eagle Eye (+% de dano), Wild Bond (25% em vez de 20%, via `st.bondBonus`) e Tame (+pontos de chance) |

Detalhes e armadilhas:
- **As armadilhas disparam com os nodes que tinham quando foram postas**: `Hunter.placeTrap` guarda o glifo (com os nodes) em `trap.glyph`, e `Hunter.spring` o torna o `current` enquanto a armadilha trabalha (e `trap.token` para o fogo, que pulsa em `addEvent`). O `slowAll`/`stunAll`/`salvage`/`sede` do glifo são aplicados por `Hunter.afterSpring`.
- **Sem `expose`**: a marca usa `Hunter.weaken` (todos os elementos) e as armadilhas Frost/Poison já usam o mesmo subId; um node a mais sobrescreveria a marca.
- Os subids 9604 e 9605 já eram dos escudos do pet; os escudos novos usam 9610 e 9611.
- O dano do pet (`HunterPets.cast`) passa por `Hunter.hit`, então os nodes da magia Pet Skill valem nele; a segunda repetição (echo) restaura o `current`.
- Os 252 nodes (21 × 12) estão em `403-spelltree-slots.lua`. Validado no harness (lupa): 0 erros/warnings e as 21 magias rodam com e sem nodes, nos glifos A e B, com e sem pet; as armadilhas foram disparadas de verdade.

## Árvores do Knight (12 magias)
Mesmo esqueleto, em `data/lib/403-trees-knight.lua`, sobre o que é do Knight: o **tanque**. **Escudo** (mais dano e cura com ele, ou sem ele), **segurar a linha** (mais forte com inimigos em volta), **armadura** (pele física, skill de escudo, a proteção da party inteira), **provocar** (todo inimigo atingido, ou todo monstro por perto, passa a te atacar) e a resistência física e o sangramento dos inimigos. Magias: Whirlwind Throw, Brutal Strike, Groundshaker, Berserk, Fierce Berserk, Bruise Bane, Wound Cleansing, Fair Wound Cleansing, Intense Wound Cleansing, Charge, Protector e Blood Rage (Challenge, Mass Challenge e Haste não têm glifo, logo sem árvore). Motor em `data/lib/403-knight.lua` (tabela `Knight` nova): `Knight.cast(cid, chave)` (uma vez por cast), `Knight.strike(cid, chave, inimigos [, {fmin, fmax}])` (depois do dano; `fmin/fmax` são os fatores da fórmula, para o sangramento), `Knight.enemiesAround`, `Knight.hasShield`, `Knight.average`.

| Eixo | Campos | Nodes |
|---|---|---|
| Dano e cura (dinâmico) | `bastion = {percent, max}`, `shielded`, `bare`, `unbroken` | +4% por inimigo a 2 sqm (até 5); ×1,2 com escudo; ×1,2 sem escudo; ×1,15 com 75%+ de vida. `Glyphs.multiplier` é estendido no arquivo da árvore (kinds `damage` e `healing`) |
| Nos atingidos | `shred`, `slowAll`, `stunAll`, `provoke`, `bleedOn` | resistência **física** reduzida, lentidão, parar, forçar o monstro a te atacar, sangramento de 40% do dano médio da magia |
| Defesa ao lançar | `aegis`, `plate`, `fortify`, `mend`, `regrow`, `cleanseSelf` | menos dano de todo elemento, menos dano físico, +25% de skill de escudo, cura, regeneração por segundo, limpar condições |
| Party | `partyWard`, `partyMend`, `partyHaste`, `cleanseParty` | a você e à party a até 4 sqm |
| Controle e utilidade | `taunt = {range}`, `rush` | provoca os monstros a 3 sqm ao lançar; haste |
| Caster | `thrift`, `manaHit`, `sede`, `slain` | mana de volta, mana e vida por acerto e por kill |

Detalhes e armadilhas:
- Como os scripts já liam o glifo com `Glyphs.get(cid, KEY)`, os campos dos nodes chegam neles sem contexto. Os que montavam um combat **no load** com o valor do glifo base (`chain.damage` do Whirlwind Throw, `execute.damage` do Brutal Strike, `longer.duration` do Charge, `melee`/`leech` do Blood Rage) agora montam um por valor, sob demanda (cache), porque os nodes mudam esses números.
- Subids novas: 9701 (Knight's Aegis), 9702 (Iron Skin), 9703 (Raised Shield), 9704 (Shield Wall).
- Berserk e Rampage (glifo B): os golpes repetidos só aplicam o `Knight.strike` no primeiro; os nodes de "mais um golpe" multiplicam o dano de cada golpe (0,8 e 0,85), então o total sobe sem explodir.
- Os 144 nodes (12 × 12) estão em `403-spelltree-slots.lua`.

## Árvores do Paladin (12 magias)
Mesmo esqueleto, em `data/lib/403-trees-paladin.lua`, sobre o que é do Paladin: o **Fervor** (os builders enchem mais rápido; os finishers batem mais por stack e guardam parte dele), os **estilos** e os **Aspectos** (mais dano no estilo/aspecto escolhido), a luz sagrada que persiste (o *afterglow*, a perda de resistência a sagrado e física) e um toque leve de party (o Clérigo é o especialista em grupo). Magias: Ethereal Spear, Radiant Strike (builders), Divine Missile, Divine Caldera, Divine Grenade, Strong Ethereal Spear, Wrath of Heaven (finishers), Sacred Weapon, Shield of Dawn, Aura of Devotion, Avenging Wrath e Divine Bulwark (buffs). Os 3 Aspectos não têm glifo. Motor em `data/lib/403-paladin.lua` (estende a tabela `Paladin` de `384-paladin.lua`): `Paladin.cast(cid, chave)` (uma vez por cast, **depois** de gastar o Fervor), `Paladin.strike(cid, chave, inimigos [, {fmin, fmax}])`, `Paladin.finisher(cid, chave, por)` (gasta o Fervor e devolve o multiplicador; os finishers chamam isto no lugar de `Paladin.consume`) e `Paladin.duration` (para o `lengthen`).

| Eixo | Campos | Nodes |
|---|---|---|
| Dano (dinâmico) | `zeal`, `stanceEdge = {guardian, crusader, sentinel}`, `aspectEdge = {wrath, mercy, vigil}`, `crusade = {percent, max}` | +4% por stack de Fervor (só builders: nos finishers o Fervor já foi gasto); ×1,12 no estilo; ×1,12 com o Aspecto; +4% por aliado a 5 sqm (até 5) |
| Fervor | `fervorGain`, `fervorPower`, `fervorKeep`, `fervorKill` | +Fervor por cast; finishers +5% por stack gasto; 40% do Fervor gasto continua; Fervor ao matar |
| Nos atingidos | `shred`, `slowAll`, `stunAll`, `afterglow = {percent, delay}` | resistência a sagrado (física nas lanças) reduzida, lentidão, parar, segundo golpe sagrado de 35% do dano 1 s depois |
| Você | `thrift`, `mend`, `regrow`, `cleanseSelf`, `aegis`, `rush`, `manaHit`, `sede`, `slain`, `mercyHeal` | mana de volta, cura, regeneração, limpar condições, redução de dano, haste, mana e vida por acerto e por kill |
| Party | `partyMend`, `partyWard`, `partyHaste` | a você e à party a até 4 sqm |
| Buffs | `lengthen` | multiplica a duração do buff (Aura of Devotion) |

Detalhes e armadilhas:
- **Ordem no script dos finishers**: `Paladin.finisher` (gasta o Fervor) → o dano → `Paladin.cast` → `Paladin.strike`. O `fervorGain` do cast entra depois do gasto, então vale como Fervor para a próxima magia.
- O `fervorKeep` devolve o Fervor na hora, mas o dano da própria magia já conta a pilha inteira.
- O Ethereal Spear, o Divine Missile e o Strong Ethereal Spear passaram a coletar os atingidos por um callback de alvo (`CALLBACK_PARAM_TARGETCREATURE`); o Divine Grenade coleta na explosão (os nodes valem só na primeira explosão, não na gêmea).
- Combats montados no load com valor do glifo base agora têm cache por valor: `execute.damage` do Ethereal Spear e `twin.percent` do Divine Grenade.
- Subids novas: 9751 (Radiant Aegis) e 9752 (Shared Light).
- Os 144 nodes (12 × 12) estão em `403-spelltree-slots.lua`.
- Validado em harness (lupa): 0 erros e 0 avisos no `SpellTree.checkAll`, as 24 magias rodam nos dois glifos, com e sem nodes, com e sem escudo, e os efeitos principais foram conferidos contra o valor sem nodes. Falta testar no servidor.
