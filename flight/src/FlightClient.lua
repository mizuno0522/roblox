-- StarterPlayerScripts/FlightClient.lua
-- 【小学生向け VTOL & マルチ乗り物 飛行スクリプト】
-- ・垂直離着陸（VTOL）: その場でフワッと浮き上がり、空中でピタッとホバリング！
-- ・乗り物タイプ対応: VTOLジェット、飛行船（Airship）、気球（Balloon）、パラグライダー（Paraglider）、プテラノドン（Pteranodon）
-- ・スマホ・iPad対応: 画面ボタン & 視線追従で誰でも簡単に飛べます！

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

-- 乗り物ごとのスペック設定
local VEHICLE_SPECS = {
	["Jet"] = {
		DisplayName = "✈️ VTOL ジェット",
		BaseSpeed = 80,
		BoostSpeed = 160,
		VerticalSpeed = 45,
		TurnRate = 1.6, -- 旋回の速さ（ラジアン/秒）
		CanHover = true,
	},
	["Airship"] = {
		DisplayName = "🚢 飛行船 (ツェッペリン)",
		BaseSpeed = 40,
		BoostSpeed = 65,
		VerticalSpeed = 25,
		TurnRate = 0.9,
		CanHover = true,
	},
	["Balloon"] = {
		DisplayName = "🎈 カラフル熱気球",
		BaseSpeed = 25,
		BoostSpeed = 35,
		VerticalSpeed = 35,
		TurnRate = 0.6,
		CanHover = true,
	},
	["Paraglider"] = {
		DisplayName = "🪂 パラグライダー",
		BaseSpeed = 35,
		BoostSpeed = 55,
		VerticalSpeed = 30,
		TurnRate = 1.2,
		CanHover = true,
	},
	["Pteranodon"] = {
		DisplayName = "🦕 プテラノドン",
		BaseSpeed = 60,
		BoostSpeed = 110,
		VerticalSpeed = 40,
		TurnRate = 1.5,
		CanHover = true,
	},
}

local currentSeat = nil
local currentModel = nil
local bodyVelocity = nil
local bodyGyro = nil
local isFlying = false
local currentSpec = VEHICLE_SPECS["Jet"]

local currentSpeed = 0
local verticalVelocity = 0
local heading = 0 -- 機体の向き（Y軸まわりの角度・ラジアン）。A/Dキーやスティックの左右で変わる

-- 【デバッグ用ログ】飛行中の機体・カメラの状態を0.2秒ごとに出力する。
-- Roblox Studioのログファイル（~/Library/Logs/Roblox）に "[FLIGHTLOG]" 付きで残るので、
-- 挙動がおかしい時にあとから解析できる。不要になったら false にする。
local DEBUG_LOG = true
local DEBUG_LOG_INTERVAL = 0.2
local debugLogTimer = 0

local function fmtVec(v)
	return string.format("(%.2f,%.2f,%.2f)", v.X, v.Y, v.Z)
end

local function debugLog(...)
	if DEBUG_LOG then
		print("[FLIGHTLOG]", ...)
	end
end

-- UI参照
local dashboardGui = nil
local speedLabel = nil
local vehicleTypeLabel = nil

-- モバイル・簡単操作用の入力フラグ
local inputAscend = false   -- 上昇
local inputDescend = false  -- 下降
local inputThrottle = 0     -- 前進/後退 (1 or -1)

local exitVehicle

