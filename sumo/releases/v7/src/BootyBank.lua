-- ServerScriptService/BootyBank (ModuleScript)
-- 賞金と記録の保存（DataStore）。読み込めなかった人の記録は、上書きして消さないように保存しない。
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Shop = require(game:GetService("ReplicatedStorage"):WaitForChild("BootyShop"))

local Bank = {}
local profiles, state, dirty = {}, {}, {} -- state: "ok"=保存できる / "temp"=この場かぎり
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("ShiriZumo_v1")
end)

local function try(f) -- 通信の失敗に備えて3回まで
	for i = 1, 3 do
		local ok, result = pcall(f)
		if ok then
			return true, result
		elseif i == 3 then
			warn("[BOOTY_BANK] " .. tostring(result))
		else
			task.wait(i)
		end
	end
	return false, nil
end

function Bank.load(player)
	local ok, data = false, nil
	if store then
		ok, data = try(function()
			return store:GetAsync("p" .. player.UserId)
		end)
	end
	if player.Parent == Players then
		profiles[player], state[player] = Shop.clean(data), ok and "ok" or "temp"
	end
end
function Bank.get(player)
	return profiles[player]
end
function Bank.saved(player)
	return state[player] == "ok"
end
function Bank.touch(player)
	dirty[player] = true
end
function Bank.save(player)
	local p = profiles[player]
	if not p or not dirty[player] or state[player] ~= "ok" then
		return
	end
	dirty[player] = nil
	local ok = try(function()
		store:SetAsync("p" .. player.UserId, p, { player.UserId })
	end)
	if not ok then
		dirty[player] = true
	end
end
function Bank.leave(player)
	Bank.save(player)
	profiles[player], state[player], dirty[player] = nil, nil, nil
end

task.spawn(function() -- 買い物などは、まとめて30秒ごとに保存する
	while true do
		task.wait(30)
		for _, player in ipairs(Players:GetPlayers()) do
			Bank.save(player)
		end
	end
end)
game:BindToClose(function()
	local left = 0
	for _, player in ipairs(Players:GetPlayers()) do
		left = left + 1
		task.spawn(function()
			Bank.save(player)
			left = left - 1
		end)
	end
	local start = os.clock()
	while left > 0 and os.clock() - start < 20 do
		task.wait(0.1)
	end
end)

return Bank
