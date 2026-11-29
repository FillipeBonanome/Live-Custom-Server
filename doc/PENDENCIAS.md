# Pendências

Lista de ideias e tarefas ainda não implementadas. Quando algo for feito, mover para `ALTERACOES.md` / `doc/sistemas/`.

---

## Mecânicas interativas nas hunts

**Status:** ideia, nada implementado além de buracos de Rotworm e caixões de Vampire.
**Antes de começar:** conferir no mapa quais hunts existem e onde ficam os objetos (os itemids/posições são decididos pelo usuário).

### Já existe
Padrão: o jogador usa um objeto fixo do mapa, rola uma chance, ganha monstro ou item, e o objeto entra em cooldown de 60s (via atributo `aid` + `addEvent`).
- Buracos (itemid `8254`/`8255`) → `data/actions/scripts/rotworm_search.lua`: 50% de chance de Rotworm ou Carrion Worm. actionid temporário `45000`.
- Caixões (itemid `1410`) → `data/actions/scripts/coffin_search.lua`: 20% de Vampire, 50% de item (caveira, osso, rosas, garlic necklace). actionid temporário `45001`.

### Hunts disponíveis (monstros premiados em `data/lib/340-tasks.lua`)
- **Tier 1:** Rotworm, Carrion Worm, Dwarf (Soldier/Guard), Minotaur (Archer/Guard), Elf Scout, Elf, Orc (Spearman/Warrior), Amazon, Valkyrie, Witch, Ghoul, Skeleton.
- **Tier 2:** Cyclops (Drone/Smith), Tortoise, Sibang, Lizard (Templar/Legionnaire), Elf Arcanist, Crypt Warrior, Bonebeast, Mummy, Ancient Scarab, Worker Golem, Renegade Knight, Skeleton Elite Warrior.
- **Tier 3:** Pirate Cutthroat, Blue Djinn, Giant Spider, Bog Raider, Vampire, Werewolf, Lich, War Golem, Hero, Undead Elite Gladiator, Wyvern, Midnight Asura.
- **Tier 4:** Quara Mantassin, Mutated Bat, Vampire Bride, Blightwalker, Dark Torturer, Hellspawn, Sea Serpent, Wyrm, Massive Elementals (terra/energia/fogo), Dawnfire Asura, Vile Grandmaster.
- **Tier 5:** Dragon, Dragon Lord, Frost Dragon, Hydra, Undead Dragon, Ghastly Dragon, Defiler, Destroyer, Draken Warmaster, Grim Reaper, Hellhound.
- **Tier 6:** Hellfire Fighter, Behemoth, Warlock, Infernalist, Medusa, Juggernaut.
- **Tier 7:** Demon.

### Mecânicas propostas

**Fáceis (mesmo molde dos scripts atuais)**
- [ ] **Dwarf Mines** (Dwarf, Soldier, Guard): veios de minério e entulho. Usar a pick pode dar minério (ferro/pedras) ou causar desabamento que invoca dwarves.
- [ ] **Orcs e Minotaurs:** baús de saque e tendas de acampamento (itens ou orc dormindo); pilha de ossos pode invocar Minotaur Guard.
- [ ] **Crypts** (Skeleton, Ghoul, Crypt Warrior, Bonebeast, Lich): túmulos e sarcófagos como os caixões. Resultado: esqueletos, ghouls ou itens; túmulo raro no fim da cripta invoca Lich.
- [ ] **Mummies e Ancient Scarabs:** sarcófagos e vasos canópicos. Podem soltar enxame de scarabs ou uma Mummy, ou dar relíquias.
- [ ] **Spiders e Wyverns:** casulos (aranhas pequenas ou fios) e ninhos de wyvern (ovos com item ou filhote agressivo).
- [ ] **Lizards** (Templar, Legionnaire): ovos (chocam em lizards) e estátuas de dragão (relíquia).

**Médias (estado, cooldown global ou mais de um objeto)**
- [ ] **Dragons** (Dragon, Dragon Lord, Frost Dragon): pilhas de tesouro (ouro, com chance de acordar dragão) e ovos (filhote, ou dragão adulto após alguns segundos com aviso de rugido). Frost Dragon: blocos de gelo que soltam o monstro.
- [ ] **Vampires** (Vampire, Vampire Bride): estender os caixões; Bride em caixão especial. Usar a **estaca** (`blessed_wooden_stake.lua`) e a **faca de obsidiana** (`obsidian_knife.lua`), que já existem: estaca no caixão mata o vampiro dormindo sem luta e dá loot; sem a estaca ele acorda e ataca.
- [ ] **Hellspawn, Hellhound, Hellfire Fighter, Dark Torturer:** poços de lava e rachaduras. Jato de fogo causa dano e uma criatura infernal pode emergir; um item "resfriado" ou runa evita o dano.
- [ ] **Elementais** (Massive Earth/Energy/Fire): cristais/veios elementais que dão item de elemento (ou gemas para o Geomante) e podem invocar o Massive Elemental correspondente.
- [ ] **Sea Serpent, Quara, Tortoise:** pontos fixos de pesca usando `fishing_rod.lua` (peixe, item ou invocar Quara); conchas e redes.
- [ ] **Djinn, Warlock, Infernalist, Vile Grandmaster:** livros, pergaminhos e altares. Ler dá lore, XP pequeno ou invoca um mago; altar que pede um item e dá buff temporário.

**Trabalhosas (lógica nova)**
- [ ] **Demon:** ligar ao `demoninvasion.lua`; usar 3 altares na ordem certa invoca um demônio extra com loot melhor.
- [ ] **Medusa, Juggernaut, Behemoth, Destroyer, Defiler:** mini-eventos de sala (alavanca/lareira invoca ondas por alguns minutos), baseados em `invasions.lua` / `ancientscarabinvasion.lua`, restritos à sala.
- [ ] **Grim Reaper, Ghastly Dragon, Undead Dragon:** altar de necromancia de 60s em que kills na janela dão bônus de loot/XP.

### Padrões para todas as hunts
1. Cooldown e chance por objeto, com a chance subindo por tier.
2. Item-chave que muda o resultado (pick, estaca, faca, vara), para dar motivo de comprar ferramenta.
3. Raridade explícita: ~1% de gerar versão elite do monstro (ligar ao sistema `302-monsterlevels.lua`).
4. Monstros invocados já contam para task e daily, sem mudar o kill tracking.

### Cuidados
- Cada hunt nova precisa de um actionid próprio que não colida (os atuais, 45000/45001, são temporários).
- O cooldown via `addEvent` + `aid` se perde ao reiniciar o servidor (o objeto volta a ficar disponível).
- Conferir que cada itemid de loot existe no `items.xml` (o `bulb of garlic` (id 9114) foi adicionado ao items.xml e ao caixão).

### Sugestão de ordem
Começar por 3 ou 4 hunts de maior impacto: **Vampires com estaca**, **Dragons (tesouro e ovos)**, **Dwarf Mines com pick** e **Crypts**.
