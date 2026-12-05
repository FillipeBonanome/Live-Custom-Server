# Cobertura de hunts por level, sugestões de hunts novas e dano por elemento das classes

Gerado pela calculadora de hunts (doc 65): `hunt_suggestions.py` (cobertura e sugestões), `class_elements.py` (elementos das classes) e as abas **Classes** e **Sugestões** da página. Vale a ressalva de sempre: o modelo não foi calibrado no servidor.

## Faixas de level com poucas hunts
Hunts por faixa de level recomendado (307 hunts analisadas: 8 spawns ou mais, sem bosses, sem a área de teste). A referência é a mediana das faixas de 30 a 140, cerca de 17 hunts por 10 levels; uma faixa entra na lista quando tem menos de 60% disso.

| Faixa | Hunts |
|---|---|
| 1-10 | 3 |
| 10-20 | 11 |
| 20-30 | 7 |
| 30-40 | 13 |
| 40-50 | 19 |
| 50-60 | 21 |
| 60-70 | 17 |
| 70-80 | 21 |
| 80-90 | 17 |
| 90-100 | 16 |
| 100-120 | 35 |
| 120-140 | 22 |
| 140-160 | 17 |
| 160-180 | 15 |
| 180-200 | 11 |
| 200-225 | 10 |
| 225-250 | 17 |
| 250-300 | 18 |
| 300-350 | 13 |
| 350-400 | 1 |

Faixas com poucas hunts (da mais deficitária para a menos):

| Faixa | Hunts | Referência | Densidade |
|---|---|---|---|
| 350-400 | 1 | ~85 | 1% |
| 300-350 | 13 | ~85 | 15% |
| 1-10 | 3 | ~15 | 20% |
| 250-300 | 18 | ~85 | 21% |
| 200-225 | 10 | ~42 | 24% |
| 180-200 | 11 | ~34 | 32% |
| 225-250 | 17 | ~42 | 40% |
| 20-30 | 7 | ~17 | 41% |
| 160-180 | 15 | ~34 | 44% |
| 140-160 | 17 | ~34 | 50% |

Leitura: as faixas mais críticas são **350-400** (1 hunt só), **1-10** (3 hunts, e nenhuma é segura abaixo do level 7), **250-350** (31 hunts em 100 levels), **200-225** (10 hunts) e **20-30** (7 hunts). A densidade cai de forma natural a partir do level 140, mas a queda é brusca depois do 200 e o fim do jogo (350 a 400) está praticamente sem conteúdo próprio.

## Hunts sugeridas (sem bosses)
Para cada faixa com poucas hunts o gerador escolhe monstros que **não são bosses** (fora de pastas de boss, arena, trap, rift, dungeon, summons e quest, fora dos monstros com IA de boss do servidor em `MonsterAI.register`, e fora de nomes de boss conhecidos), com level compatível com o nível alvo (nível do monstro x pull^0,655, como no doc 32), XP e gold por kill dentro da tendência dos monstros do mapa, sem resistir demais às classes e sem fugir ou ficar invisível, preferindo os que ainda não têm spawn. Cada sugestão é 28 + 14 spawns (ou 40 de um só), respawn de 60 s. O XP/h é a estimativa sem rota calibrada por x0.80 (a razão entre a conta com rota e a sem rota nas hunts existentes); os índices comparam com a tendência do mapa (1,0 = normal para o level).

| Level rec. | Monstros | XP/h | Gold/h | Índice XP / gold | Monstros ainda sem spawn no mapa |
|---|---|---|---|---|---|
| ~12 | Frost Troll x28 (lvl 6) + Rotworm x14 (lvl 7) | 0.07 M | 17 mil | 1.32 / 0.64 | Frost Troll |
| ~19 | Chakoya Windcaller x28 (lvl 10) + Elf x14 (lvl 10) | 0.12 M | 47 mil | 1.13 / 1.03 | Chakoya Windcaller |
| ~22 | Minotaur Poacher x28 (lvl 11) + Orc Shaman x14 (lvl 13) | 0.17 M | 46 mil | 1.20 / 0.85 | Minotaur Poacher, Orc Shaman |
| ~28 | Sibang x28 (lvl 15) + Nomad x14 (lvl 15) | 0.22 M | 52 mil | 1.13 / 0.74 | Nomad |
| ~179 | Knight x28 (lvl 86) + War Golem x14 (lvl 89) | 3.61 M | 506 mil | 1.11 / 0.84 | Knight |
| ~185 | Serpent Spawn x28 (lvl 91) + Midnight Asura x14 (lvl 88) | 4.04 M | 545 mil | 1.18 / 0.87 | — |
| ~192 | Behemoth x28 (lvl 88) + Medusa x14 (lvl 104) | 3.85 M | 421 mil | 1.06 / 0.64 | — |
| ~349 | Crypt Warrior x28 (lvl 144) + Dark Torturer x14 (lvl 134) | 8.10 M | 943 mil | 0.91 / 0.72 | — |

**Sem sugestão** (não há monstros adequados que não sejam bosses): alvos de level 8, 220, 262, 285, 310, 365, 385, 410. Acima do level 220 os monstros existentes ou já estão em muitos spawns ou não pagam o suficiente para o level; para essas faixas é preciso **criar monstros novos** (ou subir o pull), e não só espalhar spawns. Abaixo do level 10 faltam monstros que deem gold.

## Dano de cada classe por elemento
A aba **Classes** mostra, para cada classe, a divisão do dano por elemento em duas versões: o **levantamento das magias** (para cada magia de dano de `spells.xml` conta uma vez para os elementos que o script usa, e dá a magia às vocações que a lançam; as classes novas definem parte dos elementos nas libs `data/lib/37x-38x.lua`, que também contam) e a **mistura do modelo** (`model.json`, estimada por mim). O levantamento conta magias, não pesa quanto dano cada uma causa.

Diferenças grandes (marcadas com um aviso na aba):
- **Archer:** 26% físico, 23% fogo, 23% gelo, 19% energia (flechas elementais) contra 100% físico no modelo.
- **Geomancer:** misto (físico 22%, fogo, energia, gelo e sagrado 17% cada, terra só 9%) contra 70% terra no modelo.
- **Necromancer:** morte 37%, terra 24%, físico 17% contra 100% morte.
- **Dragon Knight:** físico 39%, fogo 21%, morte 21%, gelo 14% contra 50% físico e 50% fogo.
- **Bard:** físico 29%, morte 24%, sagrado 24% contra 50% físico e 50% energia.
- **Spiritblade:** físico 63% e sagrado 38% contra 50% morte e 50% sagrado. **Blood Mage:** 100% físico contra 40% físico e 60% morte. **Monk:** 100% físico contra 70% físico e 30% sagrado.
- Batem bem: Knight, Cleric, Hydromancer, Druid e Sorcerer (parecidos), Paladin (78% sagrado contra 50%).

O seletor **Elementos das classes** (no topo da página) troca a mistura usada nos cálculos entre o modelo e o levantamento. Com o levantamento, o índice de XP/h das classes quase não muda (de -6% a +5%), **exceto o Geomancer: +15%** (de 0,90 para 1,04), porque a mistura com vários elementos desvia das resistências a terra que o modelo supunha. Ou seja, o buff do Geomancer da rodada 5 pode ter sido maior que o necessário.

Importante: o **Archer e o Geomancer escolhem o elemento** (encantamentos e gemas), então na prática se adaptam às resistências do monstro e deveriam sofrer menos que qualquer mistura fixa. O modelo ainda não considera isso.
