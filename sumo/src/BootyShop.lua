-- ReplicatedStorage/BootyShop (ModuleScript)
-- メダル・アイテム交換・必殺技の決まり。Roblox の機能を使わない純粋な Lua なので、単体でテストできます。
-- メダルは試合の結果だけでもらえる決まった枚数。賭け・抽選・課金・没収はなく、負けても減らない。
-- アイテムは見た目だけで、中身と必要な枚数は交換の前に分かる。強さは変わらない。
-- 必殺技は、最後まで戦うと勝ち負けに関係なく1ポイントもらえ、そのポイントと交換する。使えるのは1本に1回だけ。
local Shop = {}

Shop.MEDALS = 2 -- 人に勝ったときのメダル
Shop.MEDALS_CPU = 1 -- CPUに勝ったときのメダル

Shop.MOVES = {
	-- cost: 交換に必要なポイント。old: 前の版で自動で覚えた試合数（記録の引き継ぎだけに使う）
	{ id = "steady", name = "STEADY", cost = 3, old = 3, text = "Snap upright when you are about to fall" },
	{ id = "sweep", name = "SWEEP", cost = 5, old = 15, text = "Wide push that beats side dodges, not pull backs" },
	{ id = "phantom", name = "PHANTOM", cost = 7, old = 8, text = "Fake a push, then push back fast" },
}
Shop.ITEMS = {
	{ id = "headband", name = "HEADBAND", cost = 2, slot = "head" },
	{ id = "shades", name = "SHADES", cost = 4, slot = "face" },
	{ id = "belt", name = "CHAMPION BELT", cost = 6, slot = "waist" },
	{ id = "topknot", name = "TOPKNOT", cost = 8, slot = "head" },
	{ id = "hands", name = "GOLD HANDS", cost = 12, slot = "hands" },
	{ id = "crown", name = "CROWN", cost = 20, slot = "head" },
}
Shop.LEVELS = { easy = true, normal = true, hard = true } -- CPU戦の難しさ。もらえるメダルとポイントは同じ
local function find(list, id)
	for _, x in ipairs(list) do
		if x.id == id then
			return x
		end
	end
	return nil
end
function Shop.move(id)
	return find(Shop.MOVES, id)
end
function Shop.item(id)
	return find(Shop.ITEMS, id)
end

local function count(x)
	return type(x) == "number" and x == x and math.clamp(math.floor(x), 0, 1e9) or 0
end
-- 保存してあった記録を読み直す。壊れた値や、なくなったアイテムは捨てる
function Shop.clean(data)
	data = type(data) == "table" and data or {}
	local p = { medals = count(data.medals), battles = count(data.battles), points = 0, moves = {}, items = {}, wear = {}, move = nil }
	for _, item in ipairs(Shop.ITEMS) do
		if type(data.items) == "table" and data.items[item.id] == true then
			p.items[item.id] = true
			if type(data.wear) == "table" and data.wear[item.slot] == item.id then
				p.wear[item.slot] = item.id
			end
		end
	end
	if type(data.moves) == "table" then
		p.points = math.min(count(data.points), p.battles) -- ポイントが戦った数を超えることはない
		for _, m in ipairs(Shop.MOVES) do
			p.moves[m.id] = data.moves[m.id] == true or nil
		end
	else -- 前の版の記録: 覚えていた技はそのまま残し、残りの試合数をポイントにする
		local left = p.battles
		for _, m in ipairs(Shop.MOVES) do
			if p.battles >= m.old then
				p.moves[m.id] = true
				left = left - m.cost
			end
		end
		p.points = count(left)
	end
	local m = Shop.move(data.move)
	p.move = m and p.moves[m.id] and m.id or nil
	p.level = type(data.level) == "string" and Shop.LEVELS[data.level] and data.level or "normal"
	return p
end

-- 試合が終わったとき。戦えば必ず1ポイント、勝てばメダル。戻り値は { medals, ready }（ready: ちょうど交換できるようになった技）
function Shop.award(p, won, cpu)
	local gain = won and (cpu and Shop.MEDALS_CPU or Shop.MEDALS) or 0
	p.medals, p.battles, p.points = count(p.medals + gain), count(p.battles + 1), count(p.points + 1)
	local ready = nil
	for _, m in ipairs(Shop.MOVES) do
		if not p.moves[m.id] and p.points == m.cost then
			ready = m.id
		end
	end
	return { medals = gain, ready = ready }
end

-- お店の操作。成功したら true
function Shop.act(p, action, id)
	if action == "level" then
		if not Shop.LEVELS[id] or p.level == id then
			return false
		end
		p.level = id
		return true
	end
	if action == "learn" then
		local m = Shop.move(id)
		if not m or p.moves[id] or p.points < m.cost then
			return false
		end
		p.points = p.points - m.cost
		p.moves[id], p.move = true, id -- 交換した技は、すぐに付ける
		return true
	elseif action == "move" then
		local m = Shop.move(id)
		if not m or not p.moves[id] then
			return false
		end
		p.move = p.move ~= m.id and m.id or nil
		return true
	end
	local item = Shop.item(id)
	if not item then
		return false
	end
	if action == "buy" and not p.items[id] and p.medals >= item.cost then
		p.medals = p.medals - item.cost
		p.items[id], p.wear[item.slot] = true, id
		return true
	elseif action == "wear" and p.items[id] then
		p.wear[item.slot] = p.wear[item.slot] ~= id and id or nil
		return true
	end
	return false
end

return Shop
