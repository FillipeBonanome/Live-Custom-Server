# Balanceamento de dano das classes (log de nerfs e buffs)

> Rodadas 1, 1b e 2: 2026-11-30. Baseada na simulação de dano das magias (artifact "Dano das Classes"): rotação gulosa de 180 s com as fórmulas dos scripts, nível 100, 1 inimigo, 100% de treino, **só magias** (sem ataque básico, runas, glifos, buffs, críticos nem status elementais). Faixa alvo: classes dentro de cerca de ±25% da mediana do grupo, com exceções de desenho (suporte e tank ficam abaixo). **Não testado no servidor**: só a sintaxe dos scripts foi checada.

## Princípios usados
- **Cleric é suporte:** o dano dele cai para a metade e as curas ficam intactas.
- **Archer tem a maior variabilidade elemental** (burn, venom, frost, shock e reações elementais, que o gráfico não conta): a margem de dano base fica menor para compensar o que o simulador não vê.
- **Blood Mage tem sustain alta** (leech) e **não gasta mana**: o buff é menor que o das outras classes que estavam abaixo.
- **Berserker e Blood Mage pagam só com vida**, sem mana e sem poção de mana: rendem mais por recurso gasto, então o Berserker (que já estava no topo) leva um corte pequeno.
- **Geomancer é mage tank:** dano claramente abaixo dos outros mages.
- **Hydromancer, Knight e Paladin ficam como estão** (suporte por desenho; Knight e Paladin dependem de ataque básico, que o gráfico não mede).

## Log de mudanças

| # | Classe | Tipo | Mudança | Antes → depois (DPS, nível 100, 1 inimigo) | Motivo |
|---|---|---|---|---|---|
| 1 | **Archer** | Nerf | Dano base das magias × 0,80 (`SpellBalance.vocation[17]`; **rodada 2: 0,68**) | 382 → 256 (junto com o item 2) | +81% da mediana; variabilidade elemental fora do cálculo |
| 2 | **Archer** | Nerf | Cooldown de grupo das magias de dano de 1000 ms para 1500 ms (`spells.xml`: Elemental Shot, Piercing Arrow, Twin Shot, Arrow Fan, Rain of Arrows, Overcharge Shot) | (incluído acima) | O grupo de 1 s era metade do dos mages (2 s) e dobrava o ritmo de lançamento |
| 3 | **Geomancer** | Nerf | Dano das magias × 0,65 (`SpellBalance.vocation[19]`). Curas (Earthen Mend, Gem Resonance) intactas | 251 → 163 | Era +85% da mediana e ainda é o tank |
| 4 | **Cleric** | Nerf | Dano × 0,50 em Holy Ray, Divine Lance, Holy Nova, Rain of Light, Celestial Hammer, Pillar of Light, Judgment, Sacred Wave e Divine Tempest (`SpellBalance.damageSpells`). Curas intactas | 217 → 109 | É suporte; Holy Nova e Rain of Light (cooldown de 2 s, área grande) dominavam em grupo |
| 5 | **Berserker** | Nerf | Dano das magias × 0,90 (`SpellBalance.vocation[15]`; **rodada 2: 0,65**) | 289 → 262 | Perto do topo e sem custo de mana |
| 6 | **Blood Mage** | Buff | Dano das magias × 1,20 (`SpellBalance.vocation[21]`) | 76 → 92 | −44% da mediana; buff limitado por ter sustain alta e custo só em vida |
| 7 | **Dragon Knight** | Buff | Dano das magias × 1,30 (`SpellBalance.vocation[23]`) | 113 → 147 | −46% da mediana, e o gráfico não conta os status do vínculo |

### Efeito simulado (DPS sustentado, 1 inimigo / 5 inimigos)

