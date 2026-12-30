-- ReplicatedStorage/BootyGuide (ModuleScript)
-- 読みものの画面。「HOW TO PLAY」と「MAKING OF」をタブで切り替える。操作の言葉は、スマホ・キーボード・ゲームパッドで変わる。
local GuiService = game:GetService("GuiService")
local Shop = require(script.Parent:WaitForChild("BootyShop"))
local ui = require(script.Parent:WaitForChild("BootyPanel")).ui

local Guide = {}
local ORANGE, PURPLE = Color3.fromRGB(255, 122, 40), Color3.fromRGB(125, 67, 196)

local HOW = {
	touch = { lean = "Slide your thumb on the pad.", push = "Tap PUSH.", special = "Tap the purple button." },
	keys = { lean = "Arrow keys or WASD.", push = "Press SPACE.", special = "Press F." },
	pad = { lean = "Left stick or D-pad.", push = "Press " .. ui.padName("ButtonR2") .. ".", special = "Press " .. ui.padName("ButtonX") .. "." },
}
-- 1行 = { 左の札, 札の色, 見出し, 説明 }。kind: "touch" | "keys" | "pad"
function Guide.rows(kind)
	local how = HOW[kind]
	local rows = {
		{ "WIN 2", ui.YELLOW, "KNOCK THEM OFF BALANCE", "Make your rival fall off the small stand. First to win 2 rounds takes the match. It is about timing, not power." },
		{ "READY", ui.YELLOW, "WAIT FOR THE CALL", "Shake hands, then wait for HAKKEYOI! NOKOTTA! Push too early and you start off balance." },
		{ "LEAN", ui.TEAL, "LEAN TO DODGE", how.lean .. " Left pulls back, up and down dodge sideways, right leans in. A bigger lean dodges more, but you may fall." },
		{ "PUSH", ORANGE, "PUSH", how.push .. " If you miss, you stumble. Do not spam it!" },
		{ "NOW!", ui.YELLOW, "DODGE, THEN PUSH BACK", "Your rival crouches before a push. Pull back, then push while they stumble. This is the best way to win." },
		{ "SAVE", ui.TEAL, "WATCH THE BALANCE CIRCLE", "Keep the dot inside the green. Falling? Lean the other way until you are upright." },
		{ "MOVE", PURPLE, "SPECIAL MOVES", how.special .. " Once per round. Every finished battle gives 1 point, win or lose. Trade points for moves in the SHOP." },
	}
	for _, m in ipairs(Shop.MOVES) do
		table.insert(rows, { m.name, PURPLE, m.name .. "  -  " .. m.cost .. " POINTS", m.text .. "." })
	end
	table.insert(rows, { "LEVEL", ui.TEAL, "CPU LEVEL", "No rival around? Pick EASY, NORMAL or HARD before the handshake or a rematch. HARD is faster. Points and medals stay the same." })
	table.insert(rows, { "MEDAL", ui.YELLOW, "MEDALS", "Win to earn medals, and trade them for items in the SHOP. Items change your look, not your strength." })
	return rows
end

-- 作られるまでの物語。数字は開発の記録のとおり
function Guide.making()
	return {
		{ "1", ui.YELLOW, "ONE PICTURE", "Two 3D-printed figures stood face to face on a plain box. An AI image tool turned the box into a lava arena, just for fun. That picture started this game." },
		{ "36", ui.TEAL, "36 PHOTOS", "Photos from all around the figures were turned into a 3D video, made of about 16,000 soft dots. The lava in that video became the model for the lava here." },
		{ "3", ui.TEAL, "THE MISSING THREE", "The computer could not tell where 3 of the photos were taken. We lined them up with the half-finished 3D model until every one was found." },
		{ "x", ORANGE, "START OVER", "The first version was a contest of power. It felt wrong. So we threw it out and built a tiny stand, where balance and timing decide." },
		{ "50,000", PURPLE, "STOMP, STOMP, CLAP", "For the video, 30,000 stomps and 20,000 claps were made by math alone. In the game, the same beat speeds up from the handshake to the call." },
		{ "3,000", PURPLE, "IS IT FAIR?", "The computer fought itself for 3,000 rounds. Blue won 1,495. Yellow won 1,505." },
		{ "3h 07m", ORANGE, "FROM PHOTOS TO GAME", "The photos arrived at 9:12 in the morning. The first version opened at 12:19 the same day." },
		{ "0", ui.YELLOW, "NO BETS, NO LUCK, NO HARM", "Medals are never a gamble, and items never make you stronger. The lava is only for show. You always land on a soft mat." },
		{ "THANKS", ui.TEAL, "CREDITS", 'Fighters adapted from "Dummy 13" by soozafone (CC BY 4.0). Made by a person and an AI, working together.' },
	}
