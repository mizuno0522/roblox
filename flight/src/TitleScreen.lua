-- StarterPlayerScripts/TitleScreen.lua
-- 【タイトル画面】
-- ゲームを始めた時に、タイトルと操作方法を画面いっぱいに表示します。
-- 「スタート」ボタンを押すと、ふわっと消えてゲームが始まります。
-- （画像ファイルはRobloxへのアップロードが必要なため使わず、GUI部品だけで描いています）

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TitleScreen"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 100
screenGui.Parent = player:WaitForChild("PlayerGui")

-- 空のグラデーション背景
local background = Instance.new("Frame")
background.Name = "Sky"
background.Size = UDim2.new(1, 0, 1, 0)
background.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
background.BorderSizePixel = 0
background.Active = true -- 後ろのゲーム画面をクリックできないようにする
background.Parent = screenGui

local skyGradient = Instance.new("UIGradient")
skyGradient.Rotation = 90
skyGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 110, 214)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(110, 184, 245)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 226, 170)),
})
skyGradient.Parent = background

-- 草原
local ground = Instance.new("Frame")
ground.Name = "Ground"
ground.Size = UDim2.new(1, 0, 0.1, 0)
ground.Position = UDim2.new(0, 0, 0.9, 0)
ground.BackgroundColor3 = Color3.fromRGB(96, 190, 96)
ground.BorderSizePixel = 0
ground.Parent = background

local function makeLabel(name, text, size, position, textColor, strokeColor, strokeThickness)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = textColor
	label.TextScaled = true
	label.Text = text
	label.Parent = background

	if strokeColor then
		local stroke = Instance.new("UIStroke")
		stroke.Color = strokeColor
		stroke.Thickness = strokeThickness
		stroke.Parent = label
	end
	return label
end

local WHITE = Color3.fromRGB(255, 255, 255)
local NAVY = Color3.fromRGB(20, 70, 170)

-- 乗り物と世界遺産の絵文字
makeLabel("Vehicles", "✈️　🚢　🎈　🪂　🦕", UDim2.new(0.7, 0, 0.14, 0), UDim2.new(0.5, 0, 0.14, 0), WHITE)
makeLabel("Title", "世界遺産フライト", UDim2.new(0.86, 0, 0.2, 0), UDim2.new(0.5, 0, 0.34, 0), WHITE, NAVY, 6)
makeLabel("Subtitle", "ジェット・飛行船・気球・パラグライダーで 世界をめぐろう！", UDim2.new(0.8, 0, 0.07, 0), UDim2.new(0.5, 0, 0.49, 0),
	Color3.fromRGB(255, 236, 110), NAVY, 3)
makeLabel("Controls", "Space: 上昇　Shift: 下降　W: 前進　A/D: 旋回　F: 降りる", UDim2.new(0.8, 0, 0.045, 0), UDim2.new(0.5, 0, 0.8, 0),
	WHITE, NAVY, 2)
makeLabel("Landmarks", "🗻　🔺　🗼　🗽　🏛️", UDim2.new(0.7, 0, 0.1, 0), UDim2.new(0.5, 0, 0.9, 0), WHITE)

-- スタートボタン
local startButton = Instance.new("TextButton")
startButton.Name = "StartButton"
startButton.Size = UDim2.new(0.3, 0, 0.12, 0)
startButton.Position = UDim2.new(0.5, 0, 0.66, 0)
startButton.AnchorPoint = Vector2.new(0.5, 0.5)
startButton.BackgroundColor3 = Color3.fromRGB(255, 150, 40)
startButton.Font = Enum.Font.FredokaOne
startButton.TextColor3 = WHITE
startButton.TextScaled = true
startButton.Text = "▶ スタート"
startButton.Parent = background

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0.3, 0)
buttonCorner.Parent = startButton

local buttonStroke = Instance.new("UIStroke")
buttonStroke.Color = WHITE
buttonStroke.Thickness = 4
buttonStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
buttonStroke.Parent = startButton

local buttonPadding = Instance.new("UIPadding")
buttonPadding.PaddingTop = UDim.new(0.2, 0)
buttonPadding.PaddingBottom = UDim.new(0.2, 0)
buttonPadding.Parent = startButton

-- スタートを押したら、全体をフェードアウトして消す
local closing = false
startButton.Activated:Connect(function()
	if closing then return end
	closing = true

	local fadeInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, obj in ipairs(screenGui:GetDescendants()) do
		if obj:IsA("TextLabel") or obj:IsA("TextButton") then
			TweenService:Create(obj, fadeInfo, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		elseif obj:IsA("Frame") then
			TweenService:Create(obj, fadeInfo, { BackgroundTransparency = 1 }):Play()
		elseif obj:IsA("UIStroke") then
			TweenService:Create(obj, fadeInfo, { Transparency = 1 }):Play()
		end
	end

	task.wait(0.7)
	screenGui:Destroy()
end)
