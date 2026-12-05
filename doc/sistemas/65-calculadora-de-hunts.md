# Calculadora de hunts

Ferramenta offline em Python (`tools/hunt-calc/`) que lê os arquivos do servidor e estima XP e gold por kill e por hora, por monstro (opção A) e por hunt (opção B). Não mexe no servidor nem no banco.

## Uso
```
cd tools/hunt-calc
python build_report.py          # gera hunt_calc.html (página única, abre no navegador, sem servidor)
python monsters_table.py --class Knight --level 100 --pull 3 --top 30      # tabela por monstro (console / --csv)
python hunt_analyzer.py --rank --class Druid --level 150 --sort gold_h     # ranking de hunts
python hunt_analyzer.py --hunt 17 --class Knight --level 100               # detalhe de uma hunt
python hunt_analyzer.py --rect X1 Y1 X2 Y2 Z --class Paladin --level 80    # área qualquer do mapa
python test_port.py             # confere que o JS da página dá os mesmos números do Python (precisa de node)
```
Rodar `build_report.py` de novo depois de mudar monstros, loot, spawns, preços de NPC, `config.lua` ou `model.json`.

## De onde vêm os dados
| Dado | Fonte |
|---|---|
| Monstros, XP, vida, resistências, loot | `data/monster/monsters.xml` (só o arquivo registrado ali conta; há nomes duplicados em pastas diferentes) |
| Rates | `config.lua` (`rateExperience`, `rateLoot`, `rateMonsterHealth`; stages só se `experienceStages = true`) |
| Preço dos itens | maior preço de **venda a NPC**: parâmetros `shop_sellable` dos XMLs de NPC e chamadas `addSellableItem` dos scripts; moedas valem 1 / 100 / 10000 |
| Spawns | `data/world/<mapa>-spawn.xml` (posição absoluta, `spawntime` em segundos) |
| Mapa | `data/world/<mapa>.otbm` + `data/items/items.otb` (itens que bloqueiam) + `floorchange` do `items.xml` (escadas); lido por `huntmap.py` e guardado em `tools/hunt-calc/.cache/` |
| Level e dano dos monstros | `data/lib/302-monsterlevels.lua` |
| DPS por classe | `tools/hunt-calc/model.json`, a partir do doc 53 e dos docs das vocações (nível 100, 1 e 5 alvos, simulado) |

## O que é exato e o que é estimado
- **Exato:** XP por kill (`experience` × rate) e o loot esperado por kill. A chance real do servidor é `min(1, chance × rateLoot / 100000)` e a quantidade de itens empilháveis é `sorteio % count + 1`; baús dentro de baús multiplicam as chances.
- **Tempo para matar** (`huntlib.kill_time`): vida do monstro ÷ dano da classe depois das resistências, e o resultado vezes um fator de fuga/invisibilidade. O que é lido do XML do monstro:
  - `<elements>` (percentuais, inclusive negativos) e `<immunities>` com valor 1 (imune = 100% de resistência àquele elemento);
  - a cura própria (`defense name="healing"`: chance × média × 1000 ÷ intervalo, em HP/s) é descontada do dano;
  - `runonhealth`: o monstro foge com pouca vida e é preciso persegui-lo (fator `1 + runOnHealthK × runonhealth/vida`, `runOnHealthK` = 2);
  - `defense name="invisible"`: fração do tempo invisível = chance × duração ÷ intervalo, e o tempo cresce 1/(1 - fração) (limitada a `invisibleMax` = 0,6).
  A mistura de elementos de cada classe fica em `model.json` (estimada, não medida) e há um piso `minDamageShare` = 0,2: contra um monstro imune ao que a classe usa, ela ainda causa 20% do dano com runas, armas ou ataque básico. As constantes `runOnHealthK`, `invisibleMax` e `minDamageShare` são premissas minhas, ajustáveis.
- **Estimado:** tempo por kill (DPS da classe × `(level/100)^1` × resistências do monstro pela mistura de elementos da classe), kills por hora (80% do tempo em combate, 3 s de deslocamento por kill), reposição dos monstros (`spawntime` de cada ponto, com 70% de aproveitamento) e supplies (dano recebido × 50% × 0,12 gold por HP). O menor entre o limite de combate e o de respawn vira o kills/h, e o limitante aparece na coluna "Limite".
- **Level recomendado da hunt:** média dos levels dos monstros × `n^0,655` (doc 32). A página esconde por padrão as hunts acima do level do jogador.
- **Hunt:** veja a seção abaixo (agrupamento pelo mapa + `hunts.json`).

