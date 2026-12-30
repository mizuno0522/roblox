-- ReplicatedStorage/BootyLogic (ModuleScript)
-- 試合の進行とバランスの計算。Roblox の機能を使わない純粋な Lua なので、単体でテストできます。
-- 進行: shake → shaking → turn → ready → fight → result → (turn … | goodgame → rematch → over)

local Logic = {}
Logic.__index = Logic

-- 傾き (a, s): a は相手から離れる向きが +、s は本人の画面で上（奥）が +。
-- 2人は画面を180度回して見ているので、同じ場所にいるとき s は互いに逆の符号になる。
local LEANS = { up = true, down = true, left = true, right = true }

local function newFighter()
	return { a = 0, s = 0, va = 0, vs = 0, wind = -1, cool = 0, hold = {}, save = {}, amount = 1, snap = 0, off = 0, chance = 0, strain = 0, early = false, n = 0, special = true, kind = nil }
end

function Logic.new(C, random)
	local self = setmetatable({ C = C, random = random or math.random, events = {} }, Logic)
	self.wins = { 0, 0 }
	self.round = 1
	self.ok = { false, false }
	self.cpu = { false, false }
	self.moves = {} -- 覚えた必殺技（BootyShop の id）
	self.ai = { { t = 0, dodge = 0, look = 0 }, { t = 0, dodge = 0, look = 0 } }
	self:setLevel("normal")
	self:resetRound()
	self:setPhase("shake")
	return self
end

-- CPU戦の難しさ。選んだ段階で変わる数値だけを、もとの設定に重ねる。人どうしの試合は、いつも normal
function Logic:setLevel(id)
	local base = self.base or self.C
	self.base, self.level = base, base.LEVELS[id] and id or "normal"
	self.C = setmetatable({}, { __index = function(_, k)
		local v = base.LEVELS[self.level].set[k]
		if v == nil then
			v = base[k]
		end
		return v
	end })
end

function Logic:emit(name, side, value)
	table.insert(self.events, { name = name, side = side, value = value })
end

function Logic:setPhase(p)
	self.phase, self.t = p, 0
	self.ok = { false, false }
	self:emit("phase", nil, p)
end

function Logic:resetRound()
	self.f = { newFighter(), newFighter() }
	self.fall = nil
	self.readyTime = self.C.READY_MIN + (self.C.READY_MAX - self.C.READY_MIN) * self.random()
	self.winner, self.reason = nil, nil
end

-- button: "push" | "up" | "down" | "left"（相手から離れる）| "right"（相手に寄る）| "action"
-- amount: 傾ける強さ 0.35〜1（パッドの中心からの距離。キーは常に1）
function Logic:input(side, button, down, amount)
	local C, p = self.C, self.phase
	if side ~= 1 and side ~= 2 then
		return
	end
	local f = self.f[side]
	if LEANS[button] then
		f.amount = amount or 1
		if down and not f.hold[button] and p == "fight" then
			local key, dir = "s", (button == "up" or button == "left") and 1 or -1
			if button == "left" or button == "right" then
				key = "a"
			end
			-- 傾きと反対の矢印は「立て直し」。まっすぐに戻ったところで自動的に止まる
			f.save[key] = f[key] * dir < -0.2 and dir or nil
			if not f.save[key] and f.snap <= 0 then
				f.snap = C.SNAP_WAIT
				f["v" .. key] = f["v" .. key] + dir * C.SNAP * f.amount
			end
		end
		f.hold[button] = down and true or nil
		-- 予備動作の間に離れる向きへ引くと、押すふり（フェイント）になる
		if p == "fight" and button == "left" and down and f.wind >= 0 then
			f.wind, f.cool = -1, 0.2
			self:emit("feint", side)
		end
	elseif p == "shake" or p == "rematch" then
		if down and (button == "action" or button == "push") and not self.ok[side] then
			self.ok[side] = true
			self:emit("ok", side)
		end
	elseif button == "push" and down then
		if p == "ready" and not f.early then
			f.early = true -- フライングは1回だけ罰
			self:emit("early", side)
		elseif p == "fight" and f.wind < 0 and f.cool <= 0 then
			-- かわした直後だけ、すばやく押し返せる
			f.wind, f.aim, f.kind = 0, f.chance > 0 and C.QUICK or C.WINDUP, nil
			f.chance = 0
			self:emit("wind", side)
		end
	elseif button == "special" and down and p == "fight" then
		self:special(side)
	end
