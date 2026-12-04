-- Bind Blade: you call back one spirit blade at once (up to your maximum). A missing blade also comes back by itself every 8 seconds.
function onCastSpell(cid, var)
	local before = Spiritblade.blades(cid)
	if(before >= Spiritblade.maxBlades(cid)) then
		return Spiritblade.cancel(cid, "All your blades are with you.")
	end

	Spiritblade.setBlades(cid, before + 1)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	Spiritblade.showBlades(cid)
	return true
end
