# Dragon Knight (vocação secreta)

> **Status: implementado (vocação, 20 magias, lib, desbloqueio); glifos e NPC feitos; falta teste no servidor.** Veja "Implementação" no fim: lá estão os níveis finais e o que mudou em relação ao design abaixo (os níveis e algumas magias das tabelas de design estão superados). Substitui a seção 4 de [49-vocacoes-secretas.md](49-vocacoes-secretas.md) (que previa 6 formas de dragão; agora são 4 vínculos + 1 transformação). Moldes: Archer ([34-archer.md](34-archer.md)) para o encantamento/status e Geomancer ([43-geomancer.md](43-geomancer.md)) para a estrutura de arquivos.

## Resumo
Knight de **espada + escudo**, com dano um pouco maior que o Knight e **curas cadenciadas** (HoT, nunca instantâneas). Cria um **Vínculo Dracônico** com um dragão elemental, e isso muda o **elemento, o status e a geometria** das magias (como o encantamento do Archer, mas corpo a corpo). Ao encher a **Fúria Dracônica** pode se **transformar no dragão** do vínculo.

**Desbloqueio:** Knight/Elite Knight nível 50+ e matar 100 dragons (achievement escondido, como o `blood_moon_pact`; contagem em storage; "dragons" = Dragon e Dragon Lord, a confirmar).

## Papel e atributos (proposta)
Bruiser que aguenta e castiga: dano > Knight, mitigação por escudo e sustain lento.

| | Knight | Dragon Knight (proposta) |
|---|---|---|
| Vida / mana / cap por level | 15 / 5 / 25 | 14 / 6 / 25 |
| `meleeDamage` | 1.0 | **1.10** |
| defense / armor | 1.0 / 1.0 | 1.0 / 1.0 |
| Skills | sword/shielding 1.1 | sword/shielding 1.1; club/axe 4.0; distance 4.0 |
| Regen de vida | 6 por 2s | 4 por 2s (a cura vem das magias HoT) |
| Armas | todas | **só espada + escudo obrigatório** (sem 2 mãos; magias de escudo exigem escudo) |

Poder das magias: `P = sword skill + ataque da espada`. As de escudo somam a **defesa do escudo**. Dano de magia = `nível/5 + P × fator`, como no Archer.

**Potions:** bloquear great/ultimate health (cura instantânea contradiz a identidade); strong health e mana liberadas. *(decisão aberta)*

## Mecânica 1 — Vínculo Dracônico (passiva principal)
Sem vínculo: dano físico, sem status. Quatro magias de 0 mana ligam o vínculo (lançar o mesmo desliga). Salvo em storage + buff permanente em `!buffs`, mantido por globalevent (igual ao Enchant do Archer).

| Vínculo | Dragão | Elemento | Identidade | Status das magias |
|---|---|---|---|---|
| Fogo | Dragon Lord | fire | **Explosão / área** | **Queimadura** (DoT) e explosões nos acertos |
| Gelo | Frost Dragon | ice | **Controle / defesa** | **Geada**: -lentidão por stack, 3º stack congela 1,5s (mesma imunidade do Archer) |
| Veneno | Ghastly Dragon | earth | **Atrito / sustain** | **Peçonha** em stacks (até 5); curas HoT removem condições |
| Trevas | Undead Dragon | death | **Roubo de vida / execução** | **Definhar**: alvo cura menos e causa -10% de dano; leech nos acertos |

Passivas do vínculo: ataques básicos +25% do dano no elemento, +10% de resistência ao elemento. O vínculo também define a **forma de dragão** e o **final dos HoTs** (abaixo).

## Mecânica 2 — Curas cadenciadas
Toda cura do Dragon Knight é **HoT**: ticks de 1s, total maior que a cura instantânea equivalente do Knight (~+20%) para compensar a lentidão. Regras:
- Recastear a mesma cura **renova** (fica com o maior valor restante), não soma.
- No máximo **2 HoTs diferentes** ao mesmo tempo.
- Tomar dano **não** cancela, mas o tick é adiado se o jogador estiver **atordoado/congelado**.
- Cada vínculo muda o HoT (ver magias).

## Mecânica 3 — Fúria Dracônica (0–100)
Barra mostrada num buff (`!buffs`). Sobe: +2 por ataque básico, +5 por acerto de magia (+1 por alvo extra), +1 ao sofrer dano. Cai 5/s fora de combate. Serve para: (a) a **Transformação**, (b) magias de **Fúria** que gastam parte da barra para ficarem mais fortes.