end

-- 必殺技。どれも力ではなく、使うタイミングで効く。1本に1回だけ
function Logic:special(side)
	local C, f, move = self.C, self.f[side], self.moves[side]
	if not move or not f.special then
		return
	end
	if move == "steady" then -- 倒れかけた体を、ぐっと起こす
		f.a, f.s, f.va, f.vs = f.a * C.STEADY_KEEP, f.s * C.STEADY_KEEP, 0, 0
		f.off, f.wind, f.save = 0, -1, {}
		f.special = false
		self:emit("special", side, "steady")
	elseif f.wind < 0 and f.cool <= 0 then
		if move == "phantom" then -- 相手には、ふつうの押しと同じに見える
			f.wind, f.aim, f.kind, f.chance, f.special = 0, C.WINDUP, "phantom", 0, false
			self:emit("wind", side)
		elseif move == "sweep" then
			f.wind, f.aim, f.kind, f.chance, f.special = 0, C.WINDUP * C.SWEEP_WIND, "sweep", 0, false
			self:emit("special", side, "sweep")
		end
	end
end

-- 今押したら当たる位置にいるか。横のずれと、2人のすき間で決まる
function Logic.inReach(C, f, o, wide)
	return math.abs(o.s + f.s) < C.HIT_WIDTH * (wide or 1) and o.a + f.a < C.HIT_REACH
end

function Logic:strike(side)
	local C, f, o = self.C, self.f[side], self.f[3 - side]
	local kind = f.kind
	f.wind, f.cool, f.kind = -1, C.COOLDOWN, nil
	if kind == "phantom" then -- 押さずに、相手が動いたすきを待つ
		f.cool, f.chance = 0, C.PHANTOM_TIME
		self:emit("special", side, "phantom")
		return
	end
	local wide, miss = kind == "sweep" and C.SWEEP_WIDE or 1, kind == "sweep" and C.SWEEP_MISS or 1
	local off = -(o.s + f.s) -- 押した側から見た、相手の横ずれ
	if Logic.inReach(C, f, o, wide) then
		local crush, open = o.off > 0, o.wind >= 0
		local boost = crush and C.CRUSH or (open and C.OPEN or 1)
		o.va = o.va + C.HIT * boost * (1 - 0.6 * math.abs(off) / (C.HIT_WIDTH * wide)) -- 小さくても横へずれるほど、かすり当たりになる
		o.vs = o.vs - off * C.GLANCE
		o.off = 0
		o.wind = -1 -- 先に当てられたら、出しかけの押しは消える
		f.va = f.va + C.RECOIL
		self:emit(crush and "crush" or (open and "counter" or "hit"), side, math.min(1, math.sqrt(o.a * o.a + o.s * o.s) + 0.3))
	else
		f.off, o.chance = C.WHIFF_TIME * miss, C.WHIFF_TIME * miss
		f.va = f.va - C.WHIFF * miss -- 支えがないので、自分の勢いでよろける
		o.cool = 0
		self:emit("dodge", 3 - side)
	end
end

