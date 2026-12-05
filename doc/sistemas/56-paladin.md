# Vocação Paladin (e promoção Royal Paladin) — rework "Cruzado"

## O que é
O paladino deixou de ser arqueiro. Agora é um **guerreiro sagrado**: luta com **qualquer arma** (espada, machado, clava, lança, arco, besta), **abençoa a arma** com dano holy on hit e acumula **Fervor** com os ataques básicos para gastar em magias finalizadoras. O poder vem da arma e do skill dela, nunca do magic level (esse é o Cleric). O Knight continua sendo o tank e o Archer o especialista em arco com elementos.

| Id | Nome | Premium | Promoção de |
|---|---|---|---|
| 3 | Paladin | não | |
| 7 | Royal Paladin | sim | Paladin (`fromvoc="3"`); também usa todas as magias do Paladin |

`isPaladin(cid)` em `data/lib/031-vocations.lua` vale para as duas. Lib: `data/lib/384-paladin.lua` (tabela `Paladin`).

## Qualquer arma
- **Skills:** fist, club, sword, axe, distance e shielding treinam na mesma velocidade (multiplicador 1.12 em todas, fist incluído, `data/XML/vocations.xml`; o do Knight é 1.1).
- **Armas liberadas** (`data/weapons/weapons.xml`): as armas corpo a corpo que eram do Knight (listas com vocação 4 ou 8, inclusive as compartilhadas com Berserker e Assassin) ganharam as vocações 3 e 7 (44 armas). As que não tinham lista de vocação já eram livres. As armas **só do Dragon Knight** (vocação 23) continuam exclusivas. Arcos e bestas seguem como estavam (os arcos premium são do Archer, as bestas do paladino).
- **Poder (`Paladin.power`)** = skill da arma na mão + ataque da arma (o ataque `attack` do atributo do item, ou o do `items.xml`). Sem arma usa fist + 7. Arco e besta usam só o ataque do arco (a munição não soma, regra de `weapons.cpp`).
- **Dano das magias** = `nível/5 + poder × fator` (aleatório entre mínimo e máximo), vezes o multiplicador do paladino (`Paladin.damageMultiplier`) e o `SpellBalance`.

## Estilos (passivos pela arma)
Detectados a cada segundo pelo globalevent `paladin` e dados como buff permanente "Style: ..." (`!buffs`):

| Estilo | Quando | Efeito |
|---|---|---|
| Guardian | arma corpo a corpo + escudo | +4 armor, +4 defense, +15% de cura (Divine Healing), Shield of Dawn mais forte |
| Crusader | arma corpo a corpo sem escudo | +8% de dano nos ataques básicos e +10% de dano nas magias |
| Sentinel | arco, besta ou lança | +6% de chance de crítico em todo ataque |

## Sacred Weapon (bênção da arma)
Magia `utito sacra` (nível 12): por 2 minutos os ataques básicos causam **+15% do dano como holy** (+1% a cada 25 níveis). Usa o atributo *on hit holy* (`CONDITION_PARAM_ONHIT_HOLY`, mesma base do Radiant Strikes do Cleric). Os dois **somam** (as duas conditions ficam ativas); se isso passar do desejado, o ajuste é no valor de cada um. Armas e munições com `onhitelementalholy` / `convertholy` no `items.xml` também funcionam (para criar armas sagradas como loot).

## Fervor (0 a 5)
- **Ganho:** cada ataque básico que causa dano dá +1 Fervor (`applyPaladinHit` em `src/weapons.cpp`, dentro de `doHit`, então vale também para tiros extras). As magias **construtoras** dão mais (Radiant Strike e Ethereal Spear +2, Shield of Dawn +1).
- **Duração:** some depois de 8s sem acertar nada. Guardado nos storages 54410 (pilhas) e 54411 (hora do último ganho, em segundos).
- **Buff:** o buff **Fervor** (stackável, `!buffs`) mostra as pilhas e dá **+2% de dano holy por pilha**. Fogos de artifício amarelos ao chegar em 5.
- **Gasto:** as magias **finalizadoras** consomem todo o Fervor no momento do cast e ganham bônus por pilha:

| Finalizador | Bônus por pilha |
|---|---|
| Divine Missile | +30% de dano |
| Strong Ethereal Spear | +30% de dano (e +50% contra alvo com 30% de vida ou menos) |
| Divine Caldera | +20% de dano |
| Divine Grenade | +15% de dano (vale para as explosões do glifo Twin Grenade) |
| Divine Healing | +10% de cura |
| Wrath of Heaven | +35% de dano (precisa de 3 ou mais) |

