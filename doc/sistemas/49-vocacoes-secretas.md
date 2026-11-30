# Vocações secretas (planejamento)

> **Status: apenas design. Nada disto está implementado.** Este documento registra as ideias aprovadas; cada vocação será implementada depois, uma de cada vez, usando a Geomancer ([43-geomancer.md](43-geomancer.md)) como molde (vocação base + promoção, lib própria em `data/lib/`, magias em `data/spells/scripts/<vocação>/`, glifos, NPCs, doc).

## Regras comuns
- São **secretas**: só aparecem para quem desbloqueou a conquista (`hidden="1"` em `data/XML/achievements.xml`), como as raças secretas ([13-racas.md](13-racas.md)). O desbloqueio exato (boss, quest, item) ainda será definido; ver "Pontos em aberto".
- Cada uma deve ter uma **mecânica central** que as 10 vocações atuais não têm. O objetivo é que a vocação se jogue de forma diferente, não só com outras magias.
- Cada vocação tem **base + promoção** (como Geomancer/Colossus), com ids a partir do 21 em `data/XML/vocations.xml`.
- Cada magia tem glifos A/B (ver [42-glifos.md](42-glifos.md)).
- Todo estado da mecânica central é por jogador, em storage ou em tabela Lua, e deve ser limpo no logout e na morte.

## Resumo
| Vocação | Papel | Mecânica central | Raça que combina |
|---|---|---|---|
| Chronomancer | Controle / mobilidade | Rebobinar o tempo (eco do estado dos últimos segundos) | Djinn |
| Shaman | Suporte / controle | Totens e espíritos plantados no terreno | Dwarf, Goblin, Ape |
| Monk | Melee técnico | Combos encadeados e stances | Ape, Human |
| Dragon Knight | Melee híbrido (um "archer corpo a corpo") | Transformar-se em dragões que mudam elemento, área e função das magias | Lizard |
| Bard | Suporte | Auras musicais que afetam aliados próximos | Elf, Human |
| Illusionist | Dano / duelista | Um clone que repete as magias com eficácia menor | Djinn, Elf |
| Blood Mage | Dano / glass cannon | Usa vida no lugar de mana | Undead, Quara |

---

## 1. Chronomancer
**Ideia:** manipula o tempo. É a vocação mais difícil de implementar e de jogar.

**Mecânica central: o Eco.** O servidor guarda, por jogador, uma amostra a cada ~500 ms da posição e da vida dos últimos 4 segundos (buffer circular). As magias usam esse histórico.

**Magias (esboço):**
- **Rewind:** devolve o jogador à posição e à vida que tinha 4 s atrás (a posição só se o tile ainda estiver livre).
- **Temporal Snare:** rebobina o alvo (monstro ou jogador em PvP) para onde estava 3 s atrás e o deixa parado por um instante.
- **Slow Time / Haste Time:** zona que atrasa os cooldowns e o ataque dos inimigos, ou acelera os do grupo.
- **Time Loop:** marca uma área; quando o efeito acaba, o dano recebido nela é repetido uma vez.
- **Afterimage:** deixa um eco parado que explode no tempo marcado.

**Complexidade:** buffer de estado por jogador, restauração segura de posição/vida, e impedir exploits (rewind para curar tudo, atravessar bloqueios, bosses imunes).
**Equilíbrio:** cooldown longo no Rewind, não funciona em bosses (só desacelera), consome mana alta.

## 2. Shaman
**Ideia:** substitui o Warden da lista original. Prepara o terreno com totens e espíritos, em vez de lançar magias diretas.

**Mecânica central: Totens.** Até 3 totens ativos por vez, com HP e tempo de vida. Cada totem tem um aspecto (Cura, Fúria, Terra, Tempestade, Veneno, Proteção) e atua em área. Totens **próximos entre si** (até 3 sqm) formam uma **Ligação** e ganham um bônus extra (por exemplo, Cura + Fúria viram "Bênção do Lobo").

**Magias (esboço):**
- **Plant Totem (por aspecto):** o totem em si.
- **Spirit Call:** invoca um espírito animal temporário que segue o shaman.
- **Link:** liga dois totens, e o dano de um passa pelo outro.
- **Ancestral Roar:** todos os totens pulsam ao mesmo tempo.
- **Totem Swap:** troca de lugar com um totem.

**Complexidade:** objetos persistentes no mapa (monstros "totem" sem movimento), limite de totens, ligação por distância e combinação de aspectos.
**Equilíbrio:** os totens podem ser destruídos; o limite de 3 evita que o shaman vire um exército.

