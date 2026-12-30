-- StarterPlayerScripts/BootyClient (LocalScript)
-- 見た目・音・操作。試合の結果はサーバーが決め、ここでは描くだけ。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local C = require(ReplicatedStorage:WaitForChild("BootyConfig"))
local Logic = require(ReplicatedStorage:WaitForChild("BootyLogic"))
local Stage = require(ReplicatedStorage:WaitForChild("BootyStage"))
local inputEvent = ReplicatedStorage:WaitForChild("BootyInput")
local stateEvent = ReplicatedStorage:WaitForChild("BootyState")
local shopEvent = ReplicatedStorage:WaitForChild("BootyShopEvent")
local Shop = require(ReplicatedStorage:WaitForChild("BootyShop"))
local Panel = require(ReplicatedStorage:WaitForChild("BootyPanel"))
local Guide = require(ReplicatedStorage:WaitForChild("BootyGuide"))
local player = Players.LocalPlayer
local gui0 = player:WaitForChild("PlayerGui")

local world = Instance.new("Folder")
world.Name = "BootyWorld"
world.Parent = workspace
local arena, crowd = Stage.build(world, C)
local boil = Stage.boil(arena)
local rigs = { Stage.rig(world, 1), Stage.rig(world, 2) }

---------------------------------------------------------------- 音
local function sound(id, volume, speed)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed, s.Parent = "rbxasset://sounds/" .. id, volume, speed, SoundService
	return s
end
local SFX = {
	hit = sound("action_jump_land.mp3", 1.6, 0.8),
	big = sound("impact_explosion_03.mp3", 0.35, 1.5),
	block = sound("action_footsteps_plastic.mp3", 1, 1.4),
	boing = sound("action_jump.mp3", 1.2, 0.8),
	up = sound("action_get_up.mp3", 0.8, 1),
}
local function play(name, speed)
	local s = SFX[name]
	if speed then
		s.PlaybackSpeed = speed
	end
	s.TimePosition = 0
	s:Play()
end

-- ゲーム内BGM: 標準の効果音を重ねて「ドン・ドン・パッ」だけをその場で演奏する（速さは BootyConfig の TEMPO で決まり、握手から試合の合図へ向けて加速。1小節=16分音符16個）
local music = nil -- 曲をアップロードしたら BootyConfig の MUSIC_ID に番号を入れる
if C.MUSIC_ID ~= "" then
	music = sound("", 0.5, 1)
	music.SoundId, music.Looped = "rbxassetid://" .. C.MUSIC_ID, true
	music:Play()
end
local band = Instance.new("SoundGroup") -- 音楽だけまとめて音量を変える
band.Name, band.Volume, band.Parent = "BootyBand", 0, SoundService
local function effect(class, order, props)
	local e = Instance.new(class)
	e.Priority = order
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = band
	return e
end
effect("EqualizerSoundEffect", 3, { LowGain = 6, MidGain = 0, HighGain = -3 }) -- 床が鳴る低音
local reverb = effect("ReverbSoundEffect", 2, { DecayTime = 3, Density = 1, Diffusion = 1, DryLevel = 0, WetLevel = -2 }) -- 石の闘技場の響き
effect("CompressorSoundEffect", 1, { Threshold = -16, Ratio = 4, Attack = 0.012, Release = 0.12, GainMakeup = 3 }) -- 大勢がそろった圧力感
local function instrument(id, volume, voices)
	local t = { n = 0 }
	for i = 1, voices do
		t[i] = sound(id, volume, 1)
		t[i].SoundGroup = band
	end
	return t
end
local function note(ins, speed, volume, delay, cut)
	ins.n = ins.n % #ins + 1
	local s = ins[ins.n]
	local function go()
		s.PlaybackSpeed, s.Volume = speed, volume
		s.TimePosition = 0.036 -- 効果音の頭の無音を飛ばして、打点をそろえる
		s:Play()
		if cut then -- 水音のしっぽを切り、手が当たる瞬間の「パッ」だけを使う
			ins.turn = ins.turn or {}
			local id = (ins.turn[s] or 0) + 1
			ins.turn[s] = id
			task.delay(cut, function()
				if ins.turn[s] == id then
					s:Stop()
				end
			end)
		end
	end
	if delay and delay > 0.004 then
		task.delay(delay, go)
	else
		go()
	end
end
local STOMP = { [0] = 1, [2] = 1, [8] = 1, [10] = 1 } -- ドン・ドン
local CLAP = { [4] = 1, [12] = 1 } -- パッ
local kit = {
	boom = instrument("impact_explosion_03.mp3", 0.3, 4), -- 地響き
	drum = instrument("impact_explosion_03.mp3", 0.3, 4), -- 客席の床
	foot = instrument("action_jump_land.mp3", 1, 36),
	clap = instrument("impact_water.mp3", 0.3, 20),
	snap = instrument("action_jump_land.mp3", 1, 12),
}
local beatIndex, beatNext, bpm, bpmFrom, bandPhase = 0, 0, C.TEMPO_CALM, C.TEMPO_CALM, ""
local function playBand(now, level, phase, t)
	if phase ~= bandPhase then
		bandPhase, bpmFrom = phase, bpm
		if phase == "shake" then -- 出会いの握手は、いちばんゆっくりから
			bpm, bpmFrom = C.TEMPO_CALM, C.TEMPO_CALM
		end
		if phase == "shake" or phase == "fight" then -- 握手の始まりと試合の合図は「ドン」から
			beatIndex, beatNext = 0, now
		end
	end
	bpm = C.tempo(phase, t, bpmFrom)
	if music then
		music.Volume = 0.25 + level * 0.4
		return
	end
	band.Volume = band.Volume + (level * 0.34 - band.Volume) * 0.05
	if now < beatNext then
		return
	end
	local step = 60 / bpm / 4
	beatNext = (now - beatNext > step) and now + step or beatNext + step -- 遅れたら今から数え直す
	local k = beatIndex % 16
	if k == 0 then
		reverb.DecayTime = math.clamp(3 * 80 / bpm, 1.2, 3) -- 速いときは響きを短くして、1打ずつ聞こえるようにする
	end
	-- 近くの列はそろって、遠くの客席は少し遅れて届く
	if STOMP[k] then
		note(kit.boom, 0.8, 0.62)
		note(kit.drum, 1.7, 0.5)
		for i = 1, 14 do
			local far = i > 5
			note(kit.foot, 0.34 + i * 0.035, far and 3 or 4.5, (far and 0.03 or 0) + math.random() * (far and 0.07 or 0.018))
		end
	end
	if CLAP[k] then
		for i = 1, 20 do -- 人ごとに手の大きさ（音の高さ）を変える
			local far = i > 8
			note(kit.clap, 0.85 + (i * 7 % 20) * 0.07, far and 0.42 or 0.8, (far and 0.025 or 0) + math.random() * (far and 0.06 or 0.022), far and 0.05 or 0.035)
		end
		for i = 1, 8 do
			note(kit.snap, 1.5 + i * 0.16, 3.2, math.random() * 0.04)
		end
	end
	beatIndex = beatIndex + 1