| Classe | Nível 50 | Nível 100 | Nível 200 |
|---|---|---|---|
| Archer | 162 → 101 / 451 → 326 | 382 → 256 / 906 → 665 | 582 → 391 / 1403 → 1031 |
| Geomancer | 122 → 79 / 403 → 262 | 251 → 163 / 775 → 504 | 384 → 250 / 1229 → 799 |
| Cleric | 111 → 56 / 536 → 268 | 217 → 109 / 1063 → 532 | 422 → 211 / 2086 → 1043 |
| Berserker | 150 → 136 / 460 → 415 | 289 → 262 / 944 → 852 | 431 → 391 / 1407 → 1269 |
| Blood Mage | 30 → 35 / 128 → 154 | 76 → 92 / 343 → 412 | 153 → 183 / 686 → 824 |
| Dragon Knight | 57 → 74 / 204 → 266 | 113 → 147 / 364 → 473 | 168 → 218 / 544 → 708 |

Resultado no nível 100 contra 1 inimigo: mages de 3,3× entre a mais forte e a mais fraca para 2,2×; kinas e rangeds ficam com Assassin 286, Berserker 262, Archer 256 no topo (antes Archer isolado em 382).

## Rodada 1b: +30% no dano geral (2026-11-30)

Pedido do usuário: aumentar o dano geral em cerca de 30%.

| # | Escopo | Tipo | Mudança | Onde |
|---|---|---|---|---|
| 8 | **Todas as classes** (as 13) | Buff | Dano das magias × 1,30, **só para jogadores** (`SpellBalance.playerDamage = 1.3`). Os monstros não mudam, mesmo passando pelo mesmo `SpellBalance` | `data/lib/402-spell-balance.lua` |

O multiplicador soma com os ajustes por classe da rodada 1 (por exemplo, o Archer fica com 0,8 × 1,3 = 1,04 do dano original). Como é igual para todos, as proporções entre as classes não mudam.

Ganchos que foram preciso acrescentar para valer em todas as classes: `Assassin.values` e `Hydromancer.values` (a cura do Hydromancer não é escalada), `Necro.damageValues` (Corpse Explosion, Death Tornado, Rain of Poison e Soul Siphon) e o veneno do Necromancer (`Necro.poisonTick`). As magias de fórmula (Sorcerer, Druid, Paladin, Knight, Cleric, Necromancer e as runas) já passavam pelo `SpellBalance`.

DPS sustentado depois das duas rodadas (1 inimigo / 5 inimigos, nível 100): Assassin 372 / 921, Berserker 335 / 1102, Archer 333 / 864, Dragon Knight 191 / 615, Knight 177 / 839, Paladin 87 / 232, Sorcerer 232 / 1046, Geomancer 212 / 655, Necromancer 177 / 884, Druid 170 / 851, Cleric 141 / 691, Blood Mage 119 / 535, Hydromancer 103 / 423.

**Fora do +30%:** ataques básicos (arma), status e dano ao longo do tempo que não passam por `values` (burn, venom e reações do Archer, status do Dragon Knight, sangramento do Berserker), dano de summons e curas. **Efeito colateral:** os jogadores ficam 30% mais fortes contra os monstros em geral, então a hunt rende mais rápido; se a progressão ficar rápida demais, subir a vida dos monstros ou baixar o `playerDamage`.

## Rodada 2: Berserker e burst do Archer (2026-11-30)

Pedido do usuário: Berserker abaixo de Archer e Assassin no geral, uns 30% acima do Dragon Knight; burst do Archer não maior que o do Assassin.

| # | Classe | Tipo | Mudança | Antes → depois (DPS, nível 100, 1 inimigo, já com o +30% geral) | Motivo |
|---|---|---|---|---|---|
| 9 | **Berserker** | Nerf | Multiplicador da classe de 0,90 para 0,65 (`SpellBalance.vocation[15]`) | 335 → 247 | Estava no nível do Archer e 75% acima do Dragon Knight |
| 10 | **Archer** | Nerf | Multiplicador da classe de 0,80 para 0,68 (`SpellBalance.vocation[17]`) | 333 → 283; burst de 10 s 5171 → 4395 | O burst passava o do Assassin (4712); ficou em 93% dele |

Resultado simulado (DPS sustentado, Assassin / Archer / Berserker / Dragon Knight):

