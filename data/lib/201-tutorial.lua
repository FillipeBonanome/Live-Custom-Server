-- Tutorial of the first login.
-- A new character (never received the first items) is sent to TUTORIAL_POSITION, where the NPC "Guardian of Origins"
-- (data/npc/scripts/tutorial.lua) gives the player a race. After the race is chosen the player goes to the temple of
-- his town. !resettutorial (data/talkactions/scripts/resettutorial.lua) restarts it for testing.
--
-- TUTORIAL_STORAGE: -1 = never started, 1 = in progress (the player returns to the tutorial place on login), 2 = finished

TUTORIAL_STORAGE = 52210
TUTORIAL_POSITION = {x = 938, y = 890, z = 7}
-- Maze where the new character (a lost Wisp) starts.
-- Stepping on actionid 56099 (maze exit) sends the player to TUTORIAL_POSITION (the Guardian).
TUTORIAL_MAZE_POSITION = {x = 962, y = 856, z = 7}
TUTORIAL_MAZE_STORAGE = 52212 -- 1 = maze already finished
TUTORIAL_FIRSTITEMS_STORAGE = 30001 -- set by firstitems.lua; characters that already have it are not new

-- Quest log of the tutorial (data/XML/quests.xml, quest "Tutorial"). One storage holds the step:
--   1 = talk to the Guardian of Origins (choose the race)   2 = talk to Brannoc (topics "learn" > "drill" > "task" > "points")
--   3 = talk to Durnok Runebrand (topics "runes" > "enchantment" > "blank rune" > "respect")
--   4 = talk to Huntmaster Kael (topics "advantage": "prey", "contracts" and "bestiary", in any order)
--   5 = talk to Brannoc (keyword "vocation": explains the vocation the player already has)
--   6 = first hunt: take a task from Brannoc, kill the creatures and say "reward" (then he explains !autoloot and death)
--   7 = talk to Rashid (say "trade": he buys the equipment the player loots)
--   8 = talk to Yasir (say "trade": he buys creature products)
--   9 = talk to the glyph master of the player's vocation (TUTORIAL_GLYPH_MASTERS, keyword "basics")
--  10 = talk to Durnok again, in the basement under the temple (topics "runes" > "enchantment" > "rarity" > "unique")
--  11 = talk to King Johnny (keyword "promotion": the promotion and its benefits)
--  12 = finished (the NPCs of the temple are marked on the player's map, see TUTORIAL_MAP_MARKS)
-- The NPCs only move the quest forward from the previous step, but their explanation can be heard again any time.
TUTORIAL_QUEST_STORAGE = 52211
TUTORIAL_QUEST_LAST = 12 -- value of the storage when the quest is finished

-- Prey pass: Huntmaster Kael gives it in step 4 and it pays ONE prey of the strength TUTORIAL_PREY_PASS_STRENGTH (data/npc/scripts/prey.lua).
-- storage: -1 = never received, 1 = in the pocket, 2 = already used
TUTORIAL_PREY_PASS_STORAGE = 52213
TUTORIAL_PREY_PASS_STRENGTH = "weak"

-- experience given when the player completes a step of the quest (key = step that was completed)
TUTORIAL_STEP_EXP = {[1] = 30, [2] = 40, [3] = 50, [4] = 60, [5] = 70, [6] = 100, [7] = 80, [8] = 80, [9] = 100, [10] = 120, [11] = 150}

function getPlayerTutorialState(cid)
	return tonumber(getPlayerStorageValue(cid, TUTORIAL_STORAGE)) or -1
end

function getPlayerTutorialQuestStep(cid)
	return tonumber(getPlayerStorageValue(cid, TUTORIAL_QUEST_STORAGE)) or -1
end

-- moves the quest from step "fromStep" to the next one and tells the player (the quest log shows the new text).
-- "message" is a text table {en = "...", pt = "..."} (see data/lib/202-language.lua).
-- Returns false (and does nothing) when the player is not at "fromStep".
function doPlayerAdvanceTutorialQuest(cid, fromStep, message)
	if(getPlayerTutorialQuestStep(cid) ~= fromStep) then
		return false
	end

	message = message or TUTORIAL_UPDATES[fromStep + 1]
	doCreatureSetStorage(cid, TUTORIAL_QUEST_STORAGE, fromStep + 1)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_FIREWORK_YELLOW) -- a part of the tutorial is complete
	local experience = TUTORIAL_STEP_EXP[fromStep]
	if(experience) then
		doPlayerAddExperience(cid, experience)
	end
	if(message) then
		Language.send(cid, MESSAGE_STATUS_CONSOLE_BLUE, message) -- blue, in the default chat
		Language.send(cid, MESSAGE_EVENT_ADVANCE, message) -- white, in the middle of the screen
	end

	if(fromStep + 1 >= TUTORIAL_QUEST_LAST) then
		doPlayerMarkTutorialNpcs(cid)
	end

	return true