end

-- 英語の行司ボイス（Roblox公式の音声合成）。作れる回数に上限があるので、最初に少しずつ作って使い回す
local LINES = {
	"Shake hands!", "Ring out!", "Blue wins!", "Yellow wins!",
	"Back to back!", "Lost balance!", "Too early!", "Opponent found!", "Rematch?", "Time is up!", "Good game!",
}
local voices, voiceNow = {}, nil
for name, id in pairs(C.GYOJI) do -- 行司の掛け声（録音済みの音声）
	voices[name] = sound("", 1.6, 1)
	voices[name].SoundId = "rbxassetid://" .. id
end
local function makeVoice(text)
	local ok, tts = pcall(function()
		local t = Instance.new("AudioTextToSpeech")
		t.AutoLocalize = false
		t.VoiceId = "4"
		t.Text = text
		t.Volume = 1.6
		local out = Instance.new("AudioDeviceOutput")
		out.Parent = t
		local wire = Instance.new("Wire")
		wire.SourceInstance, wire.TargetInstance, wire.Parent = t, out, t
		t.Parent = SoundService
		return t
	end)
	return ok and tts or nil
end
task.spawn(function()
	for i, text in ipairs(LINES) do
		local tts = makeVoice(text)
		if tts then
			for _ = 1, 3 do
				local ok, status = pcall(function()
					return tts:LoadAsync()
				end)
				if ok and status == Enum.AssetFetchStatus.Success then
					voices[text] = tts
					print("[BOOTY_TTS] ready:", text)
					break
				end
				print("[BOOTY_TTS]", text, tostring(status))
				task.wait(15)
			end
		end
		task.wait(i <= 5 and 0.5 or 10)
	end
end)
local function say(text)
	local tts = voices[text]
	if tts then
		pcall(function()
			if voiceNow then
				voiceNow:Pause()
			end
			tts.TimePosition = 0
			tts:Play()
			voiceNow = tts
		end)
	end
end

---------------------------------------------------------------- 画面
local FONT = Enum.Font.FredokaOne
local INK, WHITE = Color3.fromRGB(36, 18, 14), Color3.new(1, 1, 1)
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "BootyGui", false, true
gui.Parent = gui0

local function new(class, parent, props)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function label(parent, props)
	local l = new("TextLabel", parent, { BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextScaled = true, Text = "" })
	new("UIStroke", l, { Color = INK, Thickness = 3 })
	for k, v in pairs(props) do
		l[k] = v
	end
	return l
end
local function round(o, r)
	new("UICorner", o, { CornerRadius = UDim.new(r, 0) })
end

local top = new("Frame", gui, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.new(0.94, 0, 0, 62) })
new("UISizeConstraint", top, { MaxSize = Vector2.new(980, 62) })
local bars = {}
for s = 1, 2 do
	local left = s == 1
	local f = new("Frame", top, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(left and 0 or 1, 0), Position = UDim2.fromScale(left and 0 or 1, 0), Size = UDim2.fromScale(0.41, 1) })
	local name = label(f, { Size = UDim2.new(1, -62, 0, 26), Position = UDim2.fromOffset(left and 0 or 62, 0), TextXAlignment = left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right })
	local back = new("Frame", f, { Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = INK, BorderSizePixel = 0 })
	round(back, 0.5)
	local fill = new("Frame", back, { AnchorPoint = Vector2.new(left and 0 or 1, 0), Position = UDim2.fromScale(left and 0 or 1, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Stage.COLORS[s], BorderSizePixel = 0 })
	round(fill, 0.5)
	local pips = {}
	for i = 1, C.WINS_NEEDED do
		local p = new("Frame", f, { AnchorPoint = Vector2.new(left and 1 or 0, 0), Position = UDim2.new(left and 1 or 0, (left and -1 or 1) * (i - 1) * 28, 0, 3), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = INK, BorderSizePixel = 0 })
		round(p, 1)
		new("UIStroke", p, { Color = WHITE, Thickness = 2 })
		pips[i] = p
	end
	bars[s] = { frame = f, name = name, fill = fill, pips = pips }
end
local clock = label(top, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.16, 0, 0, 52) })
local big = label(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.23), Size = UDim2.new(0.86, 0, 0.08, 0) })
local small = label(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.275), Size = UDim2.new(0.8, 0, 0.042, 0) })
local short = nil -- スマホの横画面など、背の低い画面。大きな文字が上の帯と重なるので、帯を短くして間に置く
local narrow = nil -- スマホの縦画面。ラウンドの数字と勝ち星がくっつかないように、帯を少し短くする
local function fit(width, height)
	if short ~= (height < 640) or narrow ~= (width < 600) then
		short, narrow = height < 640, width < 600
		for _, b in ipairs(bars) do
			b.frame.Size = UDim2.fromScale(short and 0.3 or narrow and 0.38 or 0.41, 1)
		end
		big.Size = UDim2.new(short and 0.35 or 0.86, 0, 0.08, 0)
		small.Size = UDim2.new(short and 0.35 or 0.8, 0, 0.042, 0)
	end