| Cenário | Assassin | Archer | Berserker | Dragon Knight | Berserker ÷ Dragon Knight |
|---|---|---|---|---|---|
| Nível 100, 1 inimigo | 372 | 283 | 247 | 191 | 1,29 |
| Nível 100, 3 inimigos | 622 | 530 | 498 | 413 | 1,20 |
| Nível 100, 5 inimigos | 921 | 734 | 801 | 615 | 1,30 |
| Nível 200, 1 inimigo | 567 | 432 | 369 | 284 | 1,30 |

O burst do Archer fica abaixo do Assassin em todos os cenários testados (níveis 50 a 200, 1 a 8 inimigos), no máximo 96% dele.

**Onde a meta não fecha:** o Berserker fica abaixo do Assassin sempre, mas passa o Archer em grupos de 5 ou mais inimigos (801 contra 734 no nível 100) e em níveis baixos (nível 50, 1 inimigo: 129 contra 112). Isso vem do desenho: o Berserker tem várias magias de área de cooldown curto e o Archer perdeu ritmo com o cooldown de grupo de 1,5 s. Se quiser o Berserker abaixo do Archer também em grupo, o caminho é reduzir só as magias de área dele (Whirlwind, Ground Slam, Savage Leap, Earthshatter, Titan's Wrath), sem baixar o dano em alvo único.

## Onde está cada ajuste
| Arquivo | O que mudou |
|---|---|
| `data/lib/402-spell-balance.lua` | `vocation[15, 17, 19, 21, 23]`, nova tabela `damageSpells` (multiplicador só do dano de uma magia), `SpellBalance.classDamage(cid)` e o uso de `damageSpells` em `SpellBalance.multiplier` |
| `data/lib/375-berserker.lua`, `376-archer.lua`, `378-geomancer.lua`, `379-bloodmage.lua`, `382-dragonknight.lua` | A função `values` de cada classe multiplica o dano por `SpellBalance.classDamage`. Em Archer e Geomancer o parâmetro novo `raw` evita escalar as curas |
| `data/spells/scripts/archer/verdant mend.lua`, `greater verdant mend.lua` | Passam `raw = true` (cura sem o multiplicador) |
| `data/lib/372-cleric.lua` | `Cleric.damageValues(cid, key, ...)`, usada pelas magias que calculam o próprio dano |
| `data/spells/scripts/attack/rain of light.lua`, `judgment.lua`, `pillar of light.lua`, `divine tempest.lua` | Dano passa por `Cleric.damageValues`. As magias do Cleric que usam `setAttackFormula` já passam pelo `SpellBalance` |
| `data/spells/spells.xml` | Archer: `groupcooldown` 1000 → 1500 nos ids 214, 215, 216, 219, 220 e 222 |

Para ajustar depois, basta mudar os números em `402-spell-balance.lua` (e o `groupcooldown` no `spells.xml`); `/reload spells` ou reiniciar o servidor.

## O que este ajuste não cobre
- **Status e dano ao longo do tempo** das vocações novas: burn, venom, frost e reações do Archer, status do Dragon Knight, sangramento e leech do Berserker, Blood Mage e Assassin ficam como estavam (não passam por `values`).
- **Ataque básico:** não entra na simulação. Knight, Paladin e Archer dependem muito dele; por isso Knight e Paladin não foram mexidos.
- **Paladin e Knight** continuam abaixo da mediana só nas magias (67 e 136): decisão de desenho pendente.
- **Berserker (262) e Assassin (286)** continuam acima da mediana do grupo; revisar depois de medir com ataque básico.
- Contagem do Cleric: `Judgment`, `Pillar of Light` e `Divine Tempest` somam uma constante fixa ao dano (não é piso); o simulador usa isso desde esta rodada.

## Próximas rodadas
1. Medir de novo no servidor (ou com o ataque básico no simulador).
2. Decidir o Paladin e o Knight.
3. Rever o Cleric se o suporte (curas) ficar fraco com o dano pela metade.