end

-- the NPC moves the quest forward from "fromStep" and, shortly after, says the next step (see getPlayerTutorialHint).
-- Returns true when the quest moved.
function doNpcTutorialAdvance(npcHandler, cid, fromStep, npcName, message)
	if(not doPlayerAdvanceTutorialQuest(cid, fromStep, message)) then
		return false
	end

	doNpcTutorialHintLater(npcHandler, cid, npcName)
	return true
end

-- Quest log messages of the steps that have no text in the NPC script, indexed by the step that starts. {en, pt}
TUTORIAL_UPDATES = {
	[8] = {
		en = "Quest log updated: Rashid buys the equipment you loot. Now go to Yasir, who buys creature products, and say trade.",
		pt = "Quest log atualizado: Rashid compra os equipamentos que voce saquear. Agora va a Yasir, que compra produtos de criaturas, e diga negociar."
	},
	[9] = {
		en = "Quest log updated: Yasir buys creature products. Now visit the glyph master of your vocation and ask about the glyphs.",
		pt = "Quest log atualizado: Yasir compra produtos de criaturas. Agora visite o mestre de glifos da sua vocacao e pergunte sobre os glifos."
	},
	[10] = {
		en = "Quest log updated: you know the glyphs. Now go down to Durnok Runebrand, in the basement under the temple, and ask him about {runes} again: he has more to teach.",
		pt = "Quest log atualizado: voce conhece os glifos. Agora desca ate Durnok Runebrand, no subsolo abaixo do templo, e pergunte a ele sobre as {runas} de novo: ele tem mais a ensinar."
	},
	[11] = {
		en = "Quest log updated: Durnok taught you about runes, rarity and unique items. The last step: speak with King Johnny about the promotion.",
		pt = "Quest log atualizado: Durnok lhe ensinou sobre runas, raridade e itens unicos. O ultimo passo: fale com o Rei Johnny sobre a promocao."
	},
	[12] = {
		en = "Quest log updated: tutorial complete! The NPCs of the temple were marked on your map.",
		pt = "Quest log atualizado: tutorial completo! Os NPCs do templo foram marcados no seu mapa."
	}
}

-- Prey pass --------------------------------------------------------------------------------------------------------------

function hasPlayerTutorialPreyPass(cid)
	return (tonumber(getPlayerStorageValue(cid, TUTORIAL_PREY_PASS_STORAGE)) or -1) == 1
end

-- gives the pass (only once). Returns true when it was given now.
function doPlayerGiveTutorialPreyPass(cid)
	if((tonumber(getPlayerStorageValue(cid, TUTORIAL_PREY_PASS_STORAGE)) or -1) ~= -1) then
		return false
	end

	doCreatureSetStorage(cid, TUTORIAL_PREY_PASS_STORAGE, 1)
	return true
end

-- the pass was used in a prey
function doPlayerUseTutorialPreyPass(cid)
	doCreatureSetStorage(cid, TUTORIAL_PREY_PASS_STORAGE, 2)
end

-- Map marks --------------------------------------------------------------------------------------------------------------