end

local touch = UserInputService.TouchEnabled
-- いま使っている操作の種類。最後に触ったものに合わせて、ボタンの案内を切り替える
local kind = touch and "touch" or (UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled) and "pad" or "keys"
local HINT = {
	push = { touch = "tap", keys = "press  SPACE", pad = "press  " .. Panel.ui.padName("ButtonR2") },
	special = { touch = "special", keys = "press  F", pad = "press  " .. Panel.ui.padName("ButtonX") },
	action = { touch = "tap", keys = "press  E", pad = "press  " .. Panel.ui.padName("ButtonA") },
}
local down = {}
local function send(button, isDown)
	if (down[button] or false) == isDown then
		return
	end
	down[button] = isDown
	inputEvent:FireServer(button, isDown, 1)
end
-- 傾ける強さつきの入力。強さが目に見えて変わったときだけ送り直す
local sentAmount = {}
local function sendLean(button, isDown, amount)
	if (down[button] or false) == isDown and (not isDown or math.abs((sentAmount[button] or 1) - amount) < 0.12) then
		return
	end
	down[button], sentAmount[button] = isDown, amount
	inputEvent:FireServer(button, isDown, amount)
end
local function leanTo(x, y, dead) -- x, y は -1〜1。中心から遠いほど大きく傾く
	local far = math.sqrt(x * x + y * y)
	local on, side = far > dead, math.abs(x) > math.abs(y) -- いちばん近い1方向だけ
	local amount = math.clamp(0.35 + 0.65 * (far - dead) / (0.8 - dead), 0.35, 1)
	sendLean("left", on and side and x < 0, amount)
	sendLean("right", on and side and x > 0, amount)
	sendLean("up", on and not side and y < 0, amount)
	sendLean("down", on and not side and y > 0, amount)
end
local function makeButton(x, color, dark)
	local b = new("TextButton", gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x, 0, 1, -26), Size = UDim2.new(0.3, 0, 0.17, 0), BackgroundColor3 = color, AutoButtonColor = false, Text = "", BorderSizePixel = 0 })
	new("UISizeConstraint", b, { MaxSize = Vector2.new(300, 104), MinSize = Vector2.new(110, 60) })
	round(b, 0.28)
	new("UIStroke", b, { Color = INK, Thickness = 4 })
	local t = new("TextLabel", b, { BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = dark and INK or WHITE, Position = UDim2.fromScale(0.08, 0.12), Size = UDim2.fromScale(0.84, 0.46), Text = "" })
	local h = new("TextLabel", b, { BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = dark and INK or WHITE, Position = UDim2.fromScale(0.08, 0.6), Size = UDim2.fromScale(0.84, 0.26), Text = "" })
	return b, t, h
end
local pushB, pushT, pushH = makeButton(0.8, Color3.fromRGB(255, 122, 40), true)
local actB, actT, actH = makeButton(0.5, Color3.fromRGB(255, 214, 74), true)
pushT.Text, pushH.Text = "PUSH", HINT.push[kind]
-- 必殺技のボタン。PUSH のすぐ上に、少し小さく出す
local speB, speT, speH = makeButton(0.8, Color3.fromRGB(150, 90, 220), false)
speB.Position, speB.Size = UDim2.new(0.8, 0, 0.83, -42), UDim2.fromScale(0.26, 0.12)
speB:FindFirstChildOfClass("UISizeConstraint").MaxSize = Vector2.new(240, 72)
speB:FindFirstChildOfClass("UISizeConstraint").MinSize = Vector2.new(100, 44)
for _, d in ipairs({ { pushB, "push" }, { actB, "action" }, { speB, "special" } }) do
	local b, name = d[1], d[2]
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			send(name, true)
		end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			send(name, false)
		end
	end)
end

-- CPU戦の難しさを選ぶボタン。待っている間・握手・再戦のときだけ、中央のボタンの上に出す
local mine = nil -- 自分の記録（サーバーから届く）
local levels = new("Frame", gui, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.83, -38), Size = UDim2.new(0.6, 0, 0, 66), Visible = false })
local levelSize = new("UISizeConstraint", levels, { MaxSize = Vector2.new(390, 66), MinSize = Vector2.new(250, 66) })
local levelT = label(levels, { Position = UDim2.fromScale(0, 0), Size = UDim2.new(1, 0, 0, 20) })
local levelB = {}
local function pickLevel(id)
	if levels.Visible and mine and mine.level ~= id then
		mine.level = id -- 押したらすぐ色を変える。決めるのはサーバー
		play("up", 1.5)
		shopEvent:FireServer("level", id)
	end
end
for i, id in ipairs(C.LEVEL_ORDER) do
	local b = new("TextButton", levels, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale((i - 0.5) / 3, 1), Size = UDim2.new(0.31, 0, 0, 42), AutoButtonColor = false, BorderSizePixel = 0, Text = "" })
	round(b, 0.3)
	new("UIStroke", b, { Color = INK, Thickness = 3 })
	levelB[id] = { b = b, t = new("TextLabel", b, { BackgroundTransparency = 1, Font = FONT, TextScaled = true, Position = UDim2.fromScale(0.08, 0.22), Size = UDim2.fromScale(0.84, 0.56), Text = C.LEVELS[id].name }) }
	b.Activated:Connect(function() pickLevel(id) end)
