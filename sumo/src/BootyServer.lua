-- ServerScriptService/BootyServer (Script)
-- 対戦の組み合わせと、試合の計算（サーバー側が正）。見た目はすべてクライアントが描く。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local C = require(ReplicatedStorage:WaitForChild("BootyConfig"))
local Logic = require(ReplicatedStorage:WaitForChild("BootyLogic"))
local Shop = require(ReplicatedStorage:WaitForChild("BootyShop"))
local Bank = require(script.Parent:WaitForChild("BootyBank"))
local shopEvent = ReplicatedStorage:WaitForChild("BootyShopEvent")
local inputEvent = ReplicatedStorage:WaitForChild("BootyInput")
local stateEvent = ReplicatedStorage:WaitForChild("BootyState")

Players.CharacterAutoLoads = false -- 本人のアバターは出さず、人形を操作する

local queue = {} -- 待っているプレイヤー（先頭から対戦）
local seats = {} -- seats[1]=青, seats[2]=黄。CPU のときは nil
local match, waitT, sendT, acc = nil, 0, 0, 0
local STEP = 1 / 60

local function enqueue(player)
	if not table.find(queue, player) then
		table.insert(queue, player)
	end
end

local function sideOf(player)
	return (seats[1] == player and 1) or (seats[2] == player and 2) or nil
end

local function startMatch(a, b)
	seats = { a, b }
	match = Logic.new(C, function()
		return math.random()
	end)
	match.cpu = { a == nil, b == nil }
	match:emit("found", nil, b == nil and "cpu" or "player")
end

-- 賞金・記録・持ち物を本人に知らせる
local function tell(player, news)
	local p = Bank.get(player)
	if p then
		shopEvent:FireClient(player, p, Bank.saved(player), news)
	end
end
-- CPUと戦う人が選んだ難しさ。人どうしの試合は、公平になるよう normal
local function levelNow()
	for s = 1, 2 do
		local p = seats[s] and match.cpu[3 - s] and Bank.get(seats[s])
		if p then
			return p.level
		end
	end
	return "normal"
end
local function onPhase(phase)
	if phase == "turn" then
		match:setLevel(levelNow()) -- 選び直した難しさは、次の1本から効く
	end
	for s = 1, 2 do
		local player = seats[s]
		local p = player and Bank.get(player)
		if p and phase == "turn" then
			match.moves[s] = p.move -- 必殺技の付けかえは、次の1本から効く
		elseif p and phase == "goodgame" then -- 最後まで戦った人だけがもらえる
			local news = Shop.award(p, match.winner == s, match.cpu[3 - s])
			Bank.touch(player)
			tell(player, news)
			task.spawn(Bank.save, player)
		end
	end
end

local function lookOf(side)
	local p = seats[side] and Bank.get(seats[side])
	return p and p.wear or {}
end
local function nameOf(side)
	return seats[side] and seats[side].DisplayName or "CPU " .. C.LEVELS[levelNow()].name
end

local function broadcast(events)
	local snap = match and match:snapshot() or { phase = "waiting", t = waitT }
	snap.events = events
	if match then
		snap.names = { nameOf(1), nameOf(2) }
		snap.looks = { lookOf(1), lookOf(2) }
	end
	snap.waiting = #queue
	for _, player in ipairs(Players:GetPlayers()) do
		snap.you = sideOf(player) or 0
		stateEvent:FireClient(player, snap)
	end
end

local function step(dt)
	if not match then
		if #queue >= 2 then
			startMatch(table.remove(queue, 1), table.remove(queue, 1))
		elseif #queue == 1 then
			waitT = waitT + dt
			if waitT >= C.CPU_WAIT then
				startMatch(table.remove(queue, 1), nil)
			end
		end
		if match then
			waitT = 0
		end
		return {}
	end
	local events = match:step(dt)
	for _, e in ipairs(events) do
		if e.name == "phase" then
			onPhase(e.value)
		end
	end
	-- CPU戦の終わりに人が待っていたら、再戦より人どうしの対戦を優先する
	local humanWaiting = #queue > 0 and (match.cpu[1] or match.cpu[2])
	if match.phase == "over" or (match.phase == "rematch" and humanWaiting) then
		local old = seats
		match, seats, waitT = nil, {}, 0
		for s = 1, 2 do
			if old[s] and old[s].Parent == Players then
				enqueue(old[s]) -- 順番待ちの最後へ
			end
		end
		table.insert(events, { name = "phase", value = "waiting" })
	end
	return events
end

local pending = {}
RunService.Heartbeat:Connect(function(dt)
	acc = math.min(acc + dt, 0.25)
	while acc >= STEP do
		acc = acc - STEP
		for _, e in ipairs(step(STEP)) do
			table.insert(pending, e)
		end
	end
	sendT = sendT + dt
	if #pending > 0 or sendT >= 1 / 20 then
		sendT = 0
		local out = pending
		pending = {}
		broadcast(out)
	end
end)

local BUTTONS = { push = true, up = true, down = true, left = true, right = true, action = true, special = true }
local budget = {} -- 連打スクリプト対策: 1秒あたりの入力数を制限
inputEvent.OnServerEvent:Connect(function(player, button, down, amount)
	if type(button) ~= "string" or not BUTTONS[button] or type(down) ~= "boolean" then
		return
	end
	if type(amount) ~= "number" or amount ~= amount then
		amount = 1
	end
	amount = math.clamp(amount, 0.35, 1)
	local now, b = os.clock(), budget[player]
	if not b or now - b.t > 1 then
		b = { t = now, n = 0 }
		budget[player] = b
	end
	b.n = b.n + 1
	local side = sideOf(player)
	if match and side and (b.n <= 40 or not down) then
		match:input(side, button, down, amount)
	end
end)

local shopTime = {}
shopEvent.OnServerEvent:Connect(function(player, action, id)
	if action == "hello" then
		tell(player)
		return
	end
	local now = os.clock()
	if type(action) ~= "string" or type(id) ~= "string" or now - (shopTime[player] or 0) < 0.15 then
		return
	end
	shopTime[player] = now
	local p = Bank.get(player)
	if p and Shop.act(p, action, id) then
		Bank.touch(player)
	end
	tell(player)
end)

local function join(player)
	enqueue(player)
	Bank.load(player)
	tell(player)
end
Players.PlayerAdded:Connect(join)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(join, player)
end
Players.PlayerRemoving:Connect(function(player)
	budget[player], shopTime[player] = nil, nil
	task.spawn(Bank.leave, player)
	local i = table.find(queue, player)
	if i then
		table.remove(queue, i)
	end
	local side = sideOf(player)
	if side then
		seats[side] = nil
		if match then
			if seats[3 - side] then
				match.cpu[side] = true -- 相手が抜けたら、続きはCPUが引き継ぐ
				match:steer(side, 0, 0)
				match:emit("left", side)
			else
				match, seats, waitT = nil, {}, 0
			end
		end
	end
end)