-- 操縦パネル（ダッシュボード）UIの作成
local function createDashboardGui()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "WorldFlightDashboard"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = player:WaitForChild("PlayerGui")

	-- メインパネル
	local panel = Instance.new("Frame")
	panel.Name = "FlightPanel"
	panel.Size = UDim2.new(0, 340, 0, 95)
	panel.Position = UDim2.new(0.5, -170, 0.82, 0)
	panel.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
	panel.BackgroundTransparency = 0.25
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = panel

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(80, 160, 255)
	stroke.Thickness = 2
	stroke.Parent = panel

	-- 乗り物名
	vehicleTypeLabel = Instance.new("TextLabel")
	vehicleTypeLabel.Name = "VehicleLabel"
	vehicleTypeLabel.Size = UDim2.new(1, 0, 0.3, 0)
	vehicleTypeLabel.Position = UDim2.new(0, 0, 0.05, 0)
	vehicleTypeLabel.BackgroundTransparency = 1
	vehicleTypeLabel.Font = Enum.Font.FredokaOne
	vehicleTypeLabel.TextColor3 = Color3.fromRGB(150, 220, 255)
	vehicleTypeLabel.TextSize = 16
	vehicleTypeLabel.Text = "✈️ VTOL ジェット"
	vehicleTypeLabel.Parent = panel

	-- スピード表示
	speedLabel = Instance.new("TextLabel")
	speedLabel.Name = "SpeedLabel"
	speedLabel.Size = UDim2.new(1, 0, 0.4, 0)
	speedLabel.Position = UDim2.new(0, 0, 0.32, 0)
	speedLabel.BackgroundTransparency = 1
	speedLabel.Font = Enum.Font.FredokaOne
	speedLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	speedLabel.TextSize = 24
	speedLabel.Text = "ホバリング中 (0 km/h)"
	speedLabel.Parent = panel

	-- 操作ガイド
	local guideLabel = Instance.new("TextLabel")
	guideLabel.Name = "GuideLabel"
	guideLabel.Size = UDim2.new(1, 0, 0.25, 0)
	guideLabel.Position = UDim2.new(0, 0, 0.72, 0)
	guideLabel.BackgroundTransparency = 1
	guideLabel.Font = Enum.Font.SourceSansBold
	guideLabel.TextColor3 = Color3.fromRGB(200, 220, 240)
	guideLabel.TextSize = 13
	guideLabel.Text = "Space: 上昇 | Shift: 下降 | W: 前進 | A/D: 旋回 | F: 降りる"
	guideLabel.Parent = panel

	-- タブレット・スマホ用のタッチ上昇・下降ボタン
	local function makeTouchBtn(name, text, position, callbackPress, callbackRelease)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.new(0, 60, 0, 60)
		btn.Position = position
		btn.BackgroundColor3 = Color3.fromRGB(30, 140, 240)
		btn.BackgroundTransparency = 0.3
		btn.Font = Enum.Font.FredokaOne
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.TextSize = 20
		btn.Text = text
		btn.Visible = false
		btn.Parent = screenGui

		local bCorner = Instance.new("UICorner")
		bCorner.CornerRadius = UDim.new(0, 30)
		bCorner.Parent = btn

		btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				callbackPress()
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				callbackRelease()
			end
		end)
		return btn
	end

	local upBtn = makeTouchBtn("UpBtn", "⬆️ 浮上", UDim2.new(1, -80, 0.65, -70),
		function() inputAscend = true end,
		function() inputAscend = false end
	)

	local downBtn = makeTouchBtn("DownBtn", "⬇️ 着陸", UDim2.new(1, -80, 0.65, 0),
		function() inputDescend = true end,
		function() inputDescend = false end
	)

	local exitBtn = makeTouchBtn("ExitBtn", "🚪 降りる", UDim2.new(1, -80, 0.65, 70),
		function() exitVehicle() end,
		function() end
	)

	dashboardGui = {
		Panel = panel,
		UpBtn = upBtn,
		DownBtn = downBtn,
		ExitBtn = exitBtn,
	}
end

-- 乗り物のタイプを自動判別
local function detectVehicleSpec(seat)
	local model = seat:FindFirstAncestorOfClass("Model")
	local vehicleType = "Jet"

	if seat:GetAttribute("VehicleType") then
		vehicleType = seat:GetAttribute("VehicleType")
	elseif model and model:GetAttribute("VehicleType") then
		vehicleType = model:GetAttribute("VehicleType")
	elseif model then
		local name = model.Name:lower()
		if name:find("pteranodon") or name:find("プテラノドン") then
			vehicleType = "Pteranodon"
		elseif name:find("paraglider") or name:find("パラグライダー") then
			vehicleType = "Paraglider"
		elseif name:find("balloon") or name:find("気球") then
			vehicleType = "Balloon"
		elseif name:find("airship") or name:find("飛行船") or name:find("zeppelin") then
			vehicleType = "Airship"
		end
	end

	return VEHICLE_SPECS[vehicleType] or VEHICLE_SPECS["Jet"]
end

local savedJumpPower = nil
local savedJumpHeight = nil