end
-- 背の低い画面（スマホの横）では、握手する2人に重ならないよう、右側に縦に並べる
local stacked = nil
local function placeLevels()
	if stacked == short then
		return
	end
	stacked = short
	local tall = short and 144 or 66
	levelSize.MinSize, levelSize.MaxSize = Vector2.new(short and 120 or 250, tall), Vector2.new(short and 150 or 390, tall)
	levels.AnchorPoint = Vector2.new(short and 1 or 0.5, 1)
	levels.Position = short and UDim2.new(0.96, 0, 1, -22) or UDim2.new(0.5, 0, 0.83, -38)
	levels.Size = UDim2.new(short and 0.22 or 0.6, 0, 0, tall)
	for i, id in ipairs(C.LEVEL_ORDER) do
		local b = levelB[id].b
		b.AnchorPoint = Vector2.new(0.5, short and 0 or 1)
		b.Position = short and UDim2.new(0.5, 0, 0, 26 + (i - 1) * 40) or UDim2.fromScale((i - 0.5) / 3, 1)
		b.Size = short and UDim2.new(1, 0, 0, 35) or UDim2.new(0.31, 0, 0, 42)
	end
end
local LEVEL_KEYS = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
local function levelKey(code) -- キーボードは 1・2・3、ゲームパッドは十字キーの左右
	local i = LEVEL_KEYS[code]
	local move = code == Enum.KeyCode.DPadLeft and -1 or code == Enum.KeyCode.DPadRight and 1
	if not levels.Visible or not mine or not (i or move) then
		return false
	end
	i = i or math.clamp((table.find(C.LEVEL_ORDER, mine.level) or 2) + move, 1, 3)
	pickLevel(C.LEVEL_ORDER[i])
	return true
end

-- 体をかたむける十字パッド。指をすべらせても向きが変わる
local YELLOW, TEAL = Color3.fromRGB(255, 214, 74), Color3.fromRGB(38, 132, 110)
local pad = new("TextButton", gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.18, 0, 1, -22), Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = TEAL, AutoButtonColor = false, Text = "", BorderSizePixel = 0 })
new("UISizeConstraint", pad, { MaxSize = Vector2.new(176, 176), MinSize = Vector2.new(116, 116) })
new("UIAspectRatioConstraint", pad, {})
round(pad, 1)
new("UIStroke", pad, { Color = INK, Thickness = 4 })
label(pad, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.36, 0.17), Text = "LEAN" })
local arrows = {}
local reading = function() return false end -- お店か遊び方を開いているか（窓を作ったあとで決まる）
for name, d in pairs({ up = { 0.5, 0.17, 0 }, down = { 0.5, 0.83, 180 }, left = { 0.17, 0.5, -90 }, right = { 0.83, 0.5, 90 } }) do
	arrows[name] = new("TextLabel", pad, { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = "▲", TextScaled = true, TextColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(0.25, 0.25), Rotation = d[3] })
end
local padTouch = nil
local function padAt(pos)
	local mid, r = pad.AbsolutePosition + pad.AbsoluteSize / 2, pad.AbsoluteSize.X / 2
	leanTo((pos.X - mid.X) / r, (pos.Y - mid.Y) / r, 0.2)
end
pad.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		padTouch = i
		padAt(i.Position)
	end
end)
UserInputService.InputChanged:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.Thumbstick1 and not reading() then -- ゲームパッドのスティックも、倒した量で強さが変わる
		leanTo(i.Position.X, -i.Position.Y, 0.25)
	end
	if padTouch and (i == padTouch or (padTouch.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)) then
		padAt(i.Position)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if padTouch and (i == padTouch or i.UserInputType == padTouch.UserInputType and i.UserInputType == Enum.UserInputType.MouseButton1) then
		padTouch = nil
		for name in pairs(arrows) do
			send(name, false)
		end
	end
end)

-- バランス計: 点が外の輪に着いたら落ちる
local gauge = new("Frame", gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromScale(0.2, 0.2), BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0 })
new("UISizeConstraint", gauge, { MaxSize = Vector2.new(112, 112), MinSize = Vector2.new(76, 76) })
new("UIAspectRatioConstraint", gauge, {})
round(gauge, 1)
local rim = new("UIStroke", gauge, { Color = WHITE, Thickness = 4 })
local safe = new("Frame", gauge, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(C.TIP, C.TIP), BackgroundColor3 = TEAL, BorderSizePixel = 0 })
round(safe, 1)
local dot = new("Frame", gauge, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.2, 0.2), BackgroundColor3 = WHITE, BorderSizePixel = 0 })
round(dot, 1)
new("UIStroke", dot, { Color = INK, Thickness = 2 })

local KEYS = {
	[Enum.KeyCode.Space] = "push", [Enum.KeyCode.E] = "action",
	[Enum.KeyCode.Up] = "up", [Enum.KeyCode.Down] = "down", [Enum.KeyCode.Left] = "left", [Enum.KeyCode.Right] = "right",
	[Enum.KeyCode.W] = "up", [Enum.KeyCode.S] = "down", [Enum.KeyCode.A] = "left", [Enum.KeyCode.D] = "right",
	[Enum.KeyCode.DPadUp] = "up", [Enum.KeyCode.DPadDown] = "down", [Enum.KeyCode.DPadLeft] = "left", [Enum.KeyCode.DPadRight] = "right",
	[Enum.KeyCode.ButtonR2] = "push", [Enum.KeyCode.ButtonA] = "action",
	[Enum.KeyCode.F] = "special", [Enum.KeyCode.ButtonX] = "special",
}
local shop = Panel.new(gui, function(action, id)
	play("up", 1.5)
	shopEvent:FireServer(action, id)
end)
local guide = Guide.new(gui, kind, function()
	shop.show(false)
end)
reading = function() return shop.open or guide.open end
local function use(k)
	kind = k
	shop.use(k)
	guide.use(k)
	pushH.Text = HINT.push[k]
