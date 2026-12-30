local C = require("../src/BootyConfig")
C.PACE = 1 -- ルールの確認は、もとの速さの秒数で行う（人が間に合うかは human_test）
local L = require("../src/BootyLogic")
local n = 0
local function check(c, m) n += 1; assert(c, m) end
local function rng(seed) local s = seed; return function() s = (s * 16807) % 2147483647; return s / 2147483647 end end
local DT = 1 / 60
local function run(m, sec, seen) for _ = 1, math.ceil(sec / DT - 1e-6) do for _, e in m:step(DT) do if seen then seen[e.name] = (seen[e.name] or 0) + 1; seen["last_" .. e.name] = e end end end end
local function untilPhase(m, p, lim, seen) local t = 0; while m.phase ~= p do run(m, DT, seen); t += DT; assert(t < lim, "timeout waiting " .. p .. " in " .. m.phase) end return t end
local function R(f) return math.sqrt(f.a * f.a + f.s * f.s) end
local function fight(seed, cpu) local q = L.new(C, rng(seed or 2)); q.phase = "fight"; q.t = 0; if cpu then q.cpu = cpu end return q end
local function peak(q, i, sec) local m = 0; for _ = 1, sec * 60 do run(q, DT); if q.phase ~= "fight" then return 1 end m = math.max(m, R(q.f[i])) end return m end
local function steady(g, i) i = i or 1; local f = g.f[i]; g:steer(i, math.abs(f.a) > 0.35 and -f.a or 0, math.abs(f.s) > 0.35 and -f.s or 0) end
-- music climbs without a jump from the handshake to the call, peaks there, and holds through the fight
local function climb(seed, from, m, stop)
	local bpm, start, last, log = from, from, m.phase, {}
	while true do
		m:step(DT)
		if m.phase ~= last then log[#log + 1] = string.format("%s %.0f", last, bpm); last, start = m.phase, bpm end
		local b = C.tempo(m.phase, m.t, start)
		check(m.phase == "result" or b >= bpm - 1e-6, "tempo must not drop before the call")
		check(m.phase == "fight" or math.abs(b - bpm) < 1.5, "tempo must not jump")
		bpm = b
		if m.phase == stop then return bpm, table.concat(log, " > ") end
	end
end
for seed = 1, 20 do
	local g = L.new(C, rng(seed)); local top, log = climb(seed, C.TEMPO_CALM, g, "fight"); check(top == C.TEMPO_FIGHT, "peak at the call")
	if seed < 3 then print("tempo: " .. log .. " > fight " .. top) end
	check(C.tempo("fight", 30, top) == top, "steady in the fight")
end
-- handshake
local m = L.new(C, rng(1)); check(math.abs(untilPhase(m, "shaking", 6) - 5) < 0.1, "auto shake")
m = L.new(C, rng(1)); m:input(1, "action", true); run(m, 1); check(m.phase == "shake", "one press must wait"); m:input(2, "action", true); check(untilPhase(m, "shaking", 1) < 0.1, "both pressed")
-- false start wobbles you once, does not knock you off by itself
untilPhase(m, "ready", 5); m:input(1, "push", true); m:input(1, "push", true); untilPhase(m, "fight", 4); local fs = peak(m, 1, 1); check(fs > 0.2 and fs < 0.75, "false start " .. fs)
-- one clean push: wobbles but does not win
local q = fight(); q:input(1, "push", true); run(q, C.WINDUP); local hit = peak(q, 2, 1.5); check(hit > 0.35 and hit < 0.7, "single hit " .. hit)
-- second push while the opponent is still tipped away does not reach; mashing does not auto win
-- the heart of the game: dodge -> attacker staggers -> quick push back topples him
local function duel(dir, wait) local seen = {}; local w = fight(); w:input(1, "push", true); run(w, 0.2, seen); w:input(2, dir, true); run(w, C.WINDUP - 0.19, seen); w:input(2, dir, false)
	check(seen.dodge == 1 and w.f[1].off > 0, "dodge " .. dir)
	if wait then for _ = 1, math.floor(wait / DT) do steady(w, 2); run(w, DT, seen) end w:input(2, "push", true); for _ = 1, 30 do run(w, DT, seen) end end
	for _ = 1, 150 do if not wait then steady(w, 2) end run(w, DT, seen) end return w, seen end
for _, d in { "up", "down", "left" } do check(duel(d).phase == "fight", "a miss alone is not a loss " .. d) end
do local w, e = duel("left", 0.2); check(e.crush == 1 and w.winner == 2, "pull back then push topples") end
do local w, e = duel("left", 1.1); check(not e.crush, "too late: no crush") end
local win = {}; for k = 0, 30 do local w, e = duel("left", k * DT * 2); if e.crush then win[1] = win[1] or k * DT * 2; win[2] = k * DT * 2 end end
do local g = fight(); g.f[1].a, g.f[1].off = -0.4, 0.8; g.f[1].s = 0; local f = {}; g:finish(2, "ringout"); check(math.abs(g.fall.s) > 0.9, "falls beside the winner") end
-- reaction margin: how late can a dodge start and still work?
local late = {}; for _, d in { "up", "left" } do for w = 0, 25 do local g = fight(); local s = {}; g:input(1, "push", true); run(g, w * DT, s); g:input(2, d, true); run(g, C.WINDUP + 0.02 - w * DT, s); if s.dodge then late[d] = w * DT end end end
-- holding a lean too long tips you over; short lean is safe
q = fight(); q:input(1, "up", true); local tip = untilPhase(q, "result", 6); check(tip > 0.5 and tip < 3, "hold lean " .. tip)
q = fight(); q:input(1, "up", true); run(q, 0.3); q:input(1, "up", false); check(peak(q, 1, 1.5) < 0.72, "short lean safe")
-- symmetric s frames: both leaning to the same place still meet
q = fight(); q:input(1, "up", true); q:input(2, "down", true); run(q, 0.25); local s = {}; q:input(1, "push", true); q:input(1, "up", false); q:input(2, "down", false); run(q, C.WINDUP + 0.01, s); check(s.hit == 1, "same side meets")
-- bigger dodge = harder to hit, but you may fall by yourself (no steering back)
local size = {}
for _, hold in { 0.05, 0.2, 0.4, 0.6, 0.8 } do local hits, falls = 0, 0
	for i = 1, 400 do local r = rng(i * 53); local g, e = fight(i * 17), {}; local start = r() * 0.35; local dir = ({ "up", "down", "left" })[1 + math.floor(r() * 2.999)]
		g:input(1, "push", true); local t = 0
		while t < 2.5 and g.phase == "fight" do if t >= start and t < start + hold then g:input(2, dir, true) else g:input(2, dir, false) end run(g, DT, e); t += DT end
		if e.hit then hits += 1 elseif g.winner == 1 then falls += 1 end end
	table.insert(size, { hold, hits / 4, falls / 4 }); print(("dodge held %.2fs: hit %3.0f%%  fell alone %3.0f%%"):format(hold, hits / 4, falls / 4)) end
check(size[1][2] > size[2][2] and size[2][2] >= size[3][2], "bigger dodge is hit less"); check(size[1][3] == 0 and size[5][3] > size[4][3] and size[4][3] >= size[3][3] and size[5][3] > 25, "bigger dodge falls more")
-- how far you slide the pad changes how far you lean
do local top = {}; for _, amt in { 0.35, 0.7, 1 } do local g = fight(); g:input(1, "up", true, amt); local m = 0; for _ = 1, 15 do run(g, DT); m = math.max(m, R(g.f[1])) end table.insert(top, m) end
	print(("lean after 0.25s: light %.2f  half %.2f  full %.2f"):format(top[1], top[2], top[3])); check(top[1] < top[2] and top[2] < top[3] and top[1] < C.HIT_WIDTH and top[3] > C.HIT_WIDTH, "analog lean") end
-- feint
q = fight(); s = {}; q:input(1, "push", true); run(q, 0.1, s); q:input(1, "left", true); run(q, 0.1, s); q:input(1, "left", false); run(q, 0.5, s); check(s.feint == 1 and not s.hit and not s.dodge, "feint")
-- result, rounds, goodgame, rematch, timeout
q = fight(); q.f[1].a = 1.2; run(q, 0.1); check(q.winner == 2 and q.reason == "ringout", "pushed off"); untilPhase(q, "turn", 5); check(q.round == 2 and R(q.f[1]) == 0, "round 2")
q.phase = "fight"; q.f[1].a = 1.2; run(q, 0.1); untilPhase(q, "goodgame", 5); untilPhase(q, "rematch", 5); q:input(1, "push", true); q:input(2, "action", true); run(q, 0.1); check(q.phase == "turn" and q.wins[2] == 0, "rematch")
q = fight(); q.phase = "rematch"; q.t = 0; check(math.abs(untilPhase(q, "over", 11) - 10) < 0.1, "rematch timeout")
q = fight(); q:input(3, "push", true); q:input(1, "x", true); q:input(1, nil, nil)
-- CPU mirror
local w, time, N, by = { 0, 0 }, 0, 400, {}
for i = 1, N do local g = fight(i * 7919, { true, true }); time += untilPhase(g, "result", 60); w[g.winner] += 1; by[g.reason] = (by[g.reason] or 0) + 1 end
check(w[1] / N > 0.4 and w[1] / N < 0.6, "fair " .. w[1])
print(("OK %d checks | hit %.2f falseStart %.2f holdTip %.2fs latest dodge up %.2f left %.2f"):format(n, hit, fs, tip, late.up or -1, late.left or -1))
print(("push-back window %.2f-%.2fs after the dodge"):format(win[1] or -1, win[2] or -1))
print(("CPU mirror: %d-%d avg %.1fs pushed %d slipped %d time %d"):format(w[1], w[2], time / N, by.ringout or 0, by.slip or 0, by.time or 0))
-- play styles vs CPU. bot(g, r, see) runs every frame
local function versus(name, bot) local win, d = 0, 0; for i = 1, 300 do local g, r, mem = fight(i * 31, { false, true }), rng(i * 77), {}; while g.phase == "fight" do bot(g, r, mem); run(g, DT); d += DT end if g.winner == 1 then win += 1 end end print(("%-28s wins %3d%%  avg %.1fs"):format(name, win / 3, d / 300)); return win / 300 end
versus("idle", function() end)
local mash = versus("mash push", function(g) g:input(1, "push", true) end)
local ms = versus("mash + steady", function(g) steady(g); g:input(1, "push", true) end)
local function react(g, r, k) local o = g.f[2]; if o.wind >= 0.15 and not k.seen then k.seen = true; k.d = r() < 0.6 and 0.25 or 0; k.s = r() < 0.5 and 1 or -1 elseif o.wind < 0 then k.seen = false end k.d = (k.d or 0) - DT; if k.d > 0 then g:steer(1, 0, k.s) else steady(g) end end
versus("dodge only", react)
local smart = versus("dodge, then push", function(g, r, k) react(g, r, k); k.p = (k.p or 0.5) - DT; local o = g.f[2]; if k.p <= 0 and k.d <= 0 and R(g.f[1]) < 0.3 and o.a < 0.25 and math.abs(o.s + g.f[1].s) < 0.2 then g:input(1, "push", true); k.p = 0.7 + r() * 0.5 end end)
-- human-like: sees the world 0.25s late
local function late(push) return function(g, r, k)
	k.q = k.q or {}; local f, o = g.f[1], g.f[2]
	table.insert(k.q, { f.a, f.s, o.wind, o.a, o.s, f.chance }); if #k.q < 16 then return end
	local v = table.remove(k.q, 1); k.d = (k.d or 0) - DT; k.p = (k.p or 0.8) - DT
	if v[3] >= 0.02 and not k.seen then k.seen = true; if r() < 0.6 then k.d = 0.22; k.s = r() < 0.5 and 1 or -1 end elseif v[3] < 0 then k.seen = false end
	if k.d > 0 then if push == "back" then g:steer(1, 1, 0) else g:steer(1, 0, k.s) end else g:steer(1, math.abs(v[1]) > 0.4 and -v[1] or 0, math.abs(v[2]) > 0.4 and -v[2] or 0) end
	if push == "back" and v[6] > 0 and math.abs(f.s) < 0.25 then g:input(1, "push", true) end
	if push == "mash" or (push == "pick" and k.p <= 0 and k.d <= 0 and math.abs(v[4]) < 0.2 and math.abs(v[2] + v[5]) < 0.2) then g:input(1, "push", true); k.p = 0.6 + r() * 0.8 end
end end
local hm, hp = versus("human, mashing", late("mash")), versus("human, picking moments", late("pick"))
versus("human, only dodging", late("none"))
local hb = versus("human, pull back + push", late("back"))
check(mash < 0.3, "blind mashing must lose"); check(hp > hm, "timing must beat mashing"); check(hb > hp and hb > 0.5 and hb < 0.92, "pull back + push is the best plan " .. hb)
print("PASS", n)