## Sprites dos monstros e imagem do mapa
Com os arquivos do cliente (`Tibia.dat` e `Tibia.spr`, protocolo 8.60) a página mostra o **sprite de cada monstro** (nos cards, na tabela da hunt, na legenda e nas paradas da rota) e o **mapa real da hunt** como fundo do desenho, com a rota por cima.
- `sprites.py` lê o `.dat`/`.spr` (confere o fim do arquivo) e monta os sprites; o outfit do monstro usa a direção sul, as cores `head/body/legs/feet` do XML (`<look>`) e a paleta de outfits do cliente; monstros com `typeex` (lança-chamas, etc.) usam o sprite do item.
- `maprender.py` lê os itens de cada tile do `.otbm`, converte o id do servidor para o do cliente (`items.otb`) e desenha o chão e os itens na ordem do cliente (chão, bordas, paredes, itens comuns, itens de cima, com deslocamento e elevação), 16 px por tile. Gera uma imagem por hunt e por andar em `tools/hunt-calc/hunt_maps/`, e a página as carrega ao abrir o card.
- Onde ficam os arquivos do cliente: variável de ambiente `HUNTCALC_CLIENT`, ou a pasta `tools/hunt-calc/client/`, ou a pasta `Tibia Dat SPR` na área de trabalho (e as pastas de dados do `otclientv8`). Sem eles a página funciona como antes (tiles cinza e bolinhas coloridas).
- As imagens e os sprites **não vão para o git** (pertencem ao jogo; estão no `.gitignore`). A página precisa ficar ao lado da pasta `hunt_maps/` para mostrar o mapa.
- A primeira geração leva alguns minutos; depois as imagens ficam em cache (o nome do arquivo depende da área e da data do mapa).

## Dano elemental da hunt
No modal de cada hunt (abaixo do mapa) há dois gráficos:
- **Dano que a hunt causa (aos jogadores):** divisão por elemento do dano dos ataques dos monstros da hunt, ponderada pela quantidade de cada monstro. Vem dos `<attack>` dos XMLs (`melee` e `physical` = físico, `poison` e `poisoncondition` = terra, `fire`, `energy`, `ice`, `death`, `holy`, `drown`, `lifedrain` e `manadrain`; `melee` sem min/max usa a conta do servidor, `ceil(skill × attack × 0,05 + attack × 0,5)` de dano máximo), com média de min/max × chance × 1000 ÷ intervalo. Bate com os DPS do `302-monsterlevels.lua` (razão 1,00 na maioria dos monstros). Ataques de área e campos (`firefield` etc., sem dano no XML) e scripts não entram.
- **Dano que a hunt recebe (eficácia de cada elemento):** quanto de cada elemento passa pelas resistências e imunidades dos monstros, ponderado pela vida (100% = dano cheio, 0% = imune, acima de 100% = fraqueza). Os elementos da classe escolhida aparecem com ★, e a nota mostra quanto do dano bruto a mistura dela causa naquela hunt (com o piso `minDamageShare`).

## Abas Classes e Sugestões
- **Classes:** divisão do dano de cada classe por elemento (levantamento das magias e mistura do modelo); o seletor "Elementos das classes" troca a mistura usada nos cálculos.
- **Sugestões:** gráfico de hunts por faixa de level, lista das faixas com poucas hunts e cards de hunts novas sugeridas (sem bosses), com o dano elemental ao clicar. Detalhes no doc 70 (`hunt_suggestions.py`, `class_elements.py`, `page_extras.py`).

## Como as hunts são reconhecidas
1. O `.otbm` é lido (cerca de 10 s na primeira vez, depois vem do cache) e cada tile vira **andável** (tem chão e nenhum item que bloqueia) ou não.
2. Cada spawn faz uma busca em largura pelos tiles andáveis (8 direções, atravessando escadas e buracos ao andar de cima/baixo). Dois spawns entram na **mesma hunt** se o caminho entre eles for de até `linkDistance` passos (padrão 14). Paredes, água e montanhas separam hunts; corredores e salas ligam.
3. Grupos grandes demais são reagrupados com uma distância menor, para não virar um mapa inteiro numa hunt: mais de `maxSpawns` = 120 spawns, ou mais de `maxSpan` = 130 tiles **e** pelo menos 40 spawns (uma caverna esparsa com poucos spawns nunca é dividida). Os fragmentos com menos de 4 spawns voltam para a parte mais próxima, para nenhum spawn se perder. (Antes o limite era 90 tiles sem mínimo de spawns, e isso quebrava o Wyrm de 102 spawns e o Dragon de 22 em pedaços de 1 a 4.)
4. **Salas de TP:** o `.otbm` também é lido atrás de teleports (destino) e placas (texto). Uma área com 6 ou mais teleports com placa ao lado (como a sala em 494, 374, 10) é uma sala de TP: ela **não é hunt** (os spawns do salão são ignorados) e cada teleport com placa vira a **entrada** da hunt onde ele cai (spawn a até 15 tiles do destino). Essa hunt ganha o nome da placa ("Hydra", "Frost Dragon", "Amazons"...), aparece sempre (mesmo com poucos spawns) e mostra no detalhe de onde é o teleport.
5. O nome automático é o lugar mais próximo (cidade a até 80 tiles) mais os monstros principais; o mapa atual não tem waypoints.
6. Spawns sem tile andável por perto (monstros de água, por exemplo) ficam isolados e as hunts com menos de 4 spawns não aparecem (a não ser que você as nomeie).