## Mecânica 4 — Transformação em Dragão
Magia `utamo scama draco` (precisa de 100 de Fúria e de um vínculo ativo). Dura enquanto a Fúria drena (~20s, de 100 a 0; pode encerrar antes). Muda o outfit para o dragão do vínculo e:
- ataques básicos viram **arco de 3 SQM** (cleave) com o elemento;
- **+25% de dano elemental**, **+60% de resistência** ao elemento do vínculo, **-20% ao elemento oposto** (fogo↔gelo; veneno fraco a fogo; trevas fraco a holy);
- todas as magias ganham a **versão empoderada** (área maior, status +1 stack);
- libera a **magia exclusiva da forma** (Cataclysm);
- curas HoT +50% de total;
- **não** usa escudo de forma passiva (as magias de escudo ficam desabilitadas), e não pode trocar de vínculo.
Ao terminar: 10s de **Exaustão Dracônica** (-15% de velocidade, sem Fúria). Cooldown 90s.

## Magias (esboço)
Níveis partem de 50 por causa do desbloqueio (se a conversão mantiver o level, todas as de lvl ≤ 50 já nascem disponíveis). Todas sem `needlearn`. Ids de magia a definir (próximo livre depois dos já usados). Palavras seguem o latim do servidor (`draco`).

### Vínculos (4)
| Magia | Palavras | Lvl | Mana |
|---|---|---|---|
| Bond: Dragon Lord / Frost Dragon / Ghastly Dragon / Undead Dragon | `utito draco ignis` / `glacies` / `toxi` / `mortis` | 50 | 0 |

### Ataque e utilidade
| Magia | Palavras | Lvl | Mana | Cd | Base | Fogo | Gelo | Veneno | Trevas |
|---|---|---|---|---|---|---|---|---|---|
| **Draconic Strike** | `exori draco` | 50 | 30 | 2s | 1 alvo adjacente, P × 1.0–1.4 | Queima | +1 geada | +1 stack | 15% leech |
| **Wyrm Cleave** | `exori mas draco` | 52 | 70 | 5s | Arco frontal 3 SQM, P × 0.8–1.2 | Queima todos | Lentidão em todos | 2 stacks no alvo principal | Definhar em todos |
| **Tail Sweep** | `exori cauda` | 56 | 90 | 8s | Giro 3x3 ao redor, P × 0.7–1.1 | Explosão ao fim | Congela o 3º stack | Nuvem 3s no chão | Puxa 1 SQM para você |
| **Scale Bash** | `exori scutum` | 58 | 80 | 8s | Golpe de escudo: dano = defesa do escudo × fator + stun 1s (bosses: só lentidão) | Escudo explode 3x3 | Stun +0,5s | -15% armor do alvo 5s | Alvo causa -20% por 5s |
| **Draconic Charge** | `exani draco` | 60 | 100 | 12s | Salta até 4 SQM e bate 3x3 no pouso, P × 0.8–1.2 | Cratera em chamas | Zona de gelo 4s | Nuvem tóxica | Poça de trevas que cura você |
| **Dragon Breath** | `exevo draco` | 64 | 150 | 8s | P × 1.2–1.8, sem arma obrigatória | **Cone** 5 SQM | **Linha** 6 SQM que atravessa | **Nuvem** 3x3 no alvo por 5s | **Raio** 1 alvo, 40% de leech |
| **Roar** | `exana mas draco` | 68 | 120 | 20s | Provoca monstros em 5x5 (challenge) e dá Fúria por alvo | Alvos -15% armor | Alvos -30% velocidade | Alvos -15% dano | Alvos fogem 2s |
| **Dragon Scales** | `utamo draco` | 72 | 140 | 25s | Buff 10s: +armor e reflete 20% do dano corpo a corpo como elemento | Reflexo queima | -15% de todo dano recebido | Reflexo dá stacks | Cura 10% do dano recebido (HoT) |
| **Dragonrage** | `utito gran draco` | 78 | 180 | 40s | Buff 12s: +20% de dano, +attack speed, +50% de ganho de Fúria | + área nos básicos | + lentidão nos básicos | + stack nos básicos | + leech |
| **Wyrmfang Finisher** | `exori gran draco` | 90 | 250 | 20s | Gasta 50 de Fúria: P × 3.0–4.2 (×1.5 se o alvo tem 3+ status) | Explode 3x3 (60%) | Congela 2s | 5 stacks de uma vez | Cura 25% do dano |

