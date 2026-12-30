-- 「人は約1秒に1回しか判断できない」と仮定した遊び手で、難しさを測る
-- 見てから手が動くまで DELAY 秒、次の判断まで EVERY 秒。押す・傾けるのどちらか1つだけ行う
local C = require("../src/BootyConfig")
local L = require("../src/BootyLogic")
local DT = 1 / 60
local function lean(f) return math.sqrt(f.a * f.a + f.s * f.s) end
local LEVEL = "normal"
local function play(seed, skill, cpu, delay, every)
	math.randomseed(seed)
	local g = L.new(C, math.random)
	g:setLevel(LEVEL)
	g.phase, g.t, g.cpu = "fight", 0, { false, cpu }
	local log, nextAt, st = {}, 0.5, { seen = 0, dodged = 0, hit = 0, len = 0 }
	local passive = skill == "still"
	local clock = 0
	while g.phase == "fight" do
		clock += DT
		log[#log + 1] = { a = g.f[1].a, s = g.f[1].s, wind = g.f[2].wind >= 0, chance = g.f[1].chance > 0, off = g.f[1].off > 0 }
		if not passive and g.t >= nextAt then
			nextAt = g.t + every * (0.8 + 0.4 * math.random())
			local v = log[math.max(1, #log - math.floor(delay / DT))]
			local a, s, r = 0, 0, lean(v)
			if v.off then a = 1
			elseif r > 0.4 then
				if math.abs(v.a) > math.abs(v.s) then a = v.a > 0 and -1 or 1 else s = v.s > 0 and -1 or 1 end
			elseif v.wind and math.random() < skill then s = math.random() < 0.5 and 1 or -1 end
			g:steer(1, a, s)
			if a == 0 and s == 0 then g:input(1, "push", true) end
		end
		for _, e in g:step(DT) do
			if e.name == "wind" and e.side == 2 then st.seen += 1 end
			if e.name == "dodge" and e.side == 1 then st.dodged += 1 end
			if (e.name == "hit" or e.name == "crush" or e.name == "counter") and e.side == 2 then st.hit += 1 end
		end
	end
	st.len, st.win, st.reason = clock, g.winner == 1, g.reason
	return st
end
local function sum(label, skill, cpu, delay, every)
	local n, w, d, h, len, slip = 600, 0, 0, 0, 0, 0
	for i = 1, n do
		local r = play(i, skill, cpu, delay, every)
		w += r.win and 1 or 0; d += r.dodged; h += r.hit; len += r.len; slip += (not r.win and r.reason == "slip") and 1 or 0
	end
	print(string.format("%-34s win %3.0f%%  dodge %3.0f%%  length %4.1fs  own slip %2.0f%%", label, w / n * 100, d / math.max(1, d + h) * 100, len / n, slip / n * 100))
	return w / n, d / math.max(1, d + h), len / n
end
local ALL = {}
for _, id in C.LEVEL_ORDER do
	LEVEL = id
	print("-- " .. id .. string.format("  push visible %.1fs", C.WINDUP / (C.LEVELS[id].set.PACE or C.PACE)))
	ALL[id] = { good = { sum("1.0s decisions, watches opponent", 0.9, true, 0.4, 1.0) }, casual = { sum("1.0s decisions, often misses", 0.4, true, 0.5, 1.0) },
		fast = { sum("0.5s decisions, watches opponent", 0.9, true, 0.3, 0.5) }, still = { sum("does nothing", "still", true, 0, 1) } }
end
local R = ALL.normal
assert(C.WINDUP / C.PACE >= 1.1, "the push must be visible for more than a second")
assert(C.PHANTOM_TIME / C.PACE >= 1 and C.WHIFF_TIME / C.PACE >= 2, "openings must last a second or more")
assert(R.good[1] > 0.42 and R.good[1] < 0.65, "one decision a second should be an even match")
assert(R.casual[1] > R.still[1] and R.good[1] > R.casual[1] and R.fast[1] > R.good[1], "playing beats standing still, skill pays")
assert(R.good[2] > 0.5, "most seen pushes can be dodged")
for _, who in { "good", "casual", "fast" } do assert(ALL.easy[who][1] > R[who][1] and R[who][1] > ALL.hard[who][1], "levels must be in order for " .. who) end
assert(ALL.easy.good[1] > 0.7 and ALL.easy.casual[1] > 0.5, "easy must be easy")
print("PASS human")
