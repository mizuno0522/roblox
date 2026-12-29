-- EikenClient (LocalScript in StarterPlayerScripts)
-- 英検5級 モンスターアイランド の画面（ホーム・バトル・けっか・ペットショップ・バッジ）をつくる。
-- 正誤とコインはサーバーが決める。クライアントは表示と演出だけ。

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local TextChatService = game:GetService("TextChatService")

local player = Players.LocalPlayer
local Data = require(ReplicatedStorage:WaitForChild("EikenData"))
local Remotes = ReplicatedStorage:WaitForChild("EikenRemotes")

math.randomseed(os.clock() * 1000)

---------------------------------------------------------------------------
-- 色・フォント
---------------------------------------------------------------------------
local C = {
	bg = Color3.fromRGB(255, 250, 238),
	panel = Color3.fromRGB(255, 255, 255),
	ink = Color3.fromRGB(50, 50, 70),
	sub = Color3.fromRGB(120, 120, 140),
	blue = Color3.fromRGB(70, 150, 255),
	green = Color3.fromRGB(80, 200, 110),
	red = Color3.fromRGB(240, 90, 90),
	yellow = Color3.fromRGB(255, 205, 60),
	gray = Color3.fromRGB(215, 215, 225),
	choice = Color3.fromRGB(235, 243, 255),
}
local FONT = Enum.Font.GothamBold
local FONT_BLACK = Enum.Font.GothamBlack

local function new(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(parent, r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 14) }, parent)
end

local function stroke(parent, color, thickness)
	return new("UIStroke", {
		Color = color or C.gray,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function label(parent, props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = C.ink,
		TextScaled = true,
		TextWrapped = true,
	}, parent)
	for k, v in pairs(props) do
		l[k] = v
	end
	return l
end

local function textSize(l, max)
	new("UITextSizeConstraint", { MaxTextSize = max }, l)
	return l
end

local function button(parent, props, onClick)
	local b = new("TextButton", {
		Font = FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextWrapped = true,
		AutoButtonColor = true,
		BackgroundColor3 = C.blue,
	}, parent)
	for k, v in pairs(props) do
		b[k] = v
	end
	corner(b, 14)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
	}, b)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

