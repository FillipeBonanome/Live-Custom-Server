# Cobertura de hunts por level, sugestões de hunts novas e dano por elemento das classes

Gerado pela calculadora de hunts (doc 65): `hunt_suggestions.py` (cobertura e sugestões), `class_elements.py` (elementos das classes) e as abas **Classes** e **Sugestões** da página. Vale a ressalva de sempre: o modelo não foi calibrado no servidor.

## Faixas de level com poucas hunts
Atualizado em 2026-12-09 para o mapa atual (Styller-860) e com os 259 monstros do Canary (doc 33) já na tabela de levels. Hunts por faixa de level recomendado (268 hunts analisadas: 8 spawns ou mais, sem bosses, sem a área de teste). A referência é a mediana das faixas de 30 a 180, cerca de 13 hunts por 10 levels; uma faixa entra na lista quando tem menos de 60% disso.

| Faixa | Hunts |
|---|---|
| 1-10 | 19 |
| 10-20 | 41 |
| 20-30 | 20 |
| 30-40 | 22 |
| 40-50 | 28 |
| 50-60 | 14 |
| 60-70 | 11 |
| 70-80 | 13 |
| 80-90 | 19 |
| 90-100 | 17 |
| 100-120 | 23 |
| 120-140 | 15 |
| 140-160 | 11 |
| 160-180 | 7 |
| 180-200 | 3 |
| 200-225 | 2 |
| 225-250 | 1 |
| 250-300 | 1 |
| 300-350 | 1 |
| 350-400 | 0 |

Faixas com poucas hunts (da mais deficitária para a menos):

| Faixa | Hunts | Referência | Densidade |
|---|---|---|---|
| 350-400 | 0 | ~65 | 0% |
| 250-300 | 1 | ~65 | 2% |
| 300-350 | 1 | ~65 | 2% |
| 225-250 | 1 | ~32 | 3% |
| 200-225 | 2 | ~32 | 6% |
| 180-200 | 3 | ~26 | 12% |
| 160-180 | 7 | ~26 | 27% |
| 140-160 | 11 | ~26 | 42% |
| 120-140 | 15 | ~26 | 58% |

Leitura: com o mapa novo as faixas baixas (1 a 30) deixaram de ser problema, mas **tudo acima do level 120 está vazio**: 25 hunts em 280 levels, e nenhuma de 350 a 400. O conteúdo de fim de jogo precisa de monstros e spawns novos.

## Hunts sugeridas (sem bosses)
Os níveis-alvo agora **vêm dos buracos do mapa atual** (`targets_from_gaps` em `hunt_suggestions.py`: para cada faixa deficitária, até 4 alvos espalhados, um por hunt que falta), em vez da lista fixa do mapa antigo. Para cada alvo o gerador escolhe monstros que **não são bosses** (fora de pastas de boss, arena, trap, rift, dungeon, summons e quest, fora dos monstros com IA de boss do servidor em `MonsterAI.register`, e fora de nomes de boss conhecidos), com level compatível com o nível alvo (nível do monstro x pull^0,655, como no doc 32), XP e gold por kill dentro da tendência dos monstros do mapa, sem resistir demais às classes e sem fugir ou ficar invisível, preferindo os que ainda não têm spawn. Os 259 monstros do Canary entram como candidatos (todos estão sem spawn). A janela de candidatos por alvo passou de 9 para 16, porque os monstros sem spawn ganham bônus de score e lotavam as 9 vagas, empurrando para fora monstros bons que já têm spawn (o Midnight Asura sumiu da lista por isso). Cada sugestão é 28 + 14 spawns (ou 40 de um só), respawn de 60 s. O XP/h é a estimativa sem rota calibrada por x0.36 (a razão entre a conta com rota e a sem rota nas hunts existentes); os índices comparam com a tendência do mapa (1,0 = normal para o level).

| Level rec. | Monstros | XP/h | Gold/h | Índice XP / gold | Monstros ainda sem spawn no mapa | Do Canary |
|---|---|---|---|---|---|---|
| ~113 | Vile Grandmaster x28 (lvl 53) + Quara Hydromancer x14 (lvl 59) | 0.99 M | 139 mil | 0.86 / 1.12 | — | — |
| ~120 | Lumenia x28 (lvl 59) + Lost Exile x14 (lvl 56) | 1.12 M | 149 mil | 0.87 / 1.02 | Lumenia, Lost Exile | Lost Exile |
| ~128 | Orc Cult Fanatic x28 (lvl 58) + Animated Moohtant x14 (lvl 70) | 1.31 M | 180 mil | 0.91 / 1.04 | Orc Cult Fanatic, Animated Moohtant | Animated Moohtant |
| ~152 | Diabolic Imp x40 (lvl 74) | 2.14 M | 236 mil | 1.11 / 0.86 | — | — |
| ~181 | Midnight Asura x40 (lvl 88) | 2.69 M | 262 mil | 1.03 / 0.60 | — | — |

**Sem sugestão** (não há monstros adequados que não sejam bosses): 31 alvos entre os levels 142 e 394. Os monstros do Canary são quase todos de level baixo ou médio (de 259, só 13 passam do level 150, e boa parte são bosses ou versões de boss, como Ascending Ferumbras, Reflection of Obujos e Zamulosh2; nenhum dos 13 foi escolhido pelo gerador), então **não resolvem o fim do jogo**. Para o level 180 em diante é preciso **criar monstros novos** (ou subir o pull), e não só espalhar spawns. Nesta rodada também entraram na lista de bosses conhecidos o Lethal Lissy e o Brutus Bloodbeard, que o filtro por pasta deixava passar.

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
