-- Spectral Legion: the ultimate. For 10 seconds you have 3 extra spirit blades (the Soulsworn 5), with all the rules of the others. When it ends the extra blades go away.
function onCastSpell(cid, var)
	local st = Spiritblade.state(cid)
	st.legionUntil = os.time() + 10
	local extra = Spiritblade.promoted(cid) and Spiritblade.promotedLegionBlades or Spiritblade.legionBlades
	Spiritblade.setBlades(cid, Spiritblade.blades(cid) + extra)
	Spiritblade.timed(cid, "Spectral Legion", 10, "Extra spirit blades for 10 seconds.")
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)
	Spiritblade.showBlades(cid)
	return true
end
