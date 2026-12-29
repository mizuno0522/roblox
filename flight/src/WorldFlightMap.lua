-- StarterPlayerScripts/WorldFlightMap.lua
-- 【Google Earth風 航空GPSナビ＆世界遺産ウェイポイント】
-- 飛行機に乗ると右上にGPSが出現！
-- 世界遺産を行き先に設定すると、空中に光るナビゲーションが現れて案内してくれます。

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

-- 世界遺産の目的地リスト（WorldPosはgenerate_full_3d_world.pyで実際に建てた座標と一致させています）
local HERITAGE_DESTINATIONS = {
	{
		Id = "Fuji",
		Name = "🗻 富士山（日本）",
		Coordinates = "35.3606° N, 138.7274° E",
		WorldPos = Vector3.new(0, 160, -2200),
		UtcOffset = 9,
		Hemisphere = "North",
	},
	{
		Id = "Eiffel",
		Name = "🗼 エッフェル塔（フランス・パリ）",
		Coordinates = "48.8584° N, 2.2945° E",
		WorldPos = Vector3.new(1556, 160, -1556),
		UtcOffset = 1,
		Hemisphere = "North",
	},
	{
		Id = "Pyramids",
		Name = "🔺 ギーザのピラミッド（エジプト）",
		Coordinates = "29.9792° N, 31.1342° E",
		WorldPos = Vector3.new(2200, 100, 0),
		UtcOffset = 2,
		Hemisphere = "North",
	},
	{
		Id = "MachuPicchu",
		Name = "🦙 マチュピチュ（ペルー）",
		Coordinates = "13.1631° S, 72.5450° W",
		WorldPos = Vector3.new(1556, 120, 1556),
		UtcOffset = -5,
		Hemisphere = "South",
	},
	{
		Id = "Parthenon",
		Name = "🏛️ パルテノン神殿（ギリシャ）",
		Coordinates = "37.9715° N, 23.7267° E",
		WorldPos = Vector3.new(0, 80, 2200),
		UtcOffset = 2,
		Hemisphere = "North",
	},
	{
		Id = "GreatWall",
		Name = "🧱 万里の長城（中国）",
		Coordinates = "40.4319° N, 116.5704° E",
		WorldPos = Vector3.new(-1556, 60, 1556),
		UtcOffset = 8,
		Hemisphere = "North",
	},
	{
		Id = "StatueOfLiberty",
		Name = "🗽 自由の女神像（アメリカ）",
		Coordinates = "40.6892° N, 74.0445° W",
		WorldPos = Vector3.new(-2200, 110, 0),
		UtcOffset = -5,
		Hemisphere = "North",
	},
	{
		Id = "GreatBarrierReef",
		Name = "🐠 グレートバリアリーフ（豪州）",
		Coordinates = "18.2871° S, 147.6992° E",
		WorldPos = Vector3.new(-1556, 20, -1556),
		UtcOffset = 10,
		Hemisphere = "South",
	},
	{
		Id = "Himeji",
		Name = "🏯 姫路城（日本）",
		Coordinates = "34.8394° N, 134.6939° E",
		WorldPos = Vector3.new(1339, 80, -3234),
		UtcOffset = 9,
		Hemisphere = "North",
	},
	{
		Id = "Colosseum",
		Name = "🏟️ コロッセオ（イタリア・ローマ）",
		Coordinates = "41.8902° N, 12.4922° E",
		WorldPos = Vector3.new(3234, 60, -1339),
		UtcOffset = 1,
		Hemisphere = "North",
	},
	{
		Id = "Kilimanjaro",
		Name = "🏔️ キリマンジャロ（タンザニア）",
		Coordinates = "3.0674° S, 37.3556° E",
		WorldPos = Vector3.new(3234, 120, 1339),
		UtcOffset = 3,
		Hemisphere = "South",
	},
	{
		Id = "TajMahal",
		Name = "🕌 タージ・マハル（インド）",
		Coordinates = "27.1751° N, 78.0421° E",
		WorldPos = Vector3.new(1339, 70, 3234),
		UtcOffset = 5.5,
		Hemisphere = "North",
	},
	{
		Id = "AngkorWat",
		Name = "🛕 アンコール・ワット（カンボジア）",
		Coordinates = "13.4125° N, 103.8670° E",
		WorldPos = Vector3.new(-1339, 70, 3234),
		UtcOffset = 7,
		Hemisphere = "North",
	},
	{
		Id = "GrandCanyon",
		Name = "🏜️ グランドキャニオン（アメリカ）",
		Coordinates = "36.1069° N, 112.1129° W",
		WorldPos = Vector3.new(-3234, 70, 1339),
		UtcOffset = -7,
		Hemisphere = "North",
	},
	{
		Id = "Moai",
		Name = "🗿 モアイ像・ラパ・ヌイ（チリ）",
		Coordinates = "27.1127° S, 109.3497° W",
		WorldPos = Vector3.new(-3234, 50, -1339),
		UtcOffset = -6,
		Hemisphere = "South",
	},
	{
		Id = "Stonehenge",
		Name = "🪨 ストーンヘンジ（イギリス）",
		Coordinates = "51.1789° N, 1.8262° W",
		WorldPos = Vector3.new(-1339, 40, -3234),
		UtcOffset = 0,
		Hemisphere = "North",
	},
}

