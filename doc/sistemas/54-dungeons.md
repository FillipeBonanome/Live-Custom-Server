# Dungeons instanciadas

Sistema de dungeons com mapa montado automaticamente a cada run. Código: `data/lib/410-dungeons.lua` (motor), `data/lib/411-dungeons-defs.lua` (dungeons e templates), `data/globalevents/scripts/dungeons.lua` (dono do estado), `data/creaturescripts/scripts/dungeon_death.lua` / `dungeon_login.lua`, `data/actions/scripts/dungeon_altar.lua`, `data/talkactions/scripts/dungeon.lua`.

## Como funciona

1. O jogador (ou o líder da party) usa `!dungeon enter <nome> [normal|hard|nightmare]`. Valida level, tamanho do grupo, cooldown. Membros da party a até `joinRange` (8) sqm do líder entram junto.
2. O gerador cria uma **árvore de salas** numa grade (6x6 salas de 15x15 sqm). A sala 1 é a **start**; a folha mais distante é a **boss**; salas especiais (**elite** / **altar**) vêm das outras folhas conforme o requisito.
3. Cada sala é copiada para um **slot** (10 slots, 5 colunas, 100 sqm de passo) começando em `Dungeons.base` = (2100, 2100, 7), **fora do mapa Styller (2000x2000)**. Não é preciso reservar nada no editor para as instâncias.
4. Monstros são sorteados nos pontos de spawn de cada sala de combate (quantidade escala com tier e tamanho do grupo).
5. A sala do boss fica fechada por um **portão** até todos os requisitos serem cumpridos. Quando abre, o boss nasce. Matar o boss = vitória: a experiência vem na hora e começa uma **contagem regressiva de 10 s** (um número laranja sobre cada jogador, 10 a 1; `Dungeons.victoryDelay`) antes do teleporte para o templo, quando chegam as recompensas em backpack.
6. Fim da run (vitória, tempo esgotado ou todos fora por 120 s): monstros removidos, jogadores no templo, tiles do slot limpos aos poucos (600 tiles por tick).

Estado vive em memória no estado Lua do globalevent `dungeons` (mesmo padrão das invasões): reiniciar o servidor encerra as instâncias, e quem logar dentro da área é mandado ao templo.

## Comandos

| Comando | O que faz |
|---|---|
| `!dungeon list` | Lista as dungeons |
| `!dungeon enter <nome> [tier]` | Entra (solo ou party, só o líder inicia) |
| `!dungeon status` | Tempo restante e progresso dos requisitos |
| `!dungeon rejoin` | Volta para a instância ainda ativa (após relog/morte) |
| `!dungeon leave` | Sai para o templo |

A entrada leva até ~1 s (o dono do estado processa o pedido no tick).

## Requisitos para liberar o boss (`requirements` da dungeon, todos precisam ser cumpridos)

| type | Significado |
|---|---|
| `kills` (`amount`) | Matar N monstros da dungeon |
| `elites` | Matar todos os guardiões (`elite = {name, count}`); cada um fica numa sala `elite` |
| `altars` (`amount`) | Usar N altares, um por sala `altar` |
| `clear` | Matar todos os monstros (sem o boss) |

Novos tipos entram em `Dungeons.progress` (um `if` por tipo).

## Definindo uma dungeon

```lua
Dungeons.register({
	key = "crypt", name = "Crypt of Ash", theme = "crypt",
	minLevel = 50, minPlayers = 1, maxPlayers = 4,
	rooms = {min = 6, max = 9}, perRoom = {min = 4, max = 7},
	spawns = {{name = "Ghoul", weight = 60}, {name = "Mummy", weight = 25}},
	elite = {name = "Demon Skeleton", count = 3},       -- só se usar o requisito "elites"
	boss = {name = "Grim Reaper"},
	requirements = {{type = "kills", amount = 20}, {type = "altars", amount = 2}},
	timeLimit = 30 * 60, cooldown = 0,                  -- cooldown em horas, gravado ao entrar
	rewards = {exp = 50000, items = {{id = 2148, count = {200, 400}, chance = 100}}}
})
```

Tiers (`Dungeons.tiers`): Normal x1.0 monstros / x1.0 recompensa; Hard x1.4 / x1.5 (+30 level); Nightmare x1.8 / x2.0 (+60 level). A chance dos itens também multiplica pela recompensa do tier.

## Templates de sala (desenhados no editor)

Enquanto um tema não tem template para um tipo de sala, o sistema usa a **sala simples embutida** (chão + parede). Para usar salas desenhadas:

