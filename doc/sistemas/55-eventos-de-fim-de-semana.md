# Eventos de fim de semana

Todo sábado e domingo (horário do servidor) um bônus fica ativo. O bônus de cada fim de semana é fixo e conhecido com antecedência.

## Eventos (rodízio, um por fim de semana)
| Chave | Evento | Efeito |
|---|---|---|
| `xp` | Double Experience | xp de monstros x2 |
| `loot` | Double Loot | taxa de loot x2 |
| `skill` | Double Skills | tries de skill e magic level x2 |
| `epic` | Epic Hunt | chance de spawn epic x2 (3% -> 6%) |

A ordem é a da lista `WeekendEvents.list` em `data/lib/413-weekend-events.lua`. O evento do fim de semana é calculado só pela data (sem banco/storage), então sobrevive a restart e qualquer um pode ver os próximos.

## Como o jogador vê
- Login: mensagem com o evento ativo e o do próximo fim de semana.
- `!eventos` (ou `!events`, `!weekend`): janela com o evento ativo e os próximos 4 fins de semana.
- Broadcast no início e no fim do evento.

## Staff
`/weekendevent <xp|loot|skill|epic|off|auto>` força um evento agora (até o restart ou `auto`).

## Implementação
- C++: `Game::eventRates` (`src/game.h`), definido por `doSetEventRates(exp, loot, skill, epic)` e lido por `getEventRates()`. Aplicado em `Player::rateExperience`, `Player::addSkillAdvance`, `Player::addManaSpent`, `Monsters::getLootRandom` e `Spawn::spawnMonster`. É independente dos bônus de invasão (os dois acumulam).
- Lua: `data/lib/413-weekend-events.lua`, globalevent `weekendevents.lua` (a cada 30 s e no start), `weekendevent_login.lua`, talkactions `eventos.lua` e `weekendevent.lua`.
- Config: `weekendEventsEnabled = true` em `config.lua`.
- Os multiplicadores do loot valem para o rate de drop (itens com 100% continuam 100%); "epic" só afeta spawns naturais.