### Curas (HoT)
| Magia | Palavras | Lvl | Mana | Cd | Base | Fogo | Gelo | Veneno | Trevas |
|---|---|---|---|---|---|---|---|---|---|
| **Dragon Mend** | `exura draco` | 50 | 60 | 2s | 6 ticks de 1s, total `nível/3 + P × 2.4–3.2` | Último tick +50% | Cada tick dá escudo pequeno | Cada tick limpa 1 condição | Ticks maiores se você acertou nos últimos 3s |
| **Greater Dragon Mend** | `exura gran draco` | 66 | 160 | 4s | 8 ticks, total `nível/3 + P × 4.5–5.6` | 4 ticks mais rápidos (0,5s) | Reduz 10% do dano recebido durante | Remove veneno/fogo/sangramento ao fim | Leech dobrado durante |
| **Dragon Hide** | `exura vita draco` | 80 | 200 | 30s | Por 8s armazena 35% do dano recebido e devolve em 8s de HoT | Dano guardado vira explosão ao fim (30%) | +armadura durante | Cura remove condições | Devolve +20% |

### Transformação e exclusivas da forma
| Magia | Palavras | Lvl | Mana | Cd | Efeito |
|---|---|---|---|---|---|
| **Dragon Form** | `utamo scama draco` | 100 | 300 | 90s | Transformação (Mecânica 4). Precisa de 100 de Fúria |
| **Draconic Cataclysm** (só na forma) | `exevo gran mas draco` | 100 | 400 | 20s | Fogo: chuva de meteoros 7x7 por 4s. Gelo: nevasca 7x7 que congela quem fica 2s. Veneno: praga 7x7 com stacks e cura para você. Trevas: pulsos que drenam 7x7 e curam 3% da vida por alvo |
| **Wing Gust** (só na forma) | `exani mas draco` | 100 | 150 | 12s | Rajada 5x5 que empurra 2 SQM e dá o status do vínculo |

## Promoção (premium) — proposta
**Dragon Sovereign** (id a definir; `fromvoc` = Dragon Knight; mesmas magias):
- +vida/regen, `lessloss` 30 e soul 200 como as outras promoções;
- ~~Vínculo Duplo~~ **removido por enquanto** (decisão do usuário): a Sovereign usa um vínculo só, como o Dragon Knight;
- Fúria sobe 25% mais rápido e a forma dura +5s;
- magias exclusivas (ideias, não detalhadas): *Ancient Roar* (fear em área), *Dragon Soul* (revive uma vez a cada 30 min), *Elemental Convergence* (ideia que dependia do Vínculo Duplo, descartada junto).

## Glifos
Cada magia ataque/buff/cura tem 2 glifos de tipos diferentes (regra do usuário: nunca 2 do mesmo tipo na mesma magia), funcionando com qualquer vínculo. Os 4 vínculos e a Transformação não têm glifos. NPC mestre de glifos próprio.

## Implementação (quando for fazer)
- Lib `data/lib/379-dragonknight.lua` (tabela `DragonKnight`: vínculo, status, Fúria, HoT, transformação, `DragonKnight.hit` sem acertar PZ/party).
- Magias em `data/spells/scripts/dragon knight/` (uma por arquivo, um dispatcher por vínculo, como `Archer`).
- `vocations.xml` (ids 22 e 23, `secret="..."`), `spells.xml`, `weapons.xml` (espada/escudo), potions, `achievements.xml` (matar 100 dragons), globalevent do vínculo/Fúria, outfits de dragão (confirmar com o RME/cliente).
- Sem recompilar, exceto se o ganho de Fúria por ataque básico precisar de hook na source (alternativa: `onCombat`/`onHealthChange` em Lua).

## Pontos em aberto
1. Valores de balanceamento (todos os fatores acima são estimativas).
2. A conversão **mantém o level**? (muda o nível mínimo das primeiras magias.)
3. ~~Quais monstros contam como "dragon"~~ **Decidido: só os monstros Dragon** (e Dragon Lord, a confirmar se entra).
4. Restrição de potions e se escudo deve ser obrigatório para toda magia ou só as de escudo.
5. ~~Outfits~~ **Decidido: 4 outfits (um por vínculo), aplicados por condition de outfit** (`CONDITION_OUTFIT`) usando a aparência do monstro; não precisa de sprite de outfit de jogador.


---

## Implementação (feita)

**Vocações:** Dragon Knight (id 23, `secret="dragon_bond_pact"`) e Dragon Sovereign (24, premium, só a promoção base, sem magias exclusivas por enquanto). `isDragonKnight(cid)` em `031-vocations.lua`. Nasce no Account Manager (nível 8) para quem tem a conquista.