## Aspectos (um de cada vez, grátis, 1s de cooldown)
Três magias alternam o aspecto ativo (lançar o ativo remove). Ficam no storage 54412 (1 Wrath, 2 Mercy, 3 Vigil) e dão o buff permanente "Aspect of ...".

| Aspecto | Palavras | Efeito |
|---|---|---|
| Wrath (Ira) | `utito ira` | +10% de dano holy, +6% de holy on hit, +5% de crítico, +10% de dano nas magias |
| Mercy (Misericórdia) | `utito misera` | Ataques básicos curam 4% do dano causado (feito na source); Divine Healing também cura a party em 3 SQM com 40% do valor; +5% de dano holy |
| Vigil (Vigília) | `utito vigil` | 6% menos dano de todos os elementos |

## Magias
Spell ids 319 a 328 são novas. As outras já existiam e mudaram. Todas as de ataque usam `Paladin.power`.

| Magia | Palavras | Lvl | Mana | Cd | Papel |
|---|---|---|---|---|---|
| **Radiant Strike** (319) | `exori radi` | 8 | 15 | 2s | Construtor: holy, alcance 4, poder × 0,7 a 1,1, +2 Fervor |
| **Sacred Weapon** (320) | `utito sacra` | 12 | 80 | 5s | Bênção on hit holy (2 min) |
| **Aspect of Wrath / Mercy / Vigil** (321-323) | `utito ira` / `misera` / `vigil` | 20 | 0 | 1s | Alternam o aspecto |
| Ethereal Spear (39) | `exori con` | 23 | 25 | 2s | Construtor: físico, poder × 0,3 a 0,9, +2 Fervor. Funciona com qualquer arma |
| **Shield of Dawn** (324) | `utamo aurora` | 30 | 120 | 14s | 25% menos dano por 6s (35% no Guardian), +1 Fervor |
| Divine Missile (48) | `exori san` | 40 | **40** (era 20) | **3s** (era 2s) | Finalizador de alvo único: holy, poder × 0,6 a 1,0 |
| Divine Caldera (49) | `exevo mas san` | 50 | 160 | 8s | Finalizador de área em volta de você: holy, poder × 0,8 a 1,3 |
| Divine Healing (63) | `exura san` | 35 | 210 | 6s | Cura própria: poder × 3,0 a 4,2 |
| Sharpshooter (81) | `utito tempo san` | 60 | 450 | 30s | Agora vale para toda arma: +30% de sword, club, axe e distance e +10% de crítico por 10s |
| **Aura of Devotion** (325) | `utamo mas aurora` | 60 | 250 | 45s | Você e a party em 4 SQM: 8% menos dano e +8% de dano holy por 12s (suporte leve) |
| **Wrath of Heaven** (326) | `exevo vis aurora` | 75 | 300 | 25s | Finalizador supremo: precisa de 3 Fervor, 5x5 no alvo (alcance 6), poder × 1,6 a 2,4 |
| Divine Grenade (237) | `exevo tempo mas san` | 82 | 160 | 20s | Finalizador de área à distância: holy, poder × 1,2 a 1,9, explode em 2s |
| Strong Ethereal Spear (238) | `exori gran con` | 90 | 55 | 8s | Finalizador de execução: físico, poder × 0,6 a 1,8 |
| **Avenging Wrath** (327, Royal) | `utito gran ira` | 85 | 350 | 60s | 12s: +25% de dano nas magias, +15% holy, +10% crítico, +10 fist; enche o Fervor |
| **Divine Bulwark** (328, Royal) | `utamo gran aurora` | 90 | 280 | 60s | 5s: 50% menos dano de todos os elementos |

Continuam como estavam: Holy Missile (rune), Swift Foot, Antidote/Antiflame/Light/Intense/Ultimate Healing, Create Food, as magias universais e **todas as conjurações de munição** (Conjure Arrow, Poisoned, Bolt, Sniper, Explosive, Piercing Bolt) e Enchant Spear, por decisão do dono do servidor.

