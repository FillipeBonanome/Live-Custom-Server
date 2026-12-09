# Conversor de monstros Canary -> servidor

Scripts (rodar de dentro da pasta do servidor, nesta ordem):
1. `python tools/monster-import/analisar.py` -> `analise.csv` (quais monstros do Canary faltam e se dá para converter).
2. `python tools/monster-import/converter.py [--dry]` -> escreve `data/monster/Canary/*.xml` e registra no fim de `data/monster/monsters.xml` (backup `monsters.xml.bak_pre_canary`). Gera `convertidos.csv`.
3. `python tools/monster-import/verificar.py` -> confere os XML (outfit, corpo, loot, efeitos, summons).

Regras: experiência e vida iguais ao Canary; velocidade x2 (a escala do servidor é o dobro); item de corpo/loot por client id (10.98) ou por nome; chance de ataque 0-100; ataques/defesas "combat"/"condition"/"speed"/"outfit"/"invisible"/"drunk" viram o nome do servidor; efeitos mapeados pelas tabelas de `tools.cpp`.
Descartado: scripts (`monster.events`, callbacks), magias novas do 13.x, summons que não existem aqui, loot sem item equivalente.
Selecionados: nível A (prontos) e nível B que não sejam de quests/raids/bosses.