**Desbloqueio:** `dragon_bond_pact`, concedida por `data/lib/381-dragonpact.lua` quando a conta tem `dragon_req_knight` (Knight/Elite Knight nível 50) e `dragon_req_slayer` (100 monstros **Dragon** mortos como Knight; conquistas escondidas em `achievements.xml`). Checada no login, no `onAdvance` (`advancesave.lua`) e ao matar um Dragon (`DragonPactKill`). Testar sem a conquista: `!testvoc Dragon Knight 100`.

**Arquivos**
| Arquivo | Função |
|---|---|
| `data/lib/382-dragonknight.lua` | Tabela `DragonKnight`: vínculo, poder, `hit`, status (queimadura, peçonha, definhar; geada/congelamento reusam `Archer.chill/freeze`), zonas, geometria (arco, cone), HoT, Fúria, transformação |
| `data/spells/scripts/dragonknight/` | Uma magia por arquivo (20) |
| `data/globalevents/scripts/dragonknight.lua` | 1x por segundo: mantém o buff do vínculo, Fúria (sobe/decai), forma (drena, aura, fim) |
| `data/creaturescripts/scripts/dragonstats.lua` | Dano recebido: +1 Fúria, reflexo do Dragon Scales, armazenamento do Dragon Hide |
| `data/creaturescripts/scripts/dragonpact*.lua`, `381-dragonpact.lua` | Desbloqueio |
| `vocations.xml`, `spells.xml` (ids 284 a 303), `weapons.xml` (espadas liberadas para a vocação 23), `potions.lua`, `firstitems.lua`, `vocation.lua`, `testvoc.lua` | Integração |

**Magias finais** (todas sem `needlearn`)
| Id | Magia | Palavras | Lvl | Mana |
|---|---|---|---|---|
| 284-287 | Bond: Dragon Lord / Frost Dragon / Ghastly Dragon / Undead Dragon | `utito draco ignis` / `glacies` / `toxi` / `mortis` | **20** | 0 |
| 288 | Draconic Strike | `exori draco` | 8 | 10 |
| 289 | Dragon Mend | `exura draco` | 8 | 25 |
| 290 | Wyrm Cleave | `exori mas draco` | 12 | 30 |
| 291 | Scale Bash (escudo) | `exori scutum` | 14 | 35 |
| 292 | Tail Sweep | `exori cauda` | 18 | 45 |
| 293 | Draconic Charge | `exani draco` | 22 | 55 |
| 294 | Dragon Breath | `exevo draco` | 26 | 70 |
| 295 | Roar | `exana mas draco` | 30 | 60 |
| 296 | Greater Dragon Mend | `exura gran draco` | 34 | 100 |
| 297 | Dragon Scales (escudo) | `utamo draco` | 38 | 90 |
| 298 | Dragonrage | `utito gran draco` | 44 | 120 |
| 299 | Dragon Hide | `exura scama draco` | 50 | 150 |
| 300 | **Dragon Form** | `utamo scama draco` | **50** | 300 |
| 301 | Wing Gust (só na forma) | `exani mas draco` | 50 | 150 |
| 302 | Wyrmfang Finisher | `exori gran draco` | 55 | 200 |
| 303 | Draconic Cataclysm (só na forma) | `exevo gran mas draco` | 60 | 400 |

Sem vínculo, todas as magias causam dano **físico**, sem status e sem bônus (Dragon Breath vira um cone físico curto). A magia de cura (HoT) funciona sem vínculo, só sem o rider.

**Diferenças em relação ao design (limites do que a source permite sem recompilar)**
- **Definhar (trevas):** a source não reduz o dano que um monstro causa nem a cura dele. Definhar é um DoT de trevas e o alvo recebe **+10% de dano** e dá **+10% de leech** ao Dragon Knight. O mesmo vale para os "-X% de dano/armor do alvo" do Roar e do Scale Bash: viram "o alvo recebe X% a mais de dano" (`Archer.weaken`).
- **Roar (trevas):** sem o medo; aplica Definhar + 10% de dano a mais.
- **Forma:** o ataque básico em arco de 3 SQM exigiria mexer na source; no lugar, a forma tem uma **aura** que causa dano elemental (P × 0.25 a 0.4) por segundo aos inimigos adjacentes. A fraqueza ao elemento oposto não existe: a source ignora resistência negativa em jogador.
- **Fúria por ataque básico:** estimada por segundo (+2 se estiver com um alvo adjacente), em vez de por golpe.
- **Dragon Hide:** o dano continua entrando; 35% dele é guardado e devolvido como HoT.
- **Dragon Scales:** reflete 20% do dano dos **monstros** (não de jogadores).
- **Boss:** o Scale Bash só desacelera monstros com 15000+ de vida (não há flag de boss).
- **Ice Dragon Mend:** o "escudo pequeno por tick" virou 8% de redução de dano durante o HoT (Greater: 10%).
- **Poções:** strong health e mana liberadas; great e ultimate bloqueadas.