local function tween(inst, time, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

---------------------------------------------------------------------------
-- 音（効果音）と よみあげ（Text-to-Speech）
---------------------------------------------------------------------------
local function sfx(speed, volume)
	local s = new("Sound", {
		SoundId = "rbxasset://sounds/electronicpingshort.wav",
		PlaybackSpeed = speed or 1,
		Volume = volume or 0.6,
	}, SoundService)
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
	task.delay(3, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

local function sfxCorrect()
	sfx(1.3)
	task.delay(0.09, sfx, 1.7)
end
local function sfxWrong()
	sfx(0.55, 0.5)
end
local function sfxFanfare()
	for i, sp in ipairs({ 1, 1.25, 1.5, 2 }) do
		task.delay((i - 1) * 0.12, sfx, sp, 0.7)
	end
end

local ttsEnabled = true -- ホーム画面で ON/OFF
local ttsBroken = false -- この環境で使えないとわかったら true
local speakButtons = {}

local function refreshSpeakButtons()
	for _, b in ipairs(speakButtons) do
		b.Visible = ttsEnabled and not ttsBroken
	end
end

local ttsNotify -- あとで toast を使って、よみあげの失敗を画面に出す
local ttsWarnedAt = -999
local function ttsFail(reason)
	warn("[Eiken] よみあげが再生できません:", reason)
	if ttsNotify and os.clock() - ttsWarnedAt > 60 then -- お知らせは1分に1回まで
		ttsWarnedAt = os.clock()
		ttsNotify(reason)
	end
end

-- Roblox の よみあげは、1分あたりの回数に上限がある（1人で遊ぶと 1分に7回くらい）。
-- 一度つくった音声はとっておいて使い回し、新しくつくる回数をおさえる。
local ttsCache = {} -- text → 読みこみ済みの AudioTextToSpeech
local ttsCacheOrder = {}
local ttsRequests = {} -- 新しくつくった時刻（直近1分）
local TTS_AUTO_PER_MIN = 4 -- 自動のよみあげは1分に4回まで（🔊ボタンのぶんを残しておく）
local TTS_MAX_PER_MIN = 6
local TTS_VOICE = "4"

local function ttsRecentCount()
	local now = os.clock()
	local keep = {}
	for _, t in ipairs(ttsRequests) do
		if now - t < 60 then
			table.insert(keep, t)
		end
	end
	ttsRequests = keep
	return #keep
end

local function newTts(text)
	local tts = Instance.new("AudioTextToSpeech")
	-- 英語の音声を聞かせたいので、自動翻訳（日本語に訳してから読む）をしない
	pcall(function()
		tts.AutoLocalize = false
	end)
	-- 声の種類（"1"〜"10"）。指定しないと音声が作られないことがある。"4" = アメリカ英語・女性
	pcall(function()
		tts.VoiceId = TTS_VOICE
	end)
	tts.Text = text
	pcall(function()
		tts.Speed = 0.85
	end)
	pcall(function()
		tts.Volume = 1
	end)
	local out = Instance.new("AudioDeviceOutput")
	out.Parent = tts
	local wire = Instance.new("Wire")
	wire.SourceInstance = tts
	wire.TargetInstance = out
	wire.Parent = tts
	tts.Parent = SoundService
	return tts
end

local function loadTts(tts)
	local status, done = nil, false
	task.spawn(function()
		local okLoad, st = pcall(function()
			return tts:LoadAsync()
		end)
		status = okLoad and st or ("LoadAsync: " .. tostring(st))
		done = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < 8 do
		task.wait(0.1)
	end
	if not done then
		return "Timeout"
	end
	return status
end

local function speak(text, manual)
	if not text or not ttsEnabled or ttsBroken then
		return
	end
	task.spawn(function()
		local cached = ttsCache[text]
		if cached and cached.Parent then
			pcall(function()
				cached:Stop()
				cached.TimePosition = 0
			end)
			cached:Play()
			return
		end
		local n = ttsRecentCount()
		if n >= TTS_MAX_PER_MIN or (not manual and n >= TTS_AUTO_PER_MIN) then
			if manual then
				ttsFail("RateLimit")
			end
			return -- 自動のよみあげは、だまってお休み
		end
		table.insert(ttsRequests, os.clock())
		local ok, tts = pcall(newTts, text)
		if not ok then
			ttsBroken = true -- この環境には よみあげの仕組みがない
			refreshSpeakButtons()
			ttsFail(tostring(tts))
			return
		end
		local status = loadTts(tts)
		if status ~= Enum.AssetFetchStatus.Success then
			-- 読みこみに失敗しても、Play で読めることがあるので試してみる
			pcall(function()
				tts:Play()
			end)
			task.wait(3)
			local played = false
			pcall(function()
				played = tts.TimeLength > 0 or tts.TimePosition > 0
			end)
			if not played then
				ttsFail(typeof(status) == "EnumItem" and status.Name or tostring(status))
				tts:Destroy()
			end
			return
		end
		ttsCache[text] = tts
		table.insert(ttsCacheOrder, text)
		if #ttsCacheOrder > 60 then
			local old = table.remove(ttsCacheOrder, 1)
			if ttsCache[old] then
				ttsCache[old]:Destroy()
				ttsCache[old] = nil
			end
		end
		tts:Play()
	end)
end

-- モンスターの絵：画像があれば画像、なければ絵文字。mood = "happy" / "hit" / "dizzy"
local function hasArt(monster)
	return monster and monster.images and monster.images.happy and monster.images.happy ~= ""
end
local function setMonsterArt(lbl, monster, mood)
	local art = lbl:FindFirstChild("Art")
	if hasArt(monster) then
		local img = monster.images[mood]
		if not img or img == "" then
			img = monster.images.happy
		end
		if not art then
			art = new("ImageLabel", {
				Name = "Art",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
			}, lbl)
		end
		art.Image = img
		art.Visible = true
		lbl.Text = ""
	else
		if art then
			art.Visible = false
		end
		lbl.Text = mood == "dizzy" and "😵" or monster.icon
	end
end

---------------------------------------------------------------------------
-- 画面のわく
---------------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "EikenGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))
-- 英語の問題文や選択肢が自動翻訳されると答えが変わってしまうので、この画面は自動翻訳しない
gui.AutoLocalize = false
gui.DescendantAdded:Connect(function(d)
	if d:IsA("GuiBase2d") then
		d.AutoLocalize = false
	end
end)

local W, H = 960, 640
local panel = new("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = C.bg,
}, gui)
corner(panel, 24)
stroke(panel, Color3.fromRGB(255, 200, 120), 4)
local panelScale = new("UIScale", {}, panel)

local openButton = button(gui, {
	Name = "OpenButton",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(300, 64),
	BackgroundColor3 = Color3.fromRGB(255, 140, 60),
	Text = "⚔️ バトルにいく！",
	Visible = false,
})
local openScale = new("UIScale", {}, openButton)

-- トースト（バッジ・ランクアップのお知らせ）
local toastHolder = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(520, 400),
	BackgroundTransparency = 1,
	ZIndex = 50,
}, gui)
new("UIListLayout", {
	Padding = UDim.new(0, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, toastHolder)
local toastScale = new("UIScale", {}, toastHolder)

while not Workspace.CurrentCamera do
	task.wait()
end
local function rescale()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	-- 上の Roblox メニュー（チャットボタンなど）に重ならないよう、その下の空きにおさめる
	local topInset = 0
	local ok, inset = pcall(function()
		return GuiService:GetGuiInset()
	end)
	if ok and inset then
		topInset = inset.Y
	end
	local s = math.min(vp.X / (W + 40), (vp.Y - topInset) / (H + 24), 1.4)
	panelScale.Scale = s
	panel.Position = UDim2.new(0.5, 0, 0.5, topInset / 2)
	openScale.Scale = math.max(s, 0.6)
	toastScale.Scale = math.max(s, 0.6)
end
rescale()
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

-- 画面をひらいている間は Roblox のチャット欄をかくす
-- （スマホでは左上のチャット欄が「たんご」ボタンに重なり、タップがチャットに取られるため）
local function setChatVisible(visible)
	pcall(function()
		local win = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
		if win then
			win.Enabled = visible
		end
		local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
		if bar then
			bar.Enabled = visible
		end
	end)
end

local function setPanelOpen(open)
	panel.Visible = open
	openButton.Visible = not open
	setChatVisible(not open)
end

local function toast(icon, title, sub, color)
	local f = new("Frame", {
		Size = UDim2.fromOffset(500, 78),
		BackgroundColor3 = color or Color3.fromRGB(255, 245, 200),
		ZIndex = 50,
	}, toastHolder)
	corner(f, 16)
	stroke(f, C.yellow, 3)
	label(f, { Text = icon, Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(8, 7), ZIndex = 51 })
	textSize(label(f, {
		Text = title, Size = UDim2.fromOffset(410, 40), Position = UDim2.fromOffset(80, 4),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 51,
	}), 30)
	textSize(label(f, {
		Text = sub or "", Size = UDim2.fromOffset(410, 28), Position = UDim2.fromOffset(80, 44),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, ZIndex = 51,
	}), 22)
	local sc = new("UIScale", { Scale = 0.3 }, f)
	tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3.5, function()
		tween(sc, 0.25, { Scale = 0 })
		task.wait(0.3)
		f:Destroy()
	end)
end
ttsNotify = function(reason)
	local busy = reason == "RateLimit" or string.find(reason, "Quota") or string.find(reason, "Limit") or string.find(reason, "Throttl")
	local title = busy and "よみあげ、ちょっと おやすみ中" or "よみあげが ながれません"
	local sub = busy and "1ぷん まってから 🔊 を おしてね" or ("りゆう：" .. reason)
	toast("🔇", title, sub, Color3.fromRGB(255, 230, 230))
end

-- 紙ふぶき
local function confetti(count)
	local colors = { C.red, C.yellow, C.green, C.blue, Color3.fromRGB(200, 120, 255), Color3.fromRGB(255, 140, 200) }
	for _ = 1, count or 40 do
		local p = new("Frame", {
			Size = UDim2.fromOffset(math.random(8, 16), math.random(8, 16)),
			Position = UDim2.fromScale(math.random(), -0.05),
			BackgroundColor3 = colors[math.random(#colors)],
			Rotation = math.random(0, 360),
			BorderSizePixel = 0,
			ZIndex = 60,
		}, gui)
		local t = math.random(15, 30) / 10
		tween(p, t, {
			Position = UDim2.fromScale(p.Position.X.Scale + (math.random() - 0.5) * 0.3, 1.05),
			Rotation = p.Rotation + math.random(-360, 360),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(t, function()
			p:Destroy()
		end)
	end
end

---------------------------------------------------------------------------
-- プロフィール
---------------------------------------------------------------------------
local profile = nil
local refreshHome -- 後で定義

local function setProfile(p)
	if p then
		profile = p
		if refreshHome then
			refreshHome()
		end
	end
end

local function announce(res)
	if not res then
		return
	end
	if res.chest then
		sfxFanfare()
		confetti(30)
		toast("🎁", "たからばこ ゲット！", "きょうの もくひょう たっせい！ +" .. Data.COINS_DAILY_CHEST .. " コイン")
	end
	if res.rankUp then
		sfxFanfare()
		confetti(50)
		toast("🏅", "ランクアップ！", "「" .. res.rankUp .. "」に なった！", Color3.fromRGB(220, 240, 255))
	end
	for _, id in ipairs(res.newBadges or {}) do
		local b = Data.BADGE_BY_ID[id]
		if b then
			toast(b.icon, "バッジ ゲット！ " .. b.name, b.desc)
		end
	end
end

---------------------------------------------------------------------------
-- 画面（スクリーン）
---------------------------------------------------------------------------
local screens = {}
local function makeScreen(name)
	local f = new("Frame", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, panel)
	screens[name] = f
	return f
end
local function show(name)
	for n, f in pairs(screens) do
		f.Visible = (n == name)
	end
end

local startBattle -- 後で定義

---------------------------------------------------------------------------
-- ホーム
---------------------------------------------------------------------------
local home = makeScreen("Home")
textSize(label(home, {
	Text = "⚔️ えいけん5級 モンスターアイランド",
	Size = UDim2.fromOffset(640, 50), Position = UDim2.fromOffset(28, 14),
	TextXAlignment = Enum.TextXAlignment.Left, Font = FONT_BLACK,
}), 36)
local coinLabel = textSize(label(home, {
	Text = "💰 0", Size = UDim2.fromOffset(170, 44), Position = UDim2.fromOffset(700, 18),
	TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(210, 150, 0),
}), 34)
-- とじるボタン（「✕」の文字はフォントにないので、白い棒2本で ✕ をかく）
local closeBtn = button(home, {
	Text = "", Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(892, 14),
	BackgroundColor3 = C.sub,
}, function()
	setPanelOpen(false)
end)
for _, rot in ipairs({ 45, -45 }) do
	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(30, 6),
		Rotation = rot,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, closeBtn)
	corner(bar, 3)
end

local function progressBar(parent, pos, size, color)
	local bg = new("Frame", { Position = pos, Size = size, BackgroundColor3 = C.gray }, parent)
	corner(bg, 10)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color }, bg)
	corner(fill, 10)
	return fill
end

-- ランク
local rankLabel = textSize(label(home, {
	Text = "", Size = UDim2.fromOffset(440, 30), Position = UDim2.fromOffset(28, 72),
	TextXAlignment = Enum.TextXAlignment.Left,
}), 24)
local rankFill = progressBar(home, UDim2.fromOffset(28, 106), UDim2.fromOffset(430, 16), C.blue)
-- 1日のもくひょう
local dailyLabel = textSize(label(home, {
	Text = "", Size = UDim2.fromOffset(440, 30), Position = UDim2.fromOffset(490, 72),
	TextXAlignment = Enum.TextXAlignment.Left,
}), 24)
local dailyFill = progressBar(home, UDim2.fromOffset(490, 106), UDim2.fromOffset(440, 16), C.green)

-- モンスターカード
local cardRefs = {}
for i, mode in ipairs(Data.MODES) do
	local m = Data.MONSTERS[mode.key]
	local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
	local card = new("TextButton", {
		Text = "",
		AutoButtonColor = true,
		Position = UDim2.fromOffset(28 + col * 305, 140 + row * 195),
		Size = UDim2.fromOffset(290, 180),
		BackgroundColor3 = mode.color,
	}, home)
	corner(card, 20)
	stroke(card, Color3.new(1, 1, 1), 3)
	setMonsterArt(label(card, { Text = m.icon, Size = UDim2.fromOffset(90, 90), Position = UDim2.fromOffset(12, 14) }), m, "happy")
	textSize(label(card, {
		Text = mode.icon .. " " .. mode.name, Size = UDim2.fromOffset(180, 40), Position = UDim2.fromOffset(104, 14),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.new(1, 1, 1), Font = FONT_BLACK,
	}), 30)
	textSize(label(card, {
		Text = "VS " .. m.name, Size = UDim2.fromOffset(180, 26), Position = UDim2.fromOffset(104, 56),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.new(1, 1, 1),
	}), 20)
	local stars = textSize(label(card, {
		Text = "☆☆☆", Size = UDim2.fromOffset(180, 34), Position = UDim2.fromOffset(104, 84),
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 250, 180),
	}), 30)
	local desc = textSize(label(card, {
		Text = mode.desc, Size = UDim2.fromOffset(266, 40), Position = UDim2.fromOffset(12, 128),
		TextColor3 = Color3.new(1, 1, 1),
	}), 22)
	card.Activated:Connect(function()
		startBattle(mode.key)
	end)
	cardRefs[mode.key] = { card = card, stars = stars, desc = desc }
end

button(home, {
	Text = "🛒 ペットショップ", Size = UDim2.fromOffset(280, 64), Position = UDim2.fromOffset(28, 548),
	BackgroundColor3 = Color3.fromRGB(255, 150, 70),
}, function()
	show("Shop")
	refreshHome()
end)
button(home, {
	Text = "🏅 バッジ", Size = UDim2.fromOffset(280, 64), Position = UDim2.fromOffset(340, 548),
	BackgroundColor3 = Color3.fromRGB(240, 180, 40),
}, function()
	show("Badges")
	refreshHome()
end)
local ttsToggle = button(home, {
	Text = "🔊 よみあげ ON", Size = UDim2.fromOffset(280, 64), Position = UDim2.fromOffset(652, 548),
	BackgroundColor3 = Color3.fromRGB(110, 190, 160),
})
ttsToggle.Activated:Connect(function()
	ttsEnabled = not ttsEnabled
	ttsToggle.Text = ttsEnabled and "🔊 よみあげ ON" or "🔇 よみあげ OFF"
	refreshSpeakButtons()
	if ttsEnabled then
		speak("Hello! Let's study English!")
	end
end)

---------------------------------------------------------------------------
-- ペットショップ
---------------------------------------------------------------------------
local shop = makeScreen("Shop")
textSize(label(shop, {
	Text = "🛒 ペットショップ", Size = UDim2.fromOffset(500, 50), Position = UDim2.fromOffset(28, 14),
	TextXAlignment = Enum.TextXAlignment.Left, Font = FONT_BLACK,
}), 36)
local shopCoin = textSize(label(shop, {
	Text = "💰 0", Size = UDim2.fromOffset(200, 44), Position = UDim2.fromOffset(560, 18),
	TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(210, 150, 0),
}), 34)
button(shop, {
	Text = "◀ もどる", Size = UDim2.fromOffset(150, 52), Position = UDim2.fromOffset(790, 14), BackgroundColor3 = C.sub,
}, function()
	show("Home")
end)
textSize(label(shop, {
	Text = "もんだいに せいかいして コインを ためよう！ かったペットは いっしょに ついてくるよ",
	Size = UDim2.fromOffset(900, 30), Position = UDim2.fromOffset(28, 70), TextColor3 = C.sub,
	TextXAlignment = Enum.TextXAlignment.Left,
}), 22)

local petRefs = {}
for i, pet in ipairs(Data.PETS) do
	local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
	local card = new("Frame", {
		Position = UDim2.fromOffset(28 + col * 228, 112 + row * 260),
		Size = UDim2.fromOffset(214, 246),
		BackgroundColor3 = C.panel,
	}, shop)
	corner(card, 18)
	local cs = stroke(card, C.gray, 3)
	label(card, { Text = pet.icon, Size = UDim2.fromOffset(110, 110), Position = UDim2.fromOffset(52, 10) })
	textSize(label(card, { Text = pet.name, Size = UDim2.fromOffset(194, 34), Position = UDim2.fromOffset(10, 122) }), 28)
	textSize(label(card, {
		Text = "💰 " .. pet.price, Size = UDim2.fromOffset(194, 28), Position = UDim2.fromOffset(10, 156),
		TextColor3 = Color3.fromRGB(200, 140, 0),
	}), 24)
	local btn = button(card, {
		Text = "かう", Size = UDim2.fromOffset(180, 46), Position = UDim2.fromOffset(17, 190),
		BackgroundColor3 = C.green,
	})
	btn.Activated:Connect(function()
		if not profile then
			return
		end
		if profile.pets[pet.id] then
			local target = if profile.equipped == pet.id then nil else pet.id
			local ok, p = pcall(function()
				return Remotes.EquipPet:InvokeServer(target)
			end)
			if ok then
				setProfile(p)
			end
		else
			local ok, res = pcall(function()
				return Remotes.BuyPet:InvokeServer(pet.id)
			end)
			if ok and res then
				if res.ok then
					sfxFanfare()
					confetti(40)
					toast(pet.icon, pet.name .. " が なかまに なった！", "いっしょに べんきょうしよう！")
					setProfile(res.profile)
					announce(res)
				else
					sfxWrong()
					toast("💦", "まだ かえないよ", res.msg, Color3.fromRGB(255, 230, 230))
				end
			end
		end
	end)
	petRefs[pet.id] = { btn = btn, stroke = cs }
end

---------------------------------------------------------------------------
-- バッジ
---------------------------------------------------------------------------
local badgesScreen = makeScreen("Badges")
local badgeTitle = textSize(label(badgesScreen, {
	Text = "🏅 バッジ", Size = UDim2.fromOffset(600, 50), Position = UDim2.fromOffset(28, 14),
	TextXAlignment = Enum.TextXAlignment.Left, Font = FONT_BLACK,
}), 36)
button(badgesScreen, {
	Text = "◀ もどる", Size = UDim2.fromOffset(150, 52), Position = UDim2.fromOffset(790, 14), BackgroundColor3 = C.sub,
}, function()
	show("Home")
end)
local badgeRefs = {}
for i, b in ipairs(Data.BADGES) do
	local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
	local card = new("Frame", {
		Position = UDim2.fromOffset(28 + col * 182, 84 + row * 182),
		Size = UDim2.fromOffset(170, 170),
		BackgroundColor3 = C.panel,
	}, badgesScreen)
	corner(card, 18)
	local cs = stroke(card, C.gray, 3)
	local icon = label(card, { Text = b.icon, Size = UDim2.fromOffset(80, 80), Position = UDim2.fromOffset(45, 8) })
	local name = textSize(label(card, { Text = b.name, Size = UDim2.fromOffset(156, 30), Position = UDim2.fromOffset(7, 92) }), 22)
	textSize(label(card, {
		Text = b.desc, Size = UDim2.fromOffset(156, 40), Position = UDim2.fromOffset(7, 124), TextColor3 = C.sub,
	}), 16)
	badgeRefs[b.id] = { icon = icon, name = name, stroke = cs, card = card }
end

refreshHome = function()
	if not profile then
		return
	end
	coinLabel.Text = "💰 " .. profile.coins
	shopCoin.Text = "💰 " .. profile.coins

	if profile.nextRankAt then
		local left = profile.nextRankAt - profile.totalCorrect
		rankLabel.Text = "🏅 " .. profile.rankName .. "　つぎの「" .. profile.nextRankName .. "」まで あと " .. left .. "問"
		rankFill.Size = UDim2.fromScale(math.clamp((profile.totalCorrect - profile.rankAt) / (profile.nextRankAt - profile.rankAt), 0, 1), 1)
	else
		rankLabel.Text = "🏅 " .. profile.rankName .. "　（さいこうランク！）"
		rankFill.Size = UDim2.fromScale(1, 1)
	end
	local dc = math.min(profile.dailyCount, profile.dailyGoal)
	dailyLabel.Text = (profile.dailyChest and "🎉" or "🎁") .. " きょうの もくひょう " .. dc .. " / " .. profile.dailyGoal .. "問"
		.. (profile.dailyChest and "　たっせい！" or "")
	dailyFill.Size = UDim2.fromScale(dc / profile.dailyGoal, 1)

	for key, ref in pairs(cardRefs) do
		local s = profile.stars[key] or 0
		ref.stars.Text = string.rep("★", s) .. string.rep("☆", 3 - s)
	end
	local weakCount = #profile.weakIds
	cardRefs.nigate.desc.Text = weakCount > 0 and ("にがて問題 " .. weakCount .. "問 に リベンジ") or "にがて問題は まだ ないよ"
	cardRefs.nigate.card.BackgroundTransparency = weakCount > 0 and 0 or 0.5

	for _, pet in ipairs(Data.PETS) do
		local ref = petRefs[pet.id]
		if profile.pets[pet.id] then
			local equipped = profile.equipped == pet.id
			ref.btn.Text = equipped and "つれている ✓" or "つれていく"
			ref.btn.BackgroundColor3 = equipped and C.blue or Color3.fromRGB(140, 170, 220)
			ref.stroke.Color = equipped and C.blue or C.gray
		else
			local canBuy = profile.coins >= pet.price
			ref.btn.Text = canBuy and "かう" or "コインが たりない"
			ref.btn.BackgroundColor3 = canBuy and C.green or C.gray
			ref.stroke.Color = C.gray
		end
	end

	local got = 0
	for _, b in ipairs(Data.BADGES) do
		local ref = badgeRefs[b.id]
		local has = profile.badges[b.id] == true
		if has then
			got += 1
		end
		ref.icon.Text = has and b.icon or "🔒"
		ref.name.TextColor3 = has and C.ink or C.sub
		ref.stroke.Color = has and C.yellow or C.gray
		ref.card.BackgroundColor3 = has and Color3.fromRGB(255, 250, 225) or Color3.fromRGB(240, 240, 245)
	end
	badgeTitle.Text = "🏅 バッジ　" .. got .. " / " .. #Data.BADGES
end

---------------------------------------------------------------------------
-- バトル画面
---------------------------------------------------------------------------
local battle = makeScreen("Battle")
local progressLabel = textSize(label(battle, {
	Text = "", Size = UDim2.fromOffset(300, 34), Position = UDim2.fromOffset(28, 14),
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub,
}), 26)
local quitButton = button(battle, {
	Text = "🏃 にげる", Size = UDim2.fromOffset(150, 46), Position = UDim2.fromOffset(790, 12), BackgroundColor3 = C.sub,
})

local monsterIcon = label(battle, { Text = "", Size = UDim2.fromOffset(130, 130), Position = UDim2.fromOffset(40, 50) })
local monsterIconScale = new("UIScale", {}, monsterIcon)
local monsterName = textSize(label(battle, {
	Text = "", Size = UDim2.fromOffset(460, 36), Position = UDim2.fromOffset(190, 62),
	TextXAlignment = Enum.TextXAlignment.Left, Font = FONT_BLACK,
}), 30)
local hpBg = new("Frame", { Position = UDim2.fromOffset(190, 106), Size = UDim2.fromOffset(460, 30), BackgroundColor3 = C.gray }, battle)
corner(hpBg, 12)
local hpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.red }, hpBg)
corner(hpFill, 12)
local hpText = textSize(label(hpBg, { Text = "", Size = UDim2.fromScale(1, 1), TextColor3 = Color3.new(1, 1, 1), ZIndex = 3 }), 22)
local damageLabel = textSize(label(battle, {
	Text = "", Size = UDim2.fromOffset(200, 50), Position = UDim2.fromOffset(5, 40),
	TextColor3 = C.red, Font = FONT_BLACK, TextStrokeTransparency = 0, TextStrokeColor3 = Color3.new(1, 1, 1),
	Visible = false, ZIndex = 5,
}), 40)
local comboLabel = textSize(label(battle, {
	Text = "", Size = UDim2.fromOffset(260, 60), Position = UDim2.fromOffset(680, 80),
	TextColor3 = Color3.fromRGB(255, 120, 30), Font = FONT_BLACK,
}), 40)
local comboScale = new("UIScale", {}, comboLabel)
local battleCoin = textSize(label(battle, {
	Text = "", Size = UDim2.fromOffset(260, 30), Position = UDim2.fromOffset(680, 146),
	TextColor3 = Color3.fromRGB(210, 150, 0),
}), 24)

