-- VehicleSpawner.lua
-- 【乗り物スポーンパッド スクリプト】
-- 空港やスカイポートの丸いパッドの上に配置します。
-- プレイヤーがパッドを踏むと、対応する乗り物（VTOLジェット / 飛行船 / 気球 / パラグライダー / プテラノドン）が目の前に出現します！
--
-- 【設定方法】
-- パッド（Part）の属性:
--   VehicleType = "Jet" または "Airship" または "Balloon" または "Paraglider" または "Pteranodon"

local pad = script.Parent
local ServerStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")

local VEHICLE_TYPE = pad:GetAttribute("VehicleType") or "Jet"
local spawnCooldown = {}

-- 飾りパーツを1つ作る（溶接はしない）。
-- offsetは座席から見た位置・向き（座席の前方が-Z、上が+Y）。
-- 飾りは当たり判定なし・重さなしにして、飛び方（重心）に影響しないようにする。
local function newPart(model, seat, name, size, offset, colorName, material, shape, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = seat.CFrame * offset
	part.BrickColor = BrickColor.new(colorName)
	part.Material = material or Enum.Material.SmoothPlastic
	part.Transparency = transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.Massless = true
	part.Anchored = false
	part.Parent = model
	return part
end

local function weldParts(part0, part1)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part0
	weld.Part1 = part1
	weld.Parent = part0
end

-- 飾りパーツを1つ作って座席に溶接する。
local function addPart(model, seat, name, size, offset, colorName, material, shape, transparency)
	local part = newPart(model, seat, name, size, offset, colorName, material, shape, transparency)
	weldParts(seat, part)
	return part
end

-- 2点（座席から見た位置）を結ぶ細い棒を作る。ロープや支柱に使う。
-- heightを渡すと、横幅（thickness）と縦幅（height）が違う板のような棒になる。
local function addRod(model, seat, name, fromPos, toPos, thickness, colorName, height)
	local length = (toPos - fromPos).Magnitude
	local offset = CFrame.lookAt((fromPos + toPos) / 2, toPos)
	return addPart(model, seat, name, Vector3.new(thickness, height or thickness, length), offset, colorName, Enum.Material.Fabric)
end

-- Cylinderは長さがX軸方向。縦向き・前後向きにするための回転。
local CYLINDER_UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local CYLINDER_FORE_AFT = CFrame.Angles(0, math.rad(90), 0)

-- VTOLジェット: 機首・キャノピー・主翼・尾翼・エンジン付きの機体
local function buildJet(model, seat)
	seat.BrickColor = BrickColor.new("Bright blue")
	seat.Material = Enum.Material.Metal

	addPart(model, seat, "Nose", Vector3.new(3.6, 2.2, 8), CFrame.new(0, 0.2, -7), "White", Enum.Material.Metal)
	addPart(model, seat, "Canopy", Vector3.new(3.2, 1.8, 5), CFrame.new(0, 1.4, -3), "Pastel Blue", Enum.Material.Glass, nil, 0.4)
	addPart(model, seat, "Wings", Vector3.new(22, 0.4, 6), CFrame.new(0, 0.4, 1), "Bright blue", Enum.Material.Metal)
	addPart(model, seat, "TailFin", Vector3.new(0.4, 5, 4), CFrame.new(0, 2.8, 4), "Bright blue", Enum.Material.Metal)
	addPart(model, seat, "Engine_L", Vector3.new(2, 2, 3), CFrame.new(-1.8, 0.2, 4), "Dark stone grey", Enum.Material.Neon)
	addPart(model, seat, "Engine_R", Vector3.new(2, 2, 3), CFrame.new(1.8, 0.2, 4), "Dark stone grey", Enum.Material.Neon)
end

-- 飛行船: 大きな気嚢（きのう）の下に、人が乗るゴンドラ（船室）とプロペラが付いた形
local function buildAirship(model, seat)
	-- 座席そのものがゴンドラの床になる
	seat.Size = Vector3.new(5, 1, 8)
	seat.BrickColor = BrickColor.new("Reddish brown")
	seat.Material = Enum.Material.WoodPlanks

	-- ゴンドラ（低い壁＋前の風防ガラス。屋根は無いので乗っている人が見える）
	addPart(model, seat, "GondolaWall_L", Vector3.new(0.4, 2, 8), CFrame.new(-2.5, 1.5, 0), "Navy blue", Enum.Material.Metal)
	addPart(model, seat, "GondolaWall_R", Vector3.new(0.4, 2, 8), CFrame.new(2.5, 1.5, 0), "Navy blue", Enum.Material.Metal)
	addPart(model, seat, "GondolaWall_Back", Vector3.new(5.4, 2, 0.4), CFrame.new(0, 1.5, 4), "Navy blue", Enum.Material.Metal)
	addPart(model, seat, "GondolaWall_Front", Vector3.new(5.4, 2, 0.4), CFrame.new(0, 1.5, -4), "Navy blue", Enum.Material.Metal)
	addPart(model, seat, "Windshield", Vector3.new(5.4, 2, 0.3), CFrame.new(0, 3.5, -4), "Pastel Blue", Enum.Material.Glass, nil, 0.6)

	-- ゴンドラを気嚢から吊るす支柱
	for _, x in ipairs({-2.5, 2.5}) do
		for _, z in ipairs({-4, 4}) do
			addRod(model, seat, "Strut", Vector3.new(x, 2.5, z), Vector3.new(x * 0.8, 8.6, z), 0.3, "Dark stone grey")
		end
	end

	-- 気嚢（前後に長い胴体＋丸い両端）。追従カメラが中に入らない高さに置く
	local ENVELOPE_Y = 13
	addPart(model, seat, "Envelope", Vector3.new(22, 10, 10), CFrame.new(0, ENVELOPE_Y, 0) * CYLINDER_FORE_AFT, "White", nil, Enum.PartType.Cylinder)
	addPart(model, seat, "EnvelopeNose", Vector3.new(10, 10, 10), CFrame.new(0, ENVELOPE_Y, -11), "White", nil, Enum.PartType.Ball)
	addPart(model, seat, "EnvelopeTail", Vector3.new(10, 10, 10), CFrame.new(0, ENVELOPE_Y, 11), "White", nil, Enum.PartType.Ball)
	-- 胴体の色帯（ただの白い筒に見えないように）
	addPart(model, seat, "Stripe_Front", Vector3.new(2, 10.2, 10.2), CFrame.new(0, ENVELOPE_Y, -7) * CYLINDER_FORE_AFT, "Bright blue", nil, Enum.PartType.Cylinder)
	addPart(model, seat, "Stripe_Back", Vector3.new(2, 10.2, 10.2), CFrame.new(0, ENVELOPE_Y, 7) * CYLINDER_FORE_AFT, "Bright red", nil, Enum.PartType.Cylinder)

	-- 尾翼（後ろの上下左右に4枚）
	addPart(model, seat, "Fin_Top", Vector3.new(0.4, 5, 5), CFrame.new(0, ENVELOPE_Y + 6, 12), "Bright red")
	addPart(model, seat, "Fin_Bottom", Vector3.new(0.4, 5, 5), CFrame.new(0, ENVELOPE_Y - 6, 12), "Bright red")
	addPart(model, seat, "Fin_Left", Vector3.new(5, 0.4, 5), CFrame.new(-6, ENVELOPE_Y, 12), "Bright red")
	addPart(model, seat, "Fin_Right", Vector3.new(5, 0.4, 5), CFrame.new(6, ENVELOPE_Y, 12), "Bright red")

	-- 左右のエンジンとプロペラ（ゴンドラの後ろ寄り）
	for _, x in ipairs({-3.6, 3.6}) do
		addPart(model, seat, "EnginePod", Vector3.new(3, 1.6, 1.6), CFrame.new(x, 1.5, 2) * CYLINDER_FORE_AFT, "Medium stone grey", Enum.Material.Metal, Enum.PartType.Cylinder)
		addPart(model, seat, "PropellerHub", Vector3.new(0.6, 0.6, 0.6), CFrame.new(x, 1.5, 3.8), "Black", Enum.Material.Metal, Enum.PartType.Ball)
		addPart(model, seat, "PropellerBlade_A", Vector3.new(0.5, 4.4, 0.15), CFrame.new(x, 1.5, 3.8) * CFrame.Angles(0, 0, math.rad(45)), "Black", Enum.Material.Metal)
		addPart(model, seat, "PropellerBlade_B", Vector3.new(0.5, 4.4, 0.15), CFrame.new(x, 1.5, 3.8) * CFrame.Angles(0, 0, math.rad(-45)), "Black", Enum.Material.Metal)
	end
end

-- 熱気球: 人が乗るカゴを、ロープで大きな球皮（バルーン）から吊るした形
local function buildBalloon(model, seat)
	-- 座席そのものがカゴの床になる
	seat.Size = Vector3.new(6, 1, 6)
	seat.BrickColor = BrickColor.new("Reddish brown")
	seat.Material = Enum.Material.WoodPlanks

	-- カゴの壁（低いので乗っている人の上半身が見える）
	addPart(model, seat, "BasketWall_L", Vector3.new(0.4, 2, 6), CFrame.new(-3, 1.5, 0), "Brown", Enum.Material.WoodPlanks)
	addPart(model, seat, "BasketWall_R", Vector3.new(0.4, 2, 6), CFrame.new(3, 1.5, 0), "Brown", Enum.Material.WoodPlanks)
	addPart(model, seat, "BasketWall_Front", Vector3.new(6.4, 2, 0.4), CFrame.new(0, 1.5, -3), "Brown", Enum.Material.WoodPlanks)
	addPart(model, seat, "BasketWall_Back", Vector3.new(6.4, 2, 0.4), CFrame.new(0, 1.5, 3), "Brown", Enum.Material.WoodPlanks)

	-- カゴの四隅から球皮の口へ伸びるロープ
	for _, x in ipairs({-3, 3}) do
		for _, z in ipairs({-3, 3}) do
			addRod(model, seat, "Rope", Vector3.new(x, 2.5, z), Vector3.new(x * 0.6, 8, z * 0.6), 0.2, "Brick yellow")
		end
	end

	-- バーナー（頭の上で燃える炎が、球皮の中の空気を温める）
	local burner = addPart(model, seat, "Burner", Vector3.new(1.2, 1, 1.2), CFrame.new(0, 6.5, 0), "Dark stone grey", Enum.Material.Metal)
	-- Fireオブジェクトは炎が大きく広がり、真下にいる乗客まで包んでしまう。
	-- バーナーの上の面から真上にだけ出る、小さな炎のパーティクルにしている。
	local flame = Instance.new("ParticleEmitter")
	flame.Name = "BurnerFlame"
	flame.Texture = "rbxasset://textures/particles/fire_main.dds"
	flame.EmissionDirection = Enum.NormalId.Top
	flame.Speed = NumberRange.new(3, 4)
	flame.Lifetime = NumberRange.new(0.35, 0.55)
	flame.Rate = 18
	flame.SpreadAngle = Vector2.new(6, 6)
	flame.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.1),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	flame.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	flame.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 110, 30))
	flame.LightEmission = 0.8
	flame.LockedToPart = true -- 飛んでいる時に炎が後ろへ流れて乗客にかからないようにする
	flame.Parent = burner

	-- 球皮（下がすぼまったしずく形。光らない素材にして色帯で気球らしく見せる）
	addPart(model, seat, "EnvelopeMouth", Vector3.new(1.5, 4.2, 4.2), CFrame.new(0, 8.2, 0) * CYLINDER_UPRIGHT, "Bright yellow", Enum.Material.Fabric, Enum.PartType.Cylinder)
	addPart(model, seat, "EnvelopeLower", Vector3.new(11, 11, 11), CFrame.new(0, 13.5, 0), "Bright red", Enum.Material.Fabric, Enum.PartType.Ball)
	addPart(model, seat, "BalloonTop", Vector3.new(16, 16, 16), CFrame.new(0, 18, 0), "Bright red", Enum.Material.Fabric, Enum.PartType.Ball)
	addPart(model, seat, "EnvelopeBand_Mid", Vector3.new(2.5, 16.2, 16.2), CFrame.new(0, 18, 0) * CYLINDER_UPRIGHT, "Bright yellow", Enum.Material.Fabric, Enum.PartType.Cylinder)
	addPart(model, seat, "EnvelopeBand_Top", Vector3.new(1.5, 12.2, 12.2), CFrame.new(0, 23, 0) * CYLINDER_UPRIGHT, "White", Enum.Material.Fabric, Enum.PartType.Cylinder)