-- 乗り物から降りる（Fキー / 「降りる」ボタン）
-- 操縦中はSpaceを上昇に使うためジャンプを止めており、Spaceでは席を立てない。
-- そのため、ジャンプ機能を戻してから席を立たせる専用の操作を用意している。
function exitVehicle()
	if not isFlying then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	humanoid.JumpPower = savedJumpPower or 50
	humanoid.JumpHeight = savedJumpHeight or 7.2

	local seat = currentSeat
	humanoid.Sit = false
	humanoid.Jump = true

	-- 席の真上に立つと、飛行船や気球では頭上の大きなバルーンの中にカメラが入り、
	-- 画面がバルーンの色で埋まってしまう。席を立ったら機体の左横の地面へ移動させる。
	task.wait(0.15)
	local root = character:FindFirstChild("HumanoidRootPart")
	if seat and seat.Parent and root then
		local seatLook = seat.CFrame.LookVector
		local yaw = math.atan2(-seatLook.X, -seatLook.Z)
		local beside = CFrame.new(seat.Position) * CFrame.Angles(0, yaw, 0) * CFrame.new(-9, 3, 0)
		root.CFrame = beside
		root.AssemblyLinearVelocity = Vector3.zero
	end

	if DEBUG_LOG then
		for i = 1, 6 do
			local camera = workspace.CurrentCamera
			debugLog("AFTER_EXIT", i,
				"cam=" .. fmtVec(camera.CFrame.Position),
				"camLook=" .. fmtVec(camera.CFrame.LookVector),
				"camSubj=" .. (camera.CameraSubject and camera.CameraSubject.ClassName or "nil"),
				"char=" .. (root and fmtVec(root.Position) or "nil"),
				"seat=" .. (seat and seat.Parent and fmtVec(seat.Position) or "nil"))
			task.wait(0.5)
		end
	end
end

-- 飛行開始
local function startFlying(seat)
	currentSeat = seat
	currentModel = seat:FindFirstAncestorOfClass("Model") or seat
	currentSpec = detectVehicleSpec(seat)
	isFlying = true

	currentSpeed = 0
	verticalVelocity = 0
	local seatLook = seat.CFrame.LookVector
	heading = math.atan2(-seatLook.X, -seatLook.Z)

	-- Space（上昇キー）を押した時にキャラクターがジャンプしてしまわないように、
	-- 操縦中はいったんジャンプ機能を止めておく
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		savedJumpPower = humanoid.JumpPower
		savedJumpHeight = humanoid.JumpHeight
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
	end

	-- VehicleSeat組み込みの車両物理（MaxSpeed/Torque）がBodyVelocity/BodyGyroの
	-- 力と競合しないよう、念のため明示的にゼロにしておく（独自の飛行物理のみで制御する）
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0

	-- 推進力（BodyVelocity）
	bodyVelocity = seat:FindFirstChild("FlightVelocity") or Instance.new("BodyVelocity")
	bodyVelocity.Name = "FlightVelocity"
	bodyVelocity.MaxForce = Vector3.new(2e6, 2e6, 2e6)
	bodyVelocity.Velocity = Vector3.zero
	bodyVelocity.Parent = seat

	-- 姿勢制御（BodyGyro）
	bodyGyro = seat:FindFirstChild("FlightGyro") or Instance.new("BodyGyro")
	bodyGyro.Name = "FlightGyro"
	bodyGyro.MaxTorque = Vector3.new(2e6, 2e6, 2e6)
	bodyGyro.D = 350
	bodyGyro.P = 4500
	bodyGyro.CFrame = seat.CFrame
	bodyGyro.Parent = seat

	if DEBUG_LOG then
		local camera = workspace.CurrentCamera
		local root = seat.AssemblyRootPart
		local movers = 0
		for _, d in ipairs(currentModel:GetDescendants()) do
			if d:IsA("BodyMover") or d:IsA("Constraint") and not d:IsA("WeldConstraint") then
				movers = movers + 1
			end
		end
		local parts, anchored, collidable = 0, 0, 0
		for _, d in ipairs(currentModel:GetDescendants()) do
			if d:IsA("BasePart") then
				parts = parts + 1
				if d.Anchored then anchored = anchored + 1 end
				if d.CanCollide then collidable = collidable + 1 end
			end
		end
		debugLog("START model=" .. currentModel.Name,
			"spec=" .. currentSpec.DisplayName,
			"mass=" .. string.format("%.1f", seat.AssemblyMass),
			"root=" .. (root and root:GetFullName() or "nil"),
			"comOffset=" .. fmtVec(seat.CFrame:PointToObjectSpace(seat.AssemblyCenterOfMass)),
			"parts=" .. parts, "anchored=" .. anchored, "collidable=" .. collidable,
			"movers=" .. movers,
			"camType=" .. (camera and camera.CameraType.Name or "nil"),
			"camSubject=" .. (camera and camera.CameraSubject and camera.CameraSubject:GetFullName() or "nil"),
			"seatPos=" .. fmtVec(seat.Position),
			"seatLook=" .. fmtVec(seat.CFrame.LookVector))
	end

	-- UI表示
	if dashboardGui then
		dashboardGui.Panel.Visible = true
		dashboardGui.UpBtn.Visible = true
		dashboardGui.DownBtn.Visible = true
		dashboardGui.ExitBtn.Visible = true
		if vehicleTypeLabel then
			vehicleTypeLabel.Text = currentSpec.DisplayName
		end
	end
