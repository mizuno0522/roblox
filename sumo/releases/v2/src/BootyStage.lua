-- ReplicatedStorage/BootyStage (ModuleScript)
-- 闘技場と人形を部品から組み立てる。人形は R15 と同じ15パーツ・同じ名前の構成。
local Stage = {}
local TOP = 4.6 -- 台の上面の高さ
Stage.TOP = TOP
Stage.MAT = 1.6 -- マットの上面の高さ

local BLUE, YELLOW, BLACK = Color3.fromRGB(28, 84, 214), Color3.fromRGB(246, 204, 46), Color3.fromRGB(24, 24, 28)
Stage.COLORS = { BLUE, YELLOW }

local function part(parent, name, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Anchored, p.CanCollide, p.CastShadow = true, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function Stage.build(parent, C)
	local m = Instance.new("Model")
	m.Name = "Arena"
	local V, CF = Vector3.new, CFrame.new
	-- 2人がやっと立てる、小さな丸い足場
	local tall, up = TOP - Stage.MAT, CFrame.Angles(0, 0, math.rad(90))
	local function disc(name, radius, thick, top, color)
		return part(m, name, V(thick, radius * 2, radius * 2), CF(0, top - thick / 2, 0) * up, color, nil, Enum.PartType.Cylinder)
	end
	disc("Stand", C.STAND * 0.86, tall, TOP - 0.1, Color3.fromRGB(226, 220, 214))
	disc("StandRim", C.STAND, 0.5, TOP - 0.02, Color3.fromRGB(205, 70, 50))
	disc("StandTop", C.STAND - 0.16, 0.5, TOP, Color3.fromRGB(240, 236, 232))
	disc("StandFoot", C.STAND * 1.05, 0.4, Stage.MAT + 0.4, Color3.fromRGB(205, 70, 50))
	part(m, "Line", V(0.1, 0.04, C.STAND * 1.8), CF(0, TOP + 0.01, 0), Color3.fromRGB(205, 70, 50))
	-- ふかふかのマット（押し出されても、ここで弾むだけ）
	part(m, "Mat", V(50, 1.2, 27), CF(0, Stage.MAT - 0.6, 0), Color3.fromRGB(70, 150, 235))
	for i = -2, 2 do
		part(m, "MatSeam", V(0.2, 0.05, 27), CF(i * 10, Stage.MAT + 0.01, 0), Color3.fromRGB(230, 240, 255))
	end
	part(m, "Rock", V(53, 1.4, 30), CF(0, 0, 0), Color3.fromRGB(84, 62, 52), Enum.Material.Basalt)
	-- 溶岩は遠景の雰囲気だけ。試合には関係しない
	local lava = part(m, "Lava", V(1, 300, 300), CF(0, -1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(223, 73, 4), Enum.Material.Neon, Enum.PartType.Cylinder)
	lava.CastShadow = false
	-- 溶岩に浮かぶ黒い岩の板（すき間から光が見える）
	local rng = Random.new(7)
	for gx = -11, 11 do
		for gz = -9, 5 do
			local x, z = gx * 9 + (gz % 2) * 4.5 + rng:NextNumber(-1.4, 1.4), gz * 8 + rng:NextNumber(-1.2, 1.2)
			if (math.abs(x) > 30 or math.abs(z) > 19) and x * x + z * z < 88 * 88 and rng:NextNumber() > 0.08 then
				local w, d, turn = rng:NextNumber(5.6, 8), rng:NextNumber(5, 7.2), rng:NextNumber(0, 3)
				local tone = rng:NextNumber(0.7, 1.15)
				for q = 0, 1 do -- 2枚を斜めに重ねて、角の多い岩にする
					local slab = part(m, "Crust", V(w, 0.7, d), CF(x, -0.75 + q * 0.03, z) * CFrame.Angles(0, turn + q * 0.8, 0), Color3.fromRGB(66 * tone, 30 * tone, 22 * tone), Enum.Material.Basalt)
					slab.CastShadow = false
					slab:SetAttribute("Seed", x * 0.13 + z * 0.29)
				end
			end
		end
	end
	-- 闘技場の壁（奥の半円だけ）
	local stone, dark = Color3.fromRGB(176, 122, 82), Color3.fromRGB(52, 32, 26)
	local R, N = 92, 17
	local crowd = {}
	for i = 0, N - 1 do
		local a = math.rad(-90 + (i / (N - 1) - 0.5) * 210)
		local at = CFrame.lookAt(V(math.cos(a) * R, 0, math.sin(a) * R), V(0, 0, 0))
		part(m, "Wall", V(21, 34, 4), at * CF(0, 16, 0), stone, Enum.Material.Brick)
		part(m, "Upper", V(22.5, 20, 4), at * CF(0, 44, 7), stone, Enum.Material.Brick)
		part(m, "Ledge", V(23, 1.4, 11), at * CF(0, 33.4, 2.5), Color3.fromRGB(150, 98, 66), Enum.Material.Slate)
		part(m, "Arch", V(8, 13, 0.4), at * CF(0, 15, -2.1), dark)
		part(m, "ArchTop", V(0.4, 8, 8), at * CF(0, 21.5, -2.1) * CFrame.Angles(0, math.rad(90), 0), dark, nil, Enum.PartType.Cylinder)
		part(m, "Window", V(6, 9, 0.4), at * CF(0, 46, 4.9), Color3.fromRGB(255, 196, 140), Enum.Material.Neon)
		if i % 2 == 1 then
			part(m, "Banner", V(6, 15, 0.3), at * CF(10.5, 22, -2.6), Color3.fromRGB(176, 24, 28), Enum.Material.Fabric)
			local bowl = part(m, "Bowl", V(1.4, 5, 5), at * CF(-10.5, 12, -6) * CFrame.Angles(0, 0, math.rad(90)), dark, Enum.Material.Metal, Enum.PartType.Cylinder)
			part(m, "Pillar", V(3.4, 12, 3.4), at * CF(-10.5, 5, -6), stone, Enum.Material.Brick)
			local fire = Instance.new("Fire")
			local ember = part(m, "Ember", V(3.6, 0.6, 3.6), at * CF(-10.5, 12.8, -6), Color3.fromRGB(255, 150, 40), Enum.Material.Neon)
			bowl.CastShadow = false
			fire.Size, fire.Heat, fire.Parent = 9, 14, ember -- 傾けていない部品に付けて、炎を真上に向ける
		end
		for k = 1, 6 do
			local col = Color3.fromHSV((i * 7 + k * 13) % 20 / 20, 0.35, 0.65)
			local p = part(m, "Fan", V(1.5, 2.6, 1), at * CF(-9.5 + k * 2.9, 35.4, 0.5 + (k % 2) * 2), col)
			p.CastShadow = false
			table.insert(crowd, { part = p, base = p.CFrame, seed = i * 1.7 + k * 2.3 })
		end
	end
	m.Parent = parent
	return m, crowd
end

-- 骨組み: 名前, 親, 親から見た関節の位置, 関節名（各パーツの原点は自分の関節）
local V = Vector3.new
local RIG = {
	{ "LowerTorso", "HumanoidRootPart", V(0, 0, 0), "Root" },
	{ "UpperTorso", "LowerTorso", V(0, 0.3, 0), "Waist" },
	{ "Head", "UpperTorso", V(0, 1.35, 0), "Neck" },
}
for _, s in ipairs({ { "Left", -1 }, { "Right", 1 } }) do
	local n, k = s[1], s[2]
	table.insert(RIG, { n .. "UpperArm", "UpperTorso", V(0.76 * k, 1.0, 0), n .. "Shoulder" })
	table.insert(RIG, { n .. "LowerArm", n .. "UpperArm", V(0, -1.0, 0), n .. "Elbow" })
	table.insert(RIG, { n .. "Hand", n .. "LowerArm", V(0, -0.92, 0), n .. "Wrist" })
	table.insert(RIG, { n .. "UpperLeg", "LowerTorso", V(0.36 * k, -0.2, 0), n .. "Hip" })
	table.insert(RIG, { n .. "LowerLeg", n .. "UpperLeg", V(0, -1.5, 0), n .. "Knee" })
	table.insert(RIG, { n .. "Foot", n .. "LowerLeg", V(0, -1.25, 0), n .. "Ankle" })
end
Stage.LEG = 1.5 + 1.25
Stage.HIP = 0.2 + Stage.LEG + 0.42 -- 足裏から腰まで

-- 装甲の形。1行 = 水平な断面 { 高さ, 横幅の半分, 前の端z, 後ろの端z, 角の面取り, 横ずれ }。前は -Z
local SHELL = {
	Head = {
		{ { 0.22, 0.13, -0.5, -0.36, 0.04 }, { 0.42, 0.22, -0.53, -0.12, 0.08 }, { 0.56, 0.27, -0.53, 0.12, 0.1 }, { 0.8, 0.3, -0.48, 0.3, 0.13 }, { 1.02, 0.28, -0.37, 0.33, 0.14 }, { 1.15, 0.2, -0.2, 0.23, 0.1 }, { 1.2, 0.09, -0.08, 0.11, 0.04 } },
		{ { 0.06, 0.17, -0.17, 0.17, 0.04 }, { 0.3, 0.17, -0.17, 0.17, 0.04 } },
	},
	UpperTorso = {
		{ { -0.02, 0.26, -0.24, 0.22, 0.08 }, { 0.2, 0.34, -0.3, 0.26, 0.09 }, { 0.42, 0.3, -0.27, 0.24, 0.08 } },
		{ { 0.4, 0.3, -0.3, 0.26, 0.08 }, { 0.62, 0.43, -0.4, 0.32, 0.1 }, { 0.95, 0.5, -0.45, 0.34, 0.12 }, { 1.14, 0.46, -0.37, 0.32, 0.12 }, { 1.28, 0.3, -0.22, 0.24, 0.08 } },
		{ { 0.7, 0.28, -0.5, -0.36, 0.03 }, { 0.96, 0.39, -0.53, -0.36, 0.06 }, { 1.1, 0.35, -0.46, -0.3, 0.05 } },
		{ { 0.5, 0.09, 0.24, 0.38, 0.03, 0.17 }, { 0.92, 0.17, 0.26, 0.42, 0.05, 0.21 }, { 1.15, 0.14, 0.24, 0.37, 0.04, 0.19 } },
		{ { 0.5, 0.09, 0.24, 0.38, 0.03, -0.17 }, { 0.92, 0.17, 0.26, 0.42, 0.05, -0.21 }, { 1.15, 0.14, 0.24, 0.37, 0.04, -0.19 } },
	},
	LowerTorso = {
		{ { -0.36, 0.11, -0.16, 0.2, 0.04 }, { -0.2, 0.2, -0.27, 0.35, 0.06 }, { 0.02, 0.43, -0.33, 0.43, 0.1 }, { 0.2, 0.46, -0.3, 0.4, 0.09 }, { 0.28, 0.36, -0.24, 0.3, 0.06 } },
	},
	UpperArm = {
		{ { -0.32, 0.19, -0.23, 0.23, 0.06, 0.11 }, { -0.06, 0.24, -0.28, 0.28, 0.08, 0.11 }, { 0.16, 0.19, -0.22, 0.22, 0.08, 0.09 }, { 0.25, 0.09, -0.11, 0.11, 0.04, 0.05 } },
		{ { -0.82, 0.15, -0.18, 0.16, 0.05, 0.05 }, { -0.62, 0.2, -0.23, 0.21, 0.06, 0.05 }, { -0.35, 0.18, -0.21, 0.19, 0.06, 0.05 } },
	},
	LowerArm = {
		{ { -0.76, 0.13, -0.15, 0.15, 0.04 }, { -0.5, 0.18, -0.2, 0.22, 0.06 }, { -0.12, 0.2, -0.2, 0.29, 0.06 }, { 0.08, 0.11, -0.02, 0.27, 0.04 } },
	},
	UpperLeg = {
		{ { -0.42, 0.24, -0.32, 0.32, 0.08, 0.06 }, { -0.1, 0.27, -0.36, 0.36, 0.1, 0.06 }, { 0.14, 0.21, -0.25, 0.27, 0.1, 0.05 }, { 0.24, 0.09, -0.12, 0.14, 0.04, 0.03 } },
		{ { -1.36, 0.16, -0.21, 0.14, 0.05 }, { -1.1, 0.22, -0.28, 0.22, 0.07 }, { -0.7, 0.26, -0.33, 0.28, 0.08, 0.02 }, { -0.45, 0.24, -0.3, 0.29, 0.08, 0.04 } },
		{ { -1.64, 0.12, -0.33, -0.12, 0.04 }, { -1.46, 0.17, -0.37, -0.1, 0.06 }, { -1.27, 0.11, -0.3, -0.08, 0.04 } },
	},
	LowerLeg = {
		{ { -1.0, 0.15, -0.17, 0.15, 0.04 }, { -0.72, 0.17, -0.2, 0.2, 0.05 }, { -0.4, 0.23, -0.27, 0.31, 0.08 }, { -0.15, 0.17, -0.22, 0.2, 0.06 } },
		{ { -1.13, 0.19, -0.2, 0.19, 0.05 }, { -0.97, 0.19, -0.2, 0.19, 0.05 } },
	},
	Foot = {
		{ { -0.42, 0.23, -0.68, 0.32, 0.09 }, { -0.3, 0.24, -0.66, 0.33, 0.11 }, { -0.2, 0.19, -0.36, 0.3, 0.08 }, { -0.03, 0.13, -0.12, 0.27, 0.05 } },
	},
}
-- 黒い関節と骨 { "Ball"/"Box", 大きさ, 位置 }
local BONE = {
	Head = { { "Ball", V(0.32, 0.32, 0.32), V(0, 0, 0) }, { "Ball", V(0.32, 0.32, 0.32), V(0, 0.4, 0) }, { "Box", V(0.12, 0.12, 0.1), V(0, 0.18, 0.2) } },
	UpperTorso = { { "Ball", V(0.44, 0.44, 0.44), V(0, 0, 0) }, { "Box", V(1.3, 0.24, 0.24), V(0, 1.0, 0) } },
	LowerTorso = { { "Box", V(0.8, 0.22, 0.26), V(0, -0.18, 0) }, { "Box", V(0.1, 0.1, 0.06), V(0, 0.06, 0.41) } },
	UpperArm = { { "Ball", V(0.44, 0.44, 0.44), V(0, 0, 0) }, { "Box", V(0.2, 0.9, 0.24), V(0, -0.5, 0) } },
	LowerArm = { { "Ball", V(0.36, 0.36, 0.36), V(0, 0, 0) }, { "Box", V(0.2, 0.75, 0.16), V(0, -0.48, 0) } },
	Hand = { { "Ball", V(0.24, 0.24, 0.24), V(0, 0, 0) }, { "Box", V(0.32, 0.34, 0.34), V(0, -0.25, -0.03) }, { "Box", V(0.075, 0.2, 0.12), V(-0.12, -0.34, -0.22) }, { "Box", V(0.075, 0.2, 0.12), V(-0.04, -0.34, -0.23) }, { "Box", V(0.075, 0.2, 0.12), V(0.04, -0.34, -0.23) }, { "Box", V(0.075, 0.2, 0.12), V(0.12, -0.34, -0.22) } },
	UpperLeg = { { "Ball", V(0.42, 0.42, 0.42), V(0, 0, 0) }, { "Box", V(0.24, 1.2, 0.24), V(0, -0.8, 0.04) } },
	LowerLeg = { { "Ball", V(0.38, 0.38, 0.38), V(0, 0, 0) }, { "Box", V(0.36, 0.26, 0.17), V(0, -0.82, 0) }, { "Box", V(0.2, 1.0, 0.24), V(0, -0.6, 0.06) } },
	Foot = { { "Ball", V(0.32, 0.32, 0.32), V(0, 0, 0) } },
}

local AssetService = game:GetService("AssetService")
Stage.meshOk = true
local meshCache = {}

local function ringPoints(r, limb)
	local y, hx, z0, z1, c, xc = r[1], r[2], r[3], r[4], r[5], limb and 0 or (r[6] or 0)
	c = math.min(c, hx * 0.95, (z1 - z0) * 0.48)
	return {
		V(xc + hx, y, z0 + c), V(xc + hx - c, y, z0), V(xc - hx + c, y, z0), V(xc - hx, y, z0 + c),
		V(xc - hx, y, z1 - c), V(xc - hx + c, y, z1), V(xc + hx - c, y, z1), V(xc + hx, y, z1 - c),
	}
end

-- 断面をつないで、面のはっきりした立体を作る（アップロード不要の EditableMesh）。
-- 同時に作れる数に上限があるので、1部位を1つにまとめ、左右と2体で使い回す
local SHARE = { LowerArm = "LowerLeg" } -- 上限に収めるため、前腕はすねと同じ形を縮めて使う
local shellFor
function shellFor(kind, limb)
	if SHARE[kind] then
		local p = shellFor(SHARE[kind], limb)
		p.Size = Vector3.new(0.4, 0.86, 0.46)
		return p, Vector3.new(0, -0.34, 0.04)
	end
	local groups, lo, hi = {}, V(9, 9, 9), V(-9, -9, -9)
	for g, rings in ipairs(SHELL[kind]) do
		groups[g] = {}
		for i, r in ipairs(rings) do
			groups[g][i] = ringPoints(r, limb)
			for _, p in ipairs(groups[g][i]) do
				lo, hi = lo:Min(p), hi:Max(p)
			end
		end
	end
	local center, size = (lo + hi) / 2, hi - lo
	if meshCache[kind] == nil and Stage.meshOk then
		local ok, result = pcall(function()
			local mesh = AssetService:CreateEditableMesh()
			assert(mesh, "EditableMesh budget reached at " .. kind)
			local function tri(a, b, c, inner)
				if (b - a):Cross(c - a):Dot((a + b + c) / 3 - inner) < 0 then
					b, c = c, b -- 面を外向きにそろえる
				end
				mesh:AddTriangle(mesh:AddVertex(a - center), mesh:AddVertex(b - center), mesh:AddVertex(c - center))
			end
			for _, pts in ipairs(groups) do
				local mid = (pts[1][1] + pts[1][5] + pts[#pts][1] + pts[#pts][5]) / 4
				for i = 1, #pts - 1 do
					local a, b, inner = pts[i], pts[i + 1], Vector3.zero
					for k = 1, 8 do
						inner = inner + (a[k] + b[k]) / 16
					end
					for k = 1, 8 do
						local n = k % 8 + 1
						tri(a[k], a[n], b[k], inner)
						tri(b[k], a[n], b[n], inner)
					end
				end
				for _, e in ipairs({ pts[1], pts[#pts] }) do
					for k = 2, 7 do
						tri(e[1], e[k], e[k + 1], mid)
					end
				end
			end
			return AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
		end)
		if ok then
			meshCache[kind] = result
			print("[BOOTY_MESH] ok:", kind)
		else
			Stage.meshOk = false
			warn("[BOOTY_MESH] fallback to blocks:", result)
		end
	end
	local p = meshCache[kind] and meshCache[kind]:Clone() or Instance.new("Part")
	p.Size = size
	return p, center
end
local SIDE_SHIFT = { UpperArm = 0.08, UpperLeg = 0.045 }

-- 動画と同じ、ひび割れの光る溶岩を床に貼る。作れない環境では nil を返し、部品だけの溶岩を使う
local function lavaFloor(arena)
	local W, H, SX, SZ = 1024, 768, 184, 124
	local ok, image = pcall(function()
		return game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(W, H) })
	end)
	if not ok or not image then
		warn("[BOOTY_LAVA] fallback to parts:", image)
		return nil
	end
	local Lava = require(script.Parent:WaitForChild("BootyLava"))
	local floor = part(arena, "LavaFloor", Vector3.new(SX, 0.2, SZ), CFrame.new(0, -0.6, -32), Color3.fromRGB(38, 16, 11), Enum.Material.Basalt)
	floor.CastShadow = false
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.CanvasSize, gui.LightInfluence, gui.Brightness, gui.MaxDistance = Enum.NormalId.Top, Vector2.new(W, H), 0, 1.15, 1000
	gui.Enabled, gui.Parent = false, floor
	local label = Instance.new("ImageLabel")
	label.Size, label.BackgroundTransparency, label.BorderSizePixel = UDim2.fromScale(1, 1), 1, 0
	label.ImageContent, label.Parent = Content.fromObject(image), gui
	local field, lut, ROWS = buffer.create(W * H * 2), Lava.palette(), 24
	local band, at = buffer.create(W * ROWS * 4), 0
	-- まず粗い絵をすぐ出し、手前（奥行きの下の方）から順に細かく描き直す
	local FRONT, STEP, done, last = 480, 4, 0, os.clock()
	local COARSE = H / STEP
	return function(now)
		local t0 = os.clock()
		local budget = math.clamp((t0 - last) * 0.45, 0.006, 0.04)
		last = t0
		while done < COARSE + H and os.clock() - t0 < budget do
			if done < COARSE then
				Lava.row(field, W, done * STEP, SX / W, SZ / H, STEP)
			else
				local i = done - COARSE
				Lava.row(field, W, i < FRONT and FRONT - 1 - i or i, SX / W, SZ / H, 1)
			end
			done = done + 1
			if done == COARSE + H then
				print("[BOOTY_LAVA] ok")
			end
		end
		if done >= COARSE then
			gui.Enabled = true
			Lava.paint(band, field, lut, W, H, at, ROWS, now)
			image:WritePixelsBuffer(Vector2.new(0, at), Vector2.new(W, ROWS), band)
			at = (at + ROWS) % H
		end
	end
end

-- 溶岩を煮えたぎらせる（各プレイヤーの画面だけで動かす飾り）。戻り値を毎フレーム呼ぶ
function Stage.boil(arena)
	local V, CF, rng = Vector3.new, CFrame.new, Random.new(3)
	local HOT, DEEP = Color3.fromRGB(240, 76, 4), Color3.fromRGB(188, 44, 2) -- 発光で明るくなる分、濃いめのオレンジにする
	local lava = arena:FindFirstChild("Lava")
	local paintFloor = lavaFloor(arena)
	local function spot(far) -- 台とマットを避けた場所
		local x, z
		repeat
			x, z = rng:NextNumber(-78, 78), rng:NextNumber(-74, far or 26)
		until (math.abs(x) > 32 or z < -21) and x * x + z * z < 84 * 84
		return x, z
	end
	local function blob(name, y) -- 丸くつぶれた形にできる、光るかたまり
		local p = part(arena, name, V(1, 1, 1), CF(0, y or -20, 0), HOT, Enum.Material.Neon)
		p.CastShadow = false
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
		return p
	end
	local function ease(x)
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	-- 岩のすき間を、ねっとり盛り上がりながら流れる溶岩。芯ほど熱く明るい
	local flows = {}
	for i = 1, paintFloor and 0 or 44 do
		local x, z = spot()
		flows[i] = { skin = blob("Flow"), core = blob("Flow"), x = x, z = z, r = rng:NextNumber(8, 17), seed = rng:NextNumber(0, 6.28), turn = rng:NextNumber(-0.5, 0.5) }
	end
	local slabs, slabParts, slabFrames = {}, {}, {}
	for _, p in ipairs(arena:GetChildren()) do
		if p.Name == "Crust" and paintFloor then
			p:Destroy()
		elseif p.Name == "Crust" then
			table.insert(slabs, { base = p.CFrame, seed = p:GetAttribute("Seed") })
			table.insert(slabParts, p)
		end
	end
	local function spray(host, props)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/fire_main.dds"
		e.LightEmission, e.Rate = 0.8, 0
		for k, v in pairs(props) do
			e[k] = v
		end
		e.Parent = host
		return e
	end
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	-- ゆっくりふくらみ、重たく弾けて、糸を引いて垂れる泡
	local bubbles = {}
	for i = 1, paintFloor and 7 or 26 do
		local b = { dome = blob("Bubble"), strand = blob("Strand"), drip = blob("Drip"), t0 = -rng:NextNumber(0, 6) }
		if i <= 10 then
			b.light = Instance.new("PointLight")
			b.light.Color, b.light.Range, b.light.Brightness, b.light.Shadows, b.light.Parent = HOT, 16, 0, false, b.dome
		end
		bubbles[i] = b
	end
	-- 立ちのぼる火の粉
	for _, x in ipairs({ -55, 0, 55 }) do
		local host = part(arena, "Embers", V(50, 0.2, 40), CF(x, -0.5, -45), HOT)
		host.Transparency = 1
		spray(host, {
			Color = ColorSequence.new(Color3.fromRGB(255, 120, 20), Color3.fromRGB(200, 40, 0)), Transparency = fade, Rate = 22,
			Size = NumberSequence.new(0.4, 0.1), Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(20, 20), EmissionDirection = Enum.NormalId.Top,
		})
	end
	if paintFloor then -- 壁ぎわに立ちこめる、熱で光るもや
		for _, x in ipairs({ -60, -20, 20, 60 }) do
			local host = part(arena, "Haze", V(44, 0.2, 14), CF(x, 1, -72 + math.abs(x) * 0.25), HOT)
			host.Transparency = 1
			spray(host, {
				Texture = "rbxasset://textures/particles/smoke_main.dds", LightEmission = 0.6, LightInfluence = 0, Rate = 5,
				Color = ColorSequence.new(Color3.fromRGB(255, 120, 40)), Size = NumberSequence.new(12, 22), Lifetime = NumberRange.new(6, 9),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86), NumberSequenceKeypoint.new(1, 1) }),
				Speed = NumberRange.new(0.6, 1.6), SpreadAngle = Vector2.new(30, 30), RotSpeed = NumberRange.new(-8, 8), Rotation = NumberRange.new(0, 360), EmissionDirection = Enum.NormalId.Top,
			})
		end
	end
	local SWELL, SAG = 0.62, 0.14 -- 1周のうち、ふくらむ割合と、弾けてつぶれる割合
	local LEVEL, frame = -0.72, 0
	return function(now)
		frame = frame + 1
		if paintFloor then
			paintFloor(now)
		end
		lava.Color = DEEP:Lerp(HOT, 0.35 + 0.2 * math.sin(now * 0.7))
		for i, b in ipairs(bubbles) do
			local a = b.life and (now - b.t0) / b.life or 2
			if a >= 1 then -- 次の場所でまたふくらみ始める
				b.x, b.z = spot(-18)
				b.life, b.size = rng:NextNumber(5, 9), paintFloor and rng:NextNumber(0.9, 1.7) or rng:NextNumber(3, 7)
				b.t0 = now - (b.seen and 0 or rng:NextNumber(0, 5))
				b.seen, b.lean = true, rng:NextNumber(-0.25, 0.25)
				a = (now - b.t0) / b.life
			end
			local up = ease(a / SWELL)
			local burst = math.clamp((a - SWELL) / SAG, 0, 1)
			local sink = ease((a - SWELL) / (1 - SWELL))
			local wobble = 1 + 0.035 * math.sin(now * 2.6 + i) * up
			-- 膜: 冷めた暗い皮が、薄く伸びるほど明るくなる。弾けると横に広がって沈む
			local w = b.size * (0.35 + 0.65 * up) * (1 + 0.45 * ease(burst)) * wobble
			local h = b.size * 0.95 * up * (1 - 0.86 * ease(burst)) * (1 - sink * 0.9) / wobble
			b.dome.Size = V(w, math.max(0.1, h), w)
			b.dome.CFrame = CF(b.x, LEVEL, b.z)
			b.dome.Color = DEEP:Lerp(HOT, 0.1 + 0.9 * up * (1 - 0.7 * sink))
			-- 糸: 弾けた勢いで伸び上がり、重さで傾いて、ゆっくり戻る
			local rise = paintFloor and 0 or math.sin(math.pi * math.clamp((a - SWELL) / 0.26, 0, 1) ^ 0.6)
			local tall, thin = b.size * 1.05 * rise, b.size * (0.42 - 0.2 * rise)
			local stem = CF(b.x, LEVEL, b.z) * CFrame.Angles(b.lean * (0.4 + sink), 0, b.lean)
			b.strand.Size = V(thin, math.max(0.1, tall * 1.5), thin)
			b.strand.CFrame = rise > 0.01 and stem or CF(b.x, -6, b.z)
			-- しずく: 糸の先の重い玉
			local ball = b.size * 0.19 * math.min(1, rise * 1.6)
			b.drip.Size = V(ball, ball * 1.25, ball)
			b.drip.CFrame = rise > 0.01 and stem * CF(0, tall * 0.74, 0) or CF(b.x, -6, b.z)
			b.strand.Color, b.drip.Color = HOT, HOT
			if b.light then
				b.light.Brightness = 2.2 * up * (1 - sink)
			end
		end
		if frame % 2 == 0 then
			for _, f in ipairs(flows) do
				local w = 0.5 + 0.5 * math.sin(now * 0.42 + f.seed)
				local at = CF(f.x + math.sin(now * 0.07 + f.seed) * 6, LEVEL, f.z + math.cos(now * 0.05 + f.seed * 2) * 3) * CFrame.Angles(0, f.turn + 0.15 * math.sin(now * 0.1 + f.seed), 0)
				local len, wide = f.r * (0.85 + 0.35 * w), f.r * (0.5 - 0.1 * w)
				f.skin.Size = V(len, 0.25 + 0.7 * w, wide)
				f.skin.CFrame, f.skin.Color = at, DEEP:Lerp(HOT, 0.45 + 0.25 * w)
				f.core.Size = V(len * 0.72, 0.4 + 0.95 * w, wide * 0.55)
				f.core.CFrame, f.core.Color = at, DEEP:Lerp(HOT, 0.75 + 0.25 * w)
			end
		else -- 岩の板は、重い溶岩に乗ってゆっくり傾きながら運ばれる
			for i, s in ipairs(slabs) do
				local k = s.seed
				slabFrames[i] = CF(math.sin(now * 0.08 + k) * 2.4, 0.14 * math.sin(now * 0.6 + k * 3), math.cos(now * 0.06 + k) * 1.8)
					* s.base * CFrame.Angles(0.05 * math.sin(now * 0.5 + k * 2), 0.12 * math.sin(now * 0.1 + k), 0.05 * math.cos(now * 0.43 + k * 5))
			end
			workspace:BulkMoveTo(slabParts, slabFrames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

-- アイテムの形 { つける部位, "Ball"/"Box", 大きさ, 位置, 色 }。前は -Z
local RED, GOLD, WHITE, DARK = Color3.fromRGB(214, 40, 40), Color3.fromRGB(255, 190, 40), Color3.fromRGB(245, 245, 245), Color3.fromRGB(16, 16, 20)
local GEAR = {
	headband = { { "Head", "Box", V(0.68, 0.14, 0.86), V(0, 0.84, -0.08), RED }, { "Head", "Box", V(0.1, 0.5, 0.05), V(0.09, 0.62, 0.4), RED }, { "Head", "Box", V(0.1, 0.42, 0.05), V(-0.09, 0.66, 0.4), RED } },
	shades = { { "Head", "Box", V(0.66, 0.18, 0.12), V(0, 0.68, -0.54), DARK }, { "Head", "Box", V(0.05, 0.07, 0.6), V(0.32, 0.7, -0.25), DARK }, { "Head", "Box", V(0.05, 0.07, 0.6), V(-0.32, 0.7, -0.25), DARK } },
	topknot = { { "Head", "Ball", V(0.36, 0.36, 0.36), V(0, 1.24, 0.12), DARK }, { "Head", "Box", V(0.17, 0.13, 0.52), V(0, 1.38, -0.06), DARK }, { "Head", "Box", V(0.2, 0.06, 0.1), V(0, 1.38, 0.12), WHITE } },
	crown = {
		{ "Head", "Box", V(0.64, 0.16, 0.64), V(0, 1.12, -0.03), GOLD },
		{ "Head", "Box", V(0.12, 0.26, 0.12), V(0.26, 1.3, -0.29), GOLD }, { "Head", "Box", V(0.12, 0.26, 0.12), V(-0.26, 1.3, -0.29), GOLD },
		{ "Head", "Box", V(0.12, 0.26, 0.12), V(0.26, 1.3, 0.23), GOLD }, { "Head", "Box", V(0.12, 0.26, 0.12), V(-0.26, 1.3, 0.23), GOLD },
		{ "Head", "Box", V(0.12, 0.34, 0.12), V(0, 1.33, -0.29), GOLD }, { "Head", "Ball", V(0.14, 0.14, 0.14), V(0, 1.12, -0.36), RED },
	},
	belt = { { "LowerTorso", "Box", V(1, 0.2, 0.88), V(0, 0.08, 0.05), WHITE }, { "LowerTorso", "Box", V(0.4, 0.34, 0.08), V(0, 0.08, -0.42), GOLD }, { "LowerTorso", "Box", V(0.3, 0.26, 0.08), V(0, 0.08, 0.51), GOLD } },
	hands = { { "LeftHand", "Box", V(0.37, 0.4, 0.4), V(0, -0.25, -0.04), GOLD }, { "RightHand", "Box", V(0.37, 0.4, 0.4), V(0, -0.25, -0.04), GOLD } },
}

function Stage.rig(parent, side)
	local model = Instance.new("Model")
	model.Name = side == 1 and "Blue" or "Yellow"
	local parts, joints = {}, {}
	local root = part(model, "HumanoidRootPart", V(0.4, 0.4, 0.4), CFrame.new(0, 50, 0), BLACK)
	root.Transparency = 1
	parts.HumanoidRootPart, model.PrimaryPart = root, root
	local function attach(to, p, offset, color, name)
		p.Name, p.Color, p.Material = name, color, Enum.Material.SmoothPlastic
		p.Reflectance = 0.03
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
		p.CFrame = to.CFrame * CFrame.new(offset)
		p.Parent = model
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = to, p, CFrame.new(offset), p
	end
	for _, d in ipairs(RIG) do
		local name, up = d[1], parts[d[2]]
		local p = part(model, name, V(0.2, 0.2, 0.2), root.CFrame, BLACK)
		p.Transparency, p.Anchored, p.Massless = 1, false, true
		local j = Instance.new("Motor6D")
		j.Name, j.Part0, j.Part1, j.C0, j.Parent = d[4], up, p, CFrame.new(d[3]), p
		joints[d[4]] = { motor = j, c0 = j.C0 }
		parts[name] = p
		local kind = string.gsub(string.gsub(name, "Left", ""), "Right", "")
		local mirror = string.find(name, "Left") and -1 or 1
		local limb = kind ~= name
		if SHELL[kind] then -- 手は黒い指の部品だけで作る（EditableMesh は8個まで）
			local shell, center = shellFor(kind, limb)
			attach(p, shell, center + V((SIDE_SHIFT[kind] or 0) * mirror, 0, 0), Stage.COLORS[side], "Armor")
		end
		for _, b in ipairs(BONE[kind]) do
			local bone = Instance.new("Part")
			bone.Shape = b[1] == "Ball" and Enum.PartType.Ball or Enum.PartType.Block
			bone.Size = b[2]
			attach(p, bone, b[3], BLACK, "Joint")
		end
	end
	-- お店のアイテム。付けかえたときだけ作り直す
	local worn, wornKey = {}, ""
	local function dress(wear)
		local ids = {}
		for _, slot in ipairs({ "head", "face", "waist", "hands" }) do
			table.insert(ids, wear and wear[slot] or "")
		end
		local key = table.concat(ids, ",")
		if key == wornKey then
			return
		end
		wornKey = key
		for _, p in ipairs(worn) do
			p:Destroy()
		end
		worn = {}
		for _, id in ipairs(ids) do
			for _, d in ipairs(GEAR[id] or {}) do
				local p = Instance.new("Part")
				p.Shape = d[2] == "Ball" and Enum.PartType.Ball or Enum.PartType.Block
				p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				p.Size = d[3]
				attach(parts[d[1]], p, d[4], d[5], "Gear")
				table.insert(worn, p)
			end
		end
	end
	model.Parent = parent
	return { model = model, root = root, joints = joints, parts = parts, dress = dress }
end

return Stage
