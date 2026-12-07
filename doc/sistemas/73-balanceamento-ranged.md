# Balanceamento das armas de distância (2026-12-06)

## Como o dano funciona
- Basic attack e magias de Archer/Hunter/Paladin usam o **`attack` da arma** (arco, besta, spear, star). A **munição não tem ataque** (`WeaponDistance::getWeaponDamage`): ela só soma `onhitelemental*` (% do dano causado, em golpe extra), `armorPierce`, pierce, stun, knockback, conversão elemental e `ammoSave`.
- A fórmula é a mesma do melee (`getMaxWeaponDamage`), então o `attack` compara direto com a escada de melee de [60](60-progressao-armas.md).
- `distanceHitChance = false` em `config.lua`: **ninguém erra tiro**.
- Um unique **substitui** o `attack` da arma (doc 11). Sete uniques de arco e besta tinham `attack` de 5 a 32, abaixo da base: corrigidos.
- `breakChance` N quebra **(N−1)%** dos arremessos (`random_range(1,100) < N`).

## Regra
Melee de 2 mãos por level (2H): 32 (lvl 20), 40 (30), 43 (40), 45 (50), 47 (60), 49 (70), 51 (80), 53 (100), 56 (130).
- **Arco (2 mãos):** `attack` ≈ 2H do level da arma. **Besta:** ≈ 2H +5%. Munição comum fica nesse valor; a premium soma até +10% (arco) / +6% (besta) e os efeitos (armor pierce, pierce, stun).
- **Spears e stars (1 mão):** `attack` **original, sem corte**. O equilíbrio vem de `breakChance` (valores do Tibia global), peso (já igual ao global), alcance 5 (a star 4) e do preço. A spear cai no chão sob o alvo e precisa ser pega.
- **Assassin star:** 65 de ataque, 33% de quebra, 150 gp (Perac e Old Jeff): ~50 gp por arremesso, no nível da onyx arrow (51 gp). Continua a melhor arma do level 80.

## Arcos e bestas (`attack`, items.xml)
| Arma | Level | Original | Agora |
|---|---|---|---|
| bow | — | 21 | 26 |
| elvish bow | — | 21 | 29 |
| crossbow / arbalest | — | 30 / 30 | 30 / 32 |
| silkweaver bow | 40 | 21 | 43 |
| modified crossbow | 45 | 30 | 46 |
| composite hornbow | 50 | 24 | 45 |
| yol's bow | 60 | 21 | 47 |
| chain bolter | 60 | 38 | 44 (multishot) |
| elethriel's bow | 70 | 28 | 49 |
| warsinger bow | 80 | 24 | 51 |
| ironworker | 80 | 34 | 53 |
| devileye | 100 | 50 | 54 |
| royal crossbow | 130 | 35 | 56 |

## Spears e stars
| Arma | Level | Ataque | Quebra (global) | Quebra antes → agora | Item |
|---|---|---|---|---|---|
| spear | 0 | 25 | ~3,7% | 0 → 3% | breakChance 4 |
| hunting spear | 20 | 32 | ~5,4% | 5% | 6 |
| royal spear | 25 | 35 | 2–3,7% | 1 → 2% | 3 |
| enchanted spear | 42 | 42 | 1–2% | 1% | 2 |
| throwing star | 0 | 30 | (estimado) | 0 → 8% | 9 |
| assassin star | 80 | 65 | ~33% | 0 → 33% | 34 |

## Munição (`onhitelemental*`, % do dano do golpe)
| Munição | Level | Original | Agora |
|---|---|---|---|
| sniper arrow | 20 | físico 30 | físico 5 |
| onyx arrow | 40 | físico 58 | físico 10 |
| burst arrow | — | físico 7 | físico 3 |
| piercing bolt | 30 | físico 9 | físico 3 |
| power bolt | 55 | energia 15 + gelo 15 | energia 3 + gelo 2 |
| infernal bolt | 70 | fogo 20 + morte 20 | fogo 3 + morte 3 |
Armor pierce, pierce, stun, knockback, `ammoSave` e conversão elemental não mudaram. As flechas elementais continuam 0%.

### Preços e ammoSave (2026-12-07)
- `ammoSave`: power bolt 0 → 10%, infernal bolt 0 → 15% (sniper 10, onyx 15).
- Preço de loja (Tyoric): burst arrow 40 → 25, infernal bolt 60 → 45. Perac (e XML82Example) igualado ao Tyoric: power bolt 200 → 40, burst arrow 56 → 25.
- Custo efetivo por tiro: burst 25, power 36, infernal ~38, sniper 27, onyx 51; arrow 2 e bolt 3 seguem sendo a melhor relação dano/gp.

## Uniques (uniques.xml)
Entre o bow/crossbow básico e o Silkweaver/Modified Crossbow, uniques com `attack` e `level` próprios (dropam de monstros que já soltam a arma-base; `chance` = % dos drops que viram unique).

| Unique | Base | Level | Attack | Monstro | Chance |
|---|---|---|---|---|---|
| Leafwoven Bow | bow | 10 | 26 (base) | Elf | 100 |
| Thornwood Shortbow | bow | 15 | 29 | Elf | 25 |
| Featherlight Bow | bow | 20 | 33 | Elf Scout | 50 |
| Dewdrinker Bow | bow | 25 | 37 | Elf Arcanist | 15 |
| Whisperwind Bow | elvish | 30 | 37 | raro | 10 |
| Marauder's Warbow | bow | 33 | 38 | Orc Marauder | 12 |
| Moonpetal Elvish Bow | elvish | 36 | 39 | Elf Arcanist, Elf Scout | 8 |
| Riveted Crossbow | crossbow | 20 | 34 | Dwarf Soldier | 100 |
| Sapper's Crossbow | crossbow | 27 | 39 | Dwarf Soldier | 20 |
| Tunnelwarden's Crossbow | crossbow | 36 | 44 | Dwarf Soldier | 8 |

Uniques raros que tinham `attack` quebrado: Hornblast 50, Elethriel's Frostweave 55, Warsinger's Emberbow 57, Stormchain Bolter 49, Sovereign's Crossbow 63, Nightgazer's Devileye 60, Slagforged Ironworker 59. Os 20 arcos elementais (lvl 100–500): `attack = 57 + (level − 100) × 0,0825` (57 a 90).

## Classes
O poder das magias de Archer, Hunter e Paladin é `skill + attack` da arma. Com a warsinger de 24 para 51, o poder do Archer (skill 90) sobe de 114 para 141. `SpellBalance.vocation[17]` (Archer) foi de 0,68 para **0,55** para ficar neutro. Hunter (0,9) e Paladin (1,1) não foram mexidos; vale reconferir.

## Pontos para observar
- Os uniques de lvl 30 a 40 com onyx ficam 20 a 35% acima da royal spear porque entre o level 25 e o 42 só existe ela.
- Com a star em 65, as bestas e arcos de level 100+ ficam em 87 a 93% dela mesmo com a melhor munição.