end

-- 飛行終了
local function stopFlying()
	debugLog("STOP")
	isFlying = false
	if bodyVelocity then bodyVelocity:Destroy() bodyVelocity = nil end
	if bodyGyro then bodyGyro:Destroy() bodyGyro = nil end

	if dashboardGui then
		dashboardGui.Panel.Visible = false
		dashboardGui.UpBtn.Visible = false
		dashboardGui.DownBtn.Visible = false
		dashboardGui.ExitBtn.Visible = false
	end

	-- ジャンプ機能を元に戻す
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.JumpPower = savedJumpPower or 50
		humanoid.JumpHeight = savedJumpHeight or 7.2
	end

	inputAscend = false
	inputDescend = false
	currentSeat = nil
	currentModel = nil
end

-- 着席の監視
local function checkSeat()
	local char = player.Character or player.CharacterAdded:Wait()
	local hum = char:WaitForChild("Humanoid")
	hum.Seated:Connect(function(active, seat)
		if active and seat and seat:IsA("VehicleSeat") and seat.Name == "PilotSeat" then
			startFlying(seat)
		else
			if isFlying then stopFlying() end
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.F then
		exitVehicle()
	end
end)

player.CharacterAdded:Connect(checkSeat)
if player.Character then checkSeat() end
createDashboardGui()