* Cada template é um bloco **15 x 15 sqm** (`Dungeons.cell`) desenhado em qualquer lugar do mapa (área de catálogo, fora do alcance dos jogadores). O canto superior esquerdo é registrado em `Dungeons.templates[tema][tipo]`; vários templates do mesmo tipo = sorteio.
* Tipos: `start`, `combat`, `elite`, `altar`, `boss`.
* **Anel externo do bloco = parede**, exceto as **aberturas**: faixa de **3 tiles** centrada em cada lado (offsets 6, 7 e 8), com chão. Todo template deve ter as quatro aberturas desenhadas (o gerador sela as que não forem usadas, com `theme.seal`).
* O que não for marcador é copiado como está (chão, paredes, decoração, itens com action id). Unique ids não são copiados.

### Marcadores (itens com action id; **não são copiados**)

Coloque qualquer item visível (uma tocha, por exemplo) no tile e defina o **action id**:

| Action id | Marcador | Onde |
|---|---|---|
| 60001 / 60002 / 60003 / 60004 | Abertura N / E / S / W | Nos 3 tiles de cada abertura |
| 60010 | Ponto de spawn de monstro normal | Quantos quiser (mínimo ~10 por sala de combate); o gerador usa um subconjunto |
| 60011 | Posição do guardião (elite) | 1 por sala `elite` |
| 60012 | Posição do boss | 1 na sala `boss` |
| 60013 | Altar | 1 por sala `altar` |
| 60014 | Ponto de chegada dos jogadores | 1 na sala `start` |
| 60015 | Baú de recompensa | 1 na sala `boss` (reservado) |

Se faltar um marcador de elite/boss/altar o gerador usa um ponto de spawn no lugar.

## Itens configuráveis (`Dungeons.themes`)

`floor`, `wall` (sala embutida), `seal` (fecha abertura sem conexão), `gate` (portão do boss), `altar` / `altarUsed`, `chest`. Os ids padrão são provisórios (pedra 431/1049, altar 1642/1643): troque pelos do tema real. Vale usar para o portão algo que **não decaia** e seja diferente das paredes.

## Testes

Motor testado fora do servidor com um harness Lua (engine simulada): 2000 layouts aleatórios (sem sobreposição, portas simétricas, boss = folha mais distante), ciclo completo (entrada, mortes, altares, portão, boss, vitória, limpeza dos tiles), elites, timeout, templates com marcadores. **Ainda não testado dentro do servidor/cliente.**

## Pontos a confirmar no jogo

* Criação de tiles em x/y > 2000 (fora do mapa) e se o cliente exibe corretamente.
* Orientação/aparência dos ids de parede padrão (cosmético).
* Recompensa só para quem está dentro no momento da vitória.

## Bosses das dungeons

Cada dungeon tem um boss próprio, com IA de fases e magias telegrafadas, feitos com a mesma biblioteca dos bosses de invasão (`data/lib/394-boss-spells.lua`, ver [36-bosses.md](36-bosses.md)). Código: `data/lib/412-dungeon-bosses.lua`; monstros em `data/monster/dungeons/` (ids 775 e 776); 16 magias em `data/spells/scripts/ai/` e `spells.xml`. A sala do boss tem 15x15, então todas as áreas ficam a no máximo 6 sqm dele.

Fases por vida: Cd = cooldown da IA. Dano em `tipo mín-máx`; "golpe X s depois" = tempo para desviar da marca no chão.

### Ashen Lord Vaelor — Crypt of Ash (fogo e morte, 18.000 de vida)

`Embers` ─(vida < 70%)→ `Ashen Ward` (escudo) ─(guardas mortos ou 40 s)→ `Cinderstorm` (+30 de velocidade) ─(vida < 25%)→ `Final Pyre`

| Magia | O que faz | Cd |
|---|---|---|
| Ash Rain | 3 marcas 3x3 sobre jogadores (5 na fúria), fogo 55-95, golpe 1,5 s depois | 8 s |
| Cinder Cone | Cone de 6 sqm na direção do alvo (e no lado oposto na fúria), fogo 75-125, 1,3 s | 6,5 s |
| Grave Call | Invoca 2 Ghouls e 2 Skeletons (máx. 6) | 20 s |
| Ash Ward | Escudo: não toma dano enquanto 2 Skeleton Warriors e 1 Banshee o protegem (cura enquanto vivem); matar os guardas quebra o escudo | — |
| Ember Nova | Disco de raio 6 com a zona segura de 2 sqm colada nele, fogo 90-140, 2 s | 14 s |
| Soul Chain | Raio que salta entre 3 jogadores (5 na fúria), morte 70-115 | 12 s |
| Ash Field | Anel de 2 a 6 sqm que queima por 6 s, fogo 40-70 por segundo | 18 s |
| Pyre Collapse | (Final Pyre) arena toda marcada menos 2 quadrados verdes; depois os quadrados mudam. Fogo 150-220 e 110-170 | 22 s |

