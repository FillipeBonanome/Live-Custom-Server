# Vocação Blood Mage (e promoção Sanguinarch)

> Vocação **secreta**. As magias, os glifos, a lib e a vocação estão implementados; **falta um NPC de glifos.** O desbloqueio é a conquista escondida `blood_moon_pact` (ver abaixo). Não foi testada num servidor rodando: a sintaxe de todos os arquivos e a execução de cada magia (com e sem glifo) foram checadas com um servidor simulado.

## O que é
Caster **físico à distância** que paga as magias com **vida** (não mana). Pouco controle, sustain média, dano moderado, debuffs leves. O dano escala com **magic level** (`level / 5 + magic level × 1.4`). Diferente do Berserker (corpo a corpo, axe, passivos de leech e Rage), o Blood Mage ataca de longe, não tem leech passivo (só nas magias) e vive de um ciclo próprio: **Sangramento → poças de sangue → Saciedade**.

| Id | Nome | Premium | Promoção de |
|---|---|---|---|
| 21 | Blood Mage | não | |
| 22 | Sanguinarch | sim | Blood Mage (`fromvoc="21"`); também usa todas as magias do Blood Mage |

Definidas em `data/XML/vocations.xml`. `isBloodMage(cid)` em `data/lib/031-vocations.lua` vale para as duas.

## Atributos (valores propostos)
| | Blood Mage | Sanguinarch | Knight (comparação) |
|---|---|---|---|
| Vida por level | 14 | 14 | 15 |
| Mana por level | 6 | 6 | 5 |
| Cap por level | 20 | 20 | 25 |
| Regen de vida | 6 a cada 2s | 9 a cada 2s | 6 a cada 2s |
| Regen de mana | 2 a cada 3s | 3 a cada 3s | |
| Mana multiplier (velocidade do magic level) | 1.4 | 1.4 | 3.0 |
| Soul máximo | 100 | 200 | |
| Perda na morte | normal | -30% | |

Skills: shielding 2.0, fist 1.5, club/sword/axe/distance 4.0, fishing 1.1. A mana só serve para as curas clássicas; todas as outras magias gastam vida.

**Buffs gastam só vida** (decisão: nenhuma magia do Blood Mage gasta mana, exceto `exura` e `exura gran`).

## Regras do custo em vida
- `healthpercent` em `data/spells/spells.xml`: % da vida máxima. A magia **não pode ser lançada** com vida igual ou menor que o custo e **nunca mata** o caster (o custo é limitado a `vida - 1`).
- As curas clássicas `exura` (Light Healing) e `exura gran` (Intense Healing) custam **mana**.

## Mecânicas (lib `data/lib/379-bloodmage.lua`)
- **Sangramento** (`kor`): dano físico contínuo de `poder × 0.12` por stack, 1 vez por segundo, por 5 s (condition `CONDITION_PHYSICAL`, `data/lib/290-bleed.lua`). Até **3 stacks** (Sanguinarch: **5**). Cada novo stack renova a duração. As magias marcam o alvo e outras o aproveitam (Blood Lance, Sanguine Burst, Last Rite).
- **Poças de sangue:** item de poça com o fluido de sangue (sorteia entre os sprites `2016`, `2019`, `2025` e `2028`), criado pelo Blood Rain, Sanguine Burst e Blood Wave. Duram **20 s** (a lib remove a poça; o item 2016 sozinho duraria bem mais) e há um limite de 120 vivas no servidor. Poças de **qualquer** Blood Mage podem ser bebidas.
- **Saciedade** (0 a 100): sobe ao beber poças (+1 por poça, +3 as do Blood Rain) e cai 1 ponto a cada 3 s (calculado pelo tempo decorrido, nos storages `52230` e `52231`). A faixa dá bônus de **dano e de leech das magias** (o leech é só das magias, não é passivo):

| Faixa | Saciedade | Dano das magias | Leech das magias | Extra |
|---|---|---|---|---|
| Starving | 0–24 | | | |
| Satiated | 25–49 | +5% | | |
| Saturated | 50–74 | +10% | +5% | |
| Ecstasy | 75–100 | +20% | +8% | Blood Feast alcança +2 sqm |

  Aparece em `!buffs` (buff "Satiety: faixa") e numa mensagem ao beber.
- **Frenesi:** abaixo de 40% de vida, +15% de dano e +5% de leech nas magias.
- **Crimson Pact** soma +5% de leech nas magias enquanto dura.

## Magias
Todas `prem="0"` (a Sanguinarch usa as mesmas). Níveis e custo em % da vida máxima. Arquivos em `data/spells/scripts/bloodmage/`, spell ids **273 a 283**.