-- 毎フレームのVTOL物理演算
RunService.RenderStepped:Connect(function(dt)
	if not isFlying or not currentSeat or not currentSeat.Parent then return end

	-- 1. 垂直方向の入力（VTOL離着陸・ホバリング）
	local targetVertical = 0
	local isAscending = inputAscend or UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E)
	local isDescending = inputDescend or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.Q)

	if isAscending then
		targetVertical = currentSpec.VerticalSpeed
	elseif isDescending then
		targetVertical = -currentSpec.VerticalSpeed
	else
		-- キーを押していない時は空中ホバリング（高度維持）
		targetVertical = 0
	end

	verticalVelocity = verticalVelocity + (targetVertical - verticalVelocity) * math.clamp(dt * 6, 0, 1)

	-- 2. 前進・後退の入力
	local targetHorizontalSpeed = 0
	local isForward = currentSeat.Throttle > 0 or UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up)
	local isBackward = currentSeat.Throttle < 0 or UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down)

	if isForward then
		targetHorizontalSpeed = currentSpec.BoostSpeed
	elseif isBackward then
		targetHorizontalSpeed = -currentSpec.BaseSpeed * 0.4
	else
		targetHorizontalSpeed = 0
	end

	currentSpeed = currentSpeed + (targetHorizontalSpeed - currentSpeed) * math.clamp(dt * 4, 0, 1)

	-- 3. 姿勢・向きの制御（A/Dキー・スティックの左右で旋回する）
	-- カメラの向きに機体を合わせる方式は使わない。VehicleSeatに座るとカメラが機体の向きを
	-- 追いかけるため、「機体がカメラを追う→カメラが機体を追う」のループになり、機首が
	-- 下がり続けて真下を向いた所でクルクル回転してしまう。
	local steer = currentSeat.Steer
	heading = heading - steer * currentSpec.TurnRate * dt

	local headingCFrame = CFrame.new(currentSeat.Position) * CFrame.Angles(0, heading, 0)
	local targetCFrame
	if currentSpec.DisplayName:find("気球") then
		-- 気球は傾かず、常に水平を保つ
		targetCFrame = headingCFrame
	elseif currentSpec.DisplayName:find("飛行船") then
		-- 飛行船は上昇・下降に合わせて機首をゆるやかに上下させる
		local pitch = verticalVelocity / currentSpec.VerticalSpeed * 0.15
		targetCFrame = headingCFrame * CFrame.Angles(pitch, 0, 0)
	elseif currentSpec.DisplayName:find("パラグライダー") then
		-- パラグライダー: 曲がる方向へ大きく体を傾け、前に進むほど少し前のめりになる
		local pitch = verticalVelocity / currentSpec.VerticalSpeed * 0.12 - currentSpeed / currentSpec.BoostSpeed * 0.08
		local roll = -steer * 0.45
		targetCFrame = headingCFrame * CFrame.Angles(pitch, 0, roll)
	else
		-- VTOLジェット・プテラノドン: 旋回中はバンク（傾き）、上昇・下降中は機首を少し上下させる
		local pitch = verticalVelocity / currentSpec.VerticalSpeed * 0.25
		local roll = -steer * 0.35
		targetCFrame = headingCFrame * CFrame.Angles(pitch, 0, roll)
	end

	if bodyGyro then
		bodyGyro.CFrame = targetCFrame
	end

	-- 4. 速度ベクトルの計算 (機体の向きへの水平な前進 + 垂直VTOLベクトル)
	local forwardMove = headingCFrame.LookVector * currentSpeed
	local verticalMove = Vector3.new(0, verticalVelocity, 0)
	local totalVelocity = forwardMove + verticalMove

	if bodyVelocity then
		bodyVelocity.Velocity = totalVelocity
	end

	if DEBUG_LOG then
		debugLogTimer = debugLogTimer + dt
		if debugLogTimer >= DEBUG_LOG_INTERVAL then
			debugLogTimer = 0
			local seatCF = currentSeat.CFrame
			local _, gyroErr = (seatCF:Inverse() * targetCFrame):ToAxisAngle()
			debugLog("pos=" .. fmtVec(currentSeat.Position),
				"look=" .. fmtVec(seatCF.LookVector),
				"up=" .. fmtVec(seatCF.UpVector),
				"angVel=" .. fmtVec(currentSeat.AssemblyAngularVelocity),
				"vel=" .. fmtVec(currentSeat.AssemblyLinearVelocity),
				"camLook=" .. fmtVec(workspace.CurrentCamera.CFrame.LookVector),
				"headingDeg=" .. string.format("%.1f", math.deg(heading)),
				"gyroErrDeg=" .. string.format("%.1f", math.deg(gyroErr)),
				"targetVel=" .. fmtVec(totalVelocity),
				"asc=" .. tostring(isAscending), "desc=" .. tostring(isDescending),
				"fwd=" .. tostring(isForward), "back=" .. tostring(isBackward),
				"steer=" .. currentSeat.Steer, "throttle=" .. currentSeat.Throttle,
				"occupant=" .. tostring(currentSeat.Occupant ~= nil))
		end
	end

	-- 5. UI更新
	if speedLabel and dashboardGui.Panel.Visible then
		local totalSpd = math.floor(math.sqrt(currentSpeed^2 + verticalVelocity^2) * 1.5)
		if isAscending then
			speedLabel.Text = "⬆️ 垂直離陸中 (" .. totalSpd .. " km/h)"
			speedLabel.TextColor3 = Color3.fromRGB(100, 255, 160)
		elseif isDescending then
			speedLabel.Text = "⬇️ 垂直着陸中 (" .. totalSpd .. " km/h)"
			speedLabel.TextColor3 = Color3.fromRGB(255, 200, 100)
		elseif isForward then
			speedLabel.Text = "🚀 飛行中 (" .. totalSpd .. " km/h)"
			speedLabel.TextColor3 = Color3.fromRGB(255, 140, 60)
		else
			speedLabel.Text = "🛸 ホバリング静止中"
			speedLabel.TextColor3 = Color3.fromRGB(180, 220, 255)
		end
	end
end)