### Fallen Warden Kaldrak — Keep of the Fallen (físico, morte e gelo, 32.000 de vida)

`Vigil` ─(vida < 72%)→ `Bastion` (escudo) ─(guardas mortos ou 45 s)→ `Siege` (+30 de velocidade) ─(vida < 30%)→ `Last Oath`

| Magia | O que faz | Cd |
|---|---|---|
| Shield Bash | Marca 5x5 no alvo; ele pula ao lado e acerta, prende por 1,5 s. Físico 110-170, 1,4 s | 8 s |
| Iron Waves | 3 anéis (1-2, 3-4, 5-6 sqm) que acertam um após o outro (de dentro para fora; de fora para dentro na fúria), prende. Físico 90-140 | 11 s |
| Oathbound | Liga 1 par de jogadores (2 na fúria) por um raio: no fim têm que estar a até 4 sqm um do outro, senão tomam morte 220-320 | 16 s |
| Spear Lanes | 3 faixas paralelas de 6 sqm (uma no meio, uma de cada lado) na direção do alvo, físico 90-150, 1,4 s | 7 s |
| Verdict | Área para ficar JUNTO: 950 de gelo divididos entre quem estiver dentro (máx. 420 cada), 2 áreas no fim | 17 s |
| Call Garrison | Invoca 2 Skeleton Warriors e 1 Necromancer (máx. 6) | 20 s |
| Bastion | Escudo: 2 Demon Skeletons e 2 Skeleton Warriors o protegem | — |
| Fallen Oath | (Last Oath) 2 feixes largos giram por 12 passos e depois um anel de gelo castiga o lado de fora (gelo 45-75) | 24 s |

Vida, dano e loot dos monstros são estimativas; ajuste nos XMLs e em `412-dungeon-bosses.lua`. A vida do boss ainda **não escala** com o tier (Hard/Nightmare) nem com o tamanho do grupo; só a quantidade de monstros normais escala.

## Dungeons geradas pelo motor (presets do RME, em C++)

Uma dungeon com `preset = "Nome"` na definição não usa salas: o motor (C++, `src/dungeongen.cpp`, `dungeon_shapes.cpp`, `dungeon_tables.cpp`) gera o mapa inteiro do slot com a mesma lógica do editor, portada do RME (GPLv3):

* **Formas**: caverna (`algorithm` 0), BSP (1: salas e corredores) e drunkard's walk (2). Ainda **não** portados: labirinto, WFC e cidade.
* **Materiais**: `data/dungeons/materials/{borders,grounds,doodads}.xml` são cópias do `data/860` do RME. Para mudar o visual, edite os presets no RME e copie o `.xml` para `data/dungeons/presets/`. Os brushes são os de **ground** (com bordas automáticas pela vizinhança e z-order), variações de chão (`<floor>`: aleatório, manchas ou junto às paredes) e decoração (`<decor>`, doodads de 1 item).
* **Bordas**: `GroundBrush::doBorders` portado (cantos, diagonais, `to=none`, `friend`/`enemy`). Ainda não portados: bordas opcionais (montanha) e casos específicos (`<specific>`).
* **Área caminhável**: as bordas de parede do RME (`dirt wall`) ficam em cima dos tiles de chão ao lado das paredes e bloqueiam, então o gerador calcula a área realmente caminhável depois das bordas e escolhe tudo nela.
* **Marcadores devolvidos**: início (ponta da maior distância a pé), boss (outra ponta), **portão** (o anel de tiles à mesma distância do boss que fecha a arena, escolhido entre 7 e 16 sqm pelo menor anel; vale também para movimento diagonal), pontos de monstro (espaçados) e pontos espalhados (elites e altares).

