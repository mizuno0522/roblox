-- TetrisClient.lua
-- Builds the 2D UI board and sends player intents to the server. Holds no
-- game logic itself: it only renders whatever grid the server last sent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer

local inputEvent = ReplicatedStorage:WaitForChild("BlockDropInput")
local stateEvent = ReplicatedStorage:WaitForChild("BlockDropState")

local BOARD_W = 10
local BOARD_H = 20
local CELL = 28
local GAP = 2

local COLORS = {
	[0] = Color3.fromRGB(30, 30, 40),
	[1] = Color3.fromRGB(45, 206, 214), -- I: cyan
	[2] = Color3.fromRGB(241, 211, 46), -- O: yellow
	[3] = Color3.fromRGB(170, 86, 219), -- T: purple
	[4] = Color3.fromRGB(97, 206, 112), -- S: green
	[5] = Color3.fromRGB(224, 86, 86), -- Z: red
	[6] = Color3.fromRGB(76, 120, 219), -- J: blue
	[7] = Color3.fromRGB(230, 150, 60), -- L: orange
}

local TYPE_INDEX = { I = 1, O = 2, T = 3, S = 4, Z = 5, J = 6, L = 7 }

-- Rotation-state-0 shapes, used only for the small "next piece" preview.
local PREVIEW_SHAPES = {
	I = { { 0, 1 }, { 1, 1 }, { 2, 1 }, { 3, 1 } },
	O = { { 1, 1 }, { 2, 1 }, { 1, 2 }, { 2, 2 } },
	T = { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
	S = { { 1, 0 }, { 2, 0 }, { 0, 1 }, { 1, 1 } },
	Z = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 2, 1 } },
	J = { { 0, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
	L = { { 2, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
}

local PAD = 16
local SIDE_W = 200
local BOARD_PX_W = CELL * BOARD_W
local BOARD_PX_H = CELL * BOARD_H
local ROOT_W = PAD + BOARD_PX_W + PAD + SIDE_W + PAD
local ROOT_H = PAD + BOARD_PX_H + PAD

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BlockDropGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = player:WaitForChild("PlayerGui")

local root = Instance.new("Frame")
root.Name = "Root"
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.new(0.5, 0, 0.5, 0)
root.Size = UDim2.new(0, ROOT_W, 0, ROOT_H)
root.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
root.BorderSizePixel = 0
root.Parent = screenGui

local rootCorner = Instance.new("UICorner")
rootCorner.CornerRadius = UDim.new(0, 12)
rootCorner.Parent = root

local boardFrame = Instance.new("Frame")
boardFrame.Name = "Board"
boardFrame.Position = UDim2.new(0, PAD, 0, PAD)
boardFrame.Size = UDim2.new(0, BOARD_PX_W, 0, BOARD_PX_H)
boardFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
boardFrame.BorderSizePixel = 0
boardFrame.ClipsDescendants = true
boardFrame.Parent = root

local boardCorner = Instance.new("UICorner")
boardCorner.CornerRadius = UDim.new(0, 6)
boardCorner.Parent = boardFrame

local cellFrames = {}
for r = 1, BOARD_H do
	cellFrames[r] = {}
	for c = 1, BOARD_W do
		local cell = Instance.new("Frame")
		cell.Name = string.format("Cell_%d_%d", r, c)
		cell.Position = UDim2.new(0, (c - 1) * CELL + GAP, 0, (r - 1) * CELL + GAP)
		cell.Size = UDim2.new(0, CELL - GAP * 2, 0, CELL - GAP * 2)
		cell.BackgroundColor3 = COLORS[0]
		cell.BorderSizePixel = 0
		cell.Parent = boardFrame

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 3)
		corner.Parent = cell

		cellFrames[r][c] = cell
	end
end

local flashFrame = Instance.new("Frame")
flashFrame.Name = "Flash"
flashFrame.Size = UDim2.new(1, 0, 1, 0)
flashFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
flashFrame.BackgroundTransparency = 1
flashFrame.BorderSizePixel = 0
flashFrame.ZIndex = 5
flashFrame.Parent = boardFrame

local sidePanel = Instance.new("Frame")
sidePanel.Name = "Side"
sidePanel.Position = UDim2.new(0, PAD + BOARD_PX_W + PAD, 0, PAD)
sidePanel.Size = UDim2.new(0, SIDE_W, 0, BOARD_PX_H)
sidePanel.BackgroundTransparency = 1
sidePanel.Parent = root

local function makeLabel(name, pos, size, text, fontSize, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = pos
	label.Size = size
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color or Color3.fromRGB(230, 230, 235)
	label.Font = Enum.Font.GothamBold
	label.TextSize = fontSize
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = sidePanel
	return label
end

makeLabel("NextLabel", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 24), "NEXT", 18)

local previewFrame = Instance.new("Frame")
previewFrame.Name = "Preview"
previewFrame.Position = UDim2.new(0, (SIDE_W - 100) / 2, 0, 30)
previewFrame.Size = UDim2.new(0, 100, 0, 100)
previewFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
previewFrame.BorderSizePixel = 0
previewFrame.Parent = sidePanel

local previewCorner = Instance.new("UICorner")
previewCorner.CornerRadius = UDim.new(0, 6)
previewCorner.Parent = previewFrame

local PCELL = 25
local previewFrames = {}
for r = 1, 4 do
	previewFrames[r] = {}
	for c = 1, 4 do
		local cell = Instance.new("Frame")
		cell.Position = UDim2.new(0, (c - 1) * PCELL + 1, 0, (r - 1) * PCELL + 1)
		cell.Size = UDim2.new(0, PCELL - 2, 0, PCELL - 2)
		cell.BackgroundColor3 = COLORS[0]
		cell.BackgroundTransparency = 1
		cell.BorderSizePixel = 0
		cell.Parent = previewFrame
		previewFrames[r][c] = cell
	end
end

makeLabel("ScoreLabel", UDim2.new(0, 0, 0, 150), UDim2.new(1, 0, 0, 24), "SCORE", 16)
local scoreValue =
	makeLabel("ScoreValue", UDim2.new(0, 0, 0, 178), UDim2.new(1, 0, 0, 30), "0", 24, Color3.fromRGB(255, 255, 255))

makeLabel("LevelLabel", UDim2.new(0, 0, 0, 230), UDim2.new(1, 0, 0, 24), "LEVEL", 16)
local levelValue =
	makeLabel("LevelValue", UDim2.new(0, 0, 0, 258), UDim2.new(1, 0, 0, 30), "1", 24, Color3.fromRGB(255, 255, 255))

makeLabel("LinesLabel", UDim2.new(0, 0, 0, 310), UDim2.new(1, 0, 0, 24), "LINES", 16)
local linesValue =
	makeLabel("LinesValue", UDim2.new(0, 0, 0, 338), UDim2.new(1, 0, 0, 30), "0", 24, Color3.fromRGB(255, 255, 255))

local hint = makeLabel(
	"Hint",
	UDim2.new(0, 0, 0, 440),
	UDim2.new(1, 0, 0, 120),
	"\xE2\x86\x90 \xE2\x86\x92 : Move\n\xE2\x86\x93 : Soft Drop\n\xE2\x86\x91 / X : Rotate\nSpace : Hard Drop",
	14,
	Color3.fromRGB(160, 160, 170)
)
hint.TextWrapped = true

local gameOverFrame = Instance.new("Frame")
gameOverFrame.Name = "GameOver"
gameOverFrame.Size = UDim2.new(1, 0, 1, 0)
gameOverFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
gameOverFrame.BackgroundTransparency = 0.4
gameOverFrame.Visible = false
gameOverFrame.ZIndex = 10
gameOverFrame.Parent = root

local goTitle = Instance.new("TextLabel")
goTitle.Size = UDim2.new(1, 0, 0, 50)
goTitle.Position = UDim2.new(0, 0, 0.5, -70)
goTitle.BackgroundTransparency = 1
goTitle.Text = "GAME OVER"
goTitle.Font = Enum.Font.GothamBold
goTitle.TextSize = 36
goTitle.TextColor3 = Color3.fromRGB(230, 80, 80)
goTitle.ZIndex = 11
goTitle.Parent = gameOverFrame

local goScore = Instance.new("TextLabel")
goScore.Size = UDim2.new(1, 0, 0, 30)
goScore.Position = UDim2.new(0, 0, 0.5, -15)
goScore.BackgroundTransparency = 1
goScore.Text = "Score: 0"
goScore.Font = Enum.Font.Gotham
goScore.TextSize = 20
goScore.TextColor3 = Color3.fromRGB(230, 230, 235)
goScore.ZIndex = 11
goScore.Parent = gameOverFrame

local goHint = Instance.new("TextLabel")
goHint.Size = UDim2.new(1, 0, 0, 24)
goHint.Position = UDim2.new(0, 0, 0.5, 20)
goHint.BackgroundTransparency = 1
goHint.Text = "Press R to Restart"
goHint.Font = Enum.Font.Gotham
goHint.TextSize = 16
goHint.TextColor3 = Color3.fromRGB(160, 160, 170)
goHint.ZIndex = 11
goHint.Parent = gameOverFrame

-- Clickable/tappable restart so touch players (no R key) can play again.
local restartButton = Instance.new("TextButton")
restartButton.Name = "RestartButton"
restartButton.AnchorPoint = Vector2.new(0.5, 0)
restartButton.Size = UDim2.new(0, 160, 0, 44)
restartButton.Position = UDim2.new(0.5, 0, 0.5, 56)
restartButton.BackgroundColor3 = Color3.fromRGB(241, 211, 46)
restartButton.Text = "RESTART"
restartButton.Font = Enum.Font.GothamBold
restartButton.TextSize = 20
restartButton.TextColor3 = Color3.fromRGB(18, 18, 24)
restartButton.AutoButtonColor = true
restartButton.ZIndex = 11
restartButton.Parent = gameOverFrame

local restartCorner = Instance.new("UICorner")
restartCorner.CornerRadius = UDim.new(0, 10)
restartCorner.Parent = restartButton

local function updateDisplay(data)
	local grid = data.grid
	for r = 1, BOARD_H do
		for c = 1, BOARD_W do
			local idx = (r - 1) * BOARD_W + c
			local value = grid[idx] or 0
			cellFrames[r][c].BackgroundColor3 = COLORS[value] or COLORS[0]
		end
	end

	for r = 1, 4 do
		for c = 1, 4 do
			previewFrames[r][c].BackgroundTransparency = 1
		end
	end
	local shape = PREVIEW_SHAPES[data.nextType]
	if shape then
		local color = COLORS[TYPE_INDEX[data.nextType]]
		for _, offset in ipairs(shape) do
			local c = offset[1] + 1
			local r = offset[2] + 1
			if previewFrames[r] and previewFrames[r][c] then
				previewFrames[r][c].BackgroundTransparency = 0
				previewFrames[r][c].BackgroundColor3 = color
			end
		end
	end

	scoreValue.Text = tostring(data.score)
	levelValue.Text = tostring(data.level)
	linesValue.Text = tostring(data.lines)

	gameOverFrame.Visible = data.gameOver
	if data.gameOver then
		goScore.Text = "Score: " .. tostring(data.score)
	end

	if data.flash then
		flashFrame.BackgroundTransparency = 0.3
		local tween = TweenService:Create(
			flashFrame,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad),
			{ BackgroundTransparency = 1 }
		)
		tween:Play()
	end
end

stateEvent.OnClientEvent:Connect(updateDisplay)

local function fireInput(action)
	inputEvent:FireServer(action)
end

local softDropHeld = false

local function handleAction(actionName, inputState, _inputObject)
	if inputState == Enum.UserInputState.Begin then
		if actionName == "move_left" then
			fireInput("left")
		elseif actionName == "move_right" then
			fireInput("right")
		elseif actionName == "rotate" then
			fireInput("rotate")
		elseif actionName == "hard_drop" then
			fireInput("harddrop")
		elseif actionName == "soft_drop" then
			if not softDropHeld then
				softDropHeld = true
				task.spawn(function()
					while softDropHeld do
						fireInput("down")
						task.wait(0.05)
					end
				end)
			end
		elseif actionName == "restart" then
			fireInput("restart")
		end
	elseif inputState == Enum.UserInputState.End then
		if actionName == "soft_drop" then
			softDropHeld = false
		end
	end
	return Enum.ContextActionResult.Sink
end

local PRIORITY = Enum.ContextActionPriority.High.Value + 1

ContextActionService:BindActionAtPriority("move_left", handleAction, false, PRIORITY, Enum.KeyCode.Left)
ContextActionService:BindActionAtPriority("move_right", handleAction, false, PRIORITY, Enum.KeyCode.Right)
ContextActionService:BindActionAtPriority("soft_drop", handleAction, false, PRIORITY, Enum.KeyCode.Down)
ContextActionService:BindActionAtPriority("rotate", handleAction, false, PRIORITY, Enum.KeyCode.Up, Enum.KeyCode.X)
ContextActionService:BindActionAtPriority("hard_drop", handleAction, false, PRIORITY, Enum.KeyCode.Space)
ContextActionService:BindActionAtPriority("restart", handleAction, false, PRIORITY, Enum.KeyCode.R)

restartButton.Activated:Connect(function()
	fireInput("restart")
end)

-- Touch controls ------------------------------------------------------------
-- On touch devices, on-screen buttons send the same intents as the keyboard,
-- and the board is scaled to fit between/above them.

local isTouch = UserInputService.TouchEnabled

local MOVE_REPEAT_DELAY = 0.18
local MOVE_REPEAT_RATE = 0.06
local SOFT_DROP_RATE = 0.05

local controlsGui = Instance.new("ScreenGui")
controlsGui.Name = "BlockDropTouchControls"
controlsGui.ResetOnSpawn = false
controlsGui.IgnoreGuiInset = true
controlsGui.Enabled = isTouch
controlsGui.Parent = player.PlayerGui

local leftPad = Instance.new("Frame")
leftPad.Name = "LeftPad"
leftPad.AnchorPoint = Vector2.new(0, 1)
leftPad.BackgroundTransparency = 1
leftPad.Parent = controlsGui

local rightPad = Instance.new("Frame")
rightPad.Name = "RightPad"
rightPad.AnchorPoint = Vector2.new(1, 1)
rightPad.BackgroundTransparency = 1
rightPad.Parent = controlsGui

local touchButtons = {}

-- repeatDelay = nil: fire once per press. Otherwise fire on press, then every
-- repeatRate seconds after repeatDelay while the finger stays down.
local function makeTouchButton(name, parent, text, subText, color, action, repeatDelay, repeatRate)
	local button = Instance.new("TextButton")
	button.Name = name
	button.BackgroundColor3 = Color3.fromRGB(16, 14, 30)
	button.BackgroundTransparency = 0.15
	button.AutoButtonColor = false
	button.Text = ""
	button.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local label = Instance.new("TextLabel")
	label.Name = "Icon"
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, subText and 0.7 or 1, 0)
	label.Text = text
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Parent = button

	local labelPad = Instance.new("UIPadding")
	labelPad.PaddingTop = UDim.new(0.15, 0)
	labelPad.PaddingBottom = UDim.new(subText and 0 or 0.15, 0)
	labelPad.Parent = label

	if subText then
		local sub = Instance.new("TextLabel")
		sub.Name = "Caption"
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.new(0, 0, 0.66, 0)
		sub.Size = UDim2.new(1, 0, 0.22, 0)
		sub.Text = subText
		sub.Font = Enum.Font.GothamBold
		sub.TextScaled = true
		sub.TextColor3 = Color3.fromRGB(170, 160, 210)
		sub.Parent = button
	end

	local activeInput = nil
	local holdId = 0

	local function release(input)
		if activeInput ~= input then
			return
		end
		activeInput = nil
		holdId = holdId + 1
		button.BackgroundColor3 = Color3.fromRGB(16, 14, 30)
	end

	button.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if activeInput then
			return
		end
		activeInput = input
		holdId = holdId + 1
		local myId = holdId
		button.BackgroundColor3 = color:Lerp(Color3.fromRGB(16, 14, 30), 0.55)
		fireInput(action)
		if repeatDelay then
			task.spawn(function()
				task.wait(repeatDelay)
				while holdId == myId do
					fireInput(action)
					task.wait(repeatRate)
				end
			end)
		end
	end)

	-- The finger may slide off the button before lifting, so also listen globally.
	button.InputEnded:Connect(release)
	UserInputService.InputEnded:Connect(release)

	table.insert(touchButtons, button)
	return button
