# Arena de teste de vocações

> **Status: feito (conta, 16 personagens, set, poções, morte negada); arena definida em 423,21,7 a 455,33,7 (spawn aleatório); falta testar no servidor.** Só o banco foi conferido (não existe `lua` na máquina para rodar os scripts). Precisa **reiniciar o servidor** (novo grupo em `groups.xml`, evento em `creaturescripts.xml`, lib nova).

Qualquer jogador entra na conta **`2` / senha `2`** e escolhe um personagem **"<Vocação base> PVP"** para experimentar a vocação antes de jogar de verdade: Sorcerer, Druid, Paladin, Knight, Cleric, Necromancer, Assassin, Berserker, Archer, Geomancer, Blood Mage, Dragon Knight, Hydromancer, Monk, Bard e Spiritblade PVP (16 personagens, ids 29 a 44).

## O que cada personagem tem
- **Level 100, promovido** (`promotion = 1`), **raça e outfit temáticos por vocação** (tabela `LOOKS` em `criar_personagens.py`: Knight Minotaur, Archer Elf, Geomancer Lizard, Hydromancer Quara, Monk Ape etc.; o storage 52200 guarda a raça, então os bônus de raça valem no teste, e o script confere que o outfit é da raça), vida, mana e cap calculados pelos ganhos da vocação (base até o 20, promovida depois).
- **Skills de level 100** (tabela `SKILLS` em `tools/pvp-test/criar_personagens.py`): a skill da vocação em 85 a 95, `fist` de 25 a 95 (acelera o ataque, doc 01), shielding de 35 a 85, magic level de 10 a 95.
- **Set básico de level ~40** (`data/lib/414-pvp-test.lua`): dark helmet, dwarven armor, dwarven legs e steel boots (beholder helmet e blue robe nos casters), castle shield (spellbook nos casters). Arma por vocação: bright sword (Paladin), djinn blade (Knight), 2 assassin daggers (Assassin), headchopper + escudo (Berserker), silkweaver bow + 200 onyx arrows + 100 de cada flecha elemental, flash/shiver/flaming/earth (Archer); bright sword, com silkweaver bow e 200 onyx arrows na backpack (Paladin), crystal mace + red gem no slot da flecha (Geomancer), fire sword (Dragon Knight), claw of the noxious spawn (Monk), epee (Spiritblade), wand of inferno (Sorcerer), springsprout rod (Druid), hailstorm rod (Hydromancer), wand of starstorm (Cleric), wand of voodoo (Blood Mage e Necromancer), horn (Bard).
- **100 poções** numa backpack, do tipo que a vocação consegue beber (`potions.lua`): great health (Knight, Berserker), strong health (Dragon Knight), great spirit (Paladin, Assassin, Archer, Monk, Spiritblade), great mana (Sorcerer, Druid, Cleric, Necromancer, Hydromancer, Bard; todos os mages podem beber as poções de mana em `potions.lua`), health (Blood Mage, Geomancer). Cleric, Necromancer, Blood Mage e Geomancer não estão em nenhuma lista de poção forte, então ficam com a básica.

## Como o personagem nunca muda
- No banco `save = 0`: `IOLoginData::savePlayer` só grava `lastlogin` e `lastip` e sai. Nada da sessão (XP, skills, itens, gold, storages, posição) é guardado.
- O inventário **não está no banco**: o set e as poções são entregues a cada login por `pvp_test.lua`, então o personagem sempre começa igual.
- Grupo 7 **"PvP Test"** (`groups.xml`, flag `NotGainExperience`): não sobe de level durante a sessão.
- Os storages 30001, 52210 e 52211 pulam o item inicial e o tutorial; **52990 = 1** marca o personagem da arena (`PvpTest.storage`).

