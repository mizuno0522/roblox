# 画面のプログラム（BootyClient / BootyPanel）を、Roblox の代わりの簡単な部品の上で動かす試験
# 使い方: python3 client_test.py   ※見た目は確かめられないので、Studio での確認も必要
import subprocess, tempfile, pathlib
src = pathlib.Path(__file__).resolve().parents[1] / "src"
mod = lambda n: f"MODS['{n}'] = function(script)\n{(src / (n + '.lua')).read_text()}\nend\n"
mock = r'''
local MODS, LOADED = {}, {}
local clock, delayed = 0, {}
local function signal() local s = { list = {} }; function s:Connect(f) table.insert(s.list, f); return s end; function s:Fire(...) for _, f in s.list do f(...) end end; return s end
local num = {}
num.__index = function(t, k) if k == "X" or k == "Y" or k == "Z" then return 100 end return function() return t end end
for _, op in { "__add", "__sub", "__mul", "__div", "__unm", "__idiv" } do num[op] = function(a) return type(a) == "table" and getmetatable(a) == num and a or setmetatable({}, num) end end
local function value() return setmetatable({}, num) end
local maker = setmetatable({}, { __index = function() return value end })
local Vector2, Vector3, CFrame, UDim2, UDim, Color3 = maker, maker, maker, maker, maker, { new = function(...) return table.concat({ ... }, ",") end, fromRGB = function(...) return table.concat({ ... }, ",") end }
local Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function(u, n) local v = { EnumType = k, Name = n }; rawset(u, n, v); return v end }); rawset(t, k, e); return e end })
local all = {}
local SIG = { InputBegan = 1, InputEnded = 1, InputChanged = 1, Activated = 1, WindowFocusReleased = 1, RenderStepped = 1, OnClientEvent = 1 }
local M = {}
local meta = { __index = function(o, k) if M[k] then return M[k] end if SIG[k] then local s = signal(); rawset(o, k, s); return s end if k == "AbsolutePosition" or k == "AbsoluteSize" or k == "ViewportSize" then return value() end return nil end }
local Instance = { new = function(c) local o = setmetatable({ ClassName = c, Visible = true }, meta); table.insert(all, o); return o end }
function M:WaitForChild(n) self.kids = self.kids or {}; local c = self.kids[n] or Instance.new(n); c.Name = n; self.kids[n] = c; return c end
function M:FindFirstChildOfClass(c) for _, o in all do if rawget(o, "Parent") == self and o.ClassName == c then return o end end return nil end
function M:Destroy() end function M:Play() end function M:Stop() end function M:Pause() end
function M:LoadAsync() return Enum.AssetFetchStatus.Success end
function M:SetCoreGuiEnabled() end function M:GetFocusedTextBox() return nil end
local sent = {}
function M:FireServer(...) table.insert(sent, { self.Name, ... }) end
local services = {}
local game = { GetService = function(_, n) services[n] = services[n] or Instance.new(n); return services[n] end }
local Players, workspace = game:GetService("Players"), Instance.new("Workspace")
Players.LocalPlayer = Instance.new("Player"); workspace.CurrentCamera = Instance.new("Camera")
local os = { clock = function() return clock end }
local task = { spawn = function(f, ...) coroutine.wrap(f)(...) end, wait = function() coroutine.yield() end, delay = function(t, f) table.insert(delayed, { clock + t, f }) end }
local dressed = { {}, {} }
local function require(m) local n = m.Name; if not LOADED[n] then LOADED[n] = MODS[n]({ Parent = game:GetService("ReplicatedStorage") }) end return LOADED[n] end
local function rig(_, s) return { root = Instance.new("Part"), parts = { Head = Instance.new("Part") }, joints = setmetatable({}, { __index = function(t, k) local v = { Instance.new("Motor6D"), value(), motor = Instance.new("Motor6D"), base = value() }; rawset(t, k, v); return v end }), dress = function(w) dressed[s] = w or {} end } end
MODS.BootyStage = function() return setmetatable({ TOP = 4, COLORS = { "blue", "yellow" }, rig = rig, build = function() return {}, {} end, boil = function() return function() end end }, { __index = function(_, k) return k == k:upper() and 1 or value end }) end
'''
test = r'''
local Shop, Logic, C = require({ Name = "BootyShop" }), require({ Name = "BootyLogic" }), require({ Name = "BootyConfig" })
local RS, UIS, RUN = game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("RunService")
local state, shopE = RS:WaitForChild("BootyState"), RS:WaitForChild("BootyShopEvent")
local n = 0
local function check(c, m) n += 1; assert(c, m) end
local function frame(sec) for _ = 1, math.ceil(sec * 30) do clock += 1 / 30; for i = #delayed, 1, -1 do if delayed[i][1] <= clock then table.remove(delayed, i)[2]() end end RUN.RenderStepped:Fire(1 / 30) end end
local function find(words) for _, o in all do local t = rawget(o, "Text"); if t and t:find(words, 1, true) then return o end end return nil end
local function key(k) local i = { KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard }; UIS.InputBegan:Fire(i); UIS.InputEnded:Fire(i) end
local function took(name, a, b) for _, s in sent do if s[1] == name and s[2] == a and (b == nil or s[3] == b) then return true end end return false end
local p = Shop.clean({ medals = 5, battles = 3, items = { headband = true }, wear = { head = "headband" }, move = "steady" })
state.OnClientEvent:Fire({ phase = "waiting", t = 0, you = 0, waiting = 1, events = {} }); frame(0.2)
check(took("BootyShopEvent", "hello"), "asks for the profile")
key("Q"); frame(0.1); check(find("X").Parent.Visible == false, "no shop before the profile arrives")
shopE.OnClientEvent:Fire(p, true); frame(0.1)
check(find("SHOP   5"), "medal count"); key("Q"); frame(0.1)
local panel = find("MEDALS 5").Parent
check(panel.Visible, "opens"); check(find("WEARING") and find("EQUIPPED") and find("3 / 8") and find("GET  4") and find("20 MEDALS"), "row words")
find("20 MEDALS").Activated:Fire(); check(not took("BootyShopEvent", "buy"), "cannot buy without medals")
find("GET  4").Activated:Fire(); check(took("BootyShopEvent", "buy", "shades"), "buy is sent")
Shop.act(p, "buy", "shades"); shopE.OnClientEvent:Fire(p, false); frame(0.1); check(find("SHOP   1") and find("Saving is off"), "redraw and warning")
key("Space"); check(not took("BootyInput", "push"), "no pushing while shopping")
-- 本物の計算で1試合ぶんを画面に流す
local m = Logic.new(C, math.random); m.cpu = { false, true }; m.moves = { "steady" }; m:emit("found", nil, "cpu")
local spe, seenPhase, news = nil, {}, false
for i = 1, 60 * 200 do
	local ev = m:step(1 / 60); for _, e in ev do if e.name == "phase" and e.value == "goodgame" then shopE.OnClientEvent:Fire(p, true, Shop.award(p, m.winner == 1, true)) end end
	if m.phase == "over" then break end
	if i % 2 == 0 or #ev > 0 then local s = m:snapshot(); s.events, s.names, s.you, s.waiting, s.looks = ev, { "A", "CPU" }, 1, 0, { p.wear, {} }; state.OnClientEvent:Fire(s); frame(1 / 30) end
	if m.phase == "fight" and not seenPhase.fight then check(not panel.Visible and find("STEADY") , "shop closes for the fight"); key("Q"); frame(0.05); check(not panel.Visible, "stays closed"); key("F"); check(took("BootyInput", "special"), "F uses the move")
		m:input(1, "special", true); local s = m:snapshot(); s.events = {}; state.OnClientEvent:Fire(s); frame(0.05); check(find("used"), "used once") end
	if (m.phase == "goodgame" or m.phase == "rematch") and find("BATTLES: 4") then news = true end
	seenPhase[m.phase] = true
end
local PN = require({ Name = "BootyPanel" }); check(PN.news(p, { medals = 1, move = "sweep" }) == "+1 MEDAL     NEW MOVE: SWEEP!" and PN.news(p, { medals = 0 }) == "BATTLES: " .. p.battles and PN.news(p, { medals = 2 }):find("+2 MEDALS", 1, true) == 1, "news words")
check(seenPhase.result and seenPhase.goodgame and seenPhase.rematch, "whole match"); check(news, "result line"); check(dressed[1].face == "shades" and dressed[1].head == "headband", "look is shown")
-- 相手側・観戦側の画面でも、技の知らせで止まらない
for _, you in { 0, 1, 2 } do for _, v in { "steady", "phantom", "sweep" } do local s = Logic.new(C, math.random):snapshot(); s.phase, s.you, s.events, s.names, s.looks = "fight", you, { { name = "special", side = 1, value = v } }, { "A", "B" }, {}; state.OnClientEvent:Fire(s); frame(0.1) end end
print("PASS", n)
'''
body = mock + "".join(mod(n) for n in ["BootyConfig", "BootyLogic", "BootyShop", "BootyPanel"]) + "MODS.BootyClient = function(script)\n" + (src / "BootyClient.lua").read_text() + "\nend\nMODS.BootyClient()\n" + "do\n" + test + "\nend\n"
f = pathlib.Path(tempfile.mkdtemp()) / "client.luau"; f.write_text(body)
raise SystemExit(subprocess.run(["luau", str(f)]).returncode)