## 3. Monk
**Ideia:** lutador técnico de mãos nuas (skill fist), com ritmo de combate próprio.

**Mecânicas centrais:**
- **Combos:** as magias de ataque só têm efeito pleno quando usadas numa **sequência** (por exemplo, Jab -> Cross -> Uppercut). Cada acerto na ordem soma 1 ponto de combo (máx 5); errar a ordem ou ficar 3 s sem atacar zera. O finalizador gasta os pontos e o dano cresce com eles.
- **Stances (posturas):** o monk fica sempre em uma de 3 posturas, trocadas por magia (com cooldown curto). Cada uma altera os stats e **o que cada magia faz**:
  - **Tigre** (ofensiva): +dano, -defesa, os golpes empurram o alvo.
  - **Garça** (defensiva): +esquiva e reflexão, os golpes aparam e contra-atacam.
  - **Dragão** (equilíbrio): cura leve a cada finalizador.

**Complexidade:** estado de combo e de stance, magias que mudam de comportamento conforme a stance (como os glifos, mas dinâmico).
**Equilíbrio:** sem combo o monk é fraco; quem o interrompe (stun) cancela o combo.

## 4. Dragon Knight
> **Design atualizado em [51-dragon-knight.md](51-dragon-knight.md)** (4 vínculos elementais + transformação; a tabela de 6 formas abaixo está obsoleta).

**Ideia:** basicamente um archer corpo a corpo (a Archer tem munição e elementos; o Dragon Knight tem formas de dragão). Um knight que se **transforma em vários dragões**, e a forma decide o elemento, a área e a função das magias.

**Mecânica central: Formas.** O jogador alterna entre a forma humana e **uma forma de dragão por vez**. Cada forma troca o outfit, o elemento do dano e a **geometria** das mesmas magias:

| Forma | Elemento | Função e área típica |
|---|---|---|
| Dragão Vermelho | fogo | dano em cone, queimadura |
| Dragão Azul / Glaciar | gelo | controle, lentidão em área |
| Dragão Verde | terra / veneno | dano contínuo, nuvens em área |
| Dragão Negro | morte | roubo de vida, linha de dano |
| Dragão Dourado | sagrado | cura em grupo e escudo |
| Dragão da Tempestade | energia | corrente que salta entre alvos |

**Exemplo:** a magia "Dragon Breath" é um cone de fogo na forma vermelha, um raio de gelo em linha na azul, e uma nuvem tóxica na verde.

**Complexidade:** magias com **uma implementação por forma** (um dispatcher por vocação, como o `Geomancer.glyph`), troca de outfit, e um recurso (Fúria Dracônica) que carrega em combate e limita quanto tempo a forma dura.
**Equilíbrio:** trocar de forma tem cooldown, e a forma humana é fraca de propósito.
**Dados disponíveis:** as outfits e os bosses de dragão já existem (Wyrmlord Azhrakar, Deathwyrm Nekhrazul, Glaciarch Vorthrax).

## 5. Bard
**Ideia:** suporte que toca músicas em vez de lançar magias pontuais.

**Mecânica central: Auras musicais.** O bard mantém **uma canção ativa** (ou duas, na promoção). Ela afeta **aliados e a si mesmo** num raio e **custa mana por segundo** enquanto toca, além de desligar se o bard for silenciado.

**Canções (esboço):**
- **Marcha de Guerra:** +dano e +velocidade de ataque aos aliados.
- **Canção de Ninar:** regeneração de vida e mana.
- **Balada de Ferro:** +armor e +absorção.
- **Cântico Dissonante:** inimigos próximos perdem precisão e defesa.
- **Crescendo:** gasta toda a canção para um pulso de dano ou cura em área.

**Complexidade:** auras contínuas com custo por tick, aplicação por proximidade (entra e sai do raio, sem condition presa), alternar canções.
**Equilíbrio:** só uma aura de cada vez, o raio é pequeno, e o bard é frágil.

## 6. Illusionist
**Ideia:** duelista que luta ao lado de uma ilusão.

**Mecânica central: o Clone.** O illusionist conjura **um clone** (uma cópia do outfit, com HP próprio). O clone **copia as magias lançadas pelo jogador**, na posição dele e no mesmo alvo, com **efetividade menor** (por exemplo 50% do dano; 30% na base e sobe nos níveis da promoção). Ele pode ser **posicionado** e **trocado de lugar** com o jogador.

