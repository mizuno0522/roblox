# 画面のプログラム（BootyClient / BootyPanel）を、Roblox の代わりの簡単な部品の上で動かす試験
# 使い方: python3 client_test.py   ※見た目は確かめられないので、Studio での確認も必要
import subprocess, tempfile, pathlib
src = pathlib.Path(__file__).resolve().parents[1] / "src"
mod = lambda n: f"MODS['{n}'] = function(script)\n{(src / (n + '.lua')).read_text()}\nend\n"
mock = r'''
local MODS, LOADED = {}, {}
local clock, delayed, PLAYED = 0, {}, {}
local PS = false
local function signal() local s = { list = {} }; function s:Connect(f) table.insert(s.list, f); return s end; function s:Fire(...) for _, f in s.list do f(...) end end; return s end
local num = {}
num.__index = function(t, k) if k == "X" or k == "Y" or k == "Z" then return 100 end return function() return t end end
for _, op in { "__add", "__sub", "__mul", "__div", "__unm", "__idiv" } do num[op] = function(a) return type(a) == "table" and getmetatable(a) == num and a or setmetatable({}, num) end end
local function value() return setmetatable({}, num) end
local maker = setmetatable({}, { __index = function() return value end })
local Vector2, Vector3, CFrame, UDim2, UDim, Color3 = maker, maker, maker, maker, maker, { new = function(...) return table.concat({ ... }, ",") end, fromRGB = function(...) return table.concat({ ... }, ",") end }
local Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function(u, n) local v = { EnumType = k, Name = n }; rawset(u, n, v); return v end }); rawset(t, k, e); return e end })
local all = {}
local SIG = { InputBegan = 1, InputEnded = 1, InputChanged = 1, Activated = 1, LastInputTypeChanged = 1, WindowFocusReleased = 1, RenderStepped = 1, OnClientEvent = 1 }
local M = {}
local meta = { __index = function(o, k) if M[k] then return M[k] end if SIG[k] then local s = signal(); rawset(o, k, s); return s end if k == "AbsolutePosition" or k == "AbsoluteSize" or k == "ViewportSize" then return value() end return nil end }
local Instance = { new = function(c) local o = setmetatable({ ClassName = c, Visible = true }, meta); table.insert(all, o); return o end }
function M:WaitForChild(n) self.kids = self.kids or {}; local c = self.kids[n] or Instance.new(n); c.Name = n; self.kids[n] = c; return c end
function M:FindFirstChildOfClass(c) for _, o in all do if rawget(o, "Parent") == self and o.ClassName == c then return o end end return nil end
function M:Destroy() end function M:Play() if self.SoundId then PLAYED[self.SoundId] = (PLAYED[self.SoundId] or 0) + 1 end end function M:Stop() end function M:Pause() end
function M:LoadAsync() return Enum.AssetFetchStatus.Success end
function M:GetStringForKeyCode(k) return PS and ({ ButtonA = "ButtonCross" })[k.Name] or k.Name end function M:SetCoreGuiEnabled() end function M:GetFocusedTextBox() return nil end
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
local p = Shop.clean({ medals = 5, battles = 6, points = 5, moves = { steady = true }, items = { headband = true }, wear = { head = "headband" }, move = "steady" })
state.OnClientEvent:Fire({ phase = "waiting", t = 0, you = 0, waiting = 1, events = {} }); frame(0.2)
check(took("BootyShopEvent", "hello"), "asks for the profile")
key("Q"); frame(0.1); check(find("X").Parent.Visible == false, "no shop before the profile arrives")
local gtab = find("MAKING OF"); local gwin = gtab.Parent
check(not gwin.Visible, "guide starts closed")
shopE.OnClientEvent:Fire(Shop.clean({}), true); frame(0.1); check(gwin.Visible, "guide opens for a newcomer")
local how, making = find("KNOCK THEM").Parent.Parent, find("ONE PICTURE").Parent.Parent
check(how.Visible and not making.Visible, "first tab"); gtab.Activated:Fire(); check(making.Visible and not how.Visible, "second tab")
key("Space"); check(not took("BootyInput", "push"), "no pushing while reading")
key("H"); frame(0.1); check(not gwin.Visible, "H closes"); key("H"); frame(0.1); check(gwin.Visible and how.Visible and find("Press SPACE."), "H opens the first tab")
key("ButtonL1"); key("ButtonL1"); check(find("Press R2.") and not find("Press SPACE."), "pad words")
key("Q"); frame(0.1); check(not gwin.Visible and find("MEDALS 0").Parent.Visible, "shop replaces the guide"); key("H"); frame(0.1); check(gwin.Visible and not find("MEDALS 0").Parent.Visible, "guide replaces the shop"); key("H")
local function use(t) UIS.LastInputTypeChanged:Fire(Enum.UserInputType[t]) end
use("Gamepad1"); frame(0.1); check(find("Y:  SHOP") and find("L1:  HOW TO PLAY") and find("press  R2") and not find("press  SPACE"), "pad hints on the buttons")
key("ButtonL1"); check(gwin.Visible and find("R1: next page") and how.Visible, "L1 opens"); key("ButtonR1"); check(making.Visible and not how.Visible, "R1 turns the page"); key("ButtonR1"); check(how.Visible, "and back")
local function stick(x) UIS.InputChanged:Fire({ KeyCode = Enum.KeyCode.Thumbstick1, Position = { X = x, Y = 0 } }) end
stick(-1); check(not took("BootyInput", "left"), "no leaning while reading"); key("ButtonB"); frame(0.1); check(not gwin.Visible, "B closes the guide"); key("ButtonY"); frame(0.1); check(find("A: choose"), "shop pad words"); key("ButtonB"); frame(0.1); check(not find("MEDALS 0").Parent.Visible, "B closes the shop")
stick(-1); check(took("BootyInput", "left", true), "stick leans"); stick(0); check(took("BootyInput", "left", false), "stick lets go")
use("Keyboard"); frame(0.1); check(find("press  SPACE") and not find("press  R2") and not find("Y:  SHOP"), "keyboard hints come back"); use("None"); check(find("press  SPACE"), "other inputs change nothing")
PS = true; check(require({ Name = "BootyPanel" }).ui.padName("ButtonA") == "CROSS" and require({ Name = "BootyPanel" }).ui.padName("ButtonR2") == "R2", "PlayStation names"); PS = false
local G = require({ Name = "BootyGuide" }); check(G.rows("touch")[3][4]:find("thumb") and #G.rows("keys") == #G.rows("pad"), "touch words")
for _, list in { G.rows("touch"), G.rows("keys"), G.rows("pad"), G.making() } do for _, r in list do check(#r == 4 and #r[4] < 175 and not r[4]:find("http"), "row " .. r[1]) end end
shopE.OnClientEvent:Fire(p, true); frame(0.1); check(not gwin.Visible, "does not open again")
check(find("SHOP   5"), "medal count"); key("Q"); frame(0.1)
local panel = find("MEDALS 5").Parent
check(panel.Visible, "opens"); check(find("WEARING") and find("EQUIPPED") and find("5 / 7") and find("GET  5") and find("POINTS 5") and find("GET  4") and find("20 MEDALS"), "row words")
find("20 MEDALS").Activated:Fire(); check(not took("BootyShopEvent", "buy"), "cannot buy without medals")
find("GET  4").Activated:Fire(); check(took("BootyShopEvent", "buy", "shades"), "buy is sent")
find("GET  5").Activated:Fire(); check(took("BootyShopEvent", "learn", "sweep"), "trade is sent")
Shop.act(p, "buy", "shades"); shopE.OnClientEvent:Fire(p, false); frame(0.1); check(find("SHOP   1") and find("Saving is off"), "redraw and warning")
key("Space"); check(not took("BootyInput", "push"), "no pushing while shopping")
-- 本物の計算で1試合ぶんを画面に流す
local m = Logic.new(C, math.random); m.cpu = { false, true }; m.moves = { "steady" }; m:emit("found", nil, "cpu")
local spe, seenPhase, news = nil, {}, false
for i = 1, 60 * 200 do
	local ev = m:step(1 / 60); for _, e in ev do if e.name == "phase" and e.value == "goodgame" then shopE.OnClientEvent:Fire(p, true, Shop.award(p, m.winner == 1, true)) end end
	if m.phase == "over" then break end
	if i % 2 == 0 or #ev > 0 then local s = m:snapshot(); s.events, s.names, s.you, s.waiting, s.looks = ev, { "A", "CPU" }, 1, 0, { p.wear, {} }; state.OnClientEvent:Fire(s); frame(1 / 30) end
	if m.phase == "shake" and not seenPhase.shake then check(not find("CPU LEVEL").Parent.Visible, "levels hide behind the shop"); key("Q"); frame(0.05); check(find("CPU LEVEL").Parent.Visible, "levels at the handshake"); key("Three"); check(took("BootyShopEvent", "level", "hard"), "3 picks hard"); key("DPadLeft"); check(took("BootyShopEvent", "level", "normal") and p.level == "normal", "pad moves the level"); find("EASY").Parent.Activated:Fire(); check(p.level == "easy", "tap picks easy")
		key("Q"); key("H"); check(gwin.Visible, "guide during the handshake"); frame(0.05); check(not find("CPU LEVEL").Parent.Visible, "levels hide behind the guide") end
	if m.phase == "fight" and not seenPhase.fight then check(not find("CPU LEVEL").Parent.Visible, "no levels in the fight"); key("One"); check(not took("BootyInput", "One"), "1 does nothing") check(not gwin.Visible, "guide closes for the fight"); check(not panel.Visible and find("STEADY") , "shop closes for the fight"); key("Q"); frame(0.05); check(not panel.Visible, "stays closed"); key("F"); check(took("BootyInput", "special"), "F uses the move")
		m:input(1, "special", true); local s = m:snapshot(); s.events = {}; state.OnClientEvent:Fire(s); frame(0.05); check(find("used"), "used once") end
	if (m.phase == "goodgame" or m.phase == "rematch") and find("+1 POINT") then news = true end
	if m.phase == "rematch" and find("REMATCH?   ") and i % 2 == 0 then check(find("ROUND ").Visible == false, "short screen: big words replace the round number") end
	seenPhase[m.phase] = true
end
local PN = require({ Name = "BootyPanel" }); check(PN.news(p, { medals = 1, ready = "sweep" }) == "+1 MEDAL     +1 POINT     YOU CAN GET SWEEP!" and PN.news(p, { medals = 0 }) == "+1 POINT" and PN.news(p, { medals = 2 }):find("+2 MEDALS", 1, true) == 1, "news words")
check(seenPhase.result and seenPhase.goodgame and seenPhase.rematch, "whole match"); check(news, "result line"); check(dressed[1].face == "shades" and dressed[1].head == "headband", "look is shown")
-- 相手側・観戦側の画面でも、技の知らせで止まらない
for _, you in { 0, 1, 2 } do for _, v in { "steady", "phantom", "sweep" } do local s = Logic.new(C, math.random):snapshot(); s.phase, s.you, s.events, s.names, s.looks = "fight", you, { { name = "special", side = 1, value = v } }, { "A", "B" }, {}; state.OnClientEvent:Fire(s); frame(0.1) end end
-- 行司の掛け声
local function calls(k) return PLAYED["rbxassetid://" .. C.GYOJI[k]] or 0 end
check(calls("miatte") >= 2 and calls("start") == calls("miatte"), "calls before and at the start of each bout")
local function still(a) local s = Logic.new(C, math.random):snapshot(); s.phase, s.you, s.names, s.looks, s.f[1].a, s.events = "fight", 1, { "A", "B" }, {}, a, {}; return s end
local function go(a, sec, ev) for _ = 1, sec * 10 do local s = still(a); s.events = ev or {}; state.OnClientEvent:Fire(s); frame(0.1) end end
state.OnClientEvent:Fire((function() local s = still(0); s.events = { { name = "phase", value = "fight" } }; return s end)())
local n0, h0 = calls("nokotta"), calls("hakkeyoi")
go(0.9, 2); check(calls("nokotta") == n0, "no call over the opening call")
go(0.9, 2); check(calls("nokotta") == n0 + 1, "nokotta near the edge"); go(0.9, 2); check(calls("nokotta") == n0 + 1, "calls keep a gap")
go(0, 7, { { name = "wind", side = 1 } }); check(calls("hakkeyoi") == h0, "quiet while they push")
go(0, 7); check(calls("hakkeyoi") == h0 + 1, "hakkeyoi when nothing happens")
state.OnClientEvent:Fire({ phase = "result", events = {} }); local a = calls("nokotta") + calls("hakkeyoi"); frame(8); check(calls("nokotta") + calls("hakkeyoi") == a, "no calls outside the fight")
print("PASS", n)
'''
body = mock + "".join(mod(n) for n in ["BootyConfig", "BootyLogic", "BootyShop", "BootyPanel", "BootyGuide"]) + "MODS.BootyClient = function(script)\n" + (src / "BootyClient.lua").read_text() + "\nend\nMODS.BootyClient()\n" + "do\n" + test + "\nend\n"
f = pathlib.Path(tempfile.mkdtemp()) / "client.luau"; f.write_text(body)
raise SystemExit(subprocess.run(["luau", str(f)]).returncode)