local subLabel = textSize(label(battle, {
	Text = "", Size = UDim2.fromOffset(820, 30), Position = UDim2.fromOffset(40, 196),
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub,
}), 24)
local promptBox = new("Frame", {
	Position = UDim2.fromOffset(28, 230), Size = UDim2.fromOffset(904, 116), BackgroundColor3 = C.panel,
}, battle)
corner(promptBox, 18)
stroke(promptBox, C.gray, 2)
local promptLabel = textSize(label(promptBox, {
	Text = "", Size = UDim2.fromOffset(800, 100), Position = UDim2.fromOffset(18, 8),
	TextXAlignment = Enum.TextXAlignment.Left, Font = FONT_BLACK,
}), 44)
local speakButton = button(promptBox, {
	Text = "🔊", Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(826, 26),
	BackgroundColor3 = Color3.fromRGB(110, 190, 160),
})
table.insert(speakButtons, speakButton)

-- 4たく
local choiceButtons = {}
for i = 1, 4 do
	local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
	local b = button(battle, {
		Position = UDim2.fromOffset(28 + col * 460, 362 + row * 116),
		Size = UDim2.fromOffset(444, 104),
		BackgroundColor3 = C.choice,
		TextColor3 = C.ink,
		Text = "",
	})
	stroke(b, Color3.fromRGB(170, 200, 250), 3)
	textSize(b, 38)
	choiceButtons[i] = b