end
use(kind)
UserInputService.LastInputTypeChanged:Connect(function(t)
	local k = t.Name:sub(1, 7) == "Gamepad" and "pad" or t.Name == "Touch" and "touch" or t.Name == "Keyboard" and "keys" or (not touch and t.Name:sub(1, 5) == "Mouse") and "keys" or kind
	if k ~= kind then
		use(k)
	end
end)
local canShop, newsText = false, ""
UserInputService.InputBegan:Connect(function(i)
	if (i.KeyCode == Enum.KeyCode.Q or i.KeyCode == Enum.KeyCode.ButtonY) and canShop and not UserInputService:GetFocusedTextBox() then
		guide.show(false)
		shop.show(not shop.open, i.KeyCode == Enum.KeyCode.ButtonY)
		return
	end
	if i.KeyCode == Enum.KeyCode.ButtonB and reading() then
		shop.show(false)
		guide.show(false)
		return
	end
	if i.KeyCode == Enum.KeyCode.ButtonR1 and guide.open then
		guide.next()
		return
	end
	if (i.KeyCode == Enum.KeyCode.H or i.KeyCode == Enum.KeyCode.ButtonL1) and canShop and not UserInputService:GetFocusedTextBox() then
		guide.show(not guide.open, i.KeyCode == Enum.KeyCode.H and "keys" or "pad")
		return
	end
	if reading() then
		return -- お店や遊び方を見ている間のキーやボタンは、試合の操作にしない
	end
	if not UserInputService:GetFocusedTextBox() and levelKey(i.KeyCode) then
		return
	end
	local b = KEYS[i.KeyCode]
	if b and not UserInputService:GetFocusedTextBox() then
		send(b, true)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	local b = KEYS[i.KeyCode]
	if b then
		send(b, false)
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	for b in pairs(KEYS) do
		send(KEYS[b], false)
	end
end)

local tag = new("BillboardGui", rigs[1].parts.Head, { Size = UDim2.fromScale(2.4, 0.8), StudsOffset = Vector3.new(0, 2, 0), AlwaysOnTop = true, Enabled = false })
label(tag, { Size = UDim2.fromScale(1, 1), Text = "YOU" })

---------------------------------------------------------------- 状態
local st = { phase = "waiting", t = 0, you = 0, wins = { 0, 0 }, ok = { false, false }, waiting = 0, names = { "", "" }, f = {}, moves = { "", "" }, looks = {} }
-- 試合中の掛け声: 落ちそうなら「のこった」、動きが止まったら「はっけよーい」。ほかの声とは重ねない
local calledAt, busyAt = 0, 0
local BUSY = { wind = true, hit = true, counter = true, crush = true, dodge = true, feint = true, special = true }
local function gyoji(now)
	if now - calledAt < C.CALL_GAP or (voiceNow and voiceNow.IsPlaying) then
		return
	end
	local near = 0
	for i = 1, 2 do
		near = math.max(near, math.sqrt(st.f[i].a ^ 2 + st.f[i].s ^ 2))
	end
	if near > C.TIP then
		say("nokotta")
	elseif now - busyAt > C.CALL_QUIET then
		say("hakkeyoi")
	else
		return
	end
	calledAt = now
end
for s = 1, 2 do
	st.f[s] = { a = 0, s = 0, va = 0, vs = 0, wind = -1, off = false, chance = false, special = false }
end
local got, lookX = os.clock(), 0
local seen = { { a = 0, s = 0 }, { a = 0, s = 0 } } -- 画面に出す傾き（なめらかに追いかける）
local from, last, movedAt, lastPhase = {}, {}, 0, "waiting"
local flash, flashUntil = "", 0
local kick, shake = { 0, 0 }, 0
local bounced, greetK = false, 1

local function banner(text, time)
	flash, flashUntil = text, os.clock() + time
end
local PHASE_IN = {
	shake = function() say("Shake hands!") end,
	turn = function() say("Back to back!") end,
	ready = function() say("miatte") end,
	fight = function() banner("HAKKEYOI!  NOKOTTA!", 1.1); say("start"); calledAt, busyAt = os.clock() + C.CALL_FIRST - C.CALL_GAP, os.clock() end,
	goodgame = function() banner("GOOD GAME!", 2.2); say("Good game!") end,
	rematch = function() say("Rematch?") end,
}
local ON = {
	found = function() banner("OPPONENT FOUND!", 1.4); say("Opponent found!") end,
	phase = function(e)
		if e.value ~= "result" then
			bounced = false
		end
		if e.value ~= "fight" then -- 場面が変わったら、押しっぱなしのボタンを離したことにする
			for b in pairs(down) do
				send(b, false)
			end
		end
		if PHASE_IN[e.value] then
			PHASE_IN[e.value]()
		end
	end,
	early = function() banner("TOO EARLY!", 1); say("Too early!") end,
	wind = function(e)
		if e.side ~= st.you then
			play("up", 1.5)
		end
	end,
	hit = function(e) kick[e.side], shake = 1, 0.35; play("hit", 0.95) end,
	counter = function(e) kick[e.side], shake = 1, 0.5; play("hit", 0.8); banner("FIRST HIT!", 0.7) end,
	crush = function(e) kick[e.side], shake = 1, 0.9; play("hit", 0.7); play("big"); banner("COUNTER!", 0.9) end,
	dodge = function(e)
		kick[3 - e.side] = 1.3
		play("boing", 1.5)
		banner(e.side == st.you and "DODGED!  PUSH NOW!" or (st.you > 0 and "MISSED!  LEAN BACK!" or "DODGED!"), 0.8)
	end,
	feint = function() play("up", 1.9) end,
	special = function(e)
		local own = e.side == st.you
		play("up", 0.8)
		if e.value == "steady" then
			banner("STEADY!", 0.8)
		elseif e.value == "phantom" then
			banner(own and "FAKED!  PUSH NOW!" or "FAKE!", 0.7)
		else
			banner((own or st.you == 0) and "SWEEP!" or "SWEEP!  PULL BACK!", 0.7)
		end
	end,
	left = function() banner("OPPONENT LEFT - CPU STEPS IN", 1.6) end,
	win = function(e)
		local name = C.NAMES[e.side]
		local text = ({ ringout = "RING OUT!", slip = "LOST BALANCE!" })[e.value] or "TIME!"
		banner(text, 1.2)
		say(({ ringout = "Ring out!", slip = "Lost balance!" })[e.value] or "Time is up!")
		task.delay(1.25, function()
			banner(string.upper(name) .. " WINS!", 1.8)
			say(name .. " wins!")
		end)
	end,
}
stateEvent.OnClientEvent:Connect(function(s)
	for k, v in pairs(s) do
		st[k] = v
	end
	if s.phase == "waiting" then
		st.wins, st.ok, st.names = { 0, 0 }, { false, false }, { "", "" }
		st.moves, st.looks = { "", "" }, { mine and mine.wear or {}, {} } -- 待っている間は、自分の姿を青で見せる
	end
	got = os.clock()
	for i = 1, 2 do
		rigs[i].dress(st.looks[i])
	end
	for _, e in ipairs(s.events or {}) do
		if BUSY[e.name] then
			busyAt = os.clock()
		end
		if ON[e.name] then
			ON[e.name](e)
		end
	end
end)
shopEvent.OnClientEvent:Connect(function(p, saved, news)
	local first = mine == nil and p.battles == 0
	mine = p
	shop.set(p, saved)
	if first and st.phase == "waiting" then -- まだ戦ったことがない人には、待っている間に遊び方を見せる
		guide.show(true, kind)
	end
	if news then
		newsText = Panel.news(p, news)
		if news.ready or news.medals > 0 then
			play("boing", 1.2)
		end
	end
end)
shopEvent:FireServer("hello")

