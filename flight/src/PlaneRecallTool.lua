-- StarterPack/PlaneRecallTool (Tool内のLocalScriptとして動作、または自動配布スクリプト)
-- 【✈️ どこでも飛行機リモコン】
-- 街を自由に歩き回ったあと、このリモコンをクリックすると
-- 自分の目の前に飛行機（または気球・飛行船・パラグライダー・プテラノドン）をいつでも呼び出せます！
-- これで「高いビルの上に飛行機を置いたまま降りちゃった！」となっても安心です。

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local tool = script.Parent

local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://9069609200" -- ポーンという呼び出し音
clickSound.Volume = 0.8
clickSound.Parent = tool

local debounce = false

tool.Activated:Connect(function()
	if debounce then return end
	debounce = true

	local character = player.Character
	if not character then debounce = false return end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then debounce = false return end

	-- 自分の飛行機を探す（workspaceから自分が乗っていた、または生成した機体）
	local targetSeat = nil
	for _, seat in ipairs(workspace:GetDescendants()) do
		if seat:IsA("VehicleSeat") and seat.Name == "PilotSeat" then
			-- 最も近い機体、または空いている機体
			if not seat.Occupant then
				targetSeat = seat
				break
			end
		end
	end

	if targetSeat then
		local model = targetSeat:FindFirstAncestorOfClass("Model") or targetSeat
		clickSound:Play()

		-- プレイヤーの前方5メートルの地面に飛行機をテレポート
		local spawnPos = root.CFrame * CFrame.new(0, 2, -10)
		model:PivotTo(spawnPos)

		-- キラキラエフェクト
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(100, 220, 255)
		sparkles.Parent = targetSeat
		game:GetService("Debris"):AddItem(sparkles, 2)
	end

	task.wait(2)
	debounce = false
end)