end

-- ならべかえ
local orderFrame = new("Frame", {
	Position = UDim2.fromOffset(28, 352), Size = UDim2.fromOffset(904, 280), BackgroundTransparency = 1, Visible = false,
}, battle)
local function flowArea(parent, y, h, color)
	local f = new("Frame", {
		Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(904, h), BackgroundColor3 = color,
	}, parent)
	corner(f, 16)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
	}, f)
	local layout = new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Top,
	}, f)
	pcall(function()
		layout.Wraps = true
	end)
	return f
end
local answerArea = flowArea(orderFrame, 0, 112, Color3.fromRGB(255, 245, 210))
local answerHint = textSize(label(answerArea, {
	Text = "↓ 下のことばを タップして ここに ならべよう", Size = UDim2.fromOffset(600, 40), TextColor3 = C.sub, LayoutOrder = 999,
}), 24)
local tileArea = flowArea(orderFrame, 118, 112, Color3.fromRGB(235, 243, 255))
local resetOrder = button(orderFrame, {
	Text = "↺ やりなおし", Size = UDim2.fromOffset(220, 44), Position = UDim2.fromOffset(0, 236), BackgroundColor3 = C.sub,
})
local checkOrder = button(orderFrame, {
	Text = "こたえあわせ ✔", Size = UDim2.fromOffset(300, 44), Position = UDim2.fromOffset(604, 236), BackgroundColor3 = C.green,
})

