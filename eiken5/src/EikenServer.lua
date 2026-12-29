-- EikenServer (Script in ServerScriptService)
-- 採点・コイン・ランク・モンスターバトルの勝ち負け・バッジ・ペット・たからばこ・
-- にがて問題の記録・セーブ（DataStore）を担当する。
-- クライアントからは「問題id と えらんだ答え」だけを受け取り、正誤やコインはすべてサーバーで決める。

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local Data = require(ReplicatedStorage:WaitForChild("EikenData"))
local Remotes = ReplicatedStorage:WaitForChild("EikenRemotes")

local DATASTORE_NAME = "Eiken5Progress_v1"
local MAX_WEAK = 200

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[Eiken] DataStore が使えません（Studio では「APIサービスへのアクセス」を有効にするとセーブできます）:", result)
	end
end

---------------------------------------------------------------------------
-- ロビー（ステージ）づくり
---------------------------------------------------------------------------
local function makeLabelGui(part, face, text, canvas)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.CanvasSize = canvas
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
	return label
end

local function buildLobby()
	local folder = Instance.new("Folder")
	folder.Name = "EikenLobby"
	folder.Parent = workspace

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Color = Color3.fromRGB(255, 220, 120)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Duration = 0
	spawn.Parent = folder

	local sign = Instance.new("Part")
	sign.Name = "TitleSign"
	sign.Anchored = true
	sign.Size = Vector3.new(36, 14, 1)
	sign.Position = Vector3.new(0, 9, -26)
	sign.Color = Color3.fromRGB(40, 90, 170)
	sign.Material = Enum.Material.SmoothPlastic
	sign.Parent = folder
	-- スポーン（手前＝+Z がわ）から読めるように、Back 面に文字を出す
	local signLabel = makeLabelGui(sign, Enum.NormalId.Back, "えいけん5級\nモンスターアイランド 🏝️", Vector2.new(720, 280))
	signLabel.TextColor3 = Color3.fromRGB(255, 225, 80) -- 黄色の文字に こい紺のふちどり
	signLabel.TextStrokeColor3 = Color3.fromRGB(15, 30, 70)
	signLabel.TextStrokeTransparency = 0

	-- モンスターの像（台に のると その モンスターと バトル）
	local order = { "tango", "bunpo", "kaiwa", "narabe", "nigate", "moshi" }
	local modeOf = {}
	for _, md in ipairs(Data.MODES) do
		modeOf[md.key] = md
	end
	for i, key in ipairs(order) do
		local m = Data.MONSTERS[key]
		local x = (i - 3.5) * 11
		local pedestal = Instance.new("Part")
		pedestal.Name = "Statue_" .. key
		pedestal.Anchored = true
		pedestal.Size = Vector3.new(6, 2, 6)
		pedestal.Position = Vector3.new(x, 1, -14)
		pedestal.Color = m.color
		pedestal.Material = Enum.Material.SmoothPlastic
		pedestal.Parent = folder
		pedestal:SetAttribute("Mode", key)
		-- 上の面：モードの名前（たんご・ぶんぽう…）／手前の面：のって バトル！
		local md = modeOf[key]
		local topLabel = makeLabelGui(pedestal, Enum.NormalId.Top, md and (md.icon .. "\n" .. md.name) or m.name, Vector2.new(200, 200))
		topLabel.Rotation = 90 -- 青い看板の がわを 上にして読めるように、右に90度まわす
		makeLabelGui(pedestal, Enum.NormalId.Back, "のって バトル！", Vector2.new(300, 100))
		-- 台の上：モンスターの名前（上）と アイコン（下）
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(200, 170)
		bb.StudsOffset = Vector3.new(0, 5, 0)
		bb.MaxDistance = 120
		bb.Parent = pedestal
		local art = m.images and m.images.happy or ""
		local icon
		if art ~= "" then
			icon = Instance.new("ImageLabel")
			icon.Image = art
			icon.ScaleType = Enum.ScaleType.Fit
		else
			icon = Instance.new("TextLabel")
			icon.TextScaled = true
			icon.Text = m.icon
		end
		icon.Size = UDim2.fromScale(1, 0.68)
		icon.Position = UDim2.fromScale(0, 0.32)
		icon.BackgroundTransparency = 1
		icon.Parent = bb
		local name = Instance.new("TextLabel")
		name.Size = UDim2.fromScale(1, 0.3)
		name.Position = UDim2.fromScale(0, 0)
		-- 白い札に こい色の文字（うしろの看板や空に まぎれないように）
		name.BackgroundColor3 = Color3.new(1, 1, 1)
		name.BackgroundTransparency = 0.05
		name.Font = Enum.Font.GothamBlack
		name.TextScaled = true
		name.TextColor3 = Color3.fromRGB(40, 40, 70)
		name.TextStrokeTransparency = 1
		name.Text = m.name
		name.Parent = bb
		local nc = Instance.new("UICorner")
		nc.CornerRadius = UDim.new(0.4, 0)
		nc.Parent = name
		local ns = Instance.new("UIStroke")
		ns.Color = m.color
		ns.Thickness = 3
		ns.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ns.Parent = name
		local np = Instance.new("UIPadding")
		np.PaddingLeft = UDim.new(0, 8)
		np.PaddingRight = UDim.new(0, 8)
		np.PaddingTop = UDim.new(0, 3)
		np.PaddingBottom = UDim.new(0, 3)
		np.Parent = name
	end

	-- ABC ブロック（かざり）
	local letters = { "A", "B", "C", "D", "E", "F", "G", "H" }
	local colors = {
		Color3.fromRGB(255, 120, 120), Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 235, 100),
		Color3.fromRGB(130, 220, 120), Color3.fromRGB(110, 190, 255), Color3.fromRGB(170, 140, 255),
		Color3.fromRGB(255, 150, 210), Color3.fromRGB(120, 230, 220),
	}
	for i, letter in ipairs(letters) do
		local angle = (i - 1) / #letters * math.pi + math.pi * 0.05
		local block = Instance.new("Part")
		block.Name = "Block_" .. letter
		block.Anchored = true
		block.Size = Vector3.new(5, 5, 5)
		block.Position = Vector3.new(math.cos(angle) * 24, 2.5, math.sin(angle) * 18 + 6)
		block.Color = colors[i]
		block.Material = Enum.Material.SmoothPlastic
		block.Parent = folder
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top }) do
			makeLabelGui(block, face, letter, Vector2.new(100, 100))
		end
	end