Em Lua: `doDungeonGenerate(preset, pos, largura, altura[, seed])` devolve `{start, boss, gate, spots, spawns, arena, pathLength}` (ou `false, motivo`), `doDungeonClear(pos, largura, altura)` remove tudo da região e `doDungeonReload()` relê os materiais. Na definição da dungeon: `preset`, `size = {70, 70}` e `monsters = {min = 45, max = 60}`. O Crypt of Ash já usa o preset **Cemetery Test**; o Keep of the Fallen continua com salas.

Medido num servidor de teste (cópia isolada): 4900 tiles em 12 a 55 ms; 30 seeds seguidas sem falha, com 383 a 541 pontos de monstro; limpar o slot deixa 0 itens e dá para gerar de novo em cima. Criar a dungeon inteira pelo Lua (mapa, 37 monstros, 2 altares, portão) levou 51 ms, e o boss nasceu ao abrir o portão.

Para usar: recompilar com `compilar.bat` (a source mudou: `dungeongen.*`, `dungeon_shapes.cpp`, `dungeon_tables.cpp`, `luascript.*`, `CMakeLists.txt`).

### BSP e paredes de verdade

O `algorithm` 1 do preset gera **salas e corredores** (BSP: divide a área, escava uma sala em cada folha e liga as irmãs, com alguns laços; salas podem ser elipses, octógonos, cruzes...). As chaves do preset que valem: `min_room_size`, `corridor_width`, `corridor_style` (0 reto, 1 A*), `extra_loops` (%), `room_variety` (%), `pillars` (1 = pilares sólidos pintados com a parede) e `corridor_floor` (chão dos corredores). O Keep of the Fallen usa o preset **Mixed Castle Test**.

`wall_brush` do preset pode ser:
* um brush de **chão** (cavernas: `earth`, `mountain`...): cobre tudo e usa bordas automáticas; ou
* um **wall brush** de verdade (`walls.xml`, ex.: `ruin wall`, `metal wall`, `alabaster wall`): o alinhamento de cada peça (reta, canto, ponta, T, cruzamento) vem dos 4 vizinhos, com as mesmas tabelas do editor. Só o anel de paredes que toca o chão recebe tile; o chão do preset vai por baixo (as peças diagonais não cobrem o tile inteiro).

`fill_brush` (um chão, ex.: `tar pit`, `earth`) preenche além do anel de parede; sem ele, o resto fica vazio. Nos cantos do anel onde só há chão na diagonal, o tile de baixo é o do preenchimento (regra do editor). Na decoração de BSP, "salas" e "corredores" são distinguidos e a cruz no centro de cada sala fica livre.

O início é a **primeira sala** (entrada) e o boss a sala mais distante dela a pé; o portão é o menor anel de tiles que fecha a arena do boss. Medido: 34 ms por geração, 30 seeds sem falha (254 a 367 pontos de monstro); o Keep completo (54 monstros, 3 guardiões, portão, boss Kaldrak, fechar) no motor real deixou 0 itens.
Não portado: portas dos wall brushes, decoração de parede, temas e salas especiais (`theme_*`, `special_*`) do preset.

### Passagens que não travam (bordas bloqueantes)

As bordas de um chão usado como parede (`earth`...) bloqueiam e ficam no tile de chão ao lado da parede: **cada lado de um corredor ou sala perde 1 tile**. Por isso, quando o `wall_brush` é um chão com bordas externas bloqueantes, o gerador **alarga o tamanho de sala e a largura dos corredores do preset em 2** (um corredor "2" do preset vira 4 escavados e 2 caminháveis). Nos presets de wall brush de verdade isso não é preciso.

Depois de montar as bordas, o gerador valida a forma e **refaz a seed** (até 10 vezes) se ela puder travar o jogador:
* a área caminhável é medida com movimento em 4 direções (nada depende de passar na diagonal entre tiles bloqueados);
* pelo menos 93% da área caminhável precisa ser uma única região conectada (o resto é selado);
* em BSP, toda sala precisa ter pelo menos um tile da região principal.

Início, boss, portão e pontos de monstro só caem na região principal. O Crypt of Ash usa o preset **Crypt BSP** (BSP com chão `cave` e parede `earth`, 80x80, sem pilares). Verificado no motor real, lendo os tiles criados e andando em 4 direções a partir do início: 12 seeds, 0 falhas, boss, todos os pontos de monstro e o portão alcançáveis, 1332 a 2323 tiles abertos.

## Rotworm Lair, NPC, limite diário e recompensas