**Pendente:** magias exclusivas da Sovereign (o Vínculo Duplo foi removido do design); outfits são os de monstro (Dragon Lord 39, Frost Dragon 248, Ghastly Dragon 351, Undead Dragon 231); balanceamento; teste no servidor (a sintaxe dos Lua e dos XML foi checada, a execução não).


## Glifos e NPC
As 15 magias de ataque, cura e buff (todas menos os 4 vínculos e a Dragon Form) têm 2 glifos cada, de propósitos diferentes, que funcionam com qualquer vínculo ou sem ele (entradas `dragonknight/<script>` em `data/lib/403-glyphs.lua`, vocação base 23; a Sovereign usa os mesmos). Comprados com pontos de bestiário no NPC **Vorgath Wyrmbinder** (`data/npc/Vorgath Wyrmbinder.xml`, `data/npc/scripts/glyphmaster_dragonknight.lua`; **ainda sem posição no mapa**, também cadastrado no RME 854 e 860) ou por `!glyphs`. Nível exigido = nível da magia × 4. As magias leem o glifo por `DragonKnight.glyph(cid, "nome do script")`.

| Magia | Glifo A | Glifo B |
|---|---|---|
| Draconic Strike | **Wyrm's Fang:** +20% de dano; alvo abaixo de 30% de vida, +40% | **Hungry Maw:** cura 6% do dano em HoT de 3s e +3 de Fúria |
| Dragon Mend | **Swift Scales:** 4 ticks em vez de 6 | **Thick Scales:** -10% de dano físico durante a cura |
| Wyrm Cleave | **Wide Swing:** arco de 2 sqm | **Rending Edge:** +1 stack do status do vínculo no alvo |
| Scale Bash | **Tower Bash:** a defesa do escudo conta o dobro | **Shield Wall:** -25% de dano de todos os elementos por 4s |
| Tail Sweep | **Whiplash:** raio 2 (5x5) | **Coiling Tail:** -40% de velocidade nos atingidos por 3s |
| Draconic Charge | **Long Leap:** alcance 6 e +15% de dano no pouso | **Landing Guard:** -20% de dano por 3s ao pousar e +5 de Fúria |
| Dragon Breath | **Deep Breath:** +1 sqm de alcance e +15% de dano | **Lingering Breath:** +1 stack do status em todos os atingidos |
| Roar | **Tyrant's Roar:** raio 3 (7x7) | **Battle Cry:** +10% de dano por 8s |
| Greater Dragon Mend | **Dragon's Blood:** cura +20% | **Purifying Flame:** limpa condições no 1º tick e imunidade a paralisia por 4s |
| Dragon Scales | **Spiked Scales:** reflexo de 35% | **Enduring Scales:** dura 15s |
| Dragonrage | **Furious Rage:** +30% de dano | **Burning Rage:** Fúria ganha ×2 |
| Dragon Hide | **Thick Hide:** guarda 50% do dano | **Quick Recovery:** devolve em 4 ticks |
| Wing Gust | **Hurricane Wings:** raio 3 e empurra 3 sqm | **Draconic Gale:** +30% de dano e +8 de Fúria |
| Wyrmfang Finisher | **Heart Piercer:** +35% de dano | **Soulfang:** custa 35 de Fúria |
| Draconic Cataclysm | **Endless Storm:** 6 pulsos | **Dragon's Wrath:** pulsos +45% de dano |

Mudanças em relação à proposta: o Enduring Scales não reduz mais o cooldown e o Dragon's Wrath não reduz mais o cooldown (a source não permite mexer no cooldown de uma magia por script); o Wrath ficou em +45% de dano. Buff subIds novos: 9107 Thick Scales, 9108 Shield Wall, 9109 Landing Guard, 9110 Battle Cry. A Draconic Charge passou a ter `range="6"` no `spells.xml` (o script limita a 5 sem o glifo).

**Lore e desbloqueio no NPC:** o Vorgath responde a qualquer jogador (não só Dragon Knights) a {lore}/{lenda}, {bond}/{vinculo} e {unlock}/{liberar} (também `requirements`, `secret`, `pact`, `knight`). O texto de lore só insinua (dragões como guardiões da Primeira Palavra, que "emprestam o sangue"), sem revelar o plot twist. O `unlock` explica os requisitos (Knight nível 50 e 100 Dragons mortos como Knight; depois criar o personagem no Account Manager) e mostra o progresso da conta (marca de nível 50 e dragões mortos de 100); se o pacto já existe, avisa que é só criar o personagem.
