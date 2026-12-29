-- ReplicatedStorage/BootyShop (ModuleScript)
-- メダル・アイテム交換・必殺技の決まり。Roblox の機能を使わない純粋な Lua なので、単体でテストできます。
-- メダルは試合の結果だけでもらえる決まった枚数。賭け・抽選・課金・没収はなく、負けても減らない。
-- アイテムは見た目だけで、中身と必要な枚数は交換の前に分かる。強さは変わらない。必殺技は戦った数で覚え、1本に1回だけ使える。
local Shop = {}

Shop.MEDALS = 2 -- 人に勝ったときのメダル
Shop.MEDALS_CPU = 1 -- CPUに勝ったときのメダル

Shop.MOVES = {
	{ id = "steady", name = "STEADY", need = 3, text = "Snap upright when you are about to fall" },
	{ id = "phantom", name = "PHANTOM", need = 8, text = "Fake a push, then push back fast" },
	{ id = "sweep", name = "SWEEP", need = 15, text = "Wide push that beats side dodges, not pull backs" },
}
Shop.ITEMS = {
	{ id = "headband", name = "HEADBAND", cost = 2, slot = "head" },
	{ id = "shades", name = "SHADES", cost = 4, slot = "face" },
	{ id = "belt", name = "CHAMPION BELT", cost = 6, slot = "waist" },
	{ id = "topknot", name = "TOPKNOT", cost = 8, slot = "head" },
	{ id = "hands", name = "GOLD HANDS", cost = 12, slot = "hands" },
	{ id = "crown", name = "CROWN", cost = 20, slot = "head" },
}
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
	local p = { medals = count(data.medals), battles = count(data.battles), items = {}, wear = {}, move = nil }
	for _, item in ipairs(Shop.ITEMS) do
		if type(data.items) == "table" and data.items[item.id] == true then
			p.items[item.id] = true
			if type(data.wear) == "table" and data.wear[item.slot] == item.id then
				p.wear[item.slot] = item.id
			end
		end
	end
	local m = Shop.move(data.move)
	p.move = m and p.battles >= m.need and m.id or nil
	return p
end

-- 試合が終わったとき。戦えば必ず1ポイント、勝てばメダル。戻り値は { medals, move }
function Shop.award(p, won, cpu)
	local gain = won and (cpu and Shop.MEDALS_CPU or Shop.MEDALS) or 0
	p.medals, p.battles = count(p.medals + gain), count(p.battles + 1)
	local learned = nil
	for _, m in ipairs(Shop.MOVES) do
		if p.battles == m.need then
			learned = m.id
			p.move = p.move or m.id -- 最初の技は自動でつける
		end
	end
	return { medals = gain, move = learned }
end

-- お店の操作。成功したら true
function Shop.act(p, action, id)
	if action == "move" then
		local m = Shop.move(id)
		if not m or p.battles < m.need then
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
