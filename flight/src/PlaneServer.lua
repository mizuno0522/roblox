-- ServerScriptService/PlaneServer.lua
-- 飛行機に乗ったプレイヤーに操作権限（ネットワークオーナーシップ）を与えるサーバー側スクリプト

local Players = game:GetService("Players")

-- 飛行機のシートを監視する関数
local function setupSeat(seat)
	if not seat:IsA("VehicleSeat") then return end
	
	-- 座った・降りたときの処理
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant then
			-- プレイヤーが座った
			local character = occupant.Parent
			local player = Players:GetPlayerFromCharacter(character)
			if player then
				-- 機体の操作権限をプレイヤーに渡して、ラグなしで滑らかに動かせるようにする
				local ok, err = pcall(function()
					seat:SetNetworkOwner(player)
				end)
				print("[FLIGHTLOG] SERVER seated", seat:GetFullName(), "setOwner=" .. tostring(ok), tostring(err),
					"mass=" .. string.format("%.1f", seat.AssemblyMass),
					"root=" .. tostring(seat.AssemblyRootPart))
			end
		else
			-- プレイヤーが降りた
			pcall(function()
				seat:SetNetworkOwner(nil) -- サーバー所有に戻す
			end)
		end
	end)
end

-- 既存のシートをセットアップ
for _, descendant in ipairs(workspace:GetDescendants()) do
	if descendant:IsA("VehicleSeat") and descendant.Name == "PilotSeat" then
		setupSeat(descendant)
	end
end

-- 新しく追加されたシートも自動でセットアップ
workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("VehicleSeat") and descendant.Name == "PilotSeat" then
		setupSeat(descendant)
	end
end)
