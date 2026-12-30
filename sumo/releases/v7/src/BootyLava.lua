--!native
--!optimize 2
-- ReplicatedStorage/BootyLava (ModuleScript)
-- 動画と同じ「冷えた黒い岩の網目状のひび割れが光る溶岩」の絵を計算で描く。Roblox の機能は使わない（単体でテストできる）
local Lava = {}

-- 熱さ 0..255 → 色（動画の溶岩から測った色）
local STOPS = {
	{ 0, 30, 13, 9 }, { 40, 62, 25, 14 }, { 85, 118, 44, 17 }, { 130, 186, 72, 20 }, { 180, 238, 112, 34 }, { 225, 255, 158, 74 }, { 255, 255, 202, 132 },
}
function Lava.palette()
	local lut = buffer.create(1024)
	for h = 0, 255 do
		local i = 1
		while i < #STOPS - 1 and h > STOPS[i + 1][1] do
			i = i + 1
		end
		local a, b = STOPS[i], STOPS[i + 1]
		local t = (h - a[1]) / (b[1] - a[1])
		for c = 1, 3 do
			buffer.writeu8(lut, h * 4 + c - 1, math.floor(a[c + 1] + (b[c + 1] - a[c + 1]) * t + 0.5))
		end
		buffer.writeu8(lut, h * 4 + 3, 255)
	end
	return lut
end

local function hash(x, y, k)
	local v = math.sin(x * 127.1 + y * 311.7 + k * 74.7) * 43758.5453
	return v - math.floor(v)
end

-- ひび割れまでの距離（ボロノイ図の境界）。点の位置は覚えておいて使い回す
local seen = {}
local function crack(x, y, k)
	local cx, cy = math.floor(x), math.floor(y)
	local key = (cy + 500) * 4096 + cx + 500 + k * 16777216
	local cell = seen[key]
	if not cell then
		cell = table.create(18)
		for j = -1, 1 do
			for i = -1, 1 do
				local gx, gy = cx + i, cy + j
				table.insert(cell, gx + 0.1 + 0.8 * hash(gx, gy, k))
				table.insert(cell, gy + 0.1 + 0.8 * hash(gx, gy, k + 1))
			end
		end
		seen[key] = cell
	end
	local d1, d2, ax, ay, bx, by = 9, 9, 0, 0, 0, 0
	for i = 1, 17, 2 do
		local px, py = cell[i] - x, cell[i + 1] - y
		local d = px * px + py * py
		if d < d1 then
			d2, bx, by = d1, ax, ay
			d1, ax, ay = d, px, py
		elseif d < d2 then
			d2, bx, by = d, px, py
		end
	end
	local nx, ny = bx - ax, by - ay
	local len = math.sqrt(nx * nx + ny * ny)
	return len > 0 and ((ax + bx) * nx + (ay + by) * ny) / (2 * len) or 0
end

-- 1行ぶんの「熱さ」と「脈打つタイミング」を作る。sx, sy = 1ピクセルあたりの長さ（スタッド）。step > 1 なら粗く塗る
function Lava.row(field, W, y, sx, sy, step)
	local noise, exp = math.noise, math.exp
	for x = 0, W - 1, step do
		local u, v = x * sx / 15, y * sy / 15
		local wx = noise(u * 0.9, v * 0.9, 3.1) * 0.55 + noise(u * 2.7, v * 2.7, 7.7) * 0.22 + noise(u * 8, v * 8, 1.3) * 0.075
		local wy = noise(u * 0.9, v * 0.9, 13.1) * 0.55 + noise(u * 2.7, v * 2.7, 17.7) * 0.22 + noise(u * 8, v * 8, 11.3) * 0.075
		local hot = math.clamp(0.42 + noise(u * 0.55, v * 0.55, 23.5) * 1.1, 0, 1) -- 熱い地帯ほど、ひびが太く多い
		local rough = 0.5 + 0.5 * noise(u * 13, v * 13, 31.5) + 0.35 * noise(u * 27, v * 27, 5.5)
		local e = crack(u + wx, v + wy, 1)
		local w = 0.010 + 0.045 * hot * hot
		local core = 1 / (1 + (e / w) * (e / w))
		local halo = exp(-e / (0.035 + 0.13 * hot)) * (0.18 + 0.62 * hot * rough)
		local f = crack(u * 2.3 + wx * 2 + 40, v * 2.3 + wy * 2, 5)
		local fine = (1 / (1 + (f / 0.035) ^ 2) * 0.75 + exp(-f / 0.12) * 0.3 * rough) * math.clamp(hot * 1.5 - 0.25, 0.08, 1)
		local crust = 0.07 + 0.05 * noise(u * 5, v * 5, 41.5) + 0.05 * hot
		local h = math.clamp(crust + math.max(core, fine * 0.8) * 0.72 + halo * 0.42, 0, 1)
		local phase = math.floor((noise(u * 1.4, v * 1.4, 51.5) * 0.5 + 0.5 + u * 0.21) * 255) % 256
		local pair = math.floor(h * 255) + phase * 256
		for yy = y, y + step - 1 do
			for xx = x, x + step - 1 do
				buffer.writeu16(field, (yy * W + xx) * 2, pair)
			end
		end
	end
end

-- 帯状の範囲を、時刻 now の見た目で塗る。岩がゆっくり流れ、ひびの熱が脈打つ
local gain = table.create(256, 1)
function Lava.paint(out, field, lut, W, H, y0, rows, now)
	for p = 0, 255 do
		local a = p / 256 * math.pi * 2
		gain[p + 1] = 0.94 + 0.17 * math.sin(now * 0.9 + a) + 0.07 * math.sin(now * 2.3 + a * 3)
	end
	for r = 0, rows - 1 do
		local y = y0 + r
		local o = r * W * 4
		for bx = 0, W - 1, 8 do
			local dx = math.floor(7 * math.sin(now * 0.13 + y * 0.011 + bx * 0.004) + 0.5)
			local dy = math.floor(5 * math.sin(now * 0.10 + bx * 0.009 + y * 0.005) + 0.5)
			local sy = math.clamp(y + dy, 0, H - 1) * W
			for x = bx, bx + 7 do
				local i = (sy + math.clamp(x + dx, 0, W - 1)) * 2
				local h = buffer.readu8(field, i) * gain[buffer.readu8(field, i + 1) + 1]
				buffer.writeu32(out, o + x * 4, buffer.readu32(lut, (h > 255 and 255 or h // 1) * 4))
			end
		end
	end
end

return Lava
