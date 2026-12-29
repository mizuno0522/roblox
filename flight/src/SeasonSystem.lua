-- ServerScriptService/SeasonSystem.lua
-- 【🍃 現実の季節に合わせて、16の世界遺産すべての装飾が自動で変わるシステム】
-- 富士山は桜、エッフェル塔はチューリップ、ピラミッドは朝霧……と、
-- その土地らしい景色が季節ごとに切り替わるので、いつ来ても新鮮な発見があります！
-- マチュピチュ・グレートバリアリーフは南半球なので、季節が北半球と逆転して判定されます。

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ALL_SEASONS = {"Spring", "Summer", "Autumn", "Winter"}
local OPPOSITE_SEASON = {Spring = "Autumn", Summer = "Winter", Autumn = "Spring", Winter = "Summer"}

-- 現実の月から「北半球の季節」を求め、南半球のサイトなら逆の季節を返す
local function getSeasonFor(hemisphere)
	local month = tonumber(os.date("%m"))
	local northSeason
	if month >= 3 and month <= 5 then
		northSeason = "Spring"
	elseif month >= 6 and month <= 8 then
		northSeason = "Summer"
	elseif month >= 9 and month <= 11 then
		northSeason = "Autumn"
	else
		northSeason = "Winter"
	end

	if hemisphere == "South" then
		return OPPOSITE_SEASON[northSeason]
	end
	return northSeason
end

-- 各世界遺産の半球（SpawnerやGPSナビの設定と一致させています）
local SITE_HEMISPHERE = {
	Fuji = "North",
	Eiffel = "North",
	Pyramids = "North",
	MachuPicchu = "South",
	Parthenon = "North",
	GreatWall = "North",
	StatueOfLiberty = "North",
	GreatBarrierReef = "South",
	Himeji = "North",
	Colosseum = "North",
	Kilimanjaro = "South",
	TajMahal = "North",
	AngkorWat = "North",
	GrandCanyon = "North",
	Moai = "South",
	Stonehenge = "North",
}

-- クライアント側（UIの季節バナー表示など）が参照できるように、代表地点（富士山）の季節を公開
local seasonValue = ReplicatedStorage:FindFirstChild("CurrentSeason")
if not seasonValue then
	seasonValue = Instance.new("StringValue")
	seasonValue.Name = "CurrentSeason"
	seasonValue.Parent = ReplicatedStorage
end
seasonValue.Value = getSeasonFor("North")
print("🍃 現在の季節イベント（北半球基準）: " .. seasonValue.Value)

-- サイトごとに「SeasonDecor_サイトID_季節」フォルダのうち、今の季節ではないものだけ非表示にする
for siteId, hemisphere in pairs(SITE_HEMISPHERE) do
	local activeSeason = getSeasonFor(hemisphere)
	for _, s in ipairs(ALL_SEASONS) do
		if s ~= activeSeason then
			local folder = workspace:FindFirstChild("SeasonDecor_" .. siteId .. "_" .. s)
			if folder then
				for _, part in ipairs(folder:GetDescendants()) do
					if part:IsA("BasePart") then
						part.Transparency = 1
						part.CanCollide = false
					end
				end
			end
		end
	end
end

-- 季節に合わせて空の色やライトの雰囲気も少し変える（北半球・富士山周辺を基準）
local Lighting = game:GetService("Lighting")
local baseSeason = seasonValue.Value
if baseSeason == "Spring" then
	Lighting.ClockTime = 10
elseif baseSeason == "Summer" then
	Lighting.ClockTime = 13
elseif baseSeason == "Autumn" then
	Lighting.ClockTime = 16
else -- Winter
	Lighting.ClockTime = 9
end