function Logic:stepFighter(side, dt)
	local C, f = self.C, self.f[side]
	f.chance = math.max(0, f.chance - dt)
	f.cool, f.snap = math.max(0, f.cool - dt), math.max(0, f.snap - dt)
	if f.wind >= 0 then
		f.wind = f.wind + dt
		if f.wind >= f.aim then
			self:strike(side)
		end
	end
	local tire = math.max(0, math.min(1, (self.t - C.TIRE_START) / (C.TIRE_END - C.TIRE_START)))
	local grip = 1 - (1 - C.TIRE_MIN) * tire
	-- 立っているだけの小さな揺れ（ゆっくり向きが変わる）
	f.n = f.n + (self.random() - 0.5) * dt * 60 * 0.5
	local sway = C.SWAY * (1 + 2 * tire)
	local h = f.hold
	local ia, is = (h.left and 1 or 0) - (h.right and 1 or 0), (h.up and 1 or 0) - (h.down and 1 or 0)
	for key, dir in pairs(f.save) do
		if key == "a" and ia ~= dir or key == "s" and is ~= dir then
			f.save[key] = nil -- 矢印を離した
		elseif f[key] * dir >= -0.05 then
			f["v" .. key] = f["v" .. key] * 0.8
			if key == "a" then
				ia = 0
			else
				is = 0
			end
		end
	end
	if ia ~= 0 and is ~= 0 then
		ia, is = ia * 0.71, is * 0.71
	end
	f.off = ia == 1 and 0 or math.max(0, f.off - dt)
	local drift = f.off > 0 and C.WHIFF_PULL or 0
	f.strain = (ia ~= 0 or is ~= 0) and f.strain + dt or 0 -- 同じ姿勢で逃げ続けることはできない
	local power = (next(f.save) and 1 or f.amount) * C.LEAN * (1 + C.STRAIN * f.strain)
	-- 傾きが小さい間はばねのように戻り、TIP を越えると外へ倒れていく
	local r = math.sqrt(f.a * f.a + f.s * f.s)
	local force = r <= C.SAFE and C.SPRING * r or C.SPRING * C.SAFE * (C.TIP - r) / (C.TIP - C.SAFE)
	if r > C.TIP then
		force = -C.FALL * (r - C.TIP)
	end
	local k = r > 1e-6 and (force > 0 and grip or 1) * force / r or 0
	f.va = f.va + (power * ia - drift + sway * math.cos(f.n) - k * f.a - C.DAMP * f.va) * dt
	f.vs = f.vs + (power * is + sway * math.sin(f.n) - k * f.s - C.DAMP * f.vs) * dt
	f.a, f.s = f.a + f.va * dt, f.s + f.vs * dt
end

local function lean(f)
	return math.sqrt(f.a * f.a + f.s * f.s)
end

function Logic:steer(side, a, s)
	for button, on in pairs({ left = a > 0, right = a < 0, up = s > 0, down = s < 0 }) do
		if (self.f[side].hold[button] or false) ~= on then
			self:input(side, button, on)
		end
	end
end

function Logic:stepCpu(side, dt)
	local C, ai, f, o, p = self.C, self.ai[side], self.f[side], self.f[3 - side], self.phase
	ai.t = ai.t - dt
	if p == "shake" or p == "rematch" then
		if self.t > 1.2 then
			self:input(side, "action", true)
		end
		return
	elseif p ~= "fight" then
		ai.t, ai.dodge, ai.look, ai.seen = 0.5 + self.random() * 0.7, 0, 0, false
		return
	end
	-- 相手の予備動作に気づいたら、一度だけ「かわすかどうか」を決める
	if o.wind >= 0.1 then
		if not ai.seen then
			ai.seen = true
			if self.random() < C.CPU_DODGE then
				ai.dodge = 0.2 + self.random() * 0.16
				local pick = self.random()
				if o.kind == "sweep" then
					pick = 0 -- 横へは逃げられないので、後ろへ引く
				end
				ai.da, ai.ds = pick < 0.3 and 1 or 0, pick < 0.3 and 0 or (pick < 0.65 and 1 or -1)
			end
		end
	elseif o.wind < 0 then
		ai.seen = false
	end
	if ai.dodge > 0 then
		ai.dodge = ai.dodge - dt
		self:steer(side, ai.da, ai.ds)
		return
	end
	-- 傾いたら反対へ体を戻す（ときどき見落とす）
	ai.look = ai.look - dt
	if ai.look <= 0 then
		ai.look = 0.1 + self.random() * 0.12
		local a, s = 0, 0
		if lean(f) > 0.4 and self.random() < C.CPU_STEADY then
			a = math.abs(f.a) > 0.25 and (f.a > 0 and -1 or 1) or 0
			s = math.abs(f.s) > 0.25 and (f.s > 0 and -1 or 1) or 0
		end
		self:steer(side, a, s)
	end
	if f.chance > 0 and f.wind < 0 and f.cool <= 0 then -- かわせた。押し返すかどうかを一度だけ決める
		if not ai.tried then
			ai.tried, ai.wait = true, self.random() < C.CPU_COUNTER and 0.12 + self.random() * 0.3 or 99
		end
		ai.wait = ai.wait - dt
		if ai.wait <= 0 then
			self:input(side, "push", true)
		end
	elseif f.chance <= 0 then
		ai.tried = false
	end
	if ai.t <= 0 and lean(f) < 0.45 then
		self:input(side, "push", true)
		ai.t = C.CPU_PAUSE * (0.6 + self.random() * 0.9)
	end