| Magia | Palavras | Lvl | Custo | Cd | Efeito |
|---|---|---|---|---|---|
| Light Healing | `exura` | 9 | mana | 1s | Cura clássica |
| Intense Healing | `exura gran` | 11 | mana | 1s | Cura clássica mais forte |
| Blood Bolt | `exori sang` | 8 | 4% | 2s | Projétil físico em 1 alvo (range 4), poder × 0.7 a 1.2. Cura 25% do dano |
| Hemorrhage | `exori kor` | 14 | 5% | 4s | Golpe leve (× 0.3 a 0.6) que dá 1 stack de Sangramento |
| Blood Lance | `exori kor sang` | 22 | 7% | 3s | Linha de 5 sqm que atravessa (× 0.9 a 1.5). Quem sangra leva +15% de dano |
| Crimson Pact | `utito kor sang` | 26 | 6% | 20s | Buff de 12 s: +15% de dano físico e +5% de leech nas magias (buff `8950`) |
| Sanguine Burst | `exevo mas sang` | 30 | 9% | 5s | Explosão 3x3 no alvo (× 0.8 a 1.4, até +25% pela vida perdida). **Consome o Sangramento** (cada stack soma × 0.25) e deixa 1 a 3 poças |
| Sanguine Shield | `utamo sang` | 34 | 12% | 15s | 8 s com 20% menos dano de todo elemento (buff `8951`) |
| Bloodletting | `exana kor` | 42 | 5% | 12s | Maldição leve em 1 alvo por 6 s: -10% de velocidade e +8% de dano físico recebido (só monstros). Não causa dano |
| Blood Wave | `exevo kor hur` | 46 | 10% | 6s | Cone de wave (× 1.0 a 1.7) que dá 1 stack de Sangramento e deixa até 2 poças |
| Blood Feast | `exura mas sang` | 55 | 6% | 30s | **Instantâneo.** Bebe as poças em 4 sqm, inclusive o sangue que já está no chão (itens `2019`, `2020` e `2021` com fluido de sangue, 1 ponto cada). Buff de 10 s (buff `8952`): +1 magic level por poça (até +8), +4% de velocidade por poça (até +40%) e 2 de vida por segundo por poça (até 15). Sem poças, falha sem custo |
| Blood Rain | `exevo gran mas sang` | 60 | 15% | 25s | **Chuva de sangue densa** raio 5 (11x11) por 6 s no ponto onde foi lançada: **120 gotas** caem em momentos e tiles aleatórios (`CONST_ANI_EXPLOSION` vindo do céu e `CONST_ME_DRAWBLOOD` onde toca o chão). Só quando a gota **toca o chão** ela pode deixar uma poça (20% das gotas), num sprite de poça aleatório. 1 pulso por segundo de dano (× 0.35 a 0.6) e 25% de chance de Sangramento por pulso. O caster fica 30% mais lento |
| Last Rite | `exevo gran mas kor` | 100 | 30% | 60s | Ultimate: explosão raio 3 em volta (× 2.5 a 3.8) que consome o Sangramento (cada stack × 0.5), cura 15% da vida máxima e enche a Saciedade (10 + 8 por stack, até +40) |

Observação sobre armor: o dano é físico e os monstros o reduzem pela armor/resistência. Para não depender de "ignorar armor" (não é possível por Lua), o kit usa a **vulnerabilidade a físico** (`Glyphs.reduceResistance`, só em monstros): Bloodletting (+8%) e os glifos Crimson Mark e Open Veins.

## Glifos (um por magia, A e B com propósitos diferentes)
`data/lib/403-glyphs.lua`, chave `bloodmage/<script>`, vocação 21. Detalhe na tabela do Blood Mage em [42-glifos.md](42-glifos.md). Cada par mistura propósitos distintos (sustain × dano contínuo, alcance × sustain, área × recurso, controle × vulnerabilidade...), nunca dois do mesmo tipo.

## Pendências
1. ~~Desbloqueio~~ **Feito:** conquista escondida `blood_moon_pact` ("Pact of the Blood Moon", 15 pontos, `data/XML/achievements.xml`): ter na conta um **Necromancer e um Berserker, ambos nível 50+**. Duas conquistas escondidas de nível (`blood_req_necromancer`, `blood_req_berserker`) marcam cada um; `data/lib/380-bloodpact.lua` (`checkBloodPact`, chamado no login e no `onAdvance` de `advancesave.lua`) concede `blood_moon_pact` quando as duas existem. Promovidos contam; contas antigas recebem no próximo login de um dos dois. A vocação tem `secret="blood_moon_pact"` em `vocations.xml`: o Account Manager só a lista e só aceita o nome dela para contas com a conquista (a promoção Sanguinarch vem pela promoção). Para testar sem a conquista: `!testvoc Blood Mage 100`.
2. **NPC de glifos** do Blood Mage (os outros têm um mestre por vocação; staff com access 4 usa os glifos sem NPC).
3. **Promoção:** hoje a Sanguinarch muda 5 stacks de Sangramento, regen maior, soul 200 e perda de morte -30%. O que mais ela deve ganhar (as magias cortadas Blood Bolt Gran, Hemorrhage Gran e Vampiric Mist podem voltar aqui).
4. **Testar no servidor** e ajustar o dano: Blood Bolt dá ~72 a 124 de dano no nível 100 com magic level 60 (sem bônus).
5. Uma morte por Sangramento ainda **não** deixa poça (exigiria um creaturescript de kill).