-- 現実の月から「北半球の季節」を求め、南半球ならちょうど逆の季節を返す
local SEASON_NAMES_NORTH = {"冬", "冬", "春", "春", "春", "夏", "夏", "夏", "秋", "秋", "秋", "冬"}
local SEASON_ICON = {["春"] = "🌸", ["夏"] = "☀️", ["秋"] = "🍁", ["冬"] = "❄️"}

local function getLocalSeason(hemisphere)
	local month = tonumber(os.date("%m"))
	local northSeason = SEASON_NAMES_NORTH[month]
	if hemisphere == "South" then
		local opposite = {["春"] = "秋", ["夏"] = "冬", ["秋"] = "春", ["冬"] = "夏"}
		return opposite[northSeason]
	end
	return northSeason
end

-- 現実のUTC時刻 ＋ 目的地のタイムゾーンから「今、現地は何時か」を求める
local function getLocalTimeString(utcOffset)
	local utcHour = tonumber(os.date("!%H"))
	local utcMin = tonumber(os.date("!%M"))
	-- インドのように時差が30分単位の国もあるので、分に直して計算する
	local totalMinutes = (utcHour * 60 + utcMin + math.floor(utcOffset * 60)) % (24 * 60)
	return string.format("%02d:%02d", totalMinutes // 60, totalMinutes % 60)
end

local currentTarget = HERITAGE_DESTINATIONS[1]
local destIndex = 1
local waypointPart = nil

local function createGpsHud()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "WorldFlightGpsGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = player:WaitForChild("PlayerGui")

	local gpsFrame = Instance.new("Frame")
	gpsFrame.Name = "GpsFrame"
	gpsFrame.Size = UDim2.new(0, 250, 0, 172)
	gpsFrame.Position = UDim2.new(1, -265, 0, 15)
	gpsFrame.BackgroundColor3 = Color3.fromRGB(15, 22, 35)
	gpsFrame.BackgroundTransparency = 0.2
	gpsFrame.BorderSizePixel = 0
	gpsFrame.Visible = false
	gpsFrame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = gpsFrame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(60, 180, 255)
	stroke.Thickness = 2
	stroke.Parent = gpsFrame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.17, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextColor3 = Color3.fromRGB(120, 210, 255)
	title.TextSize = 14
	title.Text = "🛰️ 世界遺産フライトナビ"
	title.Parent = gpsFrame

	local coordLabel = Instance.new("TextLabel")
	coordLabel.Name = "CoordLabel"
	coordLabel.Size = UDim2.new(1, -20, 0.33, 0)
	coordLabel.Position = UDim2.new(0, 10, 0.16, 0)
	coordLabel.BackgroundTransparency = 1
	coordLabel.Font = Enum.Font.SourceSansBold
	coordLabel.TextColor3 = Color3.fromRGB(200, 240, 255)
	coordLabel.TextSize = 12
	coordLabel.TextWrapped = true
	coordLabel.TextYAlignment = Enum.TextYAlignment.Top
	coordLabel.Text = "高度: 0 m | 座標計測中..."
	coordLabel.Parent = gpsFrame

	local worldInfoLabel = Instance.new("TextLabel")
	worldInfoLabel.Name = "WorldInfoLabel"
	worldInfoLabel.Size = UDim2.new(1, -20, 0.18, 0)
	worldInfoLabel.Position = UDim2.new(0, 10, 0.49, 0)
	worldInfoLabel.BackgroundTransparency = 1
	worldInfoLabel.Font = Enum.Font.SourceSansBold
	worldInfoLabel.TextColor3 = Color3.fromRGB(255, 220, 140)
	worldInfoLabel.TextSize = 12
	worldInfoLabel.TextWrapped = true
	worldInfoLabel.Text = "🕐 現地時刻を計測中..."
	worldInfoLabel.Parent = gpsFrame

	local destBtn = Instance.new("TextButton")
	destBtn.Name = "DestButton"
	destBtn.Size = UDim2.new(1, -20, 0.28, 0)
	destBtn.Position = UDim2.new(0, 10, 0.69, 0)
	destBtn.BackgroundColor3 = Color3.fromRGB(30, 80, 140)
	destBtn.Font = Enum.Font.FredokaOne
	destBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	destBtn.TextSize = 13
	destBtn.Text = "🎯 目標: " .. currentTarget.Name
	destBtn.Parent = gpsFrame

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = destBtn

	destBtn.MouseButton1Click:Connect(function()
		destIndex = (destIndex % #HERITAGE_DESTINATIONS) + 1
		currentTarget = HERITAGE_DESTINATIONS[destIndex]
		destBtn.Text = "🎯 目標: " .. currentTarget.Name
	end)

	return gpsFrame, coordLabel, worldInfoLabel
end

local gpsFrame, coordLabel, worldInfoLabel = createGpsHud()

local function updateWaypoint(pos, name)
	if not waypointPart then
		waypointPart = Instance.new("Part")
		waypointPart.Name = "HeritageNavWaypoint"
		waypointPart.Shape = Enum.PartType.Ball
		waypointPart.Size = Vector3.new(20, 20, 20)
		waypointPart.BrickColor = BrickColor.new("Bright yellow")
		waypointPart.Material = Enum.Material.Neon
		waypointPart.Transparency = 0.4
		waypointPart.Anchored = true
		waypointPart.CanCollide = false
		waypointPart.Parent = workspace

		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 240, 0, 60)
		billboard.AlwaysOnTop = true
		billboard.Parent = waypointPart

		local label = Instance.new("TextLabel")
		label.Name = "WaypointLabel"
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = Color3.fromRGB(255, 230, 60)
		label.TextSize = 18
		label.TextStrokeTransparency = 0
		label.Text = name
		label.Parent = billboard
	end

	waypointPart.Position = pos
	local bb = waypointPart:FindFirstChildWhichIsA("BillboardGui")
	if bb and bb:FindFirstChild("WaypointLabel") then
		bb.WaypointLabel.Text = name
	end
end

local isSeated = false
local function onSeated(active, seat)
	if active and seat and seat:IsA("VehicleSeat") and seat.Name == "PilotSeat" then
		isSeated = true
		gpsFrame.Visible = true
	else
		isSeated = false
		gpsFrame.Visible = false
		if waypointPart then waypointPart:Destroy() waypointPart = nil end
	end
end

local function hookChar(char)
	local hum = char:WaitForChild("Humanoid")
	hum.Seated:Connect(onSeated)
end

player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end

RunService.RenderStepped:Connect(function()
	if not isSeated or not player.Character then return end
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local dist = math.floor((root.Position - currentTarget.WorldPos).Magnitude)
	local alt = math.floor(root.Position.Y)

	if coordLabel then
		coordLabel.Text = "高度: " .. alt .. " m | 距離: " .. dist .. " m\n" .. currentTarget.Coordinates
	end

	if worldInfoLabel then
		local localTime = getLocalTimeString(currentTarget.UtcOffset or 0)
		local localSeason = getLocalSeason(currentTarget.Hemisphere or "North")
		local seasonIcon = SEASON_ICON[localSeason] or ""
		local hemisphereJp = (currentTarget.Hemisphere == "South") and "南半球" or "北半球"
		worldInfoLabel.Text = "🕐 現地時刻 " .. localTime .. "（" .. hemisphereJp .. "）\n"
			.. seasonIcon .. " 今、現地は「" .. localSeason .. "」です"
	end

	if currentTarget then
		updateWaypoint(currentTarget.WorldPos, currentTarget.Name .. " (" .. dist .. "m)")
	end
end)