-- NPCs of the temple marked on the map when the tutorial ends: {pos, mark (MAPMARK_*), text {en, pt}}.
-- The positions are the ones of data/world/Styller-spawn.xml: update them here if an NPC is moved in the map editor.
TUTORIAL_MAP_MARKS = {
	{pos = {x = 156, y = 47, z = 7}, mark = MAPMARK_SWORD, text = {en = "Brannoc - training and tasks", pt = "Brannoc - treino e tasks"}},
	{pos = {x = 155, y = 44, z = 8}, mark = MAPMARK_STAR, text = {en = "Durnok - runes", pt = "Durnok - runas"}},
	{pos = {x = 126, y = 49, z = 7}, mark = MAPMARK_SKULL, text = {en = "Huntmaster Kael - prey and contracts", pt = "Huntmaster Kael - prey e contratos"}},
	{pos = {x = 120, y = 50, z = 7}, mark = MAPMARK_BAG, text = {en = "Rashid - buys equipment", pt = "Rashid - compra equipamentos"}},
	{pos = {x = 79, y = 34, z = 7}, mark = MAPMARK_DOLLAR, text = {en = "Yasir - buys creature products", pt = "Yasir - compra produtos de criaturas"}},
	{pos = {x = 161, y = 46, z = 6}, mark = MAPMARK_FLAG, text = {en = "King Johnny - promotion", pt = "Rei Johnny - promocao"}}
}

-- Teleport that Yasir sends the player to when he finishes his step (marked on the map at that moment). Position of the teleport tile.
TUTORIAL_TELEPORT_POSITION = {x = 143, y = 52, z = 7}

function doPlayerMarkTutorialTeleport(cid)
	doPlayerAddMapMark(cid, TUTORIAL_TELEPORT_POSITION, MAPMARK_CROSS, Language.text(cid, {en = "Teleport to hunt", pt = "Teleport para cacar"}))
end

-- Glyph master of each base vocation: the NPC (name in data/npc) and where he stands (data/world/Styller-spawn.xml)
TUTORIAL_GLYPH_MASTERS = {
	[1] = {name = "Thalion Glyphweaver", pos = {x = 84, y = 55, z = 6}},
	[2] = {name = "Sylvara Rootbinder", pos = {x = 100, y = 52, z = 7}},
	[3] = {name = "Lysander Lightbinder", pos = {x = 132, y = 35, z = 7}},
	[4] = {name = "Dorian Ironbinder", pos = {x = 91, y = 55, z = 6}},
	[9] = {name = "Seraphine Dawnbinder", pos = {x = 87, y = 61, z = 6}},
	[11] = {name = "Morwen Gravebinder", pos = {x = 101, y = 77, z = 6}},
	[13] = {name = "Vesper Shadowbinder", pos = {x = 127, y = 31, z = 8}},
	[15] = {name = "Korgan Bloodbinder", pos = {x = 91, y = 67, z = 6}},
	[17] = {name = "Lyra Windbinder", pos = {x = 96, y = 43, z = 7}},
	[19] = {name = "Garrik Stonebinder", pos = {x = 160, y = 44, z = 8}}
}

-- the glyph master of the vocation of the player (promoted vocations use the one of the base vocation)
function getPlayerTutorialGlyphMaster(cid)
	local vocation = getPlayerVocation(cid)
	local info = getVocationInfo(vocation)
	if(info and info.fromVocation and info.fromVocation ~= vocation) then
		vocation = info.fromVocation
	end

	return TUTORIAL_GLYPH_MASTERS[vocation] or TUTORIAL_GLYPH_MASTERS[1]
end

-- puts the marks of the NPCs of the temple (and of the glyph master of the player) on the map of the player
function doPlayerMarkTutorialNpcs(cid)
	for _, entry in ipairs(TUTORIAL_MAP_MARKS) do
		doPlayerAddMapMark(cid, entry.pos, entry.mark, Language.text(cid, entry.text))
	end

	local master = getPlayerTutorialGlyphMaster(cid)
	doPlayerAddMapMark(cid, master.pos, MAPMARK_EXCLAMATION, master.name .. " - " .. Language.text(cid, {en = "glyphs", pt = "glifos"}))
end

-- Conversation chains: each NPC explains a step of the quest in small topics, and each topic ends with a hook word that opens
-- the next one. The quest only moves forward after the player heard every topic of the step (kept in memory, restarts on relog).
local tutorialHeard = {}

function doPlayerTutorialHear(cid, step, node)
	tutorialHeard[cid] = tutorialHeard[cid] or {}
	tutorialHeard[cid][step .. node] = true
end

function hasPlayerTutorialHeard(cid, step, node)
	return tutorialHeard[cid] ~= nil and tutorialHeard[cid][step .. node] == true
end

-- true when the player already heard all the topics (list of node names) of the step
function hasPlayerTutorialHeardAll(cid, step, nodes)
	for _, node in ipairs(nodes) do
		if(not hasPlayerTutorialHeard(cid, step, node)) then
			return false
		end
	end

	return true