-- こたえあわせの結果
local feedback = new("Frame", {
	Position = UDim2.fromOffset(28, 356), Size = UDim2.fromOffset(904, 270), BackgroundColor3 = C.panel,
	Visible = false, ZIndex = 10,
}, battle)
corner(feedback, 20)
local feedbackStroke = stroke(feedback, C.green, 5)
local fbMark = textSize(label(feedback, {
	Text = "", Size = UDim2.fromOffset(600, 60), Position = UDim2.fromOffset(24, 12),
	TextXAlignment = Enum.TextXAlignment.Left, Font = FONT_BLACK, ZIndex = 11,
}), 48)
local fbAnswer = textSize(label(feedback, {
	Text = "", Size = UDim2.fromOffset(856, 50), Position = UDim2.fromOffset(24, 76),
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11,
}), 34)
local fbHint = textSize(label(feedback, {
	Text = "", Size = UDim2.fromOffset(856, 70), Position = UDim2.fromOffset(24, 128),
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.sub, ZIndex = 11,
}), 26)
local fbSpeak = button(feedback, {
	Text = "🔊 きく", Size = UDim2.fromOffset(170, 54), Position = UDim2.fromOffset(24, 204),
	BackgroundColor3 = Color3.fromRGB(110, 190, 160), ZIndex = 11,
})
table.insert(speakButtons, fbSpeak)
local fbNext = button(feedback, {
	Text = "つぎへ ▶", Size = UDim2.fromOffset(280, 58), Position = UDim2.fromOffset(600, 200),
	BackgroundColor3 = C.blue, ZIndex = 11,
})