end

-- パラグライダー: 弓なりに広がった翼（キャノピー）から、たくさんのひもで座席を吊るした形
local function buildParaglider(model, seat)
	-- 座席そのものが腰かけるハーネスになる
	seat.Size = Vector3.new(3, 1, 3)
	seat.BrickColor = BrickColor.new("Black")
	seat.Material = Enum.Material.Fabric

	addPart(model, seat, "HarnessBack", Vector3.new(3, 3, 0.5), CFrame.new(0, 2, 1.75), "Bright blue", Enum.Material.Fabric)

	-- 翼（7枚の板を円弧に沿って並べ、両端が下がった弓なりの形にする）。
	-- 追従カメラが翼の中に入らないよう、頭上の高い位置に置く
	local ARC_RADIUS = 16
	local ARC_CENTER_Y = -3
	local ARC_STEP = math.rad(13)
	local WING_COLORS = {"Bright orange", "Bright yellow", "Bright orange", "White", "Bright orange", "Bright yellow", "Bright orange"}
	local function wingPoint(angle, z)
		return Vector3.new(ARC_RADIUS * math.sin(angle), ARC_CENTER_Y + ARC_RADIUS * math.cos(angle), z)
	end
	for i, colorName in ipairs(WING_COLORS) do
		local angle = (i - 4) * ARC_STEP
		addPart(model, seat, "WingCell_" .. i, Vector3.new(3.8, 0.5, 6), CFrame.new(wingPoint(angle, 0)) * CFrame.Angles(0, 0, -angle), colorName, Enum.Material.Fabric)
	end

	-- 翼の前後のふちから左右の肩へ集まるひも（ライン）
	for _, side in ipairs({-1, 1}) do
		for cell = 1, 3 do
			for _, z in ipairs({-2.5, 2.5}) do
				addRod(model, seat, "Line", Vector3.new(side * 1.3, 2.5, 0), wingPoint(side * cell * ARC_STEP, z), 0.12, "Dark stone grey")
			end
		end
	end