end

-- sends the player to the tutorial place (as a Wisp, with no outfit to choose) and marks the tutorial as in progress
function doPlayerStartTutorial(cid)
	tutorialHeard[cid] = nil
	doCreatureSetStorage(cid, TUTORIAL_STORAGE, 1)
	doCreatureSetStorage(cid, TUTORIAL_QUEST_STORAGE, 1)

	-- everybody starts as the default outfit (Wisp), the only one the outfit window offers until the race is chosen
	local outfit = getCreatureOutfit(cid)
	outfit.lookType = RACE_DEFAULT_OUTFIT
	outfit.lookAddons = 0
	doCreatureChangeOutfit(cid, outfit)

	-- first the maze; once it is finished (relogin) straight to the Guardian
	local mazeDone = (tonumber(getPlayerStorageValue(cid, TUTORIAL_MAZE_STORAGE)) or -1) == 1
	local from = getCreaturePosition(cid)
	if(doTeleportThing(cid, mazeDone and TUTORIAL_POSITION or TUTORIAL_MAZE_POSITION, true)) then
		doSendMagicEffect(from, CONST_ME_POFF)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_TELEPORT)
	end

	-- the language is only chosen with the Guardian, so before that the message goes in both
	local texts = {
		en = "You do not remember who you were. Perhaps a human, a dwarf, an orc? Your mind is a penumbra before the vastness it longs for.",
		pt = "Voce nao se lembra de quem foi. Talvez um humano, um anao, um orc? Sua mente parece uma penumbra perante a vastidao que almeja."
	}
	if(Language.getChosen(cid)) then
		Language.send(cid, MESSAGE_STATUS_CONSOLE_BLUE, texts)
		Language.send(cid, MESSAGE_EVENT_ADVANCE, texts)
	else
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, texts.en)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, texts.pt)
		doPlayerSendTextMessage(cid, MESSAGE_EVENT_ADVANCE, texts.en)
		doPlayerSendTextMessage(cid, MESSAGE_EVENT_ADVANCE, texts.pt)
	end
end

-- maze exit: sends the player to the Guardian of Origins
function doPlayerGoToGuardian(cid)
	local from = getCreaturePosition(cid)
	if(doTeleportThing(cid, TUTORIAL_POSITION, true)) then
		doSendMagicEffect(from, CONST_ME_POFF)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_TELEPORT)
	end


	-- the player complains about the voices and is glad to have found a way out (language not chosen yet: both)
	doCreatureSay(cid, "Que vozes malditas... Finalmente, uma saida!", TALKTYPE_ORANGE_1)
	doCreatureSay(cid, "Those cursed voices... At last, a way out!", TALKTYPE_ORANGE_1)
end

-- marks the tutorial as finished and sends the player to the temple of his town
function doPlayerFinishTutorial(cid)
	doCreatureSetStorage(cid, TUTORIAL_STORAGE, 2)
	-- getTownTemplePosition takes only the town id in this server (an extra argument is read as the town id)
	local pos = getTownTemplePosition(getPlayerTown(cid))
	if(not pos or pos.x == 0 or pos.y == 0) then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "O templo da sua cidade nao foi encontrado. Avise um administrador.")
		return false
	end

	pos = getClosestFreeTile(cid, pos)
	if(not pos or pos.x == 0 or pos.y == 0) then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Nao ha espaco livre no templo. Avise um administrador.")
		return false
	end

	local from = getCreaturePosition(cid)
	if(doTeleportThing(cid, pos, true)) then
		doSendMagicEffect(from, CONST_ME_POFF)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_TELEPORT)
	end

	return true
end

-- forgets the race (and its cooldown) and starts the tutorial again
function doPlayerResetTutorial(cid)
	-- the outfits of the old race go away too, so the outfit window shows only the Wisp again
	for _, race in ipairs(RACES) do
		for _, lookType in ipairs(race.outfits) do
			doPlayerRemoveOutfitId(cid, lookType)
		end
	end

	Language.clear(cid) -- the Guardian asks the language again
	doCreatureSetStorage(cid, RACE_STORAGE, -1)
	doCreatureSetStorage(cid, RACE_COOLDOWN_STORAGE, -1)
	doCreatureSetStorage(cid, TUTORIAL_MAZE_STORAGE, -1)
	doCreatureSetStorage(cid, TUTORIAL_PREY_PASS_STORAGE, -1)
	doPlayerApplyRaceBonus(cid) -- without a race this only removes the bonus condition
	doPlayerStartTutorial(cid)