## Morte
`onPrepareDeath` (evento `PvpTestDeath`, registrado no login) nega a morte (o personagem é **deslogado**, porque com 0 de vida a cura é recusada e ele ficaria preso): tira condições, PZ lock e skull, teleporta para a **posição inicial do personagem**, o tile sorteado na arena no login (guardado em `PvpTest.startPositions[cid]`; ver "Onde fica a arena"), com efeito e faz **logout forçado** (`doRemoveCreature`); no próximo login volta com tudo cheio. Quem matou recebe `[PvP Test] You defeated X.`. Sem morte não há perda de nada, frag, skull nem corpo.

## Onde fica a arena
`PvpTest.arena = {from = {423, 21, 7}, to = {455, 33, 7}}` (lib 414). `PvpTest.getRespawn` sorteia até 50 vezes um tile que exista e aceite o jogador (`doTileQueryAdd`); é usado no **login** e na **morte negada**, só pelos personagens da arena (`PvpTest.isTester`). Se nenhum sorteio servir, cai em `PvpTest.respawn` (se definido) ou no templo da town. O comando `/testarea` (GM, acesso 4) leva o GM para o mesmo sorteio, com reserva em (451, 40, 7). Para mudar a área, edite `PvpTest.arena`.

## Manutenção
- **Recriar os personagens** (ou mudar skills): `python tools/pvp-test/criar_personagens.py` (`--dry-run` mostra o que faria). Faz backup do banco em `backup_pre_pvptest_*.s3db`, mexe só nos "* PVP" da conta 2 (cria a conta se não existir).
- **Mudar set, arma ou poção**: edite `PvpTest.vocations` em `data/lib/414-pvp-test.lua` e reinicie; vale no próximo login, sem tocar no banco.
- **Vocação nova**: acrescente a entrada em `PvpTest.vocations` **e** em `SKILLS` do script Python (ele confere se as duas listas batem) e rode o script.

## Limites
- Cada personagem só pode estar online uma vez: dois jogadores não testam a mesma vocação ao mesmo tempo.
- **Vários personagens por login:** a conta 2 está no grupo de conta 7 "PvP Test" (`accounts.group_id = 7`), que em `groups.xml` tem 1024 (`CanLoginMultipleCharacters`) + 4096 (`CanLogoutAnytime`) = `customFlags="5120"`: ignora `onePlayerOnlinePerAccount` (quantos personagens quiser) e **pode deslogar em batalha/PK** (só reiniciar o servidor).
- **Sem a "mãozinha":** `Player::getSecureMode` (`src/player.h`) devolve sempre `SECUREMODE_OFF` para o grupo 7, então os personagens da arena atacam jogadores sem marca mesmo com o secure mode ligado no cliente (o botão pode continuar aparecendo ativo). **Exige recompilar o exe.**
- **Sem Account Manager:** `ProtocolLogin` (`src/protocollogin.cpp`) não coloca a entrada "Account Manager" na lista de personagens das contas de grupo 7, e `ProtocolGame::login` (`src/protocolgame.cpp`) recusa quem tentar entrar com esse nome mesmo assim ("This account has no Account Manager."). Sem ele ninguém troca a senha nem cria personagem. **Exige recompilar o exe.**
- **Sem criar personagens:** `IOLoginData::createCharacter` (`src/iologindata.cpp`) recusa contas com `group_id = 7`; no account manager aparece "Your character couldn't be created". **Exige recompilar o exe.**
- A arena está definida (423,21,7 a 455,33,7), mas o código não confere se a área fora de protection zone: combate entre jogadores só funciona fora de PZ.
- Glifos não foram dados (os pontos de glifo ficam em storage); as magias com `needlearn="0"` já funcionam.

## Arquivos
| Arquivo | Para quê |
|---|---|
| `data/lib/414-pvp-test.lua` | Config, sets, poções, `PvpTest.giveSet` |
| `data/creaturescripts/scripts/pvp_test.lua` | Login (set, templo) e morte negada |
| `data/creaturescripts/creaturescripts.xml` | Eventos `PvpTestLogin` e `PvpTestDeath` |
| `data/XML/groups.xml` | Grupo 7 "PvP Test" |
| `tools/pvp-test/criar_personagens.py` | Cria a conta 2/2 e os 16 personagens |