end

local LEFT_ARROW = "\xE2\x86\x90"
local RIGHT_ARROW = "\xE2\x86\x92"
local DOWN_ARROW = "\xE2\x86\x93"
local ROTATE_ARROW = "\xE2\x86\xBB"

local btnLeft =
	makeTouchButton("Left", leftPad, LEFT_ARROW, nil, COLORS[6], "left", MOVE_REPEAT_DELAY, MOVE_REPEAT_RATE)
local btnRight =
	makeTouchButton("Right", leftPad, RIGHT_ARROW, nil, COLORS[6], "right", MOVE_REPEAT_DELAY, MOVE_REPEAT_RATE)
local btnSoft = makeTouchButton("SoftDrop", leftPad, DOWN_ARROW, nil, COLORS[4], "down", SOFT_DROP_RATE, SOFT_DROP_RATE)
local btnRotate = makeTouchButton("Rotate", rightPad, ROTATE_ARROW, "ROTATE", COLORS[3], "rotate")
local btnHard = makeTouchButton("HardDrop", rightPad, DOWN_ARROW .. DOWN_ARROW, "DROP", COLORS[5], "harddrop")

local rootScale = Instance.new("UIScale")
rootScale.Parent = root

local MARGIN = 12
local BTN_GAP = 10

local function layout()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local vp = camera.ViewportSize
	local topInset = GuiService:GetGuiInset().Y

	if not isTouch then
		-- PC: keep the original size, but shrink if the window is too small.
		local s = math.min(1, (vp.X - MARGIN * 2) / ROOT_W, (vp.Y - topInset - MARGIN * 2) / ROOT_H)
		rootScale.Scale = math.max(s, 0.3)
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.new(0.5, 0, 0.5, topInset / 2)
		return
	end

	local b = math.clamp(math.floor(math.min(vp.X, vp.Y) * 0.17), 52, 96)
	local padSize = b * 2 + BTN_GAP

	-- Left pad: [←][→] on top, [↓] centered below. Right pad: [ROTATE] top-right,
	-- [DROP] bottom-left, so the thumb rolls between them.
	for _, button in ipairs(touchButtons) do
		button.Size = UDim2.new(0, b, 0, b)
	end
	btnLeft.Position = UDim2.new(0, 0, 0, 0)
	btnRight.Position = UDim2.new(0, b + BTN_GAP, 0, 0)
	btnSoft.Position = UDim2.new(0, (padSize - b) / 2, 0, b + BTN_GAP)
	btnRotate.Position = UDim2.new(0, b + BTN_GAP, 0, 0)
	btnHard.Position = UDim2.new(0, 0, 0, b + BTN_GAP)

	leftPad.Size = UDim2.new(0, padSize, 0, padSize)
	rightPad.Size = UDim2.new(0, padSize, 0, padSize)
	leftPad.Position = UDim2.new(0, MARGIN, 1, -MARGIN)
	rightPad.Position = UDim2.new(1, -MARGIN, 1, -MARGIN)

	local availW, availH
	if vp.X >= vp.Y then
		-- Landscape: board in the middle, pads on both sides.
		availW = vp.X - (padSize + MARGIN * 2) * 2
		availH = vp.Y - topInset - MARGIN * 2
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.new(0.5, 0, 0.5, topInset / 2)
	else
		-- Portrait: board on top, pads along the bottom.
		availW = vp.X - MARGIN * 2
		availH = vp.Y - topInset - padSize - MARGIN * 3
		root.AnchorPoint = Vector2.new(0.5, 0)
		root.Position = UDim2.new(0.5, 0, 0, topInset + MARGIN)
	end
	rootScale.Scale = math.clamp(math.min(availW / ROOT_W, availH / ROOT_H), 0.3, 1.25)
end

if isTouch then
	hint.Text = "Use the buttons\nto play!"
	goHint.Text = "Tap RESTART to play again"
	-- The thumbstick/jump button aren't needed and would overlap our pads.
	pcall(function()
		GuiService.TouchControlsEnabled = false
	end)
end

local function watchCamera()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
	layout()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

local function disableJump(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
end

if player.Character then
	disableJump(player.Character)
end
player.CharacterAdded:Connect(disableJump)
