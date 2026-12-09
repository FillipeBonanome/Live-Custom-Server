-- Slots of the nodes of the spell trees (see 403-spelltree.lua). A slot is the position of the node in the saved data of EVERY player,
-- so it can never change. SpellTree.define compares each tree with this table and refuses a tree that moved, lost or renamed a node.
--
-- Adding a node: give it a free slot (1 to 15) in the tree and add `id = slot` here (the server prints a warning until you do).
-- Removing a node: keep it in the tree with pending = true, or set it to false here to retire the slot for good (never reuse it).
-- Loaded before 403-spelltree.lua (the name sorts first) and defines no function, so it depends on nothing.
SpellTreeSlots = {
	["attack/flame strike"] = {
		ember = 1, searing = 2, melt = 3, cinder = 4, executioner = 5, kindling = 6, impact = 7, force = 8, pyre = 9, wide = 10, spread = 11, firestorm = 12
	},
	["attack/energy strike"] = {
		charge = 1, edge = 2, shred = 3, rush = 4, finish = 5, feast = 6, fast = 7, echo = 8, clap = 9, arc = 10, conduct = 11, conduit = 12
	},
	["attack/terra strike"] = {
		venom = 1, edge = 2, shred = 3, rush = 4, finish = 5, feast = 6, virulent = 7, spores = 8, plague = 9, deeprot = 10, lasting = 11, blight = 12
	},
	["attack/ice strike"] = {
		chill = 1, edge = 2, shred = 3, rush = 4, finish = 5, feast = 6, deep = 7, brittle = 8, zero = 9, longlance = 10, trail = 11, glacier = 12
	},
	["attack/death strike"] = {
		rot = 1, edge = 2, shred = 3, rush = 4, finish = 5, feast = 6, decay = 7, drain = 8, reaper = 9, lingering = 10, contagion = 11, doom = 12
	},
	["attack/fire wave"] = {
		scorch = 1, edge = 2, shred = 3, momentum = 4, cull = 5, feast = 6, trail = 7, haze = 8, inferno = 9, slowburn = 10, spreadfire = 11, pyre = 12
	},
	["attack/energy beam"] = {
		shock = 1, edge = 2, shred = 3, momentum = 4, cull = 5, feast = 6, focus = 7, numb = 8, overload = 9, quick = 10, longrush = 11, surge = 12
	},
	["attack/thunderstorm"] = {
		shock = 1, edge = 2, shred = 3, momentum = 4, cull = 5, feast = 6, wider = 7, charged = 8, tempest = 9, crackle = 10, lasting = 11, eye = 12
	},
	["attack/great energy beam"] = {
		shock = 1, edge = 2, shred = 3, momentum = 4, cull = 5, feast = 6, overload = 7, broad = 8, sunbeam = 9, drain = 10, lingering = 11, conduction = 12
	},
	["attack/great fireball"] = {
		ignite = 1, edge = 2, shred = 3, momentum = 4, cull = 5, feast = 6, hot = 7, bullseye = 8, supernova = 9, fuel = 10, cinders = 11, reaction = 12
	},
	["attack/energy wave"] = {
		shock = 1, edge = 2, shred = 3, momentum = 4, cull = 5, feast = 6, slowpush = 7, farpush = 8, wall = 9, deepsiphon = 10, sharing = 11, overflow = 12
	},
	["attack/rage of the skies"] = {
		shock = 1, edge = 2, shred = 3, surge = 4, cull = 5, feast = 6, clouds = 7, widerstorm = 8, endless = 9, lingering = 10, sharpened = 11, heart = 12
	},
	["attack/hells core"] = {
		scorch = 1, edge = 2, shred = 3, surge = 4, cull = 5, feast = 6, pact = 7, legion = 8, demon = 9, meteors = 10, fall = 11, scorched = 12
	},

	-- Berserker (data/lib/403-trees-berserker.lua)
	["berserker/blood frenzy"] = {
		lengthen = 1, thrift = 2, mend = 3, bloodlust = 4, wound = 5, bulwark = 6, scent = 7, pace = 8, apex = 9, stoneskin = 10, stubborn = 11, unbreakable = 12, openveins = 13
	},
	["berserker/blood pact"] = {
		lengthen = 1, thrift = 2, mend = 3, bulwark = 4, furygain = 5, wound = 6, gorging = 7, veins = 8, heart = 9, quickven = 10, honed = 11, judgement = 12, openveins = 13
	},
	["berserker/cleave"] = {
		edge = 1, thirst = 2, thrift = 3, laststand = 4, risk = 5, surrounded = 6, arc = 7, openwounds = 8, reaper = 9, rising = 10, heat = 11, endless = 12, openveins = 13
	},
	["berserker/earthshatter"] = {
		edge = 1, wound = 2, thirst = 3, surrounded = 4, risk = 5, carnage = 6, stronger = 7, quick = 8, cascade = 9, deeper = 10, hide = 11, mountain = 12, openveins = 13
	},
	["berserker/ground slam"] = {
		edge = 1, thrift = 2, wound = 3, surrounded = 4, rush = 5, laststand = 6, fissure = 7, broken = 8, shatter = 9, heavyshock = 10, tremor = 11, anger = 12, openveins = 13
	},
	["berserker/rampage"] = {
		edge = 1, thirst = 2, wound = 3, cull = 4, risk = 5, carnage = 6, extra = 7, riptide = 8, hundred = 9, grip = 10, longham = 11, hobbled = 12, openveins = 13
	},
	["berserker/rending blow"] = {
		edge = 1, deepcut = 2, thirst = 3, feast = 4, laststand = 5, carnage = 6, serrated = 7, running = 8, hemophilia = 9, splintered = 10, sunder = 11, shattered = 12, openveins = 13
	},
	["berserker/roar of fury"] = {
		thrift = 1, chest = 2, mend = 3, bulwark = 4, bloodlust = 5, wound = 6, burning = 7, lungs = 8, howl = 9, bellow = 10, dread = 11, silencing = 12, openveins = 13
	},
	["berserker/savage leap"] = {
		edge = 1, thrift = 2, dust = 3, rush = 4, wound = 5, surrounded = 6, aftershock = 7, cratering = 8, crippling = 9, recovery = 10, lustland = 11, freespirit = 12, openveins = 13
	},
	["berserker/skullsplitter"] = {
		edge = 1, wound = 2, thirst = 3, cull = 4, carnage = 5, silence = 6, finer = 7, weight = 8, sentence = 9, greedy = 10, feastb = 11, headhunter = 12, openveins = 13
	},
	["berserker/titans wrath"] = {
		edge = 1, thirst = 2, thrift = 3, surrounded = 4, risk = 5, wound = 6, bigger = 7, burning = 8, meteor = 9, tighter = 10, crushgrip = 11, despair = 12, openveins = 13
	},
	["berserker/undying rage"] = {
		lengthen = 1, thrift = 2, furygain = 3, bloodlust = 4, bulwark = 5, wound = 6, deeperlife = 7, resolve = 8, phoenix = 9, bloodier = 10, killer = 11, godwar = 12, openveins = 13
	},
	["berserker/warcry"] = {
		lengthen = 1, thrift = 2, furygain = 3, bulwark = 4, mend = 5, wound = 6, thickhide = 7, enduring = 8, bastion = 9, farcry = 10, loud = 11, warband = 12, openveins = 13
	},
	["berserker/whirlwind"] = {
		edge = 1, dizzy = 2, thrift = 3, surrounded = 4, risk = 5, wound = 6, bladestorm = 7, tearing = 8, eye = 9, hungry = 10, feeding = 11, maelstrom = 12, openveins = 13
	},

	-- Assassin (data/lib/403-trees-assassin.lua)
	["assassin/backstab"] = {
		edge = 1, thrift = 2, tempo = 3, opener = 4, mark = 5, trophy = 6, focus = 7, poise = 8, perfect = 9, slippery = 10, shadowvenom = 11, anywhere = 12
	},
	["assassin/blade dance"] = {
		edge = 1, dual = 2, siphon = 3, keep = 4, surrounded = 5, trophy = 6, razor = 7, spinning = 8, knives = 9, partners = 10, many = 11, life = 12
	},
	["assassin/bleeding cut"] = {
		edge = 1, tempo = 2, siphon = 3, rot = 4, cull = 5, sanguine = 6, widecut = 7, lingering = 8, exsang = 9, wider = 10, virulent = 11, pandemic = 12
	},
	["assassin/bloodthirst"] = {
		lengthen = 1, thrift = 2, gain = 3, dodge = 4, mend = 5, cloak = 6, deeper = 7, feast = 8, embrace = 9, eye = 10, patient = 11, apex = 12
	},
	["assassin/death mark"] = {
		edge = 1, thrift = 2, siphon = 3, surrounded = 4, mark = 5, trophy = 6, ruin = 7, longdoom = 8, herald = 9, bigger = 10, plague = 11, apocalypse = 12
	},
	["assassin/deathblow"] = {
		edge = 1, tempo = 2, thrift = 3, ambush = 4, keep = 5, mark = 6, further = 7, weight = 8, ledger = 9, longer = 10, shadow = 11, death = 12
	},
	["assassin/execute"] = {
		edge = 1, tempo = 2, thrift = 3, cull = 4, keep = 5, mark = 6, mercy = 7, heavier = 8, verdict = 9, greedy = 10, reclaimed = 11, collector = 12
	},
	["assassin/night veil"] = {
		lengthen = 1, thrift = 2, gain = 3, dodge = 4, killer = 5, cloak = 6, fleeting = 7, windwalker = 8, wind = 9, thicker = 10, reflection = 11, mirror = 12
	},
	["assassin/phantom clones"] = {
		thrift = 1, lasting = 2, gain = 3, dodge = 4, killer = 5, mend = 6, another = 7, frenzy = 8, army = 9, phantoms = 10, taunt = 11, eternal = 12
	},
	["assassin/quick slash"] = {
		edge = 1, tempo = 2, thrift = 3, opener = 4, gain = 5, cull = 6, sequence = 7, whirl = 8, storm = 9, instinct = 10, breath = 11, perpetual = 12
	},
	["assassin/shadow step"] = {
		thrift = 1, gain = 2, slow = 3, killer = 4, dodge = 5, mark = 6, dash = 7, trail = 8, ghost = 9, deeper = 10, cold = 11, terror = 12
	},
	["assassin/smoke bomb"] = {
		edge = 1, thrift = 2, thicker = 3, mark = 4, dodge = 5, surrounded = 6, heavier = 7, fog = 8, choking = 9, longer = 10, denser = 11, eternal = 12
	},
	["assassin/thousand cuts"] = {
		edge = 1, thrift = 2, siphon = 3, keep = 4, rot = 5, trophy = 6, deepcuts = 7, rending = 8, ribbon = 9, range = 10, sharpsplash = 11, bladestorm = 12
	},
	["assassin/twin fang"] = {
		edge = 1, dual = 2, toxin = 3, ambush = 4, rot = 5, gain = 6, deepfang = 7, slowbleed = 8, crimson = 9, hungrier = 10, manafang = 11, kiss = 12
	},
	["assassin/vanish"] = {
		lengthen = 1, thrift = 2, gain = 3, dodge = 4, mend = 5, mark = 6, dash = 7, run = 8, ghostwalk = 9, sharper = 10, patient = 11, promise = 12
	},
	["assassin/venom edge"] = {
		edge = 1, tempo = 2, thrift = 3, rot = 4, trophy = 5, mark = 6, strong = 7, lasting = 8, cocktail = 9, numbing = 10, corroding = 11, total = 12
	},

	-- Archer (data/lib/403-trees-archer.lua)
	["archer/arrow fan"] = {
		edge = 1, slow = 2, shred = 3, cull = 4, prey = 5, reactor = 6, wideedge = 7, searing = 8, hail = 9, scatterslow = 10, scatterbreak = 11, pinning = 12
	},
	["archer/arrow tempest"] = {
		edge = 1, thrift = 2, long = 3, overdose = 4, cull = 5, freeze = 6, bouncier = 7, keeps = 8, eternal = 9, risinger = 10, longgale = 11, eye = 12
	},
	["archer/convergence"] = {
		edge = 1, power = 2, siphon = 3, reactor = 4, overdose = 5, prey = 6, wider = 7, shatterburst = 8, nova = 9, deepermark = 10, longmark = 11, harmony = 12
	},
	["archer/disengage"] = {
		edge = 1, thrift = 2, mend = 3, screen = 4, focus = 5, haste = 6, heels = 7, momentum = 8, phantom = 9, thickersmoke = 10, lingersmoke = 11, impenetrable = 12
	},
	["archer/elemental avatar"] = {
		lengthen = 1, thrift = 2, mend = 3, focus = 4, screen = 5, overdose = 6, brighter = 7, keeneye = 8, lord = 9, livingmore = 10, livinglong = 11, living = 12
	},
	["archer/elemental shot"] = {
		edge = 1, sniper = 2, power = 3, reactor = 4, cull = 5, prey = 6, lighter = 7, sip = 8, endless = 9, farsight = 10, eagle = 11, creed = 12
	},
	["archer/elemental surge"] = {
		lengthen = 1, thrift = 2, mend = 3, focus = 4, screen = 5, haste = 6, longerpace = 7, hotblood = 8, wildfire = 9, thickerward = 10, lastingward = 11, aegis = 12
	},
	["archer/elemental trap"] = {
		edge = 1, long = 2, shred = 3, freeze = 4, overdose = 5, frostbite = 6, snare = 7, barbedsnare = 8, deathtrap = 9, stickier = 10, longnet = 11, iron = 12
	},
	["archer/overcharge shot"] = {
		edge = 1, sniper = 2, thrift = 3, cull = 4, pyre = 5, reactor = 6, firmer = 7, calm = 8, unshakeable = 9, faster = 10, heavyquick = 11, instant = 12
	},
	["archer/perfect shot"] = {
		edge = 1, sniper = 2, thrift = 3, prey = 4, cull = 5, reactor = 6, wider = 7, heavier = 8, sentence = 9, moremana = 10, longrush = 11, triumph = 12
	},
	["archer/piercing arrow"] = {
		edge = 1, sniper = 2, shred = 3, overdose = 4, pyre = 5, freeze = 6, heavier = 7, flight = 8, skewer = 9, swift = 10, keen = 11, rhythm = 12
	},
	["archer/rain of arrows"] = {
		edge = 1, siphon = 2, slow = 3, overdose = 4, reactor = 5, venomhunter = 6, denser = 7, widesky = 8, monsoon = 9, sharperrain = 10, lingerrain = 11, armorrain = 12
	},
	["archer/spirit falcon"] = {
		lengthen = 1, thrift = 2, power = 3, focus = 4, reactor = 5, overdose = 6, swifter = 7, talons = 8, swarm = 9, keenfocus = 10, steadyfocus = 11, hawkeye = 12
	},
	["archer/twin shot"] = {
		edge = 1, power = 2, thrift = 3, reactor = 4, venomhunter = 5, overdose = 6, steady = 7, barbed = 8, volley = 9, hungrier = 10, manaarrow = 11, kiss = 12
	},

	-- Geomancer (data/lib/403-trees-geomancer.lua)
	["geomancer/boulder throw"] = {
		edge = 1, gemmed = 2, thrift = 3, held = 4, steady = 5, slain = 6, heavymore = 7, boulderdust = 8, meteor = 9, shattermore = 10, shatterlong = 11, pulverize = 12
	},
	["geomancer/crystal bulwark"] = {
		lengthen = 1, dense = 2, thrift = 3, aegis = 4, plating = 5, mend = 6, fortmore = 7, fortlong = 8, citadel = 9, boommore = 10, boomedge = 11, volcanic = 12
	},
	["geomancer/crystal pillar"] = {
		edge = 1, dense = 2, thrift = 3, stun = 4, shred = 5, aegis = 6, longstun = 7, heavypillar = 8, doom = 9, thickershelter = 10, holdlane = 11, sanctuary = 12
	},
	["geomancer/crystal storm"] = {
		edge = 1, dense = 2, siphon = 3, stun = 4, shred = 5, besieged = 6, blastmore = 7, sharpstorm = 8, cataclysmic = 9, bindmore = 10, binddust = 11, prison = 12
	},
	["geomancer/crystal wall"] = {
		edge = 1, dense = 2, thrift = 3, stun = 4, shred = 5, besieged = 6, longerwall = 7, thickcrystal = 8, greatwall = 9, unstable = 10, keenwall = 11, chain = 12
	},
	["geomancer/earthen mend"] = {
		thrift = 1, plating = 2, lengthen = 3, aegis = 4, mend = 5, plates2 = 6, deeper = 7, frugalmend = 8, mercy = 9, purer = 10, purelong = 11, cleansing = 12
	},
	["geomancer/entomb"] = {
		thrift = 1, shred = 2, siphon = 3, aegis = 4, mend = 5, plating = 6, deeptomb = 7, tombshred = 8, eternal = 9, collapse = 10, collapseedge = 11, mountainfall = 12
	},
	["geomancer/fissure"] = {
		edge = 1, crumble = 2, siphon = 3, stun = 4, steady = 5, held = 6, festermore = 7, festerlong = 8, rotting = 9, longercrack = 10, morecracks = 11, worldsplit = 12
	},
	["geomancer/gem resonance"] = {
		lengthen = 1, thrift = 2, mend = 3, aegis = 4, plating = 5, gemmed = 6, ampmore = 7, amplong = 8, prismamp = 9, moreticks = 10, biggerheal = 11, wellspring = 12
	},
	["geomancer/gravity pull"] = {
		edge = 1, shred = 2, siphon = 3, stun = 4, besieged = 5, aegis = 6, bindlong = 7, binddust = 8, well = 9, crushpull = 10, crushshred = 11, singularity = 12
	},
	["geomancer/pebble orbit"] = {
		edge = 1, gemmed = 2, plating = 3, besieged = 4, steady = 5, held = 6, threepebbles = 7, keenpebbles = 8, ring = 9, heavier = 10, stickier = 11, boulderguard = 12
	},
	["geomancer/rock barrage"] = {
		edge = 1, gemmed = 2, siphon = 3, stun = 4, besieged = 5, held = 6, widemore = 7, wideedge = 8, avalanche = 9, dazemore = 10, dazedust = 11, concussive = 12
	},
	["geomancer/seismic slam"] = {
		edge = 1, gemmed = 2, thrift = 3, held = 4, steady = 5, besieged = 6, titmore = 7, titrooted = 8, worldbreaker = 9, shockmore = 10, shocklong = 11, seismicwave = 12
	},
	["geomancer/stone aura"] = {
		edge = 1, gemmed = 2, plating = 3, besieged = 4, steady = 5, aegis = 6, leanmore = 7, leanedge = 8, endless = 9, crushmore = 10, crushedge = 11, weight = 12
	},
	["geomancer/stone golem"] = {
		thrift = 1, edge = 2, plating = 3, aegis = 4, mend = 5, steady = 6, vital = 7, golemward = 8, guardian = 9, quakemore = 10, quakeedge = 11, earthshaker = 12
	},
	["geomancer/stone roar"] = {
		edge = 1, shred = 2, thrift = 3, aegis = 4, mend = 5, besieged = 6, moreshatter = 7, longshatter = 8, earthrend = 9, moreheal = 10, morecap = 11, feast = 12
	},
	["geomancer/stone skin"] = {
		lengthen = 1, thrift = 2, mend = 3, aegis = 4, plating = 5, mend2 = 6, thickplate = 7, hardshell = 8, mountainhide = 9, richer = 10, livinglong = 11, livingmountain = 12
	},
	["geomancer/stone strike"] = {
		edge = 1, gemmed = 2, thrift = 3, held = 4, steady = 5, slain = 6, crushmore = 7, grinding = 8, avalanche = 9, crackdeep = 10, cracklong = 11, shattered = 12
	},
	["geomancer/tectonic fury"] = {
		edge = 1, gemmed = 2, crumble = 3, held = 4, besieged = 5, stun = 6, catmore = 7, catwalk = 8, apocalypse = 9, gravmore = 10, gravlong = 11, horizon = 12
	},
	["geomancer/titan resonance"] = {
		lengthen = 1, thrift = 2, mend = 3, aegis = 4, plating = 5, gemmed = 6, morebolts = 7, heavybolts = 8, rainstone = 9, wardmore = 10, healmore = 11, titanheart = 12
	},
	["geomancer/tremor wave"] = {
		edge = 1, gemmed = 2, crumble = 3, held = 4, besieged = 5, steady = 6, epimore = 7, epishred = 8, faultline = 9, stickier = 10, slowlong = 11, quagmire = 12
	},

	-- Necromancer (data/lib/403-trees-necromancer.lua)
	["necromancer/army of the dead"] = {
		fangs = 1, vitality = 2, thrift = 3, armor = 4, sleech = 5, spoison = 6, onemore = 7, longerlegion = 8, endlesslegion = 9, longervanguard = 10, widervanguard = 11, immortal = 12
	},
	["necromancer/bone armor"] = {
		lengthen = 1, thrift = 2, bonemend = 3, guard = 4, haste = 5, mend = 6, plated = 7, armorlong = 8, fortress = 9, sharper = 10, spikelong = 11, thorned = 12
	},
	["necromancer/bone mend"] = {
		thrift = 1, mend = 2, soulcast = 3, guard = 4, haste = 5, bonemend = 6, healmore = 7, radiusmore = 8, greatermend = 9, linkmore = 10, linkguard = 11, bond = 12
	},
	["necromancer/bone shell"] = {
		lengthen = 1, thrift = 2, bonemend = 3, soulcast = 4, guard = 5, mend = 6, shelllong = 7, shellheal = 8, osseous = 9, burstmore = 10, burstlong = 11, detonate = 12
	},
	["necromancer/corpse explosion"] = {
		edge = 1, shred = 2, siphon = 3, legion = 4, soulful = 5, harvest = 6, morecorpses = 7, strongerchain = 8, cascade = 9, stickier = 10, slowerblast = 11, concussive = 12
	},
	["necromancer/dark orb"] = {
		edge = 1, soulhit = 2, shred = 3, legion = 4, soulful = 5, stun = 6, grimmer = 7, chains = 8, eruption = 9, feedmore = 10, feedwide = 11, feast = 12
	},
	["necromancer/death tornado"] = {
		edge = 1, leech = 2, feed = 3, legion = 4, soulful = 5, stun = 6, fiercer = 7, gashred = 8, triplegale = 9, calmmore = 10, calmlong = 11, silence = 12
	},
	["necromancer/death touch"] = {
		edge = 1, shred = 2, leech = 3, legion = 4, soulful = 5, lone = 6, tapmore = 7, sparks = 8, well = 9, markmore = 10, marklong = 11, deathsmark = 12
	},
	["necromancer/death wave"] = {
		edge = 1, shred = 2, slow = 3, legion = 4, soulful = 5, stun = 6, waveedge = 7, wavefeed = 8, gale = 9, reapchance = 10, reaptargets = 11, harvester = 12
	},
	["necromancer/rain of poison"] = {
		edge = 1, siphon = 2, thrift = 3, legion = 4, soulful = 5, lone = 6, moredrops = 7, acidedge = 8, endlessrain = 9, widerparty = 10, corroded = 11, cloud = 12
	},
	["necromancer/recall"] = {
		thrift = 1, soulcast = 2, bonemend = 3, haste = 4, mend = 5, guard = 6, hastemore = 7, hastemend = 8, ghostroad = 9, barriermore = 10, barrierlong = 11, bonewall = 12
	},
	["necromancer/soul sacrifice"] = {
		lengthen = 1, thrift = 2, mend = 3, soulcast = 4, guard = 5, bonemend = 6, morerefund = 7, refundlong = 8, overflow = 9, pactheal = 10, pactlong = 11, covenant = 12
	},
	["necromancer/soul siphon"] = {
		edge = 1, shred = 2, soulhit = 3, legion = 4, soulful = 5, harvest = 6, selfmore = 7, summonmore = 8, vampiric = 9, execbelow = 10, execdamage = 11, finale = 12
	},
	["necromancer/summon banshee"] = {
		fangs = 1, vitality = 2, soulsave = 3, pack = 4, sshred = 5, bornguard = 6, longerwail = 7, louder = 8, soulpiercer = 9, colder = 10, lingering = 11, chilling = 12
	},
	["necromancer/summon bone abomination"] = {
		vitality = 1, fangs = 2, soulsave = 3, armor = 4, pack = 5, sslow = 6, bigger = 7, widertaunt = 8, titan = 9, bigblast = 10, heavyfists = 11, detonation = 12
	},
	["necromancer/summon dragon skeleton"] = {
		vitality = 1, fangs = 2, thrift = 3, armor = 4, sslow = 5, sshred = 6, slowerdrain = 7, bigdragon = 8, eternalbones = 9, hotter = 10, morefrequent = 11, dragonfire = 12
	},
	["necromancer/summon ghoul"] = {
		vitality = 1, regen = 2, soulsave = 3, armor = 4, sleech = 5, sslow = 6, fleshier = 7, regenmore = 8, undying = 9, wider = 10, sluggish = 11, grave = 12
	},
	["necromancer/summon phantasm"] = {
		fangs = 1, vitality = 2, corpse = 3, pack = 4, spoison = 5, armor = 6, strongerhaunt = 7, quickhaunt = 8, triple = 9, witheringmore = 10, witheringlong = 11, rotting = 12
	},
	["necromancer/summon skeleton"] = {
		vitality = 1, fangs = 2, corpse = 3, pack = 4, armor = 5, sslow = 6, bonier = 7, keener = 8, lord = 9, frugal = 10, reuse = 11, graveyard = 12
	},
	["necromancer/unholy frenzy"] = {
		lengthen = 1, thrift = 2, bonemend = 3, guard = 4, haste = 5, mend = 6, fiercer = 7, frenzylong = 8, berserk = 9, thirstier = 10, leechlong = 11, bloodsworn = 12
	},
	["necromancer/venom orb"] = {
		edge = 1, leech = 2, feed = 3, legion = 4, lone = 5, harvest = 6, cloudmore = 7, cloudlong = 8, miasma = 9, sporemore = 10, sporelong = 11, blight = 12
	},
	["necromancer/venom touch"] = {
		edge = 1, leech = 2, shred = 3, legion = 4, soulful = 5, harvest = 6, potent = 7, lasting = 8, plaguebearer = 9, cripplemore = 10, cripplelong = 11, paralytic = 12
	},
	["necromancer/venom wave"] = {
		edge = 1, leech = 2, siphon = 3, legion = 4, soulful = 5, harvest = 6, wavepotent = 7, wavelasting = 8, plaguewave = 9, gustslow = 10, gustshred = 11, gale = 12
	},

	-- Druid (data/lib/403-trees-druid.lua)
	["attack/avalanche"] = {
		edge = 1, shred = 2, siphon = 3, grove = 4, stun = 5, slain = 6, rollmore = 7, rollfast = 8, endless = 9, shattermore = 10, shatterlong = 11, deepfreeze = 12
	},
	["attack/eternal winter"] = {
		edge = 1, slow = 2, shred = 3, grove = 4, root = 5, stun = 6, moreshards = 7, sharpershards = 8, blizzard = 9, cyclonemore = 10, cyclonefast = 11, absolute = 12
	},
	["attack/ice wave"] = {
		edge = 1, shred = 2, leech = 3, grove = 4, root = 5, stun = 6, deeper = 7, lasting = 8, zero = 9, slidelong = 10, glacialfocus = 11, skater = 12
	},
	["attack/stone shower"] = {
		edge = 1, thrift = 2, slow = 3, grove = 4, solo = 5, root = 6, chancemore = 7, stunlong = 8, landslide = 9, gravelmore = 10, gravellong = 11, mountainhide = 12
	},
	["attack/terra wave"] = {
		edge = 1, bounty = 2, shred = 3, grove = 4, root = 5, slain = 6, morethorns = 7, sharperthorns = 8, briar = 9, regrowmore = 10, regrowtargets = 11, overgrowth = 12
	},
	["attack/wrath of nature"] = {
		edge = 1, thrift = 2, bounty = 3, grove = 4, solo = 5, aegis = 6, forestlong = 7, forestmore = 8, ancient = 9, furymore = 10, regenmore = 11, primalrage = 12
	},
	["healing/heal friend"] = {
		edge = 1, thrift = 2, mend = 3, grove = 4, partymend = 5, partyward = 6, hotmore = 7, hotlong = 8, spring = 9, hastemore = 10, cleansing = 11, panacea = 12
	},
	["healing/mass healing"] = {
		edge = 1, thrift = 2, gentle = 3, grove = 4, cleansehealed = 5, hastehealed = 6, wardmore = 7, wardlong = 8, aegis = 9, bloomheal = 10, bloomrain = 11, meadow = 12
	},
	["summon/undead legion"] = {
		thrift = 1, vigor = 2, bornguard = 3, bornhaste = 4, mend = 5, aegis = 6, vitality = 7, guardmore = 8, dread = 9, harvestmore = 10, harvestcap = 11, reaper = 12
	},
	["support/wild growth rune"] = {
		edge = 1, vines = 2, roots = 3, evergrowth = 4, aegis = 5, partyward = 6, thornlong = 7, thornedge = 8, fortress = 9, evermore = 10, rootsmore = 11, ancientroots = 12
	},

	-- Cleric (data/lib/403-trees-cleric.lua)
	["attack/celestial hammer"] = {
		edge = 1, shred = 2, thrift = 3, devotion = 4, fellowship = 5, slain = 6, cleavemore = 7, cleaveshred = 8, heavens = 9, stunmore = 10, handmore = 11, verdict = 12
	},
	["attack/divine lance"] = {
		edge = 1, heal = 2, thrift = 3, devotion = 4, fellowship = 5, shred = 6, dawnedge = 7, dawnheal = 8, spear = 9, hastelong = 10, guideheal = 11, guidingstar = 12
	},
	["attack/divine tempest"] = {
		edge = 1, thrift = 2, smite = 3, devotion = 4, fellowship = 5, aegis = 6, steadier = 7, tempestedge = 8, unshaken = 9, gracemore = 10, gracelong = 11, mercy = 12
	},
	["attack/holy nova"] = {
		edge = 1, heal = 2, siphon = 3, devotion = 4, fellowship = 5, stun = 6, novaheal = 7, novadamage = 8, sunburst = 9, echomore = 10, echofast = 11, resounding = 12
	},
	["attack/holy ray"] = {
		edge = 1, thrift = 2, smite = 3, devotion = 4, fellowship = 5, faithmax = 6, mendmore = 7, mendwide = 8, radiantmend = 9, morefaith = 10, faithlasts = 11, burning = 12
	},
	["attack/judgment"] = {
		edge = 1, shred = 2, siphon = 3, devotion = 4, fellowship = 5, slain = 6, quicker = 7, verdictedge = 8, instant = 9, massmore = 10, masswide = 11, execution = 12
	},
	["attack/pillar of light"] = {
		edge = 1, heal = 2, slow = 3, devotion = 4, fellowship = 5, partyward = 6, morepulses = 7, pillaredge = 8, endless = 9, mercyheal = 10, mercyward = 11, sanctuary = 12
	},
	["attack/rain of light"] = {
		edge = 1, heal = 2, siphon = 3, devotion = 4, fellowship = 5, partymana = 6, moreticks = 7, moreshare = 8, torrential = 9, manamore = 10, graceheal = 11, raingrace = 12
	},
	["attack/sacred wave"] = {
		edge = 1, thrift = 2, smite = 3, devotion = 4, fellowship = 5, stun = 6, resistmore = 7, resistlong = 8, shatterlight = 9, slowmore = 10, slowlong = 11, blinding = 12
	},
	["healing/final prayer"] = {
		edge = 1, heal = 2, thrift = 3, devotion = 4, fellowship = 5, partyward = 6, tickmore = 7, tickheal = 8, endlesslitany = 9, thresholdmore = 10, bonusmore = 11, lastrites = 12
	},
	["healing/group blessing"] = {
		heal = 1, thrift = 2, fervor = 3, devotion = 4, fellowship = 5, partyward = 6, radiusmore = 7, blessheal = 8, multitudes = 9, regenmore = 10, regenlong = 11, eternalrenewal = 12
	},
	["healing/purify"] = {
		edge = 1, thrift = 2, smite = 3, devotion = 4, fellowship = 5, partyward = 6, purgedamage = 7, purgeshred = 8, purging = 9, immunemore = 10, immuneheal = 11, aegispurity = 12
	},
	["healing/soothing touch"] = {
		heal = 1, thrift = 2, fervor = 3, devotion = 4, fellowship = 5, partymend = 6, twinmore = 7, twinheal = 8, sharedsouls = 9, wardmore = 10, wardlong = 11, absolution = 12
	},
	["support/divine grace"] = {
		lengthen = 1, thrift = 2, fervor = 3, partymend = 4, partyward = 5, partyhaste = 6, gracelonger = 7, gracemana = 8, blessing = 9, flowmore = 10, flowlong = 11, overflowing = 12
	},
	["support/divine vitality"] = {
		lengthen = 1, thrift = 2, fervor = 3, partymend = 4, partyward = 5, partyhaste = 6, vitlong = 7, vitmend = 8, titan = 9, reprievemore = 10, reprievelong = 11, salvation = 12
	},
	["support/holy fury"] = {
		lengthen = 1, thrift = 2, fervor = 3, aegis = 4, partymend = 5, partyhaste = 6, critmore = 7, critlong = 8, wrath = 9, shareamp = 10, sharewide = 11, host = 12
	},
	["support/radiant strikes"] = {
		lengthen = 1, thrift = 2, fervor = 3, partyward = 4, partyhaste = 5, partymend = 6, pierceslong = 7, pierceshaste = 8, dawnblade = 9, radiusmore = 10, radiancelong = 11, eternal = 12
	},
	["support/shield of faith"] = {
		heal = 1, thrift = 2, fervor = 3, partyward = 4, partymend = 5, aegis = 6, shieldlong = 7, shieldarmor = 8, bastion = 9, burstmore = 10, burstheal = 11, detonation = 12
	},
	["support/wall of light"] = {
		lengthen = 1, thrift = 2, fervor = 3, partymend = 4, partyhaste = 5, partymana = 6, walllong = 7, wallward = 8, citadel = 9, reflectmore = 10, reflectlong = 11, mirror = 12
	},

	-- Blood Mage (data/lib/403-trees-bloodmage.lua)
	["bloodmage/blood bolt"] = {
		edge = 1, heal = 2, rebate = 3, rending = 4, gorge = 5, desperation = 6, leechmore = 7, warmblood = 8, vampiric = 9, deepwound = 10, lingering = 11, hemorrhagic = 12
	},
	["bloodmage/blood feast"] = {
		lengthen = 1, rebate = 2, selfmend = 3, feastmagic = 4, feastregen = 5, aegis = 6, reachmore = 7, pull = 8, maw = 9, sweeter = 10, feastlong = 11, gluttony = 12
	},
	["bloodmage/blood lance"] = {
		edge = 1, shred = 2, rebate = 3, bleedall = 4, gorge = 5, frenzyedge = 6, sharper = 7, pinning = 8, skewer = 9, siphonmore = 10, siphonwide = 11, crimsonsiphon = 12
	},
	["bloodmage/blood rain"] = {
		edge = 1, shred = 2, rebate = 3, gorge = 4, desperation = 5, rainbleed = 6, lighter = 7, heavier = 8, stormwalker = 9, morechance = 10, soak = 11, rainlake = 12
	},
	["bloodmage/blood wave"] = {
		edge = 1, shred = 2, rebate = 3, gorge = 4, bleedpower = 5, slain = 6, tide = 7, heavytide = 8, tsunami = 9, morepools = 10, tidefeed = 11, bloodlake = 12
	},
	["bloodmage/bloodletting"] = {
		lengthen = 1, rebate = 2, taste = 3, shred = 4, stun = 5, contagion = 6, slowmore = 7, slowlong = 8, hamstring = 9, weakmore = 10, weaklong = 11, exsanguinate = 12
	},
	["bloodmage/crimson pact"] = {
		lengthen = 1, rebate = 2, taste = 3, pactamp = 4, pactleech = 5, aegis = 6, swifter = 7, surging = 8, hunt = 9, thickpact = 10, soothing = 11, bastion = 12
	},
	["bloodmage/hemorrhage"] = {
		edge = 1, bleedlong = 2, rebate = 3, bleedmax = 4, bleedpower = 5, slain = 6, stackmore = 7, festering = 8, shock = 9, markmore = 10, marklong = 11, brand = 12
	},
	["bloodmage/last rite"] = {
		edge = 1, rebate = 2, shred = 3, rending = 4, scent = 5, slain = 6, mercilessmore = 7, shockrite = 8, verdict = 9, renewmore = 10, bottomless = 11, rebirth = 12
	},
	["bloodmage/sanguine burst"] = {
		edge = 1, rebate = 2, feed = 3, rending = 4, scent = 5, frenzyboost = 6, shocking = 7, searing = 8, cataclysm = 9, morepools = 10, richpools = 11, lake = 12
	},
	["bloodmage/sanguine shield"] = {
		lengthen = 1, rebate = 2, taste = 3, thorns = 4, rush = 5, selfmend = 6, guardmore = 7, shieldlong = 8, fortress = 9, mendmore = 10, mendlong = 11, heart = 12
	},

	-- Dragon Knight (data/lib/403-trees-dragonknight.lua)
	["dragonknight/draconic cataclysm"] = {
		edge = 1, thrift = 2, shred = 3, furor = 4, dominion = 5, aegis = 6, stormmore = 7, stormdmg = 8, endless = 9, wrathmore = 10, wrathslow = 11, judgment = 12
	},
	["dragonknight/draconic charge"] = {
		edge = 1, thrift = 2, furygain = 3, furor = 4, expose = 5, slain = 6, leapdmg = 7, leaprange = 8, meteor = 9, gmore = 10, gfury = 11, warden = 12
	},
	["dragonknight/draconic strike"] = {
		edge = 1, thrift = 2, statusall = 3, exploit = 4, furor = 5, slain = 6, fangmore = 7, fanghunt = 8, wyrmhunger = 9, mawleech = 10, mawfury = 11, devour = 12
	},
	["dragonknight/dragon breath"] = {
		edge = 1, dotpower = 2, thrift = 3, exploit = 4, formmight = 5, dotlong = 6, deepdmg = 7, deepreach = 8, inferno = 9, lingermore = 10, lingerpower = 11, plague = 12
	},
	["dragonknight/dragon hide"] = {
		heal = 1, thrift = 2, lengthen = 3, aegis = 4, rush = 5, regen = 6, thickmore = 7, thickheal = 8, reservoir = 9, quickmore = 10, quickheal = 11, rebound = 12
	},
	["dragonknight/dragon mend"] = {
		heal = 1, thrift = 2, purge = 3, aegis = 4, rush = 5, furygain = 6, swiftheal = 7, swiftrush = 8, surge = 9, guardmore = 10, guardheal = 11, plated = 12
	},
	["dragonknight/dragon scales"] = {
		lengthen = 1, thrift = 2, furygain = 3, aegis = 4, rush = 5, regen = 6, spikemore = 7, spikeheal = 8, thornhide = 9, enduremore = 10, scaleguard = 11, ironscales = 12
	},
	["dragonknight/dragonrage"] = {
		lengthen = 1, thrift = 2, furygain = 3, ragebond = 4, ragefist = 5, aegis = 6, furiousmore = 7, furiouslong = 8, wrathful = 9, burnmore = 10, burnsurge = 11, inferno = 12
	},
	["dragonknight/greater dragon mend"] = {
		heal = 1, thrift = 2, purge = 3, aegis = 4, rush = 5, furygain = 6, bloodmore = 7, bloodfury = 8, lifeblood = 9, purifymore = 10, purifyheal = 11, phoenix = 12
	},
	["dragonknight/roar"] = {
		lengthen = 1, thrift = 2, furygain = 3, aegis = 4, expose = 5, regen = 6, tyrantmore = 7, tyrantslow = 8, dominate = 9, crymore = 10, crylong = 11, warcry = 12
	},
	["dragonknight/scale bash"] = {
		edge = 1, thrift = 2, shred = 3, exploit = 4, hunger = 5, expose = 6, towermore = 7, towerdmg = 8, bastion = 9, wallmore = 10, walllong = 11, rampart = 12
	},
	["dragonknight/tail sweep"] = {
		edge = 1, thrift = 2, sede = 3, dominion = 4, furor = 5, statusall = 6, whipdmg = 7, whipshred = 8, scourge = 9, coilmore = 10, coillong = 11, constrict = 12
	},
	["dragonknight/wing gust"] = {
		edge = 1, thrift = 2, shred = 3, dominion = 4, expose = 5, stun = 6, pushmore = 7, gustslow = 8, typhoon = 9, galedmg = 10, galefury = 11, tempest = 12
	},
	["dragonknight/wyrm cleave"] = {
		edge = 1, shred = 2, thrift = 3, dominion = 4, exploit = 5, stun = 6, swingdmg = 7, swingslow = 8, reaping = 9, rendmore = 10, rendpower = 11, ravaging = 12
	},
	["dragonknight/wyrmfang finisher"] = {
		edge = 1, thrift = 2, shred = 3, exploit = 4, hunger = 5, furor = 6, heartmore = 7, heartstun = 8, heartbreaker = 9, costless = 10, soulheal = 11, soulfeast = 12
	},

	-- Hydromancer (data/lib/403-trees-hydromancer.lua)
	["hydromancer/abyssal torrent"] = {
		edge = 1, thrift = 2, stacklong = 3, fellowship = 4, ebb = 5, expose = 6, crushmore = 7, crushslow = 8, leviathan = 9, keepmore = 10, keeptick = 11, abyssmark = 12
	},
	["hydromancer/crashing surge"] = {
		edge = 1, thrift = 2, slow = 3, drench = 4, expose = 5, stun = 6, mightymore = 7, mightydmg = 8, avalanche = 9, surgelong = 10, surgeslow = 11, riptidesurge = 12
	},
	["hydromancer/current rush"] = {
		thrift = 1, selfmend = 2, purge = 3, aegis = 4, partyward = 5, partymend = 6, hastemore = 7, hastemend = 8, flood = 9, wakeheal = 10, wakelong = 11, riverwake = 12
	},
	["hydromancer/drag down"] = {
		thrift = 1, manahit = 2, stacklong = 3, stackplus = 4, expose = 5, stun = 6, heavymore = 7, heavylong = 8, anchor = 9, longmore = 10, longslow = 11, abyss = 12
	},
	["hydromancer/ebb and flow"] = {
		thrift = 1, selfmend = 2, purge = 3, aegis = 4, partyhaste = 5, partymana = 6, risemore = 7, risewardn = 8, highwater = 9, snaremore = 10, snarelong = 11, whirlpool = 12
	},
	["hydromancer/healing rain"] = {
		heal = 1, thrift = 2, purge = 3, partyward = 4, partyhaste = 5, partymana = 6, greatmore = 7, greatheal = 8, monsoon = 9, gentlemore = 10, gentlelong = 11, mistveil = 12
	},
	["hydromancer/maelstrom"] = {
		edge = 1, thrift = 2, stacklong = 3, drench = 4, expose = 5, stackmax = 6, vortexlong = 7, vortexdmg = 8, eternal = 9, crushmore = 10, crushslow = 11, grinder = 12
	},
	["hydromancer/riptide burst"] = {
		edge = 1, thrift = 2, sede = 3, fellowship = 4, ebb = 5, stackmax = 6, widedmg = 7, wideslow = 8, maelstromburst = 9, heavymore = 10, heavylong = 11, crush = 12
	},
	["hydromancer/silencing brine"] = {
		thrift = 1, manahit = 2, stacklong = 3, stackplus = 4, exhaustlong = 5, expose = 6, lingermore = 7, lingermend = 8, preserved = 9, deepslow = 10, deephaste = 11, brineflood = 12
	},
	["hydromancer/soothing tide"] = {
		heal = 1, thrift = 2, purge = 3, partyward = 4, partymana = 5, fellowship = 6, lifemore = 7, lifewide = 8, rescue = 9, sharedmore = 10, sharedheal = 11, communion = 12
	},
	["hydromancer/tidal lash"] = {
		edge = 1, manahit = 2, stacklong = 3, drench = 4, ebb = 5, stackmax = 6, lashmore = 7, lashfrom = 8, riptide = 9, tidemore = 10, tickmore = 11, tideflow = 12
	},
	["hydromancer/tidal shove"] = {
		thrift = 1, slow = 2, manahit = 3, stackplus = 4, expose = 5, stun = 6, strongmore = 7, strongslow = 8, riptideshove = 9, splashmore = 10, splashdrown = 11, tsunami = 12
	},
	["hydromancer/tide veil"] = {
		thrift = 1, lengthen = 2, partymana = 3, partyhaste = 4, partymend = 5, aegis = 6, deepmore = 7, deeplong = 8, abyssalveil = 9, purifymend = 10, purifymana = 11, sacred = 12
	},
	["hydromancer/undertow wave"] = {
		edge = 1, thrift = 2, manahit = 3, drench = 4, fellowship = 5, slain = 6, deepmore = 7, deepdmg = 8, tidalwall = 9, doublemore = 10, doubletick = 11, drowning = 12
	},
	["hydromancer/waterlogged"] = {
		thrift = 1, manahit = 2, selfmend = 3, expose = 4, drown = 5, partyhaste = 6, vastmore = 7, vastlong = 8, deluge = 9, cleanmore = 10, cleanmend = 11, baptism = 12
	},

	-- Monk (data/lib/403-trees-monk.lua)
	["monk/cross"] = {
		edge = 1, thrift = 2, sede = 3, rhythm = 4, breaker = 5, flow = 6, throughmore = 7, throughslow = 8, skewer = 9, dizzymore = 10, dizzylong = 11, concussion = 12
	},
	["monk/dragon fist"] = {
		edge = 1, thrift = 2, sede = 3, finisherpower = 4, combokeep = 5, slain = 6, roarmore = 7, roarslow = 8, wyrmroar = 9, finalmore = 10, finalstun = 11, deathblow = 12
	},
	["monk/flying step"] = {
		thrift = 1, selfmend = 2, combolong = 3, aegis = 4, combostart = 5, rush = 6, stridedmg = 7, stridehaste = 8, longstep = 9, swiftmore = 10, swiftmend = 11, pounce = 12
	},
	["monk/hundred fists"] = {
		edge = 1, thrift = 2, sede = 3, finisherpower = 4, combokeep = 5, aegis = 6, endmore = 7, enddmg = 8, thousand = 9, raindmg = 10, rainslow = 11, ironstorm = 12
	},
	["monk/inner focus"] = {
		lengthen = 1, thrift = 2, selfmend = 3, focusskill = 4, aegis = 5, combolong = 6, lastmore = 7, lastskill = 8, enlightened = 9, surgemore = 10, surgeskill = 11, kiflood = 12
	},
	["monk/jab"] = {
		edge = 1, thrift = 2, flow = 3, rhythm = 4, breaker = 5, combolong = 6, rapidmore = 7, rapidhard = 8, barrage = 9, breathmore = 10, breathsede = 11, stillwater = 12
	},
	["monk/meditation"] = {
		heal = 1, thrift = 2, purge = 3, aegis = 4, rush = 5, combostart = 6, deepmore = 7, deepmend = 8, serene = 9, stillmana = 10, stillheal = 11, emptymind = 12
	},
	["monk/palm wave"] = {
		edge = 1, thrift = 2, sede = 3, rhythm = 4, poise = 5, stun = 6, thundermore = 7, thunderslow = 8, stormpalm = 9, widedmg = 10, wideslow = 11, tidal = 12
	},
	["monk/pressure point"] = {
		edge = 1, thrift = 2, flow = 3, rhythm = 4, breaker = 5, slain = 6, deeppct = 7, deeplong = 8, deathpoint = 9, nervemore = 10, nervelong = 11, paralysis = 12
	},
	["monk/rising uppercut"] = {
		edge = 1, thrift = 2, combolong = 3, rhythm = 4, poise = 5, flow = 6, skymore = 7, skyhard = 8, heavens = 9, jugglemore = 10, jugglelong = 11, airtime = 12
	},
	["monk/whirling kick"] = {
		edge = 1, thrift = 2, sede = 3, rhythm = 4, poise = 5, slain = 6, winddmg = 7, windslow = 8, cyclone = 9, hurrmore = 10, hurrfast = 11, typhoon = 12
	},

	-- Bard (data/lib/403-trees-bard.lua)
	["bard/choir of light"] = {
		edge = 1, thrift = 2, sede = 3, cadence = 4, ensemble = 5, partyward = 6, granddmg = 7, grandhaste = 8, cathedral = 9, healmore = 10, healmana = 11, hosanna = 12
	},
	["bard/crescendo"] = {
		edge = 1, thrift = 2, sede = 3, finale = 4, ensemble = 5, slain = 6, grandmore = 7, grandslow = 8, symphony = 9, echokeep = 10, echomend = 11, encorefinale = 12
	},
	["bard/dirge"] = {
		edge = 1, thrift = 2, sede = 3, cadence = 4, breaker = 5, slain = 6, lingermore = 7, lingerlong = 8, requiemdirge = 9, siphonmore = 10, siphonmend = 11, soulfeast = 12
	},
	["bard/discordant note"] = {
		edge = 1, thrift = 2, sede = 3, cadence = 4, accompany = 5, breaker = 6, piercemore = 7, piercehard = 8, arpeggio = 9, tempomore = 10, tempocap = 11, metronome = 12
	},
	["bard/encore"] = {
		thrift = 1, tempogain = 2, selfmend = 3, replayplus = 4, aegis = 5, partymana = 6, strongmore = 7, strongmend = 8, standing = 9, doublemore = 10, doublefast = 11, reprise = 12
	},
	["bard/funeral march"] = {
		edge = 1, thrift = 2, sede = 3, cadence = 4, accompany = 5, slain = 6, mournmore = 7, mournlong = 8, deathmarch = 9, echodmg = 10, echotempo = 11, graveyard = 12
	},
	["bard/grand verse"] = {
		heal = 1, thrift = 2, purge = 3, partyward = 4, partyhaste = 5, ensemble = 6, lifemore = 7, lifewide = 8, rescue = 9, sharedmore = 10, sharedheal = 11, anthem = 12
	},
	["bard/quickstep"] = {
		thrift = 1, lengthen = 2, purge = 3, partymend = 4, partyward = 5, partymana = 6, steplong = 7, stepmend = 8, marathon = 9, gustmend = 10, gustlong = 11, tailwind = 12
	},
	["bard/radiant hymn"] = {
		edge = 1, thrift = 2, sede = 3, cadence = 4, accompany = 5, ensemble = 6, mendmore = 7, mendhymn = 8, sanctuary = 9, twinhard = 10, twinfast = 11, canon = 12
	},
	["bard/rally"] = {
		thrift = 1, lengthen = 2, selfmend = 3, partymend = 4, partyhaste = 5, partymana = 6, longmore = 7, longguard = 8, bulwark = 9, cryguard = 10, crymend = 11, battlehymn = 12
	},
	["bard/resonance"] = {
		edge = 1, thrift = 2, sede = 3, cadence = 4, accompany = 5, stun = 6, widedmg = 7, wideslow = 8, wall = 9, shockdmg = 10, shocktempo = 11, quake = 12
	},
	["bard/silencing chord"] = {
		thrift = 1, manahit = 2, selfmend = 3, tempogain = 4, aegis = 5, partymana = 6, chordlong = 7, chordmend = 8, dissonance = 9, heavymore = 10, heavystun = 11, deafening = 12
	},
	["bard/soothing verse"] = {
		heal = 1, thrift = 2, purge = 3, partyward = 4, partymana = 5, ensemble = 6, lifemore = 7, lifewide = 8, rescue = 9, sharedmore = 10, sharedheal = 11, duet = 12
	},

	-- Spiritblade (data/lib/403-trees-spiritblade.lua)
	["spiritblade/blade dance"] = {
		edge = 1, thrift = 2, sede = 3, bladestorm = 4, surgeburn = 5, shred = 6, dancelong = 7, dancedmg = 8, waltz = 9, widedmg = 10, wideslow = 11, tempest = 12
	},
	["spiritblade/blade volley"] = {
		edge = 1, thrift = 2, shred = 3, bladestorm = 4, breaker = 5, bladegain = 6, seekdmg = 7, seekslow = 8, hunters = 9, retmore = 10, retdmg = 11, boomerang = 12
	},
	["spiritblade/cleaving arc"] = {
		edge = 1, thrift = 2, sede = 3, bladestorm = 4, surgeburn = 5, stun = 6, widedmg = 7, wideslow = 8, sweep = 9, shockdmg = 10, shockshred = 11, thunderarc = 12
	},
	["spiritblade/consecrate"] = {
		thrift = 1, lengthen = 2, selfmend = 3, aegis = 4, rush = 5, bladegain = 6, lastmore = 7, lastholy = 8, halo = 9, radmore = 10, radmend = 11, sunblades = 12
	},
	["spiritblade/orbit guard"] = {
		thrift = 1, lengthen = 2, selfmend = 3, bladegain = 4, rush = 5, quickregen = 6, longmore = 7, longguard = 8, carousel = 9, heavymore = 10, heavylong = 11, bastion = 12
	},
	["spiritblade/piercing flurry"] = {
		edge = 1, thrift = 2, bladeboost = 3, bladestorm = 4, surgeburn = 5, slain = 6, flurrymore = 7, flurryslow = 8, thousandcuts = 9, finishmore = 10, finishhard = 11, executioner = 12
	},
	["spiritblade/shatter"] = {
		edge = 1, thrift = 2, shred = 3, bladestorm = 4, breaker = 5, bladekeep = 6, grandmore = 7, granddmg = 8, supernova = 9, mendmore = 10, mendheal = 11, rebirth = 12
	},
	["spiritblade/sheathe"] = {
		heal = 1, thrift = 2, purge = 3, aegis = 4, rush = 5, bladekeep = 6, deepmore = 7, deepheal = 8, resting = 9, quickheal = 10, quickpurge = 11, swiftreturn = 12
	},
	["spiritblade/spirit lance"] = {
		edge = 1, thrift = 2, shred = 3, bladestorm = 4, breaker = 5, stun = 6, lancelong = 7, lancedmg = 8, javelin = 9, heavymore = 10, heavyslow = 11, impale = 12
	},
	["spiritblade/spirit slash"] = {
		edge = 1, thrift = 2, bladeboost = 3, bladestorm = 4, breaker = 5, surgeburn = 6, echomore = 7, echohard = 8, resound = 9, burstmore = 10, burstshred = 11, bladeflood = 12
	},
	["spiritblade/spirit surge"] = {
		thrift = 1, lengthen = 2, selfmend = 3, surgeplus = 4, aegis = 5, bladegain = 6, surgelong = 7, surgedmg = 8, tide = 9, frenzymore = 10, frenzyrush = 11, whirlwind = 12
	},

	-- Hunter (data/lib/403-trees-hunter.lua)
	["hunter/blast trap"] = {
		edge = 1, thrift = 2, traplong = 3, trapmore = 4, trapmax = 5, markhunter = 6, bigmore = 7, bigdmg = 8, demolition = 9, chainmore = 10, chaindmg = 11, cascade = 12
	},
	["hunter/eagle eye"] = {
		lengthen = 1, thrift = 2, focusstart = 3, eagleamp = 4, aegis = 5, rush = 6, farmore = 7, faramp = 8, horizon = 9, keenmore = 10, keenlong = 11, falcon = 12
	},
	["hunter/fire trap"] = {
		edge = 1, thrift = 2, traplong = 3, trapmore = 4, trapslow = 5, trapmax = 6, blazemore = 7, blazedmg = 8, inferno = 9, pulsemore = 10, pulsedmg = 11, wildfire = 12
	},
	["hunter/frost trap"] = {
		edge = 1, salvage = 2, traplong = 3, trapmore = 4, markhunter = 5, trapmax = 6, frostmore = 7, frostdmg = 8, glacier = 9, brittlemore = 10, brittledmg = 11, shatter = 12
	},
	["hunter/hail of bolts"] = {
		edge = 1, thrift = 2, manahit = 3, focuspower = 4, packfury = 5, ambush = 6, widemore = 7, widedmg = 8, deluge = 9, barrmore = 10, barrslow = 11, endless = 12
	},
	["hunter/impaling shot"] = {
		edge = 1, thrift = 2, focusstart = 3, focuspower = 4, markhunter = 5, ambush = 6, impalelong = 7, impaledmg = 8, skewer = 9, deepmore = 10, deepslow = 11, nailed = 12
	},
	["hunter/kill shot"] = {
		edge = 1, thrift = 2, focusstart = 3, focuspower = 4, markhunter = 5, slain = 6, execmore = 7, execdmg = 8, deathsentence = 9, bountymore = 10, bountymend = 11, headhunter = 12
	},
	["hunter/lure trap"] = {
		thrift = 1, traplong = 2, petmend = 3, petaegis = 4, pethaste = 5, trapmax = 6, lurelong = 7, luremend = 8, siren = 9, armormore = 10, armorhaste = 11, bulwark = 12
	},
	["hunter/mark prey"] = {
		lengthen = 1, thrift = 2, focusstart = 3, markmax = 4, focusplus = 5, aegis = 6, longmore = 7, longpct = 8, eternal = 9, deepmore = 10, deeplong = 11, brand = 12
	},
	["hunter/pack tactics"] = {
		thrift = 1, lengthen = 2, petmend = 3, pethaste = 4, rush = 5, focusstart = 6, pactlong = 7, pactmend = 8, pride = 9, deepmore = 10, deepmend = 11, ironpack = 12
	},
	["hunter/pet heal"] = {
		heal = 1, thrift = 2, selfmend = 3, petaegis = 4, pethaste = 5, aegis = 6, greatmore = 7, greatheal = 8, revive = 9, sharemore = 10, shareheal = 11, kinship = 12
	},
	["hunter/pet skill 1"] = {
		edge = 1, thrift = 2, petmend = 3, markhunter = 4, packfury = 5, petaegis = 6, powermore = 7, powerslow = 8, alpha = 9, leechmore = 10, leechsede = 11, soulbond = 12
	},
	["hunter/pet skill 2"] = {
		edge = 1, thrift = 2, sede = 3, markhunter = 4, packfury = 5, pethaste = 6, powermore = 7, powerslow = 8, alpha = 9, echomore = 10, echodmg = 11, chorus = 12
	},
	["hunter/pet skill 3"] = {
		edge = 1, thrift = 2, manahit = 3, markhunter = 4, packfury = 5, hunger = 6, powermore = 7, powerslow = 8, alpha = 9, echomore = 10, echodmg = 11, chorus = 12
	},
	["hunter/poison trap"] = {
		edge = 1, salvage = 2, trapquick = 3, trapmore = 4, markhunter = 5, trapslow = 6, thickmore = 7, thickdmg = 8, miasma = 9, corrmore = 10, corrdmg = 11, acid = 12
	},
	["hunter/shock trap"] = {
		edge = 1, thrift = 2, salvage = 3, trapmore = 4, trapmax = 5, hunger = 6, webmore = 7, webdmg = 8, tangle = 9, forkmore = 10, forkdmg = 11, storm = 12
	},
	["hunter/snare trap"] = {
		edge = 1, thrift = 2, traplong = 3, trapmore = 4, trapmax = 5, trapstun = 6, widemore = 7, widedmg = 8, trawl = 9, barbmore = 10, barbdmg = 11, razor = 12
	},
	["hunter/spike trap"] = {
		edge = 1, thrift = 2, trapquick = 3, trapmore = 4, markhunter = 5, hunger = 6, deepmore = 7, deepslow = 8, impaler = 9, venommore = 10, venomdmg = 11, toxic = 12
	},
	["hunter/swift shot"] = {
		edge = 1, thrift = 2, markhit = 3, markhunter = 4, focusfire = 5, ambush = 6, twinmore = 7, twindmg = 8, volley = 9, markmore = 10, markfocus = 11, sights = 12
	},
	["hunter/tame"] = {
		thrift = 1, tamechance = 2, petmend = 3, tamechance2 = 4, aegis = 5, rush = 6, patmore = 7, patcare = 8, friend = 9, calmmore = 10, calmmend = 11, lullaby = 12
	},
	["hunter/wild bond"] = {
		thrift = 1, lengthen = 2, focusstart = 3, bondplus = 4, aegis = 5, petmend = 6, bondlong = 7, bonddmg = 8, primal = 9, savagemore = 10, savagemend = 11, feral = 12
	},

	-- Knight (data/lib/403-trees-knight.lua)
	["attack/whirlwind throw"] = {
		edge = 1, shred = 2, bleed = 3, provoke = 4, bastion = 5, bare = 6, bouncemore = 7, bounceheavy = 8, boomerang = 9, hamslow = 10, hamlong = 11, cripple = 12
	},
	["attack/brutal strike"] = {
		edge = 1, shred = 2, thrift = 3, provoke = 4, shielded = 5, slain = 6, execmore = 7, execheavy = 8, headsman = 9, sundermore = 10, gashmore = 11, rending = 12
	},
	["attack/groundshaker"] = {
		edge = 1, shred = 2, slow = 3, provoke = 4, bastion = 5, aegis = 6, tremormore = 7, tremorlong = 8, earthquake = 9, quakemore = 10, rumble = 11, cataclysm = 12
	},
	["attack/berserk"] = {
		edge = 1, shred = 2, thrift = 3, bastion = 4, provoke = 5, unbroken = 6, lustmore = 7, lustwide = 8, bloodbath = 9, rampfast = 10, rampthird = 11, rampendless = 12
	},
	["attack/fierce berserk"] = {
		edge = 1, shred = 2, thrift = 3, bastion = 4, provoke = 5, slain = 6, furymore = 7, furylong = 8, unstoppable = 9, roarmore = 10, roarlong = 11, command = 12
	},
	["healing/bruise bane"] = {
		edge = 1, thrift = 2, plate = 3, bastion = 4, shielded = 5, partymend = 6, windmore = 7, windlong = 8, windendless = 9, skinmore = 10, skinlong = 11, ironhide = 12
	},
	["healing/wound cleasing"] = {
		edge = 1, thrift = 2, plate = 3, aegis = 4, partymend = 5, cleanseparty = 6, rushmore = 7, cleansefull = 8, rushingblood = 9, willlong = 10, willmend = 11, unbreakable = 12
	},
	["healing/fair wound cleansing"] = {
		edge = 1, thrift = 2, plate = 3, bastion = 4, shielded = 5, regrow = 6, restmore = 7, restwarm = 8, resteternal = 9, cleansemend = 10, fellowship = 11, battlerite = 12
	},
	["healing/intense wound cleansing"] = {
		edge = 1, thrift = 2, plate = 3, aegis = 4, bastion = 5, partymend = 6, standmore = 7, defiant = 8, deathsdoor = 9, unyieldmore = 10, unyieldlong = 11, immortal = 12
	},
	["support/charge"] = {
		thrift = 1, fortify = 2, plate = 3, aegis = 4, taunt = 5, partyhaste = 6, shouldermore = 7, dazing = 8, trample = 9, rushlong = 10, rushguard = 11, relentless = 12
	},
	["support/protector"] = {
		thrift = 1, mend = 2, regrow = 3, taunt = 4, partyward = 5, partymend = 6, wallmore = 7, walllong = 8, unbreachable = 9, aegismore = 10, aegislong = 11, fountain = 12
	},
	["support/blood rage"] = {
		thrift = 1, mend = 2, plate = 3, taunt = 4, aegis = 5, rush = 6, heartmore = 7, heartbeat = 8, heartberserk = 9, frenzymore = 10, frenzyhide = 11, insatiable = 12
	},

	-- Paladin (data/lib/403-trees-paladin.lua)
	["attack/ethereal spear"] = {
		edge = 1, shred = 2, zeal = 3, fervorgain = 4, afterglow = 5, slain = 6, lancelong = 7, lanceheavy = 8, dawnlance = 9, execwide = 10, execcrush = 11, merciless = 12
	},
	["attack/divine missile"] = {
		edge = 1, shred = 2, thrift = 3, fervorpower = 4, fervorkeep = 5, stancesentinel = 6, missfast = 7, missthird = 8, missstorm = 9, markmore = 10, marklong = 11, verdict = 12
	},
	["attack/divine caldera"] = {
		edge = 1, shred = 2, slow = 3, fervorpower = 4, fervorkeep = 5, stancecrusader = 6, groundhot = 7, groundlong = 8, inferno = 9, shockmore = 10, shockstun = 11, tremor = 12
	},
	["attack/divine grenade"] = {
		edge = 1, shred = 2, thrift = 3, fervorpower = 4, fervorkeep = 5, crusade = 6, twinheavy = 7, twinfast = 8, twinfury = 9, flashlong = 10, flashheavy = 11, blindingdawn = 12
	},
	["attack/strong ethereal spear"] = {
		edge = 1, shred = 2, thrift = 3, fervorpower = 4, fervorkeep = 5, afterglow = 6, impalelong = 7, impaleheavy = 8, skewer = 9, huntmore = 10, huntlong = 11, huntverdict = 12
	},
	["paladin/radiant strike"] = {
		edge = 1, shred = 2, zeal = 3, fervorgain = 4, aspectwrath = 5, crusade = 6, twinfast = 7, twinthird = 8, barrage = 9, brandmore = 10, brandlong = 11, searing = 12
	},
	["paladin/sacred weapon"] = {
		thrift = 1, mend = 2, fervorgain = 3, aegis = 4, partymend = 5, rush = 6, blazemore = 7, blazefervor = 8, blazing = 9, sharewide = 10, sharestrong = 11, host = 12
	},
	["paladin/shield of dawn"] = {
		thrift = 1, mend = 2, fervorgain = 3, partyward = 4, partymend = 5, rush = 6, dawnlong = 7, dawnheal = 8, eternaldawn = 9, zealmore = 10, zealmend = 11, dawnfury = 12
	},
	["paladin/aura of devotion"] = {
		thrift = 1, mend = 2, fervorgain = 3, partyward = 4, partymend = 5, partyhaste = 6, auramore = 7, aurahealing = 8, boundless = 9, vengeful = 10, auralong = 11, crusadecall = 12
	},
	["paladin/wrath of heaven"] = {
		edge = 1, shred = 2, thrift = 3, fervorpower = 4, fervorkeep = 5, crusade = 6, echoheavy = 7, echofast = 8, judgmentstorm = 9, smitemore = 10, smitelong = 11, heavensverdict = 12
	},
	["paladin/avenging wrath"] = {
		thrift = 1, mend = 2, fervorgain = 3, aegis = 4, partyward = 5, rush = 6, wrathlong = 7, wrathheal = 8, endlesswrath = 9, healmore = 10, cleansing = 11, merciful = 12
	},
	["paladin/divine bulwark"] = {
		thrift = 1, mend = 2, fervorgain = 3, partyward = 4, partymend = 5, cleanse = 6, bulwarklong = 7, bulwarkheal = 8, eternalbulwark = 9, retwide = 10, retheavy = 11, retribution = 12
	},
}
