-- Paladin DPS simulator (level 100): greedy rotation, 180 s, spells + basic attack, 1 and 5 enemies (all in range, AoE hits all 5)
local cfg = {
  level=100, skill=90, attack=45, playerDamage=1.3, vocMult=1.0, stance="crusader",
  fervorPer={missile=0.30, strong=0.30, caldera=0.20, grenade=0.15, wrath=0.35},
  aspect="none", sacred=true,
}
local function run(cfg, enemies)
  local P = cfg.skill + cfg.attack
  local lvl5 = cfg.level/5
  local dm = (cfg.stance=="crusader" and 1.10 or 1) * (cfg.aspect=="wrath" and 1.10 or 1)
  local function spellMult() return dm * cfg.playerDamage * cfg.vocMult end
  local mean = function(a,b) return lvl5 + P*(a+b)/2 end
  local T, t, fervor, lastHit = 180, 0, 0, -99
  local cd = {}
  local total, mana = 0, 0
  local nextBasic, nextGcd = 0, 0
  local fp = cfg.fervorPer
  local function ready(n) return (cd[n] or 0) <= t end
  local function setcd(n,s) cd[n]=t+s end
  -- basic attack damage per hit: weapon formula + base damage(crusader 8%) + sacred on-hit holy (15%+level/25 [+6 wrath]) + holy amp from fervor
  local function basic()
    local hit = cfg.attack*(cfg.skill+5.8)/25 + (cfg.level-1)/10
    if cfg.stance=="crusader" then hit = hit*1.08 end
    local onhit = (cfg.sacred and (15 + math.floor(cfg.level/25)) or 0) + (cfg.aspect=="wrath" and 6 or 0)
    local amp = 1 + (fervor*2 + (cfg.aspect=="wrath" and 10 or 0))/100
    return hit + hit*onhit/100*amp
  end
  while t < T do
    if t >= nextBasic then
      total = total + basic()
      fervor = math.min(5, fervor+1); nextBasic = nextBasic + 2.0
    end
    if t >= nextGcd then
      local choice
      local function dmg(a,b,per,tg) return mean(a,b)*(1+fervor*per)*spellMult()*tg end
      local opts = {}
      if ready("wrath") and fervor>=3 then opts[#opts+1]={"wrath", dmg(1.6,2.4,fp.wrath,enemies), 300, 25, 2} end
      if ready("grenade") then opts[#opts+1]={"grenade", dmg(1.2,1.9,fp.grenade,enemies), 160, 20, 2} end
      if ready("strong") then opts[#opts+1]={"strong", dmg(0.6,1.8,fp.strong,1), 55, 8, 2} end
      if ready("caldera") then opts[#opts+1]={"caldera", dmg(0.8,1.3,fp.caldera,enemies), 160, 8, 2} end
      if ready("missile") then opts[#opts+1]={"missile", dmg(0.6,1.0,fp.missile,1), 40, 3, 2} end
      opts[#opts+1]={"radiant", dmg(0.7,1.1,0,1), 15, 2, 2, 2}
      table.sort(opts,function(x,y) return x[2]>y[2] end)
      local o = opts[1]
      total = total + o[2]; mana = mana + o[3]
      if o[1]=="radiant" then fervor = math.min(5, fervor+2) else fervor = 0 end
      setcd(o[1], o[4]); nextGcd = t + 2.0
    end
    t = t + 0.1
  end
  return total/T, mana/T
end
local function report(name, c)
  local d1,m1 = run(c,1); local d5,m5 = run(c,5)
  print(string.format("%-34s 1 alvo %4.0f DPS | 5 alvos %4.0f DPS | mana %.1f/s", name, d1, d5, m1))
end
local function with(t) local c={} for k,v in pairs(cfg) do c[k]=v end for k,v in pairs(t) do c[k]=v end return c end
for _,v in ipairs{1.0,1.1,1.2} do
  report("x"..v.." Crusader", with{vocMult=v})
  report("x"..v.." Crusader + Wrath", with{vocMult=v, aspect="wrath"})
  report("x"..v.." Guardian", with{vocMult=v, stance="guardian"})
end
report("x1.1 nivel 50", with{vocMult=1.1, level=50, skill=60, attack=35})
report("x1.1 nivel 200", with{vocMult=1.1, level=200, skill=130, attack=70})