end

-- What comes next in the tutorial quest, said by the tutorial NPCs (on the greeting and when the player says "next").
-- For each step: the NPC to talk to, and the line when it is another NPC (other) or the same one who is talking (same).
-- Every text is {en = "...", pt = "..."}. Words in {braces} are highlighted by the client.
TUTORIAL_NEXT = {
	[1] = {
		npc = "Guardian of Origins",
		other = {
			en = "Next step of your tutorial: speak with the Guardian of Origins and choose your race.",
			pt = "Proximo passo do seu tutorial: fale com o Guardian of Origins e escolha a sua raca."
		}
	},
	[2] = {
		npc = "Brannoc",
		other = {
			en = "Next step of your tutorial: at the temple, the drillmaster Brannoc trains recruits. Ask him what a recruit must {learn}.",
			pt = "Proximo passo do seu tutorial: no templo, o mestre de treino Brannoc instrui os recrutas. Pergunte a ele o que um recruta deve {aprender}."
		},
		same = {
			en = "Next step of your tutorial: ask me what a recruit must {learn}.",
			pt = "Proximo passo do seu tutorial: pergunte-me o que um recruta deve {aprender}."
		}
	},
	[3] = {
		npc = "Durnok Runebrand",
		other = {
			en = "Next step of your tutorial: Durnok Runebrand, the dwarf runesmith, waits for you. Ask him about {runes}.",
			pt = "Proximo passo do seu tutorial: Durnok Runebrand, o anao das runas, espera por voce. Pergunte a ele sobre as {runas}."
		},
		same = {
			en = "Next step of your tutorial: ask me about {runes}.",
			pt = "Proximo passo do seu tutorial: pergunte-me sobre as {runas}."
		}
	},
	[4] = {
		npc = "Huntmaster Kael",
		other = {
			en = "Next step of your tutorial: Huntmaster Kael stands to the left of the temple (not inside it). Ask him what gives a hunter an {advantage}.",
			pt = "Proximo passo do seu tutorial: Huntmaster Kael fica a esquerda do templo (nao dentro dele). Pergunte a ele o que da {vantagem} a um cacador."
		},
		same = {
			en = "Next step of your tutorial: ask me what gives a hunter an {advantage}.",
			pt = "Proximo passo do seu tutorial: pergunte-me o que da {vantagem} a um cacador."
		}
	},
	[5] = {
		npc = "Brannoc",
		other = {
			en = "Next step of your tutorial: go back to Brannoc and ask him about your {calling}.",
			pt = "Proximo passo do seu tutorial: volte a Brannoc e pergunte a ele sobre o seu {chamado}."
		},
		same = {
			en = "Next step of your tutorial: ask me about your {calling}.",
			pt = "Proximo passo do seu tutorial: pergunte-me sobre o seu {chamado}."
		}
	},
	[6] = {
		npc = "Brannoc",
		other = {
			en = "Next step of your tutorial: your first hunt. Ask Brannoc for a task (say the name of a creature, like rotworm), kill them and say reward to him.",
			pt = "Proximo passo do seu tutorial: a sua primeira caca. Peca uma task a Brannoc (diga o nome de uma criatura, como rotworm), mate-as e diga reward a ele."
		},
		same = {
			en = "Next step of your tutorial: your first hunt. Ask me for a task (say the name of a creature, like rotworm), kill them and come back to say reward.",
			pt = "Proximo passo do seu tutorial: a sua primeira caca. Peca-me uma task (diga o nome de uma criatura, como rotworm), mate-as e volte para dizer reward."
		}
	}
,
	[7] = {
		npc = "Rashid",
		other = {
			en = "Next step of your tutorial: Rashid, the merchant, buys the weapons and armors you loot. Speak with him at the temple and say {trade}.",
			pt = "Proximo passo do seu tutorial: Rashid, o mercador, compra as armas e armaduras que voce saquear. Fale com ele no templo e diga {negociar}."
		},
		same = {
			en = "Next step of your tutorial: I buy the weapons and armors you loot. Say {trade} to see what I buy.",
			pt = "Proximo passo do seu tutorial: eu compro as armas e armaduras que voce saquear. Diga {negociar} para ver o que eu compro."
		}
	},
	[8] = {
		npc = "Yasir",
		other = {
			en = "Next step of your tutorial: Yasir buys creature products, like dragon scales, leather and wings. Speak with him and say {trade}.",
			pt = "Proximo passo do seu tutorial: Yasir compra produtos de criaturas, como escamas de dragao, couro e asas. Fale com ele e diga {negociar}."
		},
		same = {
			en = "Next step of your tutorial: I buy creature products, like dragon scales, leather and wings. Say {trade} to see what I buy.",
			pt = "Proximo passo do seu tutorial: eu compro produtos de criaturas, como escamas de dragao, couro e asas. Diga {negociar} para ver o que eu compro."
		}
	},
	[9] = function(cid)
		local master = getPlayerTutorialGlyphMaster(cid)
		return {
			npc = master.name,
			other = {
				en = "Next step of your tutorial: the glyph master of your vocation, " .. master.name .. ", rewrites your spells. Ask him about the {glyphs}.",
				pt = "Proximo passo do seu tutorial: o mestre de glifos da sua vocacao, " .. master.name .. ", reescreve as suas magias. Pergunte a ele sobre os {glifos}."
			},
			same = {
				en = "Next step of your tutorial: I rewrite your spells. Ask me about the {glyphs}.",
				pt = "Proximo passo do seu tutorial: eu reescrevo as suas magias. Pergunte-me sobre os {glifos}."
			}
		}
	end,
	[10] = {
		npc = "Durnok Runebrand",
		other = {
			en = "Next step of your tutorial: Durnok Runebrand is in the basement, under the temple. Go down to him and ask about {runes} again: he has more to teach about enchanting, rarity and unique items.",
			pt = "Proximo passo do seu tutorial: Durnok Runebrand esta no subsolo, abaixo do templo. Desca ate ele e pergunte sobre as {runas} de novo: ele tem mais a ensinar sobre encantamentos, raridade e itens unicos."
		},
		same = {
			en = "Next step of your tutorial: ask me about {runes} again, there is more I must teach you about enchanting, rarity and unique items.",
			pt = "Proximo passo do seu tutorial: pergunte-me sobre as {runas} de novo, ainda tenho a ensinar sobre encantamentos, raridade e itens unicos."
		}
	},
	[11] = {
		npc = "King Johnny",
		other = {
			en = "Next step of your tutorial, the last one: King Johnny, upstairs in the temple, can raise your vocation. Ask him about the {promotion} and its benefits.",
			pt = "Proximo passo do seu tutorial, o ultimo: o Rei Johnny, no templo, pode elevar a sua vocacao. Pergunte a ele sobre a {promocao}."
		},
		same = {
			en = "Next step of your tutorial, the last one: ask me about the {promotion}.",
			pt = "Proximo passo do seu tutorial, o ultimo: pergunte-me sobre a {promocao}."
		}
	}
}

-- the line that tells the player the next step of the tutorial, in his language, or nil when he is not in the tutorial quest.
-- npcName is the NPC who is talking (he says "to me" when the step is with him)
function getPlayerTutorialHint(cid, npcName)
	local step = TUTORIAL_NEXT[getPlayerTutorialQuestStep(cid)]
	if(type(step) == "function") then
		step = step(cid) -- steps that depend on the player (his vocation)
	end

	if(not step) then
		return nil
	end

	return Language.text(cid, (step.npc == npcName and step.same) or step.other)
end

-- the NPC says the next step shortly after his greeting (the greeting itself is sent after the greet callback returns)
function doNpcTutorialHintLater(npcHandler, cid, npcName)
	-- an event runs outside the NPC's context: selfSay there would make ANOTHER npc talk (the last one that ran),
	-- so the NPC is remembered now and speaks through doCreatureSay
	local npcId = getNpcCid()
	addEvent(function()
		if(isPlayer(cid) and isCreature(npcId) and npcHandler:isFocused(cid)) then
			local hint = getPlayerTutorialHint(cid, npcName)
			if(hint) then
				doCreatureSay(npcId, hint, TALKTYPE_PRIVATE_NP, false, cid)
			end
		end
	end, 500)
end
