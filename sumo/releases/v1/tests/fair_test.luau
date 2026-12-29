-- 青と黄で有利・不利がないか（CPUどうし3000本）
local C = require("../src/BootyConfig")
local L = require("../src/BootyLogic")
local w = { 0, 0 }
math.randomseed(5)
for i = 1, 3000 do local g = L.new(C, math.random); g.cpu = { true, true }; g.phase = "fight"; g.t = 0; while g.phase == "fight" do g:step(1 / 60) end w[g.winner] += 1 end
print("fair", w[1], w[2])
assert(math.abs(w[1] - 1500) < 110, "one side is favoured")
