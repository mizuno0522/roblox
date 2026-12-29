-- PhotoSpot.lua
-- 【📸 観光地の記念写真スポット スクリプト】
-- エッフェル塔の前や神社の鳥居の前などに置く丸いカメラ台座です。
-- プレイヤーが上に乗ると、カメラのシャッター音とフラッシュが光り、
-- まるで観光絵はがきのような記念写真フレームが画面に出てボーナスコインがもらえます！
--
-- 【設定方法】
-- 台座パーツの中にこのScriptを入れます。
-- パーツ属性（Attributes）:
--   SpotTitle = "🗼 パリ・エッフェル塔でハイチーズ！"

local pad = script.Parent
local SPOT_TITLE = pad:GetAttribute("SpotTitle") or "📸 旅の思い出記念撮影！"
local visited = {}

-- シャッター音
local shutterSound = Instance.new("Sound")
shutterSound.SoundId = "rbxassetid://6026987920" -- またはシャッター音
shutterSound.Volume = 1
shutterSound.Parent = pad

local function showPhotoFrame(player)
	local pGui = player:FindFirstChild("PlayerGui")
	if not pGui then return end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "PhotoFrameGui"
	screenGui.Parent = pGui

	-- フラッシュ効果（画面全体がふわっと白くなって消える）
	local flash = Instance.new("Frame")
	flash.Size = UDim2.new(1, 0, 1, 0)
	flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	flash.BackgroundTransparency = 0
	flash.Parent = screenGui

	local ts = game:GetService("TweenService")
	ts:Create(flash, TweenInfo.new(0.6), {BackgroundTransparency = 1}):Play()

	-- 絵はがき風フレーム
	local card = Instance.new("Frame")
	card.Size = UDim2.new(0, 360, 0, 100)
	card.Position = UDim2.new(0.5, -180, 0.75, 0)
	card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	card.BorderSizePixel = 0
	card.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 180, 50)
	stroke.Thickness = 3
	stroke.Parent = card

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.5, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextColor3 = Color3.fromRGB(40, 40, 50)
	title.TextSize = 20
	title.Text = "📸 MEMORIAL PHOTO!"
	title.Parent = card

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, 0, 0.45, 0)
	sub.Position = UDim2.new(0, 0, 0.5, 0)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.SourceSansBold
	sub.TextColor3 = Color3.fromRGB(230, 100, 30)
	sub.TextSize = 16
	sub.Text = SPOT_TITLE .. " (+50 コイン)"
	sub.Parent = card

	task.delay(4, function()
		if screenGui then screenGui:Destroy() end
	end)
end

pad.Touched:Connect(function(hit)
	local char = hit.Parent
	local player = game.Players:GetPlayerFromCharacter(char)
	if not player then return end

	local now = os.clock()
	if visited[player.UserId] and (now - visited[player.UserId]) < 10 then return end
	visited[player.UserId] = now

	shutterSound:Play()
	showPhotoFrame(player)

	-- コイン付与
	local ls = player:FindFirstChild("leaderstats")
	local coins = ls and ls:FindFirstChild("Coins")
	if coins then
		coins.Value = coins.Value + 50
	end
end)