---------------------------------------------------------------- 人形のポーズ
local A = CFrame.Angles
local function pose(rig, p)
	local j = rig.joints
	local function set(name, cf)
		j[name].motor.C0 = j[name].c0 * cf
	end
	local sq, lean = p.squat or 0, p.lean or 0
	set("Root", CFrame.new())
	local tilt = p.tilt or CFrame.new() -- 体全体の傾き（腰から見た向き）
	local level = tilt:Inverse()
	set("Waist", CFrame.new():Lerp(level, p.counter or 0) * A(-lean, 0, 0)) -- 上半身は反対へ逃がして釣り合いを取る
	set("Neck", A(lean * 0.7, 0, 0))
	for _, n in ipairs({ "Left", "Right" }) do
		local k = n == "Left" and -1 or 1
		set(n .. "Hip", A(sq + (p.hip or 0), 0, 0.12 * k))
		set(n .. "Knee", A(-2 * sq, 0, 0))
		-- 足の裏は台につけたまま。倒れるときだけ足も一緒に傾く
		local leg = A(sq + (p.hip or 0), 0, 0.12 * k) * A(-2 * sq, 0, 0)
		set(n .. "Ankle", leg:Inverse() * CFrame.new():Lerp(level, p.plant or 0))
		local arm, bend = p.arm or 0.3, p.bend or 0.9
		local yaw = 0
		if n == "Right" and p.shake then
			arm, bend, yaw = 1.45 + p.shake, 0.1, 0.36
		elseif p.cheer then
			arm, bend = 2.8 + p.cheer, 0.2
		end
		set(n .. "Shoulder", A(0, yaw, 0) * A(arm, 0, (0.14 + (p.wide or 0)) * k))
		set(n .. "Elbow", A(bend, 0, 0))
		set(n .. "Wrist", CFrame.new())
	end
end
local function drop(sq) -- しゃがんだ分だけ腰を下げる
	return Stage.LEG * (1 - math.cos(sq))
end
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local FACE, BACK, FRONT = 2.05, 0.68, 4.6 -- 向き合う距離・背中合わせの距離・握手する場所（台の手前のマット）
local LEAN_ANGLE = 0.75 -- 傾き1のときの角度
local function flip() -- 自分がいつも画面の左に来るように、黄色の人には180度回して見せる
	return st.you == 2 and -1 or 1