end

-- プテラノドン: 細長くとがったくちばし、頭の後ろへ伸びる黄色いトサカ、
-- 先が後ろへ流れる細長い翼を持つ茶色い翼竜。背中にまたがって乗る
local function buildPteranodon(model, seat)
	-- 座席そのものが背中の鞍（くら）になる
	seat.Size = Vector3.new(3, 1.2, 5)
	seat.BrickColor = BrickColor.new("Brown")
	seat.Material = Enum.Material.Fabric

	local BODY, MEMBRANE, BEAK = "Reddish brown", "Dark orange", "Medium stone grey"

	-- 胴体・首・頭（体は小さく、頭とくちばしが大きいのがプテラノドンの特徴）
	addPart(model, seat, "Body", Vector3.new(3.4, 1.8, 8), CFrame.new(0, -0.35, 0), BODY)
	addRod(model, seat, "Neck", Vector3.new(0, 0.2, -3.5), Vector3.new(0, 2.6, -7), 1.1, BODY)
	addPart(model, seat, "Head", Vector3.new(1.4, 1.6, 2.6), CFrame.new(0, 3, -8), BODY)
	for _, x in ipairs({-0.75, 0.75}) do
		addPart(model, seat, "Eye", Vector3.new(0.4, 0.4, 0.4), CFrame.new(x, 3.3, -8.7), "Black", nil, Enum.PartType.Ball)
	end

	-- くちばし（先へ行くほど細くなる上あごと、少し開いた下あご）
	addRod(model, seat, "BeakUpper_1", Vector3.new(0, 3.1, -9.2), Vector3.new(0, 2.5, -12), 0.7, BEAK, 0.9)
	addRod(model, seat, "BeakUpper_2", Vector3.new(0, 2.5, -12), Vector3.new(0, 1.9, -14.5), 0.5, BEAK, 0.6)
	addRod(model, seat, "BeakUpper_3", Vector3.new(0, 1.9, -14.5), Vector3.new(0, 1.45, -16.5), 0.3, BEAK, 0.3)
	addRod(model, seat, "BeakLower", Vector3.new(0, 2.4, -9.2), Vector3.new(0, 1.3, -15.5), 0.4, "Dark stone grey", 0.35)

	-- トサカ（頭の後ろから上へ伸びる、うすい板。乗っている人の視界をふさがない長さにする）
	addRod(model, seat, "Crest_1", Vector3.new(0, 3.6, -7.6), Vector3.new(0, 5.3, -6.2), 0.3, "Cool yellow", 1.1)
	addRod(model, seat, "Crest_2", Vector3.new(0, 5.3, -6.2), Vector3.new(0, 6.6, -5.4), 0.25, "Cool yellow", 0.6)

	-- 後ろへまっすぐ伸ばした足（翼の膜の後ろのふちが足につながる）
	for _, x in ipairs({-1, 1}) do
		addRod(model, seat, "Leg", Vector3.new(x, -0.5, 3.5), Vector3.new(x * 1.6, -0.4, 7.5), 0.5, BODY)
	end

	-- 翼: 前のふち（腕と指の骨）が「肩→手首→先端」と折れ曲がり、先が後ろへ流れる形。
	-- 骨に沿って膜の板を並べ、先へ行くほど前後の幅をせまくする。数値は右の翼のもので、左は左右反転する
	local WING_Y = 0.3
	local LEADING_EDGE = { -- {肩からの横の距離X, 前後の位置Z}
		{1.8, -2.2}, {7.5, -3.2}, {12.5, -1.8}, {17, 1.8},
	}
	local PANEL_CHORD = {6.5, 4.6, 2.4} -- 各区間の膜の前後の幅

	-- 翼は肩のMotor6Dでつなぎ、はばたけるようにする（回転軸は前後方向＝Z軸）
	local wingMotors = {}
	for _, side in ipairs({-1, 1}) do
		local rootPanel = nil
		local rootOffset = nil
		for i, chord in ipairs(PANEL_CHORD) do
			local p0 = Vector3.new(side * LEADING_EDGE[i][1], WING_Y, LEADING_EDGE[i][2])
			local p1 = Vector3.new(side * LEADING_EDGE[i + 1][1], WING_Y, LEADING_EDGE[i + 1][2])
			local dir = (p1 - p0).Unit
			local back = Vector3.new(-dir.Z, 0, dir.X)
			if back.Z < 0 then back = -back end

			local offset = CFrame.fromMatrix((p0 + p1) / 2 + back * chord / 2, dir, Vector3.yAxis)
			local panel = newPart(model, seat, "WingPanel_" .. i, Vector3.new((p1 - p0).Magnitude + 0.4, 0.25, chord),
				offset, MEMBRANE, Enum.Material.Fabric)
			local bone = newPart(model, seat, "WingBone_" .. i, Vector3.new(0.5, 0.5, (p1 - p0).Magnitude),
				CFrame.lookAt((p0 + p1) / 2, p1), BODY)

			if rootPanel then
				weldParts(rootPanel, panel)
			else
				rootPanel = panel
				rootOffset = offset
			end
			weldParts(rootPanel, bone)
		end

		local shoulder = CFrame.new(side * LEADING_EDGE[1][1], WING_Y, 0)
		local motor = Instance.new("Motor6D")
		motor.Name = "WingMotor"
		motor.Part0 = seat
		motor.Part1 = rootPanel
		motor.C0 = shoulder
		motor.C1 = rootOffset:Inverse() * shoulder
		motor.MaxVelocity = 0.03
		motor.Parent = seat
		wingMotors[side] = motor
	end

	-- 人が乗っている間だけ、翼をゆっくり上下にはばたかせる
	task.spawn(function()
		local up = true
		while seat.Parent do
			-- 左右の翼は逆向きに回すと、同時に上がって同時に下がる
			local angle = 0
			if seat.Occupant then
				angle = up and 0.3 or -0.3
				up = not up
			end
			wingMotors[1].DesiredAngle = angle
			wingMotors[-1].DesiredAngle = -angle
			task.wait(0.45)
		end
	end)
