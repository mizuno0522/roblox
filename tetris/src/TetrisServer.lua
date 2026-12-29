-- TetrisServer.lua
-- Authoritative server-side Tetris logic. Owns board state, collision,
-- line clears and scoring for every player; clients only send intents
-- and receive a flattened grid to render.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local inputEvent = ReplicatedStorage:WaitForChild("BlockDropInput")
local stateEvent = ReplicatedStorage:WaitForChild("BlockDropState")

local BOARD_W = 10
local BOARD_H = 20

-- Each shape entry is a list of {x, y} offsets inside a 4x4 box, one list per
-- rotation state (0..3, stored at indices 1..4).
local SHAPES = {
	I = {
		{ { 0, 1 }, { 1, 1 }, { 2, 1 }, { 3, 1 } },
		{ { 2, 0 }, { 2, 1 }, { 2, 2 }, { 2, 3 } },
		{ { 0, 2 }, { 1, 2 }, { 2, 2 }, { 3, 2 } },
		{ { 1, 0 }, { 1, 1 }, { 1, 2 }, { 1, 3 } },
	},
	O = {
		{ { 1, 1 }, { 2, 1 }, { 1, 2 }, { 2, 2 } },
		{ { 1, 1 }, { 2, 1 }, { 1, 2 }, { 2, 2 } },
		{ { 1, 1 }, { 2, 1 }, { 1, 2 }, { 2, 2 } },
		{ { 1, 1 }, { 2, 1 }, { 1, 2 }, { 2, 2 } },
	},
	T = {
		{ { 1, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
		{ { 1, 0 }, { 1, 1 }, { 2, 1 }, { 1, 2 } },
		{ { 0, 1 }, { 1, 1 }, { 2, 1 }, { 1, 2 } },
		{ { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, 2 } },
	},
	S = {
		{ { 1, 0 }, { 2, 0 }, { 0, 1 }, { 1, 1 } },
		{ { 1, 0 }, { 1, 1 }, { 2, 1 }, { 2, 2 } },
		{ { 1, 1 }, { 2, 1 }, { 0, 2 }, { 1, 2 } },
		{ { 0, 0 }, { 0, 1 }, { 1, 1 }, { 1, 2 } },
	},
	Z = {
		{ { 0, 0 }, { 1, 0 }, { 1, 1 }, { 2, 1 } },
		{ { 2, 0 }, { 1, 1 }, { 2, 1 }, { 1, 2 } },
		{ { 0, 1 }, { 1, 1 }, { 1, 2 }, { 2, 2 } },
		{ { 1, 0 }, { 0, 1 }, { 1, 1 }, { 0, 2 } },
	},
	J = {
		{ { 0, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
		{ { 1, 0 }, { 2, 0 }, { 1, 1 }, { 1, 2 } },
		{ { 0, 1 }, { 1, 1 }, { 2, 1 }, { 2, 2 } },
		{ { 1, 0 }, { 1, 1 }, { 0, 2 }, { 1, 2 } },
	},
	L = {
		{ { 2, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
		{ { 1, 0 }, { 1, 1 }, { 1, 2 }, { 2, 2 } },
		{ { 0, 1 }, { 1, 1 }, { 2, 1 }, { 0, 2 } },
		{ { 0, 0 }, { 1, 0 }, { 1, 1 }, { 1, 2 } },
	},
}

local PIECE_TYPES = { "I", "O", "T", "S", "Z", "J", "L" }
local COLOR_INDEX = { I = 1, O = 2, T = 3, S = 4, Z = 5, J = 6, L = 7 }

-- Simple kick offsets {dx, dy} tried in order after a rotation attempt.
local KICKS = {
	{ 0, 0 },
	{ -1, 0 },
	{ 1, 0 },
	{ 0, -1 },
	{ -2, 0 },
	{ 2, 0 },
	{ 0, -2 },
}

local SCORE_TABLE = { 0, 100, 300, 500, 800 }

local sessions = {}

local function newBag()
	local bag = {}
	for _, pieceType in ipairs(PIECE_TYPES) do
		table.insert(bag, pieceType)
	end
	for i = #bag, 2, -1 do
		local j = math.random(i)
		bag[i], bag[j] = bag[j], bag[i]
	end
	return bag
end

local function drawPiece(session)
	if #session.bag == 0 then
		session.bag = newBag()
	end
	return table.remove(session.bag)
end

local function newBoard()
	local board = {}
	for r = 1, BOARD_H do
		local row = {}
		for c = 1, BOARD_W do
			row[c] = 0
		end
		board[r] = row
	end
	return board
end

local function dropIntervalForLevel(level)
	local interval = 1.0 - (level - 1) * 0.08
	if interval < 0.12 then
		interval = 0.12
	end
	return interval
end

-- Returns a list of {row, col} board cells (0-indexed) occupied by the given
-- piece type/rotation/position.
local function cellsFor(pieceType, state, row, col)
	local cells = {}
	for _, offset in ipairs(SHAPES[pieceType][state + 1]) do
		table.insert(cells, { row = row + offset[2], col = col + offset[1] })
	end
	return cells
end

local function isValid(session, pieceType, state, row, col)
	local cells = cellsFor(pieceType, state, row, col)
	for _, cell in ipairs(cells) do
		if cell.col < 0 or cell.col >= BOARD_W then
			return false
		end
		if cell.row >= BOARD_H then
			return false
		end
		if cell.row >= 0 then
			if session.board[cell.row + 1][cell.col + 1] ~= 0 then
				return false
			end
		end
	end
	return true
end

local function spawnPiece(session)
	session.pieceType = session.nextType
	session.nextType = drawPiece(session)
	session.state = 0
	session.row = -1
	session.col = 3
	if not isValid(session, session.pieceType, session.state, session.row, session.col) then
		session.gameOver = true
	end
end

-- Locks the active piece into the board, clears any full lines, and returns
-- how many lines were cleared.
local function lockPiece(session)
	local cells = cellsFor(session.pieceType, session.state, session.row, session.col)
	for _, cell in ipairs(cells) do
		if cell.row >= 0 and cell.row < BOARD_H then
			session.board[cell.row + 1][cell.col + 1] = COLOR_INDEX[session.pieceType]
		end
	end

	local clearedCount = 0
	local r = BOARD_H
	while r >= 1 do
		local full = true
		for c = 1, BOARD_W do
			if session.board[r][c] == 0 then
				full = false
			end
		end
		if full then
			clearedCount = clearedCount + 1
			table.remove(session.board, r)
			local emptyRow = {}
			for c = 1, BOARD_W do
				emptyRow[c] = 0
			end
			table.insert(session.board, 1, emptyRow)
		else
			r = r - 1
		end
	end
	return clearedCount
end

local function tryMove(session, dCol)
	local newCol = session.col + dCol
	if isValid(session, session.pieceType, session.state, session.row, newCol) then
		session.col = newCol
		return true
	end
	return false
end

local function tryRotate(session)
	local newState = (session.state + 1) % 4
	for _, kick in ipairs(KICKS) do
		local newCol = session.col + kick[1]
		local newRow = session.row + kick[2]
		if isValid(session, session.pieceType, newState, newRow, newCol) then
			session.state = newState
			session.col = newCol
			session.row = newRow
			return true
		end
	end
	return false
end

local function lockAndContinue(session)
	local cleared = lockPiece(session)
	session.flash = cleared > 0
	if cleared > 0 then
		session.lines = session.lines + cleared
		local points = SCORE_TABLE[cleared + 1] or 800
		session.score = session.score + points * session.level
		session.level = math.floor(session.lines / 10) + 1
	end
	spawnPiece(session)
end

local function softDrop(session)
	if isValid(session, session.pieceType, session.state, session.row + 1, session.col) then
		session.row = session.row + 1
		session.score = session.score + 1
	else
		lockAndContinue(session)
	end
end

local function hardDrop(session)
	local dropped = 0
	while isValid(session, session.pieceType, session.state, session.row + 1, session.col) do
		session.row = session.row + 1
		dropped = dropped + 1
	end
	session.score = session.score + dropped * 2
	lockAndContinue(session)
end

local function gravityTick(session)
	if isValid(session, session.pieceType, session.state, session.row + 1, session.col) then
		session.row = session.row + 1
	else
		lockAndContinue(session)
	end
end

local function buildGrid(session)
	local grid = {}
	for r = 1, BOARD_H do
		for c = 1, BOARD_W do
			grid[(r - 1) * BOARD_W + c] = session.board[r][c]
		end
	end
	if not session.gameOver then
		local cells = cellsFor(session.pieceType, session.state, session.row, session.col)
		for _, cell in ipairs(cells) do
			if cell.row >= 0 and cell.row < BOARD_H then
				local idx = cell.row * BOARD_W + cell.col + 1
				grid[idx] = COLOR_INDEX[session.pieceType]
			end
		end
	end
	return grid
end

local function sendState(session)
	local grid = buildGrid(session)
	stateEvent:FireClient(session.player, {
		grid = grid,
		nextType = session.nextType,
		score = session.score,
		level = session.level,
		lines = session.lines,
		gameOver = session.gameOver,
		flash = session.flash or false,
	})
	session.flash = false
end

local function startGameLoop(session)
	task.spawn(function()
		while session.active do
			task.wait(dropIntervalForLevel(session.level))
			if session.active and not session.gameOver then
				gravityTick(session)
				sendState(session)
			end
		end
	end)
end

local function resetSession(session)
	session.board = newBoard()
	session.bag = newBag()
	session.score = 0
	session.level = 1
	session.lines = 0
	session.gameOver = false
	session.flash = false
	session.nextType = drawPiece(session)
	spawnPiece(session)
end

local function createSession(player)
	local session = {
		player = player,
		board = newBoard(),
		bag = newBag(),
		score = 0,
		level = 1,
		lines = 0,
		gameOver = false,
		active = true,
		flash = false,
	}
	session.nextType = drawPiece(session)
	spawnPiece(session)
	sessions[player] = session
	sendState(session)
	startGameLoop(session)
end

Players.PlayerAdded:Connect(createSession)
for _, existingPlayer in ipairs(Players:GetPlayers()) do
	createSession(existingPlayer)
end

Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if session then
		session.active = false
		sessions[player] = nil
	end
end)

inputEvent.OnServerEvent:Connect(function(player, action)
	local session = sessions[player]
	if not session then
		return
	end

	if action == "restart" then
		if session.gameOver then
			resetSession(session)
			sendState(session)
		end
		return
	end

	if session.gameOver then
		return
	end

	if action == "left" then
		if tryMove(session, -1) then
			sendState(session)
		end
	elseif action == "right" then
		if tryMove(session, 1) then
			sendState(session)
		end
	elseif action == "rotate" then
		if tryRotate(session) then
			sendState(session)
		end
	elseif action == "down" then
		softDrop(session)
		sendState(session)
	elseif action == "harddrop" then
		hardDrop(session)
		sendState(session)
	end
end)