end

function Logic:finish(winner, reason)
	self.winner, self.reason = winner, reason
	self.wins[winner] = self.wins[winner] + 1
	-- 倒れる向き。相手のいる側へ倒れるときは、ぶつからないように横へ流す
	local f = self.f[3 - winner]
	local a, s = f.a, f.s
	if reason == "time" then
		a, s = 1, 0
	elseif a < 0 then
		a, s = a * 0.35, (s >= 0 and 1 or -1) * math.max(0.8, math.abs(s))
	end
	local r = math.max(1e-6, math.sqrt(a * a + s * s))
	self.fall = { a = a / r, s = s / r }
	self:setPhase("result")
	self:emit("win", winner, reason)
end

function Logic:step(dt)
	local C = self.C
	self.t = self.t + dt
	local fdt = self.phase == "fight" and dt * C.PACE or dt -- 試合中の体の動きとCPUの判断は、人が間に合う速さにゆるめる
	-- 先に計算される側が有利・不利にならないよう、毎回順番をくじで決める
	local first = self.random() < 0.5 and 1 or 2
	for _, s in ipairs({ first, 3 - first }) do
		if self.cpu[s] then
			self:stepCpu(s, fdt)
		end
	end
	local p = self.phase
	if p == "shake" then
		if (self.ok[1] and self.ok[2]) or self.t >= C.SHAKE_LIMIT then
			self:setPhase("shaking")
		end
	elseif p == "shaking" then
		if self.t >= C.SHAKE_TIME then
			self:setPhase("turn")
		end
	elseif p == "turn" then
		if self.t >= C.TURN_TIME then
			self:setPhase("ready")
		end
	elseif p == "ready" then
		if self.t >= self.readyTime then
			self:setPhase("fight")
		end
	elseif p == "fight" then
		if self.t <= dt * 1.5 then
			for s = 1, 2 do
				if self.f[s].early then
					self.f[s].vs = self.f[s].vs + (self.random() < 0.5 and 1 or -1) * C.FALSE_START
					self.f[s].early = false
				end
			end
		end
		self:stepFighter(first, fdt)
		self:stepFighter(3 - first, fdt)
		local r1, r2 = lean(self.f[1]), lean(self.f[2])
		if r1 >= 1 or r2 >= 1 then
			local loser = r1 > r2 and 1 or 2
			local f = self.f[loser]
			self:finish(3 - loser, f.a < 0 and "slip" or "ringout") -- 空振りの勢いで落ちたら slip
		elseif self.t >= C.FIGHT_LIMIT and r1 ~= r2 then
			self:finish(r1 < r2 and 1 or 2, "time") -- 時間切れは、まっすぐ立っている側の勝ち
		end
	elseif p == "result" then
		if self.t >= C.RESULT_TIME then
			if self.wins[self.winner] >= C.WINS_NEEDED then
				self:setPhase("goodgame")
			else
				self.round = self.round + 1
				self:resetRound()
				self:setPhase("turn")
			end
		end
	elseif p == "goodgame" then
		if self.t >= C.GOODGAME_TIME then
			self:setPhase("rematch")
		end
	elseif p == "rematch" then
		if self.ok[1] and self.ok[2] then
			self.wins, self.round = { 0, 0 }, 1
			self:resetRound()
			self:setPhase("turn")
		elseif self.t >= C.REMATCH_LIMIT then
			self:setPhase("over")
		end
	end
	local out = self.events
	self.events = {}
	return out
end

function Logic:snapshot()
	local function pack(f)
		return { a = f.a, s = f.s, va = f.va, vs = f.vs, wind = f.wind >= 0 and f.wind / f.aim or -1, off = f.off > 0, chance = f.chance > 0, special = f.special }
	end
	return {
		level = self.level, pace = self.C.PACE, cpu = { self.cpu[1], self.cpu[2] },
		phase = self.phase, t = self.t, fall = self.fall, round = self.round, moves = { self.moves[1] or "", self.moves[2] or "" },
		wins = { self.wins[1], self.wins[2] }, ok = { self.ok[1], self.ok[2] },
		winner = self.winner, reason = self.reason, f = { pack(self.f[1]), pack(self.f[2]) },
	}
end

return Logic
