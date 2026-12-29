-- ServerScriptService/Leaderstats.lua
-- フライトシミュレーター用のステータス表示（画面右上のスコアボード）
--
-- 【配置場所】
-- Explorerの「ServerScriptService」の中に「Script」として追加してください。

local Players = game:GetService("Players")

local function onPlayerAdded(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	-- 1. コイン（リングをくぐったり、ミッションクリアで獲得）
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = 0
	coins.Parent = leaderstats

	-- 2. くぐったリングの回数
	local rings = Instance.new("IntValue")
	rings.Name = "Rings"
	rings.Value = 0
	rings.Parent = leaderstats
end

Players.PlayerAdded:Connect(onPlayerAdded)
