-- VillagerGreeter.lua
-- 【👋 現地の人がプレイヤーに気づいて挨拶してくれるスクリプト】
-- 民族衣装っぽい色のNPCに近づくと、現地の言葉で元気に挨拶してくれます！
-- 吹き出しを出すと同時に、近づいたプレイヤーにだけ、あいさつを声でも聞かせます
-- （声はクライアント側の Narrator が Roblox の音声合成で読み上げます）
--
-- 【配置方法】
-- NPCモデル（Model、PrimaryPartが頭 or 本体）の中にこのScriptを入れます。
-- モデルの属性（Attributes）は使わず、Source内の GREETING / GREETING_JP を直接書き換えてください。

local npcModel = script.Parent
local head = npcModel:FindFirstChild("Head") or npcModel.PrimaryPart or npcModel:FindFirstChildWhichIsA("BasePart")

local GREETING = script:GetAttribute("Greeting") or "Hello! 👋"
local GREETING_JP = script:GetAttribute("GreetingJp") or "こんにちは！"
-- 声で読み上げる言葉と、声の番号（その土地の言葉の声が無い時は、日本語の声でカタカナ読みを話す）
local GREETING_SPOKEN = script:GetAttribute("GreetingSpoken") or "こんにちは！"
local GREETING_VOICE_ID = script:GetAttribute("GreetingVoiceId") or "702"

local greetEvent = game:GetService("ReplicatedStorage"):WaitForChild("VillagerGreetEvent", 10)

local greetedPlayers = {}

local function showGreetingBubble(player)
	if not head then return end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GreetingBubble"
	billboard.Size = UDim2.new(0, 220, 0, 70)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = head

	local bubble = Instance.new("Frame")
	bubble.Size = UDim2.new(1, 0, 1, 0)
	bubble.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	bubble.BackgroundTransparency = 0.05
	bubble.BorderSizePixel = 0
	bubble.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = bubble

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 180, 60)
	stroke.Thickness = 2
	stroke.Parent = bubble

	local greetLabel = Instance.new("TextLabel")
	greetLabel.Size = UDim2.new(1, -10, 0.5, 0)
	greetLabel.Position = UDim2.new(0, 5, 0, 4)
	greetLabel.BackgroundTransparency = 1
	greetLabel.Font = Enum.Font.FredokaOne
	greetLabel.TextColor3 = Color3.fromRGB(40, 40, 50)
	greetLabel.TextSize = 16
	greetLabel.TextScaled = false
	greetLabel.Text = GREETING
	greetLabel.Parent = bubble

	local jpLabel = Instance.new("TextLabel")
	jpLabel.Size = UDim2.new(1, -10, 0.45, 0)
	jpLabel.Position = UDim2.new(0, 5, 0.5, 0)
	jpLabel.BackgroundTransparency = 1
	jpLabel.Font = Enum.Font.SourceSansBold
	jpLabel.TextColor3 = Color3.fromRGB(100, 100, 110)
	jpLabel.TextSize = 13
	jpLabel.Text = "（" .. GREETING_JP .. "）"
	jpLabel.Parent = bubble

	local chime = Instance.new("Sound")
	chime.SoundId = "rbxassetid://9069609200"
	chime.Volume = 0.6
	chime.Parent = head
	chime:Play()

	if greetEvent then
		greetEvent:FireClient(player, GREETING_SPOKEN, GREETING_VOICE_ID)
	end

	task.delay(5, function()
		if billboard then billboard:Destroy() end
	end)
end

-- 近づいたプレイヤーを定期的にチェックして挨拶する
task.spawn(function()
	while npcModel.Parent do
		for _, player in ipairs(game.Players:GetPlayers()) do
			local char = player.Character
			if char and head then
				local root = char:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - head.Position).Magnitude < 20 then
					local now = os.clock()
					if not greetedPlayers[player.UserId] or (now - greetedPlayers[player.UserId]) > 25 then
						greetedPlayers[player.UserId] = now
						showGreetingBubble(player)
					end
				end
			end
		end
		task.wait(1)
	end
end)