end

local function fill(list, rows)
	local bodies = {}
	for i, r in ipairs(rows) do
		local row = ui.new("Frame", list, { Size = UDim2.new(1, -12, 0, 76), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = ui.PAPER, BorderSizePixel = 0, LayoutOrder = i })
		ui.new("UICorner", row, { CornerRadius = UDim.new(0, 12) })
		local chip = ui.new("Frame", row, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(88, 46), BackgroundColor3 = r[2], BorderSizePixel = 0 })
		ui.new("UICorner", chip, { CornerRadius = UDim.new(0.28, 0) })
		ui.text(chip, { Position = UDim2.fromScale(0.08, 0.24), Size = UDim2.fromScale(0.84, 0.52), Text = r[1], TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = (r[2] == ui.TEAL or r[2] == PURPLE) and ui.WHITE or ui.INK })
		ui.text(row, { Position = UDim2.new(0, 110, 0, 8), Size = UDim2.new(1, -120, 0, 20), Text = r[3], TextColor3 = ui.YELLOW })
		-- 長い文は折り返し、行の高さが文に合わせて伸びる
		bodies[i] = ui.text(row, { Position = UDim2.new(0, 110, 0, 31), Size = UDim2.new(1, -120, 0, 20), AutomaticSize = Enum.AutomaticSize.Y, Text = r[4], TextScaled = false, TextSize = 17, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
		ui.new("UIPadding", bodies[i], { PaddingBottom = UDim.new(0, 10) })
	end
	return bodies
end

-- kind: 最初の操作の種類。onOpen: ほかの窓を閉じる
function Guide.new(gui, kind, onOpen)
	local self = { open = false }
	local usePad, shown = false, 1
	local open = ui.opener(gui, 1, "HOW TO PLAY")
	local w = ui.window(gui, "")
	w.head.Visible = false -- 見出しの代わりにタブを置く
	local pages = {
		{ name = "HOW TO PLAY", note = "Dodge, push, and keep your balance!", list = w.list },
		{ name = "MAKING OF", note = "How one picture became a game.", list = ui.scroller(w.frame) },
	}
	local bodies = fill(pages[1].list, Guide.rows(kind))
	fill(pages[2].list, Guide.making())
	local function turn(n)
		for i, page in ipairs(pages) do
			local on = i == n
			page.list.Visible = on
			page.tab.BackgroundColor3, page.tab.TextColor3 = on and ui.YELLOW or ui.PAPER, on and ui.INK or ui.WHITE
		end
		shown = n
		w.note.Text = usePad and ui.padName("ButtonR1") .. ": next page     " .. ui.padName("ButtonB") .. ": close" or pages[n].note
		if usePad then
			pages[n].list.Selectable = true
			GuiService.SelectedObject = pages[n].list -- スティックで一覧を送れる
		end
	end
	for i, page in ipairs(pages) do
		page.tab = ui.button(w.frame, { Position = UDim2.new((i - 1) * 0.5, i == 1 and 14 or -28, 0, 8), Size = UDim2.new(0.5, -48, 0, 34), Text = page.name })
	end
	for i, page in ipairs(pages) do
		page.tab.Activated:Connect(function() turn(i) end)
	end

	function self.next()
		turn(shown % #pages + 1)
	end
	function self.use(k) -- 使っている操作が変わったら、言葉も変える
		kind = k
		open.Text = (k == "pad" and ui.padName("ButtonL1") .. ":  " or "") .. "HOW TO PLAY"
		if self.open then
			usePad = k == "pad"
			for i, r in ipairs(Guide.rows(k)) do
				bodies[i].Text = r[4]
			end
			turn(shown)
			if not usePad then
				GuiService.SelectedObject = nil
			end
		end
	end
	function self.show(on, now)
		now = now or kind
		self.open, w.frame.Visible = on, on
		usePad = on and now == "pad"
		if on then
			onOpen()
			for i, r in ipairs(Guide.rows(now)) do
				bodies[i].Text = r[4]
			end
			turn(1)
		else
			GuiService.SelectedObject = nil
		end
	end
	function self.allow(on, other) -- 試合中は開けない。お店を開いている間は、開くボタンを隠す
		open.Visible = on and not self.open and not other
		if not on and self.open then
			self.show(false)
		end
	end
	open.Activated:Connect(function() self.show(true) end)
	w.close.Activated:Connect(function() self.show(false) end)
	return self
end

return Guide