---------------------------------------------------------------------------
-- けっか画面
---------------------------------------------------------------------------
local result = makeScreen("Result")
local resTitle = textSize(label(result, {
	Text = "", Size = UDim2.fromOffset(900, 70), Position = UDim2.fromOffset(30, 24), Font = FONT_BLACK,
}), 56)
local resMonster = label(result, { Text = "", Size = UDim2.fromOffset(140, 140), Position = UDim2.fromOffset(410, 100) })
local resStars = textSize(label(result, {
	Text = "", Size = UDim2.fromOffset(600, 70), Position = UDim2.fromOffset(180, 246), TextColor3 = C.yellow,
	TextStrokeTransparency = 0.6, Font = FONT_BLACK,
}), 64)
local resScore = textSize(label(result, {
	Text = "", Size = UDim2.fromOffset(900, 44), Position = UDim2.fromOffset(30, 320),
}), 36)
local resCoins = textSize(label(result, {
	Text = "", Size = UDim2.fromOffset(900, 40), Position = UDim2.fromOffset(30, 368), TextColor3 = Color3.fromRGB(210, 150, 0),
}), 32)
local resMsg = textSize(label(result, {
	Text = "", Size = UDim2.fromOffset(900, 70), Position = UDim2.fromOffset(30, 412), TextColor3 = C.sub,
}), 26)
local resAgain = button(result, {
	Text = "🔁 もういちど", Size = UDim2.fromOffset(320, 72), Position = UDim2.fromOffset(140, 520), BackgroundColor3 = C.green,
})
button(result, {
	Text = "🏠 ホームへ", Size = UDim2.fromOffset(320, 72), Position = UDim2.fromOffset(500, 520), BackgroundColor3 = C.blue,
}, function()
	show("Home")
	refreshHome()
end)

---------------------------------------------------------------------------
-- バトルの進行
---------------------------------------------------------------------------
local B = nil -- いまのバトルの状態

local function setHp(animated)
	local ratio = math.clamp(B.hp / B.maxHp, 0, 1)
	hpText.Text = "HP " .. math.max(B.hp, 0) .. " / " .. B.maxHp
	if animated then
		tween(hpFill, 0.4, { Size = UDim2.fromScale(ratio, 1) })
	else
		hpFill.Size = UDim2.fromScale(ratio, 1)
	end
	hpFill.BackgroundColor3 = ratio > 0.5 and C.green or (ratio > 0.2 and C.yellow or C.red)
end

local function popDamage(text, color)
	damageLabel.Text = text
	damageLabel.TextColor3 = color
	damageLabel.Position = UDim2.fromOffset(5, 60)
	damageLabel.Visible = true
	damageLabel.TextTransparency = 0
	tween(damageLabel, 0.8, { Position = UDim2.fromOffset(5, 10), TextTransparency = 1 })
	task.delay(0.8, function()
		damageLabel.Visible = false
	end)
end

local function shake(guiObject, base, amount)
	task.spawn(function()
		for i = 1, 6 do
			local dx = (i % 2 == 0 and 1 or -1) * amount
			guiObject.Position = base + UDim2.fromOffset(dx, 0)
			task.wait(0.04)
		end
		guiObject.Position = base
	end)
end

