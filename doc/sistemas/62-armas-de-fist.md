# Armas de fist (garras e armas de artes marciais)

> **Status: feito (itens, `weapons.xml`, poder da Monk, arquétipo de raridade); falta testar no servidor.** O engine já tinha `weaponType="fist"` (treina a skill fist, `items.cpp`, `weapons.cpp`); só faltavam itens.

## O que mudou
Os itens do jogo que já eram garras, patas ou armas de artes marciais viraram **fist**. Não foi criado nenhum item novo (o cliente não tem sprites extras); só mudou o tipo. O `weapons.xml` lista só a Monk (27/28) e a vocação 0, **mas `itemVocationRestrictions = false` no `config.lua` desliga essas listas**: qualquer vocação pode equipar as armas de fist (e a Monk pode equipar espadas). Para valer, ligue a opção (isso restringe todas as armas do servidor).

| Item | Id | Antes | Ataque / defesa | Level | Observação |
|---|---|---|---|---|---|
| Wolf Paw | 5897 | item de loot | 20 / 3 | 1 | pata de lobo; também é pedida na runecarving |
| Cat's Paw | 5480 | item de loot | 22 / 4 | 4 | |
| Bear Paw | 5896 | item de loot | 24 / 6 | 8 | |
| Holy Claw | 10310 | fist sem entrada no `weapons.xml` (não dava para usar) | 26 / 0 | 15 | holy on hit (`effectType`) |
| Polar Bear Paw | 10566 | item de loot | 30 / 9 | 18 | |
| Twin Hooks | 11303 | axe | 32 / 22 | 20 | Esrik vende; duas mãos |
| Claw of the Noxious Spawn | 10309 | item sem arma (luva) | 38 / 14 | 40 | **novo como arma**; nenhum monstro o dropa hoje |
| Sais | 11300 | sword | 45 / 27 | 50 | drop da lizard high guard etc.; duas mãos |
| Drachaku | 11302 | club | 46 / 25 | 55 | nunchaku; Esrik vende; duas mãos |
| Dragon Claw | 5919 e 10020 | item de loot (dois ids) | 50 / 20 | 65 | |
| Behemoth Claw | 5930 | item de loot | 55 / 22 | 80 | o topo da escada |

- `data/items/items.xml`: `weaponType` de 11300, 11302 e 11303 passou para `fist`; o 10309 ganhou ataque, defesa e `weaponType`.
- `data/weapons/weapons.xml`: as 3 armas antigas perderam as vocações de antes (Knight, Paladin, Assassin etc.) e ficaram só com `0` e `27` (a promoção 28 entra junto). 10310 e 10309 ganharam entrada nova no fim do arquivo.
- **Quem perdeu:** como a restrição por vocação está desligada, ninguém perdeu o direito de equipar. O que muda é o tipo: Sais, Drachaku e Twin Hooks deixam de ser sword, club e axe, então não usam mais essas skills nem o bônus de dual wield do Assassin; passam a treinar e usar a skill fist.
- `data/XML/rarity_archetypes.xml`: arquétipo novo `fist` (ataque, crítico, `skillfist`, leech, físico, energia, penetração), então armas de fist dropadas podem rolar raridade.

## Poder da Monk com arma
`poder = fist skill + max(15, ataque da arma de fist nas mãos)`. As mãos nuas valem 15 (`Monk.handsBonus`, era 30 antes das patas), então a escada de armas importa desde o início: Wolf Paw (20) no level 1, Bear Paw (24) no 8, Polar Bear Paw (30) no 18, Sais (45) no 50, Dragon Claw (50) no 65, Behemoth Claw (55) no 80. Os defensores (defense 14 a 27) ajudam no bloqueio.
O ataque básico usa a arma normalmente (o ataque da arma e o skill fist; `Weapons` em `weapons.cpp`).

## Loot dos dailys e uniques
As armas de fist caem dos monstros de `DailyQuest.allowedMonsters`, pela escada de level dos monstros (`60-progressao-armas.md`). A chance é a do XML (`chance` de 100000; o `rateLoot` 2.0 dobra na prática). Cada linha de loot tem o comentário `fist weapons`.

| Arma | Monstros (chance) |
|---|---|
| Wolf Paw | orc 1,5% · orc spearman 1,5% · ghoul 1% |
| Cat's Paw | elf 1,2% · elf scout 1% · crocodile 1% |
| Bear Paw | minotaur 1,2% · minotaur archer 1% · minotaur guard 1% |
| Holy Claw | mummy 0,9% · elf arcanist 0,8% · mutated human 0,8% |
| Polar Bear Paw | cyclops 1% · dwarf soldier 1% · dwarf guard 0,9% · stone golem 0,8% |
| Twin Hooks | pirate marauder 0,8% · pirate buccaneer 0,8% · lizard legionnaire 1% (já existia) |
| Claw of the Noxious Spawn | ancient scarab 0,8% · bog raider 0,6% · giant spider 0,6% |
| Sais | lizard high guard 0,6% (já existia) |
| Drachaku | draken warmaster 0,5% (já existia) · lizard high guard 0,4% · hydra 0,3% |
| Dragon Claw (5919) | dragon lord 0,4% · frost dragon 0,4% · wyrm 0,4% |
| Behemoth Claw | behemoth 0,4% (já existia) · defiler 0,3% · war golem 0,3% |

O Dragon Claw 10020 (mesmo nome, outro id) não cai de ninguém; só existe por script ou comando.

**Uniques** (`data/XML/uniques.xml`, bloco "Fist weapon uniques"): um por arma, `chance="25"` (25% dos drops daquela arma nos monstros listados viram o unique), com ataque e defesa acima da base, level um pouco acima do da arma e bônus de fist.

| Unique | Base | Level | Ataque / defesa | Bônus |
|---|---|---|---|---|
| Packhunter's Paw | Wolf Paw | 8 | 23 / 4 | fist +1, crítico 1% |
| Prowler's Paw | Cat's Paw | 10 | 26 / 5 | fist +1, crítico 1%, velocidade +10 |
| Mauler's Paw | Bear Paw | 15 | 28 / 7 | fist +1, vida +30, físico on hit 2 |
| Blessed Claw | Holy Claw | 22 | 30 / 3 | fist +1, crítico 2%, holy on hit 3 |
| Frostgrip Paw | Polar Bear Paw | 25 | 34 / 11 | fist +2, vida +40, gelo on hit 3 |
| Buccaneer's Hooks | Twin Hooks | 28 | 37 / 25 | fist +2, crítico 3%, físico on hit 3 |
| Noxious Talon | Claw of the Noxious Spawn | 45 | 43 / 16 | fist +2, crítico 3%, terra on hit 4 |
| Highguard Sais | Sais | 55 | 50 / 30 | fist +3, crítico 4%, físico on hit 4 |
| Warmaster's Drachaku | Drachaku | 60 | 51 / 28 | fist +3, crítico 4% e dano crítico +6, físico on hit 4 |
| Drakeclaw | Dragon Claw | 70 | 56 / 23 | fist +4, crítico 4% e dano crítico +8, físico on hit 5 |
| Behemoth Ripclaw | Behemoth Claw | 85 | 62 / 25 | fist +5, dano crítico +10, leech 2%, físico on hit 6 |

## Pendente / ideias
- **Faltam degraus depois do level 80** (só com sprites novos no cliente).
- Os itens viraram armas mas continuam sendo itens de loot: o NPC ainda compra (bear paw, etc.). Quem equipar a arma e vender perde a arma.
- Se quiser que outra vocação use alguma (ex.: Berserker, que usa fist), adicionar o id no `<vocation>` da arma.