## Glifos
As 5 magias antigas mantêm os glifos que já tinham; os scripts só trocaram a fórmula de dano. As **7 magias novas com efeito** ganharam 2 glifos cada (os 3 Aspectos não têm, como os Enchants do Archer). Comprados com pontos de bestiário na NPC **Lysander Lightbinder** (ainda sem posição no mapa); valem também para o Royal Paladin (a base é a vocação 3). Nomes e números são provisórios.

| Magia | Glifo A | Glifo B |
|---|---|---|
| Radiant Strike | **Twin Radiance**: 2 golpes com 0,25 s de intervalo, 130% do dano no total, 1 Fervor por golpe | **Branding Light**: -10% de resistência holy do monstro por 8 s (antes do golpe) |
| Sacred Weapon | **Blazing Blessing**: +10% de holy on hit (25% no total) | **Shared Blessing**: a party em 3 sqm recebe +7% de holy on hit pelo mesmo tempo |
| Shield of Dawn | **Lasting Dawn**: dura 9 s em vez de 6 | **Dawn's Zeal**: +2 Fervor (3 no total) |
| Aura of Devotion | **Wide Devotion**: raio 7 em vez de 4 | **Vengeful Aura**: os aliados também ganham +10% de crítico por 12 s (buff 8860) |
| Wrath of Heaven | **Judgment Rain**: segunda queda 1 s depois com 50% do dano | **Smiting Light**: -12% de resistência holy dos monstros por 8 s (antes do golpe) |
| Avenging Wrath | **Prolonged Wrath**: dura 18 s em vez de 12 | **Healing Wrath**: cura 15% da vida máxima |
| Divine Bulwark | **Lasting Bulwark**: dura 8 s em vez de 5 | **Retaliating Bulwark**: ao terminar, explosão holy em 2 sqm (poder × 1,5 a 2,2) |

As magias leem o glifo com `Glyphs.get(cid, "paladin/<magia>")`; as definições estão no fim de `Glyphs.spells` em `data/lib/403-glyphs.lua` (posições novas, depois do Hydromancer, então nenhum storage antigo mudou).

## Balanceamento (rodada 4 do doc 53)
`SpellBalance.vocation[3] = 1.1` (vale também para o Royal Paladin; começou em 0,85 e subiu porque ele ganha 25 pontos de vida+mana por nível). Simulação no nível 100 com ataque básico: **276 DPS contra 1 alvo e 569 contra 5** (era 87 / 232), perto do Knight. Com Aspect of Wrath 301 / 623; Guardian 253 / 519. O simulador está em `doc/sistemas/53-sim-paladin.lua`. Detalhes e limites (gasto de mana, glifos e críticos fora da conta) em [53-balanceamento.md](53-balanceamento.md).

## Arquivos
| Arquivo | Função |
|---|---|
| `data/lib/384-paladin.lua` | Tabela `Paladin`: poder, estilo, Fervor, aspectos, buffs, alvos e `Paladin.hit` |
| `data/spells/scripts/paladin/` | As 10 magias novas |
| `data/spells/scripts/attack/` (ethereal spear, strong ethereal spear, divine missile, divine caldera, divine grenade), `healing/divine healing.lua`, `support/sharpshooter.lua` | Magias antigas reescritas |
| `data/globalevents/scripts/paladin.lua` | Mantém os buffs de Fervor, Estilo e Aspecto (1 vez por segundo) |
| `src/weapons.cpp` | `applyPaladinHit`: Fervor por ataque básico e cura do aspecto Mercy. **Precisa do exe novo** |
| `data/XML/vocations.xml`, `data/spells/spells.xml`, `data/weapons/weapons.xml` | Skills 1.1, spell ids 319-328 e armas liberadas |

## Estado e pendências
- Compilado (`build	heforgottenserver.exe`); o exe da raiz só é trocado com o servidor parado (`compilar.bat`).
- Testado em harness Lua (API simulada): poder, estilos, Fervor, aspectos, buffs, as 10 magias e os 14 glifos novos. **Não testado no servidor nem no cliente.**
- **Balanceamento só simulado** (rodada 4): medir no servidor. A mana é o ponto frágil: a rotação gulosa pede ~42 de mana por segundo. Se a classe ficar travada em mana, baixar o custo de Wrath of Heaven (300), Divine Grenade e Divine Caldera (160).
- Falta: NPC da Lysander no mapa, `firstitems` para quem criar paladino novo (espada + escudo, atualizado) e rever o nome do Sharpshooter (ainda é de arqueiro).