end

-- 乗り物のテンプレートがServerStorageにあればそれを使い、
-- なければ、ひと目で何の乗り物か分かる機体を自動作成します。
local function buildFallbackVehicle(vType, cframe)
	local model = Instance.new("Model")
	model.Name = vType .. "Vehicle"
	model:SetAttribute("VehicleType", vType)

	local seat = Instance.new("VehicleSeat")
	seat.Name = "PilotSeat"
	seat.Size = Vector3.new(4, 1.2, 6)
	seat.CFrame = cframe + Vector3.new(0, 1, 0)
	seat.Anchored = false
	seat.CanCollide = true
	seat.BottomSurface = Enum.SurfaceType.Smooth
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.Parent = model
	model.PrimaryPart = seat

	if vType == "Airship" then
		buildAirship(model, seat)
	elseif vType == "Balloon" then
		buildBalloon(model, seat)
	elseif vType == "Paraglider" then
		buildParaglider(model, seat)
	elseif vType == "Pteranodon" then
		buildPteranodon(model, seat)
	else
		buildJet(model, seat)
	end

	return model
end

local activeVehicles = {}

local function spawnVehicle(player)
	-- 前回の自分の乗り物があれば消去
	if activeVehicles[player.UserId] and activeVehicles[player.UserId].Parent then
		activeVehicles[player.UserId]:Destroy()
	end

	-- 出現位置（パッドの左どなりの地面すれすれ。上空に出すと落ちてきてしまうため）
	local spawnCFrame = pad.CFrame * CFrame.new(-22, 0, 0)

	local newVehicle
	local template = ServerStorage:FindFirstChild(VEHICLE_TYPE)
	if template and template:IsA("Model") then
		newVehicle = template:Clone()
		newVehicle:PivotTo(spawnCFrame)
	else
		newVehicle = buildFallbackVehicle(VEHICLE_TYPE, spawnCFrame)
	end

	newVehicle.Parent = workspace
	activeVehicles[player.UserId] = newVehicle

	-- スポーンエフェクト
	local effect = Instance.new("Sparkles")
	effect.Parent = newVehicle.PrimaryPart or newVehicle:FindFirstChildWhichIsA("BasePart")
	Debris:AddItem(effect, 2)
end

pad.Touched:Connect(function(hit)
	local character = hit.Parent
	local player = game.Players:GetPlayerFromCharacter(character)
	if not player then return end

	local now = os.clock()
	if spawnCooldown[player.UserId] and (now - spawnCooldown[player.UserId]) < 3 then
		return
	end
	spawnCooldown[player.UserId] = now

	spawnVehicle(player)
end)
