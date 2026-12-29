-- SouvenirShop.lua
-- 【街のご当地カフェ＆お土産スタンド スクリプト】
-- 街のカフェ、屋台、お土産屋さんのカウンターに配置します。
-- 近づくと、ご当地の名物（クロワッサン、ピザ、お団子など）をもらえ、
-- 食べると足が速くなって街をスイスイ散策できます！

local shopPart = script.Parent

-- お店の情報（属性またはスクリプトで自由に変更）
local ITEM_NAME = shopPart:GetAttribute("ItemName") or "🥐 パリの焼きたてクロワッサン"
local SPEED_BOOST = shopPart:GetAttribute("SpeedBoost") or 24 -- 通常の歩行速度は16
local FOOD_TRIVIA = shopPart:GetAttribute("FoodTrivia") or ""

local cooldown = {}

local function giveSouvenir(player)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end

	-- プレイヤーにメッセージ表示
	local pGui = player:FindFirstChild("PlayerGui")
	if pGui then
		local notice = Instance.new("ScreenGui")
		notice.Parent = pGui

		local triviaLine = (FOOD_TRIVIA ~= "") and ("\n📖 " .. FOOD_TRIVIA) or ""

		local msg = Instance.new("TextLabel")
		msg.Size = UDim2.new(0, 360, 0, triviaLine ~= "" and 92 or 50)
		msg.Position = UDim2.new(0.5, -180, 0.25, 0)
		msg.BackgroundColor3 = Color3.fromRGB(40, 180, 80)
		msg.TextColor3 = Color3.fromRGB(255, 255, 255)
		msg.Font = Enum.Font.FredokaOne
		msg.TextSize = 15
		msg.TextWrapped = true
		msg.Text = "😋 " .. ITEM_NAME .. " を食べた！\n足が速くなりました！" .. triviaLine
		msg.Parent = notice

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = msg

		task.delay(6, function()
			if notice then notice:Destroy() end
		end)
	end

	-- 一時的に足が速くなる（30秒間）
	hum.WalkSpeed = SPEED_BOOST
	task.delay(30, function()
		if hum then hum.WalkSpeed = 16 end
	end)
end

shopPart.Touched:Connect(function(hit)
	local char = hit.Parent
	local player = game.Players:GetPlayerFromCharacter(char)
	if not player then return end

	local now = os.clock()
	if cooldown[player.UserId] and (now - cooldown[player.UserId]) < 10 then return end
	cooldown[player.UserId] = now

	giveSouvenir(player)
end)
