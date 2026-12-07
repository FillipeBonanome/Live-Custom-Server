# Arena de teste de vocações

> **Status: feito (conta, 16 personagens, set, poções, morte negada); falta testar no servidor e definir onde é a arena no mapa.** Só o banco foi conferido (não existe `lua` na máquina para rodar os scripts). Precisa **reiniciar o servidor** (novo grupo em `groups.xml`, evento em `creaturescripts.xml`, lib nova).

Qualquer jogador entra na conta **`2` / senha `2`** e escolhe um personagem **"<Vocação base> PVP"** para experimentar a vocação antes de jogar de verdade: Sorcerer, Druid, Paladin, Knight, Cleric, Necromancer, Assassin, Berserker, Archer, Geomancer, Blood Mage, Dragon Knight, Hydromancer, Monk, Bard e Spiritblade PVP (16 personagens, ids 29 a 44).

## O que cada personagem tem
- **Level 100, promovido** (`promotion = 1`), **humano** (storage 52200 = 1, outfit Citizen 128), vida, mana e cap calculados pelos ganhos da vocação (base até o 20, promovida depois).
- **Skills de level 100** (tabela `SKILLS` em `tools/pvp-test/criar_personagens.py`): a skill da vocação em 85 a 95, `fist` de 25 a 95 (acelera o ataque, doc 01), shielding de 35 a 85, magic level de 10 a 95.
- **Set básico de level ~40** (`data/lib/414-pvp-test.lua`): dark helmet, dwarven armor, dwarven legs e steel boots (beholder helmet e blue robe nos casters), castle shield (spellbook nos casters). Arma por vocação: bright sword (Paladin), djinn blade (Knight), 2 assassin daggers (Assassin), headchopper + escudo (Berserker), silkweaver bow + 200 onyx arrows (Archer), crystal mace + red gem no slot da flecha (Geomancer), royal spear (Blood Mage), fire sword (Dragon Knight), claw of the noxious spawn (Monk), epee (Spiritblade), wand of inferno (Sorcerer), springsprout rod (Druid), hailstorm rod (Hydromancer), wand of starstorm (Cleric), wand of voodoo (Necromancer), horn (Bard).
- **100 poções** numa backpack, do tipo que a vocação consegue beber (`potions.lua`): great health (Knight, Berserker), strong health (Dragon Knight), great spirit (Paladin, Assassin, Archer, Monk, Spiritblade), great mana (Sorcerer, Druid, Hydromancer, Bard), health (Blood Mage, Geomancer), mana (Cleric, Necromancer). Cleric, Necromancer, Blood Mage e Geomancer não estão em nenhuma lista de poção forte, então ficam com a básica.

## Como o personagem nunca muda
- No banco `save = 0`: `IOLoginData::savePlayer` só grava `lastlogin` e `lastip` e sai. Nada da sessão (XP, skills, itens, gold, storages, posição) é guardado.
- O inventário **não está no banco**: o set e as poções são entregues a cada login por `pvp_test.lua`, então o personagem sempre começa igual.
- Grupo 7 **"PvP Test"** (`groups.xml`, flag `NotGainExperience`): não sobe de level durante a sessão.
- Os storages 30001, 52210 e 52211 pulam o item inicial e o tutorial; **52990 = 1** marca o personagem da arena (`PvpTest.storage`).

## Morte
`onPrepareDeath` (evento `PvpTestDeath`, registrado no login) nega a morte: vida e mana cheias, tira condições, PZ lock e skull, e teleporta para o **templo da cidade do personagem** (town 1) com efeito. Quem matou recebe `[PvP Test] You defeated X.`. Sem morte não há perda de nada, frag, skull nem corpo. Para um respawn fixo, preencha `PvpTest.respawn = {x =, y =, z =}` na lib.

## Manutenção
- **Recriar os personagens** (ou mudar skills): `python tools/pvp-test/criar_personagens.py` (`--dry-run` mostra o que faria). Faz backup do banco em `backup_pre_pvptest_*.s3db`, mexe só nos "* PVP" da conta 2 (cria a conta se não existir).
- **Mudar set, arma ou poção**: edite `PvpTest.vocations` em `data/lib/414-pvp-test.lua` e reinicie; vale no próximo login, sem tocar no banco.
- **Vocação nova**: acrescente a entrada em `PvpTest.vocations` **e** em `SKILLS` do script Python (ele confere se as duas listas batem) e rode o script.

## Limites
- Cada personagem só pode estar online uma vez: dois jogadores não testam a mesma vocação ao mesmo tempo.
- **Onde fica a arena** é decisão de mapa: os personagens nascem no templo da town 1. Combate entre jogadores só fora de protection zone.
- Glifos não foram dados (os pontos de glifo ficam em storage); as magias com `needlearn="0"` já funcionam.

## Arquivos
| Arquivo | Para quê |
|---|---|
| `data/lib/414-pvp-test.lua` | Config, sets, poções, `PvpTest.giveSet` |
| `data/creaturescripts/scripts/pvp_test.lua` | Login (set, templo) e morte negada |
| `data/creaturescripts/creaturescripts.xml` | Eventos `PvpTestLogin` e `PvpTestDeath` |
| `data/XML/groups.xml` | Grupo 7 "PvP Test" |
| `tools/pvp-test/criar_personagens.py` | Cria a conta 2/2 e os 16 personagens |