**Magias (esboço):**
- **Mirror Image:** cria ou refaz o clone.
- **Swap:** troca de lugar com o clone.
- **Decoy:** o clone vira isca (monstros miram nele).
- **Shatter:** o clone explode ao ser destruído ou sob comando.
- **Phantom Step:** o jogador some por um instante (o clone fica no lugar).

**Complexidade:** o clone precisa de uma criatura própria, que reage ao cast do dono (um evento de "magia lançada" que dispara a cópia sem entrar em loop).
**Equilíbrio:** só 1 clone por vez, as magias de cura não duplicam, e a cópia tem custo zero de mana, mas o clone morre fácil.

## 7. Blood Mage
**Implementada** (magias, glifos, lib e vocação): veja [50-blood-mage.md](50-blood-mage.md). Falta o desbloqueio, o NPC de glifos e testar no servidor.

---|---|---|---|---|---|---|
| 1 | Light Healing | `exura` | 9 | mana | 1s | Cura clássica (mesma do Necromancer e das vocações antigas) |
| 2 | Intense Healing | `exura gran` | 11 | mana | 1s | Cura clássica mais forte |
| 3 | Blood Bolt | `exori sang` | 8 | 4% HP | 2s | Projétil físico em 1 alvo, leech de 25% |
| 4 | Hemorrhage | `exori kor` | 14 | 5% HP | 4s | 1 stack de Sangramento, ignora 20% da armor |
| 5 | Blood Lance | `exori kor sang` | 22 | 7% HP | 3s | Linha de 5 sqm que atravessa, +15% de dano em quem sangra |
| 6 | Crimson Pact | `utito kor sang` | 26 | 6% HP | 20s | Buff de 12 s: +15% de dano, +5% de leech, ignora 10% da armor |
| 7 | Sanguine Burst | `exevo mas sang` | 30 | 9% HP | 5s | Explosão 3x3 que consome o Sangramento (cada stack soma dano) e deixa 1 a 3 poças |
| 8 | Sanguine Shield | `utamo sang` | 34 | 12% HP | 15s | Escudo de 150% do HP gasto por 8 s, -10% de dano físico recebido |
| 9 | Bloodletting | `exana kor` | 42 | 5% HP | 12s | Debuff leve, 6 s: -10% de velocidade, -10% de armor, +8% de dano físico recebido |
| 10 | Blood Wave | `exevo kor hur` | 46 | 10% HP | 6s | Cone físico que aplica Sangramento e deixa poças |
| 11 | Blood Feast | `exura mas sang` | 55 | 6% HP | 30s | **Instantâneo.** Absorve as poças em 4 sqm (de **qualquer** jogador), +1 de Saciedade por poça (+3 as da Chuva) e buff de 10 s: até +8 ML, até +40 de velocidade, até 15 HP/s de regen. Sem poças, falha sem custo |
| 12 | Blood Rain | `exevo gran mas sang` | 60 | 15% HP | 25s | Chuva de raio 5 (11x11) por 6 s ao redor do caster, que fica -30% de velocidade. Animação `CONST_ANI_EXPLOSION` caindo e `CONST_ME_DRAWBLOOD` no chão, dano físico leve por tick e poças |
| 13 | Last Rite | `exevo gran mas kor` | 100 | até 30% HP | 60s | Ultimate: dano em área proporcional ao HP gasto, consome todo o Sangramento, cura parte e enche a Saciedade |

Cortados na revisão (podem voltar na promoção): Blood Bolt Gran, Hemorrhage Gran e Vampiric Mist.
**Promoção sugerida:** Sanguinarch (premium), com 2 stacks extras de Sangramento e Frenesi abaixo de 50% de HP.

---

## Pontos em aberto (decidir antes de implementar)
1. **Ordem de implementação.** Sugestão: começar pela mais independente de sistemas novos (**Blood Mage** ou **Monk**) para validar o molde, e deixar **Chronomancer** e **Illusionist** (que exigem sistemas novos) para depois.
2. **Desbloqueio.** Por achievement escondido (como as raças), por quest, ou preso à raça (só uma raça escolhe a vocação).
3. **Promoção.** O que cada promoção adiciona (mais um slot de totem, uma segunda canção, mais formas de dragão etc.).
4. **Premium.** Se a base é grátis e a promoção premium, como na Geomancer.
5. **Atributos por vocação** (vida, mana, cap, regen e multiplicadores de skill) e o equipamento ideal.
6. **Outfits e visuais** de cada uma (forma de dragão, clone, totens).
7. **Balanceamento em PvP e em bosses** das mecânicas de controle (Chronomancer, Monk, Illusionist).