### Ajustes manuais: `tools/hunt-calc/hunts.json`
Rode `gerar_sugestoes.bat` (ou `python hunt_analyzer.py --suggest`): ele grava `hunts_suggested.json` com todas as hunts automáticas (coordenada, spawns, monstros). Copie as que quiser para `hunts.json`, preencha o `name` e use:
```json
{
 "linkDistance": 14, "maxSpawns": 120, "maxSpan": 90,
 "hunts": [
  {"name": "Dragon Lord Cave", "at": [123, 244, 7]},                         // dá nome à hunt que contém esse ponto
  {"name": "Asura Palace", "merge": [[300, 200, 9], [320, 210, 9]]},         // junta as hunts desses pontos
  {"name": "Sala do boss", "rect": [100, 100, 120, 115, 8]}                  // área própria: tira os spawns dela das outras hunts
 ],
 "exclude": [[1100, 900, 5]]                                                 // some com a hunt desse ponto
}
```
Os pontos podem ser as coordenadas de qualquer spawn da hunt (usa o grupo mais próximo, até 12 tiles). `rect` aceita também `rects` (lista). Depois rode `gerar_calculadora.bat`. No console, `--hunt` aceita o número ou parte do nome, e `--legacy` volta ao agrupamento antigo por distância.

## Rota otimizada e cards
A aba **Hunts** da página é uma lista de **cards** (nome, andar, spawns, paradas, XP/h, gold/h, kills/h, level recomendado, tempo da volta). Clicar abre o desenho da hunt com a rota; as setas e os números mostram a ordem das paradas, e passar o mouse numa parada mostra os monstros e o respawn. Hunts de vários andares têm um botão por andar.

Como a rota é montada (`route.py`):
1. Os spawns a até 4 tiles um do outro (mesmo andar) viram uma **parada** (um pull). A parada fica no tile andável mais próximo do centro do grupo.
2. Uma busca em largura a partir de cada parada (4 direções, escadas ligam andares) dá os passos entre elas, desviando de paredes. O passo diagonal custa o dobro no servidor (`getStepDuration`), então andar em 4 direções dá o mesmo tempo.
3. A **rota** é um ciclo fechado: exato (Held-Karp) até 10 paradas; acima disso, vizinho mais próximo de todos os pontos de partida mais 2-opt e or-opt.
4. Paradas que não dá para alcançar a pé a partir do maior grupo ficam fora (a hunt avisa quantos spawns).

Números de uma volta (a página e `route.evaluate_route` usam a mesma conta):
- caminhada = passos × `groundSpeed` (150) ÷ velocidade do jogador (`220 + 2 × (level - 1)`, como em `player.h`);
- combate = soma, por parada, do tempo para matar cada monstro com o grupo da parada (limitado a `maxPull`), pelo DPS da classe;
- paradas = 2 s cada (`stopOverheadSeconds`, loot e reposicionamento);
- se a volta é mais curta que o respawn típico (mediana dos `spawntime` das paradas, ponderada pelos monstros), o jogador **espera** (`period = max(volta, respawn)`), e o limite aparece como "respawn". Paradas com respawn mais de 10 vezes acima da mediana (erros de digitação no mapa) ficam fora da conta;
- por hora = 3600 × `routeEfficiency` (0,85) ÷ período; XP, gold e supplies por volta vezes as voltas por hora.

O controle "Monstros juntos" só vale para a aba Monstros; nas hunts o grupo vem das paradas. As rotas ficam em `.cache/routes.pkl` (uma só vez por hunt); `build_report.py` leva cerca de 30 s na primeira vez.

## Limitações conhecidas
- A rota é um ciclo fixo; não modela pull inteligente, fuga de monstros, loot, retorno para vender nem mortes. O servidor também só faz o monstro nascer quando nenhum jogador vê o ponto, o que a espera por respawn só cobre de forma grosseira.
- Quando o destino de um teleport cai ao lado de outra sala andável, as duas viram uma hunt só e o nome da placa pode não bater com os monstros (por exemplo "Orcs" com Tortoise e Crocodile). Separe com `rect` no `hunts.json`.
- O mapa usa só o que dá para ler do `.otbm`: portas fechadas e paredes móveis contam como bloqueio ou passagem conforme o item; teleports não ligam hunts. O que ficar errado se corrige no `hunts.json`.
- Itens sem preço em NPC valem 0 (coluna "Sem preço" mostra quantos); itens de raridade e uniques não têm valor próprio. O ganho real em itens raros tende a ser maior.
- Preços de venda são os melhores entre os NPCs; o valor depende de o jogador vender no NPC certo.
- Os DPS vêm do simulador (rotação gulosa, sem mana real, sem glifos); nada foi medido no servidor. Serve para **comparar** hunts e monstros, não como valor absoluto. Calibre em `model.json` (`levelExponent`, `efficiency`, `overheadSeconds`, `supplyFactor`, `goldPerHpHealed`).
- O servidor não faz respawn de um ponto enquanto há jogador na tela dele, o que a estimativa de respawn só cobre de forma grosseira (`supplyFactor`).
- Bônus de bestiary, prey, stamina e eventos de fim de semana não entram.
