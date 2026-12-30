local C = require("../src/BootyConfig")
C.PACE = 1 -- ルールの確認は、もとの速さの秒数で行う（人が間に合うかは human_test）
local L = require("../src/BootyLogic")
local S = require("../src/BootyShop")
local n = 0
local function check(c, m) n += 1; assert(c, m) end
local DT = 1 / 60
local function rng(seed) local s = seed; return function() s = (s * 16807) % 2147483647; return s / 2147483647 end end
local function fight(seed, moves) local q = L.new(C, rng(seed or 2)); q.phase, q.t, q.moves = "fight", 0, moves or {}; q.events = {}; return q end
local function run(m, sec, seen) for _ = 1, math.ceil(sec / DT - 1e-6) do for _, e in m:step(DT) do if seen then seen[#seen + 1] = e.name .. (type(e.value) == "string" and ":" .. e.value or ""); seen[e.name] = (seen[e.name] or 0) + 1 end end end end
local function R(f) return math.sqrt(f.a * f.a + f.s * f.s) end
-- メダルとお店
local p = S.clean(nil); check(p.medals == 0 and p.battles == 0 and not p.move, "new player")
local w = S.award(p, true, true); check(w.medals == 1 and p.medals == 1 and p.battles == 1, "cpu prize")
S.award(p, false, false); check(p.medals == 1 and p.battles == 2, "a loss still counts as a battle")
check(p.points == 2 and not S.act(p, "learn", "steady") and p.points == 2, "not enough points")
w = S.award(p, true, false); check(w.medals == 2 and w.ready == "steady" and not p.move and p.medals == 3 and p.points == 3, "third battle is enough for STEADY")
check(S.act(p, "learn", "steady") and p.points == 0 and p.moves.steady and p.move == "steady" and p.medals == 3, "trade points and equip"); check(not S.act(p, "learn", "steady") and not S.act(p, "learn", "x") and p.points == 0, "no double trade")
check(not S.act(p, "buy", "crown") and p.medals == 3, "cannot afford"); check(S.act(p, "buy", "headband") and p.medals == 1 and p.wear.head == "headband", "buy and wear")
check(not S.act(p, "buy", "headband") and p.medals == 1, "no double charge"); check(not S.act(p, "wear", "crown") and not S.act(p, "buy", "x") and not S.act(p, "sell", "headband") and not S.act(p, "move", "sweep"), "cannot cheat")
S.act(p, "wear", "headband"); check(not p.wear.head, "take off"); S.act(p, "move", "steady"); check(not p.move, "unequip move")
local bad = S.clean({ medals = 0 / 0, battles = -5, items = { crown = "yes", hands = true, zzz = true }, wear = { head = "crown", hands = "hands" }, move = "sweep" })
check(bad.points == 0 and next(bad.moves) == nil and bad.medals == 0 and bad.battles == 0 and not bad.items.crown and not bad.wear.head and bad.wear.hands == "hands" and not bad.move and not bad.items.zzz, "broken data is dropped")
local again = S.clean(p); check(again.medals == p.medals and again.battles == 3 and again.items.headband and again.moves.steady and again.points == 0, "save and load")
-- 好きな順に選べて、全部そろうのはどの順でも15試合。負け続けても同じだけたまる
for _, order in { { "steady", "sweep", "phantom" }, { "phantom", "sweep", "steady" }, { "sweep", "steady", "phantom" } } do
	local q, i = S.clean(nil), 1
	for b = 1, 15 do S.award(q, false, false); if order[i] and S.act(q, "learn", order[i]) then i += 1 end; q = S.clean(q) end
	check(i == 4 and q.points == 0 and q.medals == 0 and q.battles == 15, "any order takes 15 battles")
end
-- 前の版の記録の引き継ぎ: 覚えた技は残り、2回読んでも変わらない
for b, want in { [0] = { 0 }, [2] = { 2 }, [3] = { 0, "steady" }, [7] = { 4, "steady" }, [8] = { 0, "steady", "phantom" }, [14] = { 4, "steady", "phantom" }, [15] = { 0, "steady", "phantom", "sweep" }, [20] = { 5, "steady", "phantom", "sweep" } } do
	local q = S.clean({ battles = b, medals = 4, move = want[2] }); local k = 0; for _ in q.moves do k += 1 end
	check(q.points == want[1] and k == #want - 1 and q.move == want[2] and q.medals == 4, "carry over " .. b); for i = 2, #want do check(q.moves[want[i]], "keeps " .. want[i]) end
	local r = S.clean(q); check(r.points == q.points and r.move == q.move, "carry over only once")
end
check(S.clean({ battles = 2, points = 99, moves = {} }).points == 2, "points never exceed battles")
-- ギャンブル性がないこと: 枚数はいつも同じ、負けても減らない、勝手に減らない
for _ = 1, 200 do local q = S.clean(nil); check(S.award(q, true, false).medals == 2 and S.award(q, true, true).medals == 1 and S.award(q, false, false).medals == 0 and q.medals == 3, "fixed medals") end
-- 必殺技
local g = fight(3); g:input(1, "special", true); check(g.f[1].special, "nothing without a learned move")
g = fight(3, { "steady" }); g.f[1].a, g.f[1].va = 0.85, 1; g:input(1, "special", true); run(g, 1); check(g.phase == "fight" and R(g.f[1]) < 0.4, "steady saves you")
g.f[1].a = 0.85; g:input(1, "special", true); run(g, 1.5); check(g.phase == "result", "only once a round")
local e = {}; g = fight(5, { "phantom" }); g:input(1, "special", true); run(g, 0.1, e); check(e[1] == "wind" and #e == 1, "a fake looks like a real push"); run(g, C.WINDUP, e); check(e["special"] == 1 and not e.hit and not e.dodge and g.f[1].chance > 0, "phantom"); g:input(1, "push", true); check(g.f[1].aim == C.QUICK, "fast push after a fake")
local function sweep(dir, move) local e = {}; local g = fight(7, { move }); g:input(1, move and "special" or "push", true); local wind = g.f[1].aim; run(g, wind - 0.22, e); if dir then g:input(2, dir, true) end run(g, 0.24, e); return e end
check(sweep("up").dodge == 1 and sweep("up", "sweep").hit == 1 and sweep("down", "sweep").hit == 1, "sweep beats side dodges"); check(sweep("left", "sweep").dodge == 1, "pulling back beats sweep")
-- 公平さ: 同じ腕前どうしで、技を持つ側が勝ちすぎないこと
local function player(side) return function(g, r, k)
	k.q = k.q or {}; local f, o = g.f[side], g.f[3 - side]
	table.insert(k.q, { f.a, f.s, o.wind, o.a, o.s, f.chance, o.kind }); if #k.q < 16 then return end
	local v = table.remove(k.q, 1); k.d, k.p = (k.d or 0) - DT, (k.p or 0.8) - DT
	if v[3] >= 0.02 and not k.seen then k.seen = true; if r() < 0.6 then k.d = 0.22; k.a = (v[7] == "sweep" or r() < 0.5) and 1 or 0; k.s = r() < 0.5 and 1 or -1 end elseif v[3] < 0 then k.seen = false end
	if k.d > 0 then g:steer(side, k.a, k.a == 1 and 0 or k.s) else g:steer(side, math.abs(v[1]) > 0.4 and -v[1] or 0, math.abs(v[2]) > 0.4 and -v[2] or 0) end
	local move = g.moves[side]
	if move == "steady" and math.sqrt(v[1] ^ 2 + v[2] ^ 2) > 0.75 then g:input(side, "special", true) end
	if v[6] > 0 and math.abs(f.s) < 0.25 then g:input(side, "push", true) end
	if k.p <= 0 and k.d <= 0 and math.abs(v[4]) < 0.2 and math.abs(v[2] + v[5]) < 0.2 then
		g:input(side, (move == "phantom" or move == "sweep") and f.special and r() < 0.5 and "special" or "push", true); k.p = 0.6 + r() * 0.8 end
end end
for _, move in { "none", "steady", "phantom", "sweep" } do local win, N = 0, 500
	for i = 1, N do local s = i % 2 + 1; local g, r, a, b = fight(i * 31, { [s] = move ~= "none" and move or nil }), rng(i * 77), {}, {}; while g.phase == "fight" do player(1)(g, r, a); player(2)(g, r, b); run(g, DT) end if g.winner == s then win += 1 end end
	print(("%-8s wins %.0f%% against the same skill without it"):format(move, 100 * win / N)); check(win / N > 0.42 and win / N < 0.66, "balance of " .. move) end
-- CPU level: kept in the save, bad values fall back, same rewards
do local q = S.clean({ level = "hard" }); check(q.level == "hard" and S.clean({}).level == "normal" and S.clean({ level = "x" }).level == "normal" and S.clean({ level = 3 }).level == "normal", "saved level")
	check(S.act(q, "level", "easy") and q.level == "easy" and not S.act(q, "level", "easy") and not S.act(q, "level", "god") and q.level == "easy", "choose level"); check(S.clean(q).level == "easy", "level survives a save")
	local g = L.new(C, math.random); g:setLevel("easy"); local e = g.C.PACE; g:setLevel("hard"); local h = g.C.PACE; g:setLevel("nope"); check(e < C.PACE and h > e and g.level == "normal" and g.C.PACE == C.PACE and g.C.HIT == C.HIT, "levels do not leak") end
print("PASS", n)