end
local function drawRig(s, now, t)
	local rig, dir, phase = rigs[s], (s == 1 and -1 or 1) * flip(), st.phase
	local f, b = st.f[s], seen[s]
	local idle = math.sin(now * 2.4 + s * 1.7) * 0.04
	local foot, yaw = Vector3.new(dir * FACE, Stage.MAT, FRONT), 0 -- yaw 0=相手を向く, 1=背中を向ける
	local a, side, angle = 0, 0, 0 -- 傾く向きと角度
	local p = { squat = 0.12 + idle, lean = 0.08, arm = 0.5 + idle, bend = 1.3 }
	local spot = Vector3.new(dir * BACK, Stage.TOP, 0)
	if phase == "shaking" or phase == "goodgame" then
		local late = phase == "goodgame" and 0.45 or 0
		local g = smooth((t - late) / 0.35) * (1 - smooth((t - (phase == "shaking" and C.SHAKE_TIME or C.GOODGAME_TIME) + 0.3) / 0.3))
		p = { squat = 0.06, lean = 0.12 * g, arm = 0.15, bend = 0.2 }
		p.shake = (1 - g) * -1.2 + g * math.sin(t * 14) * 0.13
	elseif phase == "turn" then
		foot, yaw = spot, 1
		p = { squat = 0.32, lean = 0.4, arm = 0.6, bend = 1.3 }
	elseif phase == "ready" or phase == "fight" then
		foot, yaw = spot, 1
		a, side = b.a, b.s
		local r = math.sqrt(a * a + side * side)
		local panic = math.clamp((r - 0.35) / 0.5, 0, 1)
		p = { squat = 0.36 + idle * 0.5, lean = 0.4, arm = 0.7 + panic * (0.9 + math.sin(now * 17 + s) * 0.6), bend = 1.4 - panic * 1.1, wide = panic * 0.9 }
		if f.wind >= 0 then -- 予備動作: 腰を引いて沈む
			p.squat, p.lean, p.arm = 0.36 + f.wind * 0.3, 0.4 + f.wind * 0.35, 0.7 - f.wind * 1.1
			a = a + f.wind * 0.22
		end
		if kick[s] > 0.01 then -- お尻を突き出す
			p.lean, p.arm = p.lean + kick[s] * 0.35, p.arm + kick[s] * 0.5
			a = a - kick[s] * 0.34
		end
		angle = math.sqrt(a * a + side * side) * LEAN_ANGLE
		p.counter, p.plant = 0.65, 1
	elseif phase == "result" and st.winner then
		foot, yaw = spot, 1
		if s == st.winner then
			local g = smooth(t / 0.7)
			foot, yaw = Vector3.new(dir * BACK * (1 - g), Stage.TOP + math.abs(math.sin(t * 7)) * 0.6 * g, 0), 1 - g
			a, side = b.a * (1 - g), b.s * (1 - g)
			angle = math.sqrt(a * a + side * side) * LEAN_ANGLE
			p = { squat = 0.1, lean = 0, cheer = math.sin(t * 14) * 0.2, plant = 1 - g }
		else
			-- 足場からマットへ「ぽよん」と落ちて、すぐ起き上がる
			local fall = st.fall or { a = 1, s = 0 }
			local g = math.min(1, t / 0.6)
			local after = math.max(0, t - 0.6)
			local up = smooth((t - 1.8) / 0.7)
			a, side = fall.a, fall.s
			angle = (LEAN_ANGLE + (1.5 - LEAN_ANGLE) * g) * (1 - up)
			local out = 3.3 * g ^ 1.5
			local hop = after > 0 and math.abs(math.sin(after * 5.2)) * 1.8 * math.exp(-after * 2.4) or 0
			foot = spot + Vector3.new(dir * a * out, (Stage.MAT + 0.35 * (1 - up) - Stage.TOP) * g * g + hop, dir * side * out)
			p = { squat = 0.2, lean = 0, arm = 2.2 * (1 - up) + 0.3, bend = 0.4, wide = 0.7 * (1 - up) }
			if after > 0 and not bounced then
				bounced = true
				play("boing", 0.8)
			end
		end
	end
	-- 足もとを支点に、体全体を倒す
	local face = CFrame.lookAt(Vector3.zero, Vector3.new(-dir, 0, 0)) * A(0, yaw * math.pi, 0)
	local dx, dz = dir * a, dir * side
	local r = math.sqrt(dx * dx + dz * dz)
	local tilt = r > 1e-4 and CFrame.fromAxisAngle(Vector3.new(dz / r, 0, -dx / r), angle) or CFrame.new()
	p.tilt = face:Inverse() * tilt * face
	local pivot = foot + Vector3.new(0, 0.2, math.clamp(dz * 3, -1, 1) * 0.36 * math.min(1, angle * 3)) -- 傾いた側の足に体重が乗る
	local hip = foot + Vector3.new(0, Stage.HIP - drop(p.squat or 0), 0)
	local goal = CFrame.new(pivot) * tilt * CFrame.new(hip - pivot) * face
	-- 場面が変わるときは、ぴょんと跳んで次の場所へ
	local hopTime = phase == "turn" and 0.75 or 0.45
	local k = (now - movedAt) / hopTime
	if k < 1 and from[s] and (phase == "turn" or phase == "goodgame" or phase == "shake") then
		goal = from[s]:Lerp(goal, smooth(k)) + Vector3.new(0, math.sin(math.clamp(k, 0, 1) * math.pi) * (phase == "turn" and 2.2 or 1), 0)
	end
	last[s] = goal
	rig.root.CFrame = goal
	pose(rig, p)
end

