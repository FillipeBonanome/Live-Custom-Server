# Balanceamento de classes por XP/h e loot

Calculado com a calculadora de hunts (doc 65) por `tools/hunt-calc/class_balance.py` (tabela em `class_balance.csv`). Continua valendo a ressalva dos docs 66 e 67: o modelo **não foi calibrado no servidor** e o DPS das classes vem do simulador dos docs 53 e das vocações, então o resultado é sobretudo o que esses DPS e a mistura de elementos assumida (`model.json`) implicam.

## Método
- Em cada level (50, 100, 150, 200 e 300) pega-se o XP/h e o gold/h médios das **5 melhores hunts seguras** de cada classe.
- Cada valor é dividido pela média geométrica das 16 classes naquele level; o índice final é a média geométrica dos 5 levels (1,00 = média das classes).
- O fator de DPS é o multiplicador que, aplicado ao DPS da classe (`dps1` e `dps5`), leva o índice a 1,00. A média das outras classes fica fixa nos valores de hoje. A relação não é linear (a caminhada e as esperas de respawn não mudam com o DPS), por isso o fator é maior que o ganho de XP desejado.
- O loot por kill não depende da classe; o gold/h acompanha o ritmo de kills, por isso o índice de gold segue o de XP (exceto o Necromancer, pelas resistências).

## Resultado (da mais forte para a mais fraca em XP/h)
Colunas: id da vocação em `SpellBalance.vocation`, multiplicador atual, índice de XP e de gold, fator de DPS para chegar a 1,00 em XP e em gold, **novo multiplicador sugerido** (atual x fator de XP) e horas até o level 400 hoje.

| Classe | Id | Atual | Índice XP | Índice gold | Fator XP | Fator gold | Novo | Horas até o 400 |
|---|---|---|---|---|---|---|---|---|
| Berserker | 15 | 0.65 | 1.35 | 1.27 | x0.60 (-40%) | x0.57 | **0.39** | 86 h |
| Assassin | 13 | 1.00 | 1.33 | 1.27 | x0.63 (-37%) | x0.58 | **0.63** | 89 h |
| Knight | 4 | 1.00 | 1.24 | 1.20 | x0.70 (-30%) | x0.67 | **0.70** | 93 h |
| Archer | 17 | 0.68 | 1.14 | 1.15 | x0.81 (-19%) | x0.75 | **0.55** | 103 h |
| Sorcerer | 1 | 1.00 | 1.11 | 1.07 | x0.84 (-16%) | x0.86 | **0.84** | 104 h |
| Paladin | 3 | 1.10 | 1.08 | 1.14 | x0.89 (-11%) | x0.78 | **0.98** | 109 h |
| Necromancer | 11 | 1.00 | 1.02 | 0.85 | x0.97 (-3%) | x1.38 | **0.97** | 120 h |
| Cleric | 9 | 1.00 | 0.99 | 1.01 | x1.02 (+2%) | x0.99 | **1.02** | 108 h |
| Monk | 27 | 0.70 | 0.98 | 1.03 | x1.03 (+3%) | x0.95 | **0.72** | 120 h |
| Spiritblade | 31 | 0.70 | 0.96 | 0.98 | x1.06 (+6%) | x1.05 | **0.74** | 125 h |
| Dragon Knight | 23 | 1.30 | 0.92 | 0.95 | x1.14 (+14%) | x1.11 | **1.48** | 126 h |
| Druid | 2 | 1.00 | 0.91 | 0.94 | x1.17 (+17%) | x1.15 | **1.17** | 111 h |
| Bard | 29 | 1.15 | 0.88 | 0.93 | x1.24 (+24%) | x1.15 | **1.42** | 134 h |
| Geomancer | 19 | 0.50 | 0.84 | 0.88 | x1.33 (+33%) | x1.27 | **0.67** | 131 h |
| Blood Mage | 21 | 1.20 | 0.76 | 0.74 | x1.52 (+52%) | x1.76 | **1.82** | 165 h |
| Hydromancer | 25 | 1.30 | 0.75 | 0.79 | x1.59 (+59%) | x1.60 | **2.06** | 155 h |

## Leitura
- **Muito abaixo:** Blood Mage (precisa de cerca de +52% de DPS em XP e +76% em gold), Hydromancer (+59%), Geomancer (+33%) e Bard (+24%). Blood Mage e Hydromancer demoram quase o dobro do Berserker para chegar ao 400 (165 h e 155 h contra 86 h).
- **Levemente abaixo:** Druid (+17%), Dragon Knight (+14%) e Spiritblade (+6%).
- **No ponto:** Cleric, Monk e Necromancer em XP.
- **Acima da média:** Berserker (-40%), Assassin (-37%), Knight (-30%), Archer (-19%), Sorcerer (-16%) e Paladin (-11%) para voltar a 1,00. Essas reduções são opcionais; se só as classes fracas forem aumentadas, a média das classes sobe e as de cima ficam relativamente menos acima.
- **Necromancer:** o XP está no ponto (0,97), mas o gold precisaria de x1,38. Isso vem das resistências dos monstros (provavelmente os mortos-vivos das hunts de gold alto resistem a dano de morte), então aumentar o dano não é a melhor correção; vale conferir o loot ou as resistências.

## Cuidados antes de aplicar
1. O multiplicador do `SpellBalance` vale só para o **dano das magias**, não para armas nem ataque básico. Classes em que a arma pesa (Knight, Paladin, Archer) precisam de uma mudança maior (ou menor) na parte das magias: por exemplo, o Knight faz cerca de 110 de DPS pela arma, e reduzir o total em 30% exige algo perto de 0,5 a 0,65 nas magias.
2. Vários valores atuais foram escolhidos de propósito (doc 53): Geomancer em 0,5 para ficar entre o Druid e o Cleric em alvo único, Blood Mage em 1,2 por causa do sustain (leech) e Hydromancer como suporte de controle com dano baixo. O modelo não mede cura, tanque, controle nem economia de supplies, que podem compensar parte da diferença.
3. As vocações promovidas usam o valor da base (por exemplo, 22 usa o de 21).
4. Depois de mudar o `SpellBalance`, use `/reload spells` ou reinicie, e rode a calculadora de novo (o `model.json` precisa dos novos `dps1` e `dps5` simulados no artifact "Dano das Classes").

## Ajuste aplicado (rodada 5, 2026-12-05)
Foi feito um aumento **moderado** nas três classes mais fracas (doc 53, rodada 5), cerca de +15% no dano das magias, em `data/lib/402-spell-balance.lua`:

| Classe | Multiplicador | Índice XP (antes → depois) | Índice gold | Horas até o 400 |
|---|---|---|---|---|
| Hydromancer | 1,3 → **1,5** | 0,75 → 0,80 | 0,79 → 0,84 | 155 → 139 h |
| Blood Mage | 1,2 → **1,4** | 0,76 → 0,83 | 0,74 → 0,79 | 165 → 147 h |
| Geomancer | 0,5 → **0,58** | 0,84 → 0,90 | 0,88 → 0,94 | 131 → 119 h |

O `model.json` foi atualizado com o mesmo aumento no `dps1` e no `dps5` das três (Hydromancer 119 / 488, Blood Mage 139 / 624, Geomancer 246 / 760), **estimado** pela proporção do multiplicador (a simulação do artifact "Dano das Classes" ainda não foi refeita). Mesmo depois disso as três continuam abaixo da média: para chegar a 1,00 faltariam mais ou menos x1,42 (Hydromancer), x1,34 (Blood Mage) e x1,19 (Geomancer) de DPS. Os valores da tabela acima (multiplicadores sugeridos) são os de antes deste ajuste.
