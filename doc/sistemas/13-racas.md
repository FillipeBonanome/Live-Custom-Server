# Sistema de raças

## O que faz
Cada jogador escolhe uma raça, que libera outfits próprias e dá um bônus de atributos. A raça Human libera as outfits clássicas de player (Citizen, Hunter, Mage, Knight, Nobleman, Summoner, Warrior, Barbarian, Druid, Wizard, Nomad, Pirate, Assassin, Beggar, Shaman, Norseman, Nightmare, Jester, Brotherhood, Demonhunter, Yalaharian, Warmaster e Wayfarer), sem addons; as outfits da raça são reentregues a cada login. As outfits antigas são removidas ao trocar de raça. A raça fica em storage (`RACE_STORAGE = 52200`) e o bônus é reaplicado a cada login (`racelogin.lua`).

| Raça | Bônus |
|---|---|
| Human | +5% xp, +3% loot, +3% cooldown reduction |
| Orc | +100 vida, +3 melee, +10 crit damage |
| Dwarf | +3 armor, +3 defense, +1 block count, +50 vida |
| Undead | +3% life leech, +10% amp morte, +5% penetração morte |
| Elf | +5% dodge, +3 distance, +3% crit chance |
| Minotaur | +150 vida, +2 armor, +2 melee |
| Goblin | +10% loot, +3% dodge, +2% xp |
| Lizard | +10% amp terra, +5% penetração terra, +100 mana |

### Raças secretas
Têm o campo `achievement` em `RACES`: só aparecem (para o Guardian of Origins e o Magister Cassian Vael) para a conta que desbloqueou a conquista escondida; para as outras o NPC responde como a uma palavra desconhecida. Os outfits são os `looktype`s dos monstros da raça.

| Raça | Desbloqueio (matar) | Bônus | Outfits |
|---|---|---|---|
| Djinn | Vizier Khalzar (`djinn_pact`) | +200 mana, +8% amp fogo, +8% amp gelo, -5% cooldown | 51, 80, 103, 104 |
| Quara | 250 Quara Predator (`quara_depths`; a NPC **Thalassa** explica) | +10% amp drown, +5% amp gelo, +5% penetração drown, +15% absorção drown, +100 vida | 20, 46, 47, 72, 77 |
| Elemental | Lord Of The Elements (`elemental_core`) | +5% absorção fogo/gelo/energia/terra, +100 mana | 11, 49, 242, 243, 261, 285, 286, 290, 293, 301 |
| Ape | Hairman The Huge (`ape_wild`) | +4 melee, +4% dodge, +100 vida, +3% crit chance | 116, 117, 118 |

## Como trocar
- **NPC Magister Cassian Vael** (erudito, outfit yalahari; antigo Race Master) (adicionado em `data/world/Styller-spawn.xml`): fale `races` ou o nome da raça e confirme com `yes`. É grátis, mas tem **cooldown**: depois de cada troca o jogador espera `raceChangeCooldown` segundos (`config.lua`, padrão 86400 = 24h; 0 desativa) para trocar de novo. A primeira escolha de raça não tem cooldown. Ao escolher uma raça, o NPC abre um **text dialog** com a história da raça, os bônus e a quantidade de outfits (texto em `RACE_LORE` e `RACE_BONUS_TEXT`, `getRaceDescription(index)` em `data/lib/200-races.lua`); depois o jogador confirma com `yes` ou `no`. O NPC avisa o tempo restante (e o tempo de espera antes de confirmar a troca). O horário da última troca fica em `RACE_COOLDOWN_STORAGE = 52201`. O comando `!race` (GOD) ignora o cooldown.
- **`!race Orc`** (apenas access 5).

## Personalizar (`data/lib/200-races.lua`)
```lua
{name = "Orc", outfits = {2, 5, 6, 7, 8, 59},
    bonus = {[CONDITION_PARAM_STAT_MAXHEALTH] = 100, [CONDITION_PARAM_SKILL_MELEE] = 3}},
```
Os ids de `outfits` são os `looktype`s de `data/XML/outfits.xml`. As chaves de `bonus` são constantes `CONDITION_PARAM_*`. A outfit padrão é a Wisp (294).

API Lua: `doPlayerSetRace`, `getPlayerRace`, `getRaceByName`, `doPlayerApplyRaceBonus`.
