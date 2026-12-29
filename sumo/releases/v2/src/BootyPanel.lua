-- ReplicatedStorage/BootyPanel (ModuleScript)
-- お店の画面。メダルの枚数・アイテムの交換と付けかえ・必殺技の選択。押したことをサーバーへ伝え、結果はサーバーの返事で描き直す。
local GuiService = game:GetService("GuiService")
local Shop = require(script.Parent:WaitForChild("BootyShop"))

local Panel = {}
local FONT = Enum.Font.FredokaOne
local INK, WHITE, YELLOW, TEAL = Color3.fromRGB(36, 18, 14), Color3.new(1, 1, 1), Color3.fromRGB(255, 214, 74), Color3.fromRGB(38, 132, 110)
local GRAY, PAPER = Color3.fromRGB(120, 104, 98), Color3.fromRGB(66, 36, 28)

-- 1行に出す文字と、押したときの操作。画面の部品を使わないので単体でテストできる
function Panel.itemRow(p, item)
	if p.items[item.id] then
		local on = p.wear[item.slot] == item.id
		return on and "WEARING" or "WEAR", "wear", on and TEAL or YELLOW
	elseif p.medals >= item.cost then
		return "GET  " .. item.cost, "buy", YELLOW
	end
	return item.cost .. " MEDALS", nil, GRAY
end
function Panel.moveRow(p, m)
	if p.battles >= m.need then
		local on = p.move == m.id
		return on and "EQUIPPED" or "EQUIP", "move", on and TEAL or YELLOW
	end
	return p.battles .. " / " .. m.need, nil, GRAY
end
-- 試合のあとに出す1行
function Panel.news(p, news)
	local m = news.move and Shop.move(news.move)
	local got = news.medals > 0 and ("+" .. news.medals .. (news.medals == 1 and " MEDAL" or " MEDALS") .. "     ") or ""
	if m then
		return got .. "NEW MOVE: " .. m.name .. "!"
	end
	return got .. "BATTLES: " .. p.battles
end

function Panel.new(gui, send)
	local self = { open = false }
	local function new(class, parent, props)
		local o = Instance.new(class)
		for k, v in pairs(props) do
			o[k] = v
		end
		o.Parent = parent
		return o
	end
	local function text(parent, props)
		local t = new("TextLabel", parent, { BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left })
		for k, v in pairs(props) do
			t[k] = v
		end
		return t
	end
	local function button(parent, props)
		local b = new("TextButton", parent, { Font = FONT, TextColor3 = INK, TextScaled = true, BackgroundColor3 = YELLOW, BorderSizePixel = 0 })
		new("UICorner", b, { CornerRadius = UDim.new(0.28, 0) })
		new("UIPadding", b, { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0.06, 0), PaddingRight = UDim.new(0.06, 0) })
		for k, v in pairs(props) do
			b[k] = v
		end
		return b
	end

	-- 開くボタン（試合の間は隠れる）
	local opener = button(gui, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -26), Size = UDim2.new(0.28, 0, 0, 52), Text = "SHOP" })
	new("UISizeConstraint", opener, { MaxSize = Vector2.new(170, 52) }) -- 中央のボタンと重ならない幅
	new("UIStroke", opener, { Color = INK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })

	local frame = new("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromScale(0.94, 0.84), BackgroundColor3 = INK, BackgroundTransparency = 0.05, BorderSizePixel = 0, Visible = false, ZIndex = 10, Active = true })
	new("UISizeConstraint", frame, { MaxSize = Vector2.new(620, 640) })
	new("UICorner", frame, { CornerRadius = UDim.new(0, 18) })
	new("UIStroke", frame, { Color = YELLOW, Thickness = 3 })
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- 中の部品は、いつも枠より手前に出る
	local head = text(frame, { Position = UDim2.new(0, 18, 0, 12), Size = UDim2.new(1, -84, 0, 30), TextColor3 = YELLOW })
	local note = text(frame, { Position = UDim2.new(0, 18, 0, 44), Size = UDim2.new(1, -84, 0, 18), Text = "Items change your look, not your strength." })
	local close = button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(46, 46), Text = "X" })
	local list = new("ScrollingFrame", frame, { Position = UDim2.new(0, 14, 0, 72), Size = UDim2.new(1, -28, 1, -84), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
	new("UIListLayout", list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

	local rows, order, profile = {}, 0, nil
	local function add(name, detail, look, id)
		order = order + 1
		local r = new("Frame", list, { Size = UDim2.new(1, -12, 0, 54), BackgroundColor3 = PAPER, BorderSizePixel = 0, LayoutOrder = order })
		new("UICorner", r, { CornerRadius = UDim.new(0, 12) })
		text(r, { Position = UDim2.new(0, 12, 0, detail and 6 or 14), Size = UDim2.new(1, -170, 0, 24), Text = name })
		if detail then
			text(r, { Position = UDim2.new(0, 12, 0, 32), Size = UDim2.new(1, -170, 0, 15), Text = detail, TextColor3 = Color3.fromRGB(230, 212, 200) })
		end
		local b = button(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(138, 40), Text = "" })
		local row = { b = b, look = look }
		b.Activated:Connect(function()
			if row.action then
				send(row.action, id)
			end
		end)
		table.insert(rows, row)
	end
	local function title(words)
		order = order + 1
		text(list, { Size = UDim2.new(1, -12, 0, 24), Text = words, TextColor3 = YELLOW, LayoutOrder = order })
	end
	title("SPECIAL MOVES  -  learned by battles")
	for _, m in ipairs(Shop.MOVES) do
		add(m.name, m.text, function(p) return Panel.moveRow(p, m) end, m.id)
	end
	title("ITEMS  -  trade medals from wins")
	for _, item in ipairs(Shop.ITEMS) do
		add(item.name, nil, function(p) return Panel.itemRow(p, item) end, item.id)
	end

	function self.set(p, saved)
		profile = p
		opener.Text = "SHOP   " .. p.medals
		head.Text = "MEDALS " .. p.medals .. "     BATTLES " .. p.battles
		note.Text = saved and "Items change your look, not your strength." or "Saving is off right now. This visit will not be kept."
		note.TextColor3 = saved and WHITE or Color3.fromRGB(255, 150, 120)
		for _, row in ipairs(rows) do
			local words, action, color = row.look(p)
			row.b.Text, row.action, row.b.BackgroundColor3 = words, action, color
			row.b.TextColor3 = (color == TEAL or color == GRAY) and WHITE or INK
		end
	end
	function self.show(on, pad)
		self.open = on and profile ~= nil
		frame.Visible = self.open
		if pad and self.open then
			GuiService.SelectedObject = rows[1].b
		elseif not self.open then
			GuiService.SelectedObject = nil
		end
	end
	function self.allow(on) -- 試合中は開けない
		opener.Visible = on and profile ~= nil and not self.open
		if not on and self.open then
			self.show(false)
		end
	end
	opener.Activated:Connect(function() self.show(true) end)
	close.Activated:Connect(function() self.show(false) end)
	return self
end

return Panel