### Rotworm Lair (nível 8)
Primeira dungeon, feita para o nível 8: caverna de terra (preset **Rotworm Cave**, 60x60), monstros Rotworm, Cave Rat e poucos Carrion Worms, só dificuldade normal (`tiers = {"normal"}`), até 4 jogadores, 25 minutos. Para abrir o covil é preciso matar 14 monstros. O boss é a **Rotworm Matriarch**: 800 de vida, mordida leve, 3 magias com avisos lentos e dano baixo (`Matriarch Acid Spit` chuva de 2 a 3 marcas, 10-22 de terra; `Matriarch Burrow Quake` onda de raio 4 com zona segura, 12-25; `Matriarch Brood Call` chama 2 rotworms, máx. 4), e abaixo de 45% de vida fica mais rápida. Código em `data/lib/412-dungeon-bosses.lua`, monstro 777.

### NPC Gideon the Delver
Guia **especializado em uma única dungeon** (a do parâmetro `dungeon` do XML, aqui `rotworm`; se perguntarem de outra ele diz que outro guia leva até lá). Para criar o guia de outra dungeon: copie o XML do NPC, troque nome, aparência e o parâmetro `dungeon` (`crypt`, `keep`), e coloque no mapa. Arquivos: (`data/npc/Gideon the Delver.xml`, `data/npc/scripts/dungeon_master.lua`), na posição **527, 466, 10** (entrada em `data/world/Styller-spawn.xml`, backup `Styller-spawn.xml.bak_pre_dungeonnpc`; também está no `creatures.xml` do RME para você poder reposicioná-lo). Fala em inglês ou português conforme o idioma do jogador.

* `dungeon` (ou o nome da dungeon, ou `enter`) explica: nível, jogadores, o que fazer para abrir o boss, o boss, o tempo e as **recompensas lidas da definição** (experiência, ouro, cada prêmio com a sua chance e os itens únicos com a chance), quantas entradas restam hoje, e pergunta se quer ir. `yes`/`sim` entra no normal; `hard`/`nightmare` nas dungeons que têm.
* `today`/`hoje` mostra as entradas que restam; `help` explica os comandos.

Quem entra: o jogador sozinho ou o líder da party (membros a até 8 sqm vão junto). `!dungeon enter` ficou só para o god (`Dungeons.allowCommandEnter`).

### Limite diário
Cada jogador entra em até **6 dungeons por dia** (`Dungeons.dailyLimit`); o contador zera à meia-noite do servidor. A entrada só é descontada quando a dungeon foi criada. Numa party todos precisam ter entradas. O god não tem limite.

### Recompensas (`def.rewards`)
* `exp` e `trainingMinutes`: dadas na hora da vitória. O treino é **tempo de treino** do sistema do Drillmaster (`data/lib/341-training.lua`): o NPC converte em tries da skill da arma que o jogador segura (ou magic level com wand/rod). Rotworm Lair 8 min, Crypt of Ash 20 min, Keep of the Fallen 30 min (x1,5 em hard e x2 em nightmare; o tempo guardado tem o limite de 10 h do sistema). O Gideon também fala desse treino.
* `gold = {min, max}`: sempre vem (multiplicado pela recompensa da dificuldade).
* `items = {{id, count, chance}}` e `uniques = {{name, chance}}`: cada entrada é sorteada sozinha (chance em %, multiplicada pela recompensa da dificuldade).
* Os itens vêm numa **backpack** quando o jogador é teleportado para o templo (no fim do tempo de vitória ou ao usar `!dungeon leave`; quem morreu ou saiu antes e continua online recebe no fechamento). Moedas vêm em pilhas de 100; um único é anunciado para o servidor (`Dungeons.broadcastUniques`).
* Itens únicos novos (em `data/XML/uniques.xml`, só existem pelas recompensas): Rotworm Lair: Rotbound Cap, Burrower's Boots, Wormgnaw Club, Gland Pendant, Matriarch's Fang. Crypt of Ash: Crypt Warden's Greaves, Cinderweave Robe, Ashcrypt Warhammer. Keep of the Fallen: Keepguard Helm, Oathbound Bulwark, Fallen Warden's Blade.

Verificado no motor real: Rotworm Cave (10 seeds, 0 falhas, boss/pontos de monstro/portão alcançáveis a pé), fluxo completo, boss invocando e NPC carregado na posição. Em harness Lua: limite diário (7ª entrada recusada, zera em novo dia, god sem limite), nível mínimo, dificuldade restrita, as chances dos prêmios (20.000 sorteios batem com as chances), entrega em backpack com pilhas de 100 e único anunciado, e a conversa do NPC em inglês e português.