local function monsterHit(crit)
	tween(monsterIconScale, 0.08, { Scale = 0.8 })
	task.delay(0.1, function()
		tween(monsterIconScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	shake(monsterIcon, UDim2.fromOffset(40, 50), 10)
	if B and B.monster and hasArt(B.monster) and not B.defeated then
		setMonsterArt(monsterIcon, B.monster, "hit")
		task.delay(0.45, function()
			if B and B.monster and not B.defeated then
				setMonsterArt(monsterIcon, B.monster, "happy")
			end
		end)
	end
	popDamage(crit and ("クリティカル! -10") or "-10", crit and Color3.fromRGB(255, 120, 30) or C.red)
end

local function monsterAttack()
	tween(monsterIconScale, 0.12, { Scale = 1.35 })
	task.delay(0.15, function()
		tween(monsterIconScale, 0.2, { Scale = 1 })
	end)
	shake(panel, UDim2.fromScale(0.5, 0.5), 8)
	popDamage("ミス！", C.sub)
end

local function updateCombo()
	if B.streak >= 2 then
		comboLabel.Text = "🔥 " .. B.streak .. " コンボ！"
		comboScale.Scale = 1.4
		tween(comboScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		comboLabel.Text = ""
	end
	battleCoin.Text = "💰 +" .. B.earned
end

local showQuestion -- 前方宣言

local function submit(given, chosenButton)
	if B.answered then
		return
	end
	B.answered = true
	for _, b in ipairs(choiceButtons) do
		b.AutoButtonColor = false
	end
	local q = B.current

	local ok, res = pcall(function()
		return Remotes.SubmitAnswer:InvokeServer(q.id, given)
	end)
	local correct
	if ok and res then
		correct = res.correct
		B.streak = res.streak
		B.earned += res.gained
		setProfile(res.profile)
	else
		-- サーバーにつながらないときは手元で答え合わせ（コインはなし）
		correct = (given == q.answer)
		B.streak = correct and B.streak + 1 or 0
	end

	-- 選択肢の色
	if q.kind == "choice" then
		for _, b in ipairs(choiceButtons) do
			if b.Text == q.answer then
				b.BackgroundColor3 = C.green
				b.TextColor3 = Color3.new(1, 1, 1)
			elseif b == chosenButton then
				b.BackgroundColor3 = C.red
				b.TextColor3 = Color3.new(1, 1, 1)
			end
		end
	end

	if correct then
		B.correct += 1
		B.hp -= 10
		sfxCorrect()
		monsterHit(B.streak >= 3)
		setHp(true)
		if B.hp <= 0 and not B.defeated then
			B.defeated = true
			setMonsterArt(monsterIcon, B.monster, "dizzy")
			sfxFanfare()
			confetti(25)
			toast("⚔️", B.monster.name .. " を たおした！", "のこりの問題で ★を ふやそう！")
		end
	else
		sfxWrong()
		monsterAttack()
	end
	updateCombo()

	local thisBattle = B
	task.delay(0.35, function()
		if B ~= thisBattle then
			return
		end
		feedback.Visible = true
		feedbackStroke.Color = correct and C.green or C.red
		fbMark.Text = correct and "⭕ せいかい！" or "❌ ざんねん…"
		fbMark.TextColor3 = correct and C.green or C.red
		if q.kind == "order" then
			fbAnswer.Text = q.speakAfter
		else
			fbAnswer.Text = "こたえ： " .. q.answer
		end
		fbHint.Text = "💡 " .. (q.hint or "")
		fbNext.Text = (B.index >= #B.ids) and "けっかを見る ▶" or "つぎへ ▶"
		if correct then
			speak(q.speakAfter)
		end
	end)
	if ok and res then
		announce(res)
	end
end

-- ならべかえ用
local orderState = nil

local function clearChildren(frame, keep)
	for _, c in ipairs(frame:GetChildren()) do
		if c:IsA("GuiObject") and c ~= keep then
			c:Destroy()
		end
	end
end

local function makeTile(parent, text, order, color)
	local t = new("TextButton", {
		Text = text,
		Font = FONT_BLACK,
		TextSize = 26,
		TextColor3 = C.ink,
		AutoButtonColor = true,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 44),
		BackgroundColor3 = color,
		LayoutOrder = order,
	}, parent)
	corner(t, 12)
	stroke(t, Color3.fromRGB(180, 180, 200), 2)
	new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, t)
	return t
end

local function renderOrder()
	clearChildren(answerArea, answerHint)
	clearChildren(tileArea)
	answerHint.Visible = #orderState.picked == 0
	for pos, tileIndex in ipairs(orderState.picked) do
		local t = makeTile(answerArea, orderState.tiles[tileIndex], pos, Color3.fromRGB(255, 225, 140))
		t.Activated:Connect(function()
			if B.answered then
				return
			end
			table.remove(orderState.picked, pos)
			orderState.used[tileIndex] = nil
			renderOrder()
		end)
	end
	for i, word in ipairs(orderState.tiles) do
		if not orderState.used[i] then
			local t = makeTile(tileArea, word, i, Color3.new(1, 1, 1))
			t.Activated:Connect(function()
				if B.answered then
					return
				end
				table.insert(orderState.picked, i)
				orderState.used[i] = true
				sfx(1.8, 0.3)
				renderOrder()
			end)
		end
	end
	checkOrder.Active = #orderState.picked == #orderState.tiles
	checkOrder.AutoButtonColor = checkOrder.Active
	checkOrder.BackgroundColor3 = checkOrder.Active and C.green or C.gray
end

resetOrder.Activated:Connect(function()
	if orderState and not B.answered then
		orderState.picked, orderState.used = {}, {}
		renderOrder()
	end
end)
checkOrder.Activated:Connect(function()
	if not orderState or B.answered or #orderState.picked ~= #orderState.tiles then
		return
	end
	local words = {}
	for _, i in ipairs(orderState.picked) do
		table.insert(words, orderState.tiles[i])
	end
	submit(table.concat(words, " "))
end)

for _, b in ipairs(choiceButtons) do
	b.Activated:Connect(function()
		if B and not B.answered and B.current and B.current.kind == "choice" then
			submit(b.Text, b)
		end
	end)
end

speakButton.Activated:Connect(function()
	if B and B.current then
		speak(B.current.speakBefore or (B.answered and B.current.speakAfter) or nil, true)
	end
end)
fbSpeak.Activated:Connect(function()
	if B and B.current then
		speak(B.current.speakAfter, true)
	end
end)

local function finishBattle()
	local ok, res = pcall(function()
		return Remotes.FinishSet:InvokeServer()
	end)
	local correct, total = B.correct, #B.ids
	local stars, won, bonus = Data.starsFor(correct, total), B.defeated, 0
	if ok and res then
		correct, total, stars, won, bonus = res.correct, res.answered, res.stars, res.won, res.bonus
		setProfile(res.profile)
	end
	show("Result")
	setMonsterArt(resMonster, B.monster, won and "dizzy" or "happy")
	if won then
		resTitle.Text = "🎉 しょうり！ " .. B.monster.name .. " を たおした！"
		resTitle.TextColor3 = C.green
		sfxFanfare()
		confetti(stars == 3 and 90 or 50)
	else
		resTitle.Text = "😢 " .. B.monster.name .. " に にげられた…"
		resTitle.TextColor3 = C.red
	end
	resStars.Text = string.rep("★", stars) .. string.rep("☆", 3 - stars)
	resScore.Text = total .. "問中 " .. correct .. "問 せいかい！"
	resCoins.Text = "💰 +" .. (B.earned + bonus) .. " コイン ゲット" .. (bonus > 0 and ("（しょうりボーナス +" .. bonus .. "）") or "")
	if stars == 3 then
		resMsg.Text = "パーフェクト！ すごい！ きみは えいごの ヒーローだ！"
	elseif won then
		resMsg.Text = "やったね！ ぜんもん せいかいで ★3 をめざそう！"
	else
		resMsg.Text = "あと すこし！ 7わり せいかいで モンスターを たおせるよ。\nまちがえた問題は「にがて ふくしゅう」で リベンジできるよ"
	end
	if ok and res then
		announce(res)
	end
	B = nil
end

showQuestion = function()
	B.index += 1
	if B.index > #B.ids then
		finishBattle()
		return
	end
	local q = Data.buildQuestion(B.ids[B.index])
	if not q then
		showQuestion()
		return
	end
	B.current = q
	B.answered = false
	feedback.Visible = false
	progressLabel.Text = "もんだい " .. B.index .. " / " .. #B.ids
	subLabel.Text = q.sub
	promptLabel.Text = q.prompt
	speakButton.Visible = ttsEnabled and not ttsBroken and q.speakBefore ~= nil

	if q.kind == "choice" then
		orderFrame.Visible = false
		for i, b in ipairs(choiceButtons) do
			b.Visible = q.choices[i] ~= nil
			b.Text = q.choices[i] or ""
			b.BackgroundColor3 = C.choice
			b.TextColor3 = C.ink
			b.AutoButtonColor = true
		end
		if q.speakBefore then
			speak(q.speakBefore)
		end
	else
		for _, b in ipairs(choiceButtons) do
			b.Visible = false
		end
		orderFrame.Visible = true
		orderState = { tiles = q.tiles, picked = {}, used = {} }
		renderOrder()
	end
end

fbNext.Activated:Connect(function()
	if B and B.answered then
		showQuestion()
	end
end)

quitButton.Activated:Connect(function()
	if not B then
		return
	end
	pcall(function()
		Remotes.FinishSet:InvokeServer()
	end)
	B = nil
	show("Home")
	refreshHome()
end)

local WARN_COLOR = Color3.fromRGB(255, 225, 225)
local starting = false
local function startBattleInner(mode)
	-- バトルを はじめられない ときは、かならず 理由を 画面に 出す
	if not profile then
		toast("⏳", "じゅんび ちゅう…", "データを よみこんでいるよ。 すこし まってから もういちど おしてね", WARN_COLOR)
		return
	end
	local ids = Data.makeSet(mode, profile.weakIds)
	if #ids == 0 then
		toast("👻", "にがて問題は まだ ないよ", "ほかのモンスターと たたかって まちがえた問題が ここに たまるよ", Color3.fromRGB(235, 235, 255))
		return
	end
	local ok, started = pcall(function()
		return Remotes.StartSet:InvokeServer(mode)
	end)
	if not ok or not started then
		warn("[Eiken] StartSet failed", ok, started)
		toast("📡", "バトルを はじめられなかったよ", "つうしんが うまく いかなかったみたい。 もういちど おしてね", WARN_COLOR)
		return
	end
	resAgain:SetAttribute("mode", mode) -- 「もういちど」用
	local monster = Data.MONSTERS[mode]
	local need = math.ceil(#ids * Data.WIN_RATE - 1e-9)
	B = {
		mode = mode,
		ids = ids,
		index = 0,
		correct = 0,
		streak = 0,
		earned = 0,
		monster = monster,
		maxHp = need * 10,
		hp = need * 10,
		defeated = false,
	}
	setMonsterArt(monsterIcon, monster, "happy")
	monsterName.Text = (hasArt(monster) and "" or (monster.icon .. " ")) .. monster.name .. " が あらわれた！"
	monsterIconScale.Scale = 0.2
	tween(monsterIconScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	setHp(false)
	updateCombo()
	show("Battle")
	showQuestion()
end
startBattle = function(mode)
	if starting then
		return
	end
	starting = true
	local ok, err = pcall(startBattleInner, mode)
	starting = false
	if not ok then
		warn("[Eiken] startBattle error:", err)
		show("Home")
		toast("⚠️", "バトルを はじめられなかったよ", "もういちど おしてね。 なおらない ときは いちど ぬけて 入りなおしてね", WARN_COLOR)
	end
end

resAgain.Activated:Connect(function()
	local last = resAgain:GetAttribute("mode")
	if last then
		startBattle(last)
	end
end)

---------------------------------------------------------------------------
-- はじまり
---------------------------------------------------------------------------
openButton.Activated:Connect(function()
	setPanelOpen(true)
	refreshHome()
end)

show("Home")
setPanelOpen(true)
refreshSpeakButtons()

task.spawn(function()
	for _ = 1, 5 do
		local ok, p = pcall(function()
			return Remotes.GetProfile:InvokeServer()
		end)
		if ok and p then
			setProfile(p)
			if p.totalAnswered == 0 then
				toast("👋", "ようこそ！ モンスターアイランドへ", "えいごの問題に せいかいして モンスターを たおそう！")
			end
			return
		end
		task.wait(2)
	end
	warn("[Eiken] プロフィールを読みこめませんでした")
	toast("📡", "データを よみこめなかったよ", "いちど ゲームを ぬけて 入りなおしてね", WARN_COLOR)
end)

-- 島の モンスター像の 台に のると、その モンスターと バトル
local lastPadAt = 0
local function hookPad(pad)
	local mode = pad:GetAttribute("Mode")
	if not mode or not Data.MONSTERS[mode] then
		return
	end
	pad.Touched:Connect(function(hit)
		local char = player.Character
		if not char or not hit:IsDescendantOf(char) then
			return
		end
		if panel.Visible or os.clock() - lastPadAt < 3 then
			return -- 画面を ひらいている間や、つづけて 何回も はんのう しないように
		end
		lastPadAt = os.clock()
		setPanelOpen(true)
		show("Home")
		startBattle(mode)
	end)
end
task.spawn(function()
	local lobby = Workspace:WaitForChild("EikenLobby", 30)
	if not lobby then
		return
	end
	for _, d in ipairs(lobby:GetChildren()) do
		hookPad(d)
	end
	lobby.ChildAdded:Connect(hookPad)
end)