end
buildLobby()

---------------------------------------------------------------------------
-- プロフィール
---------------------------------------------------------------------------
local profiles = {} -- [player] = profile
local sessions = {} -- [player] = { mode, correct, answered, streak, lastAnswerAt }

local function today()
	return os.date("!%Y%m%d", os.time() + 9 * 3600) -- 日本時間の日付
end

local function newProfile()
	return {
		coins = 0,
		totalCorrect = 0,
		totalAnswered = 0,
		bestStreak = 0,
		weak = {}, -- { [id] = true }
		stars = {}, -- { [mode] = いちばんよい★ }
		badges = {}, -- { [badgeId] = true }
		pets = {}, -- { [petId] = true }
		equipped = nil, -- petId
		daily = { day = today(), count = 0, chest = false },
	}
end

local function refreshDaily(profile)
	if profile.daily.day ~= today() then
		profile.daily = { day = today(), count = 0, chest = false }
	end
end

local function listKeys(t)
	local out = {}
	for k in pairs(t) do
		table.insert(out, k)
	end
	return out
end

local function summary(profile)
	refreshDaily(profile)
	local rank, nextRank = Data.rankFor(profile.totalCorrect)
	return {
		coins = profile.coins,
		totalCorrect = profile.totalCorrect,
		totalAnswered = profile.totalAnswered,
		bestStreak = profile.bestStreak,
		rankName = rank.name,
		rankAt = rank.at,
		nextRankName = nextRank and nextRank.name or nil,
		nextRankAt = nextRank and nextRank.at or nil,
		dailyCount = profile.daily.count,
		dailyGoal = Data.DAILY_GOAL,
		dailyChest = profile.daily.chest,
		weakIds = listKeys(profile.weak),
		stars = profile.stars,
		badges = profile.badges,
		pets = profile.pets,
		equipped = profile.equipped,
	}
end

-- バッジを付与。新しく取れたものだけ newList に入れる
local function award(profile, badgeId, newList)
	if not profile.badges[badgeId] and Data.BADGE_BY_ID[badgeId] then
		profile.badges[badgeId] = true
		table.insert(newList, badgeId)
	end
end