---------------------------------------------------------------- 毎フレーム
local camera = workspace.CurrentCamera
local function show(phase, t)
	local you, playing = st.you or 0, (st.you or 0) > 0
	for s = 1, 2 do
		local bar = bars[flip() == 1 and s or 3 - s] -- 自分はいつも左
		local r = math.sqrt(seen[s].a ^ 2 + seen[s].s ^ 2)
		bar.name.Text = st.names[s] or ""
		bar.fill.Size = UDim2.fromScale(math.clamp(1 - r, 0, 1), 1)
		bar.fill.BackgroundColor3 = r > C.SAFE and Color3.fromRGB(230, 60, 40) or Stage.COLORS[s]
		for i, pip in ipairs(bar.pips) do
			pip.BackgroundColor3 = st.wins[s] >= i and Color3.fromRGB(255, 214, 74) or INK
		end
	end
	top.Visible = phase ~= "waiting"
	clock.Text = phase == "fight" and tostring(math.max(0, math.ceil(C.FIGHT_LIMIT - t))) or (phase ~= "waiting" and "ROUND " .. (st.round or 1) or "")
	local main, sub = "", ""
	if phase == "waiting" then
		main, sub = C.TITLE, C.TAGLINE
	elseif phase == "shake" then
		main = "SHAKE HANDS!"
		sub = playing and (st.ok[you] and "Waiting for the other player..." or "Press the button to shake") or ""
	elseif phase == "turn" then
		main = "BACK TO BACK!"
	elseif phase == "ready" then
		main, sub = "READY...", playing and "Wait for NOKOTTA!" or ""
	elseif phase == "rematch" then
		main = "REMATCH?   " .. math.max(0, math.ceil(C.REMATCH_LIMIT - t))
	end
	if os.clock() < flashUntil then
		main, sub = flash, ""
	end
	if playing and (phase == "goodgame" or phase == "rematch") then
		sub = newsText
	elseif phase == "turn" then
		newsText = ""
	end
	big.Text, small.Text = main, sub
	canShop = not playing or phase == "shake" or phase == "goodgame" or phase == "rematch" -- 試合の間は開けない
	shop.allow(canShop, guide.open)
	guide.allow(canShop, shop.open)
	big.Visible, small.Visible = not reading(), not reading()
	clock.Visible = not (short and main ~= "") -- 背の低い画面では、大きな文字に場所をゆずる
	tag.Size = main == "" and UDim2.fromScale(2.4, 0.8) or UDim2.fromScale(0, 0) -- 大きな文字と重ねない
	if not playing and phase ~= "waiting" and sub == "" then
		small.Text = "Watching - you are next in line"
	end
	if phase == "waiting" and os.clock() >= flashUntil then
		small.Text = C.TAGLINE .. "\nLooking for an opponent..."
	end
	local fight = playing and (phase == "ready" or phase == "fight" or phase == "turn")
	pad.Visible, pushB.Visible, gauge.Visible = fight, fight, fight
	local move = playing and Shop.move(st.moves[you])
	speB.Visible = fight and move ~= nil and phase == "fight"
	if speB.Visible then
		local ready = st.f[you].special
		speT.Text = move.name
		speH.Text = ready and HINT.special[kind] or "used"
		speB.BackgroundTransparency = ready and 0 or 0.6
	end
	actB.Visible = not reading() and playing and (phase == "shake" or phase == "rematch") and not st.ok[you]
	levels.Visible = mine ~= nil and not reading() and (phase == "waiting" or playing and st.cpu ~= nil and st.cpu[3 - you] and (phase == "shake" or phase == "rematch"))
	if levels.Visible then
		placeLevels()
		levelT.Text = "CPU LEVEL" .. (kind == "keys" and "   1  2  3" or kind == "pad" and "   D-PAD" or "")
		for id, l in pairs(levelB) do
			local on = mine.level == id
			l.b.BackgroundColor3 = on and YELLOW or INK
			l.t.TextColor3 = on and INK or WHITE
		end
	end
	actT.Text = phase == "rematch" and "REMATCH" or "SHAKE"
	actH.Text = HINT.action[kind]
	if playing then
		local me, b = st.f[you], seen[you]
		local r = math.sqrt(b.a ^ 2 + b.s ^ 2)
		dot.Position = UDim2.fromScale(0.5 - b.a * 0.5, 0.5 - b.s * 0.5) -- 左＝相手から離れる向き
		dot.BackgroundColor3 = r > C.TIP and Color3.fromRGB(255, 70, 40) or (r > C.SAFE and YELLOW or WHITE)
		rim.Color = r > C.SAFE and Color3.fromRGB(255, 70, 40) or WHITE
		local now = me.chance and math.sin(os.clock() * 24) > 0
		-- 届く位置なら明るく、相手がそれていて空振りする位置なら暗く。押し返すチャンスは点滅
		local reach = Logic.inReach(C, b, seen[3 - you])
		pushB.BackgroundColor3 = now and WHITE or me.chance and YELLOW or (reach and Color3.fromRGB(255, 122, 40) or Color3.fromRGB(150, 84, 50))
		pushH.Text = me.chance and "NOW!" or HINT.push[kind]
		for name, arrow in pairs(arrows) do
			arrow.TextColor3 = down[name] and YELLOW or WHITE
		end
		tag.Adornee = rigs[you].parts.Head
	end
	tag.Enabled = playing and phase ~= "waiting"
end

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
end)

RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local since = math.min(now - got, 0.2)
	local t = st.t + since
	if st.phase ~= lastPhase then
		lastPhase, movedAt = st.phase, now
		from[1], from[2] = last[1], last[2]
	end
	local live = st.phase == "ready" or st.phase == "fight" or st.phase == "result"
	for s = 1, 2 do
		local f, b, ease = st.f[s], seen[s], 1 - math.exp(-dt * 24)
		local ahead = st.phase == "fight" and since or 0
		b.a = b.a + ((live and f.a + f.va * (st.pace or C.PACE) * ahead or 0) - b.a) * ease
		b.s = b.s + ((live and f.s + f.vs * (st.pace or C.PACE) * ahead or 0) - b.s) * ease
	end
	for s = 1, 2 do
		kick[s] = kick[s] * math.exp(-dt * 9)
		drawRig(s, now, t)
	end
	if st.phase == "fight" then
		gyoji(now)
	end
	shake = shake * math.exp(-dt * 8)
	boil(now)
	playBand(now, (voiceNow and voiceNow.IsPlaying) and 0.45 or ({ fight = 1, result = 1, waiting = 0.8 })[st.phase] or 0.7, st.phase, t) -- 声が出ている間は少し下げる
	local excited = st.phase == "result" and 1 or (st.phase == "fight" and 0.35 or 0.1)
	for i, c in ipairs(crowd) do
		if (i + math.floor(now * 60)) % 3 == 0 then -- 観客は3フレームに1回ずつ動かして軽くする
			c.part.CFrame = c.base + Vector3.new(0, math.abs(math.sin(now * 5 + c.seed)) * 1.8 * excited, 0)
		end
	end
	camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local size = camera.ViewportSize
	fit(size.X, size.Y)
	local dist = 15 * math.max(1, 1.05 / math.max(0.4, size.X / math.max(1, size.Y))) -- 縦画面では引く
	local aim = 0
	if st.phase == "result" and st.fall and st.winner and st.reason ~= "time" then -- 落ちた方を少し追う
		aim = ((3 - st.winner) == 1 and -1 or 1) * flip() * st.fall.a * 2.2
	end
	lookX = lookX + (aim - lookX) * (1 - math.exp(-dt * 5))
	local greet = st.phase == "shake" or st.phase == "shaking" or st.phase == "goodgame" or st.phase == "rematch"
		or (st.phase == "result" and st.fall and st.winner and st.fall.s * ((3 - st.winner) == 1 and -1 or 1) * flip() > 0.5) -- 手前に落ちたときも
	greetK = greetK + ((greet and 1 or 0) - greetK) * (1 - math.exp(-dt * 5)) -- 握手の間は少し手前と下を写す
	local look = Vector3.new(lookX, Stage.TOP + 1.9 - 2.1 * greetK, 2.4 * greetK)
	dist = dist + 2.5 * greetK
	local jolt = Vector3.new(math.sin(now * 71), math.sin(now * 83), 0) * shake * 0.5
	camera.FieldOfView = 50
	camera.CFrame = CFrame.lookAt(look + Vector3.new(0, dist * 0.42, dist) + jolt, look + jolt)
	show(st.phase, t)
end)