---------------------------------------------------------------------------
-- 見た目：リーダーボード・頭の上のランク・ペット
---------------------------------------------------------------------------
local function updatePet(player)
	local profile = profiles[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (profile and root) then
		return
	end
	local old = root:FindFirstChild("EikenPet")
	if old then
		old:Destroy()
	end
	local oldAtt = root:FindFirstChild("EikenPetAttachment")
	if oldAtt then
		oldAtt:Destroy()
	end
	local pet = profile.equipped and Data.PET_BY_ID[profile.equipped]
	if not pet then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "EikenPetAttachment"
	att.Position = Vector3.new(2.6, 1.2, 1.5)
	att.Parent = root
	local bb = Instance.new("BillboardGui")
	bb.Name = "EikenPet"
	bb.Adornee = att
	bb.Size = UDim2.fromScale(2.4, 2.4) -- スタッド単位でキャラと一緒に大きさがかわる
	bb.LightInfluence = 0
	bb.MaxDistance = 100
	bb.Parent = root
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Text = pet.icon
	label.Parent = bb
end

local function updateDisplays(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local rank = Data.rankFor(profile.totalCorrect)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats["💰コイン"].Value = profile.coins
		stats["せいかい数"].Value = profile.totalCorrect
	end
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if head then
		local bb = head:FindFirstChild("RankTag")
		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = "RankTag"
			bb.Size = UDim2.fromOffset(220, 40)
			bb.StudsOffset = Vector3.new(0, 2.4, 0)
			bb.MaxDistance = 80
			bb.Parent = head
			local label = Instance.new("TextLabel")
			label.Name = "Label"
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.GothamBold
			label.TextScaled = true
			label.TextColor3 = Color3.fromRGB(255, 230, 90)
			label.TextStrokeTransparency = 0.3
			label.Parent = bb
		end
		bb.Label.Text = "🏅 " .. rank.name
	end
end

---------------------------------------------------------------------------
-- セーブ / ロード
---------------------------------------------------------------------------
local function loadProfile(player)
	local profile = newProfile()
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("u_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			for k, v in pairs(saved) do
				profile[k] = v
			end
			for _, key in ipairs({ "weak", "stars", "badges", "pets" }) do
				if type(profile[key]) ~= "table" then
					profile[key] = {}
				end
			end
			if type(profile.daily) ~= "table" then
				profile.daily = { day = today(), count = 0, chest = false }
			end
		elseif not ok then
			warn("[Eiken] ロード失敗:", saved)
		end
	end
	return profile
end

local function saveProfile(player)
	local profile = profiles[player]
	if not (store and profile) then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("u_" .. player.UserId, profile)
	end)
	if not ok then
		warn("[Eiken] セーブ失敗:", err)
	end
end

Players.PlayerAdded:Connect(function(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "💰コイン"
	coins.Parent = stats
	local correct = Instance.new("IntValue")
	correct.Name = "せいかい数"
	correct.Parent = stats
	stats.Parent = player

	profiles[player] = loadProfile(player)
	sessions[player] = { mode = nil, correct = 0, answered = 0, streak = 0, lastAnswerAt = 0 }

	local function onCharacter(character)
		character:WaitForChild("Head", 10)
		character:WaitForChild("HumanoidRootPart", 10)
		updateDisplays(player)
		updatePet(player)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	updateDisplays(player)
end)

Players.PlayerRemoving:Connect(function(player)
	saveProfile(player)
	profiles[player] = nil
	sessions[player] = nil
end)

game:BindToClose(function()
	if not store then
		return
	end
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(saveProfile, player)
	end
	task.wait(2)
end)

task.spawn(function()
	while true do
		task.wait(120)
		for _, player in ipairs(Players:GetPlayers()) do
			saveProfile(player)
		end
	end
end)

---------------------------------------------------------------------------
-- リモート
---------------------------------------------------------------------------
local function waitProfile(player)
	for _ = 1, 100 do
		if profiles[player] then
			return profiles[player]
		end
		task.wait(0.1)
	end
	return nil
end

Remotes.GetProfile.OnServerInvoke = function(player)
	local profile = waitProfile(player)
	return profile and summary(profile) or nil
end

-- バトル（問題セット）開始
Remotes.StartSet.OnServerInvoke = function(player, mode)
	local session = sessions[player]
	if not session or not Data.MONSTERS[mode] then
		return false
	end
	session.mode = mode
	session.correct, session.answered, session.streak = 0, 0, 0
	return true
end

-- 1問こたえたとき
Remotes.SubmitAnswer.OnServerInvoke = function(player, id, given)
	local profile = waitProfile(player)
	local session = sessions[player]
	if not (profile and session and session.mode) then
		return nil
	end
	local correct, answer = Data.check(id, given)
	if answer == nil then
		return nil
	end

	-- 連打でコインかせぎができないように、0.5秒以内の答えはコインなし
	local now = os.clock()
	local tooFast = now - session.lastAnswerAt < 0.5
	session.lastAnswerAt = now

	local newBadges = {}
	local oldRank = Data.rankFor(profile.totalCorrect)
	local gained = 0
	local chest = false
	session.answered += 1
	profile.totalAnswered += 1
	refreshDaily(profile)
	profile.daily.count += 1

	if correct then
		session.correct += 1
		session.streak += 1
		profile.totalCorrect += 1
		profile.bestStreak = math.max(profile.bestStreak, session.streak)
		profile.weak[id] = nil
		if not tooFast then
			gained = Data.COINS_CORRECT
			if session.streak % 5 == 0 then
				gained += Data.COINS_STREAK_BONUS
			end
		end
		award(profile, "first", newBadges)
		if session.streak >= 5 then
			award(profile, "streak5", newBadges)
		end
		if session.streak >= 10 then
			award(profile, "streak10", newBadges)
		end
		if profile.totalCorrect >= 50 then
			award(profile, "c50", newBadges)
		end
		if profile.totalCorrect >= 200 then
			award(profile, "c200", newBadges)
		end
		if profile.totalCorrect >= 500 then
			award(profile, "c500", newBadges)
		end
	else
		session.streak = 0
		profile.weak[id] = true
		if #listKeys(profile.weak) > MAX_WEAK then
			profile.weak[next(profile.weak)] = nil
		end
	end

	-- 1日のもくひょう達成 → たからばこ
	if profile.daily.count >= Data.DAILY_GOAL and not profile.daily.chest then
		profile.daily.chest = true
		chest = true
		gained += Data.COINS_DAILY_CHEST
		award(profile, "daily", newBadges)
	end

	profile.coins += gained
	local newRank = Data.rankFor(profile.totalCorrect)
	updateDisplays(player)

	return {
		correct = correct,
		answer = answer,
		gained = gained,
		streak = session.streak,
		chest = chest,
		newBadges = newBadges,
		rankUp = newRank.name ~= oldRank.name and newRank.name or nil,
		profile = summary(profile),
	}
end

-- バトル終了。正答数はサーバー側でかぞえた値を使う。
Remotes.FinishSet.OnServerInvoke = function(player)
	local profile = waitProfile(player)
	local session = sessions[player]
	if not (profile and session and session.mode) then
		return nil
	end
	local mode = session.mode
	local correct, answered = session.correct, session.answered
	session.mode = nil
	session.correct, session.answered = 0, 0

	local newBadges = {}
	local stars = Data.starsFor(correct, answered)
	local won = stars > 0 and answered >= 3
	local bonus = 0
	if won then
		bonus += Data.COINS_WIN
		award(profile, "win", newBadges)
		if stars == 3 then
			bonus += Data.COINS_PERFECT
			award(profile, "perfect", newBadges)
		end
		local firstWinHere = (profile.stars[mode] or 0) == 0
		profile.stars[mode] = math.max(profile.stars[mode] or 0, stars)
		if mode == "moshi" then
			award(profile, "king", newBadges)
		elseif mode == "nigate" then
			award(profile, "nigate", newBadges)
		end
		local beaten = 0
		for _, s in pairs(profile.stars) do
			if s > 0 then
				beaten += 1
			end
		end
		if beaten >= 4 then
			award(profile, "monster4", newBadges)
		end
		if firstWinHere then
			bonus += 20 -- はじめてたおしたモンスターはボーナス
		end
	end
	profile.coins += bonus
	updateDisplays(player)
	task.spawn(saveProfile, player)

	return {
		mode = mode,
		correct = correct,
		answered = answered,
		stars = stars,
		won = won,
		bonus = bonus,
		newBadges = newBadges,
		profile = summary(profile),
	}
end

-- ペットを買う
Remotes.BuyPet.OnServerInvoke = function(player, petId)
	local profile = waitProfile(player)
	local pet = Data.PET_BY_ID[petId]
	if not (profile and pet) then
		return { ok = false, msg = "そのペットは いないよ" }
	end
	if profile.pets[petId] then
		return { ok = false, msg = "もう もっているよ" }
	end
	if profile.coins < pet.price then
		return { ok = false, msg = "コインが あと " .. (pet.price - profile.coins) .. " たりないよ" }
	end
	profile.coins -= pet.price
	profile.pets[petId] = true
	profile.equipped = petId
	local newBadges = {}
	award(profile, "pet", newBadges)
	updateDisplays(player)
	updatePet(player)
	task.spawn(saveProfile, player)
	return { ok = true, newBadges = newBadges, profile = summary(profile) }
end

-- ペットをつれていく / しまう（petId = nil でしまう）
Remotes.EquipPet.OnServerInvoke = function(player, petId)
	local profile = waitProfile(player)
	if not profile then
		return nil
	end
	if petId == nil or profile.pets[petId] then
		profile.equipped = petId
		updatePet(player)
	end
	return summary(profile)
end
