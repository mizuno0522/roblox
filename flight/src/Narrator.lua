-- StarterPlayerScripts/Narrator.lua
-- 【🔊 音声読み上げ（ナレーター）】
-- Roblox公式の音声合成（AudioTextToSpeech）を使って、解説文や現地のあいさつを声で読み上げます。
-- 他のスクリプトからは _G.HeritageNarrator.Speak(...) / Stop() で使います。
--
-- ・1回に読み上げられるのは300文字までなので、文の切れ目で短く区切って順番に読む
-- ・読み上げの成功・失敗は "[TTSLOG]" 付きでログに出す（うまく声が出ない時の調査用）

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JAPANESE_VOICE = "702" -- 日本語・女性の声
local MAX_CHUNK_CHARS = 90   -- 1回に読ませる最大文字数（上限300に対して余裕を持たせる）
local DEBUG_LOG = true

local function log(...)
	if DEBUG_LOG then
		print("[TTSLOG]", ...)
	end
end

-- 音声合成 → スピーカー出力 の配線を作る
local ttsOk, tts = pcall(function()
	local folder = Instance.new("Folder")
	folder.Name = "HeritageNarrator"
	folder.Parent = SoundService

	local speech = Instance.new("AudioTextToSpeech")
	speech.Name = "Speech"
	speech.AutoLocalize = false -- 文章は最初から読ませたい言葉で書いてあるので、自動翻訳はしない
	speech.Volume = 1.5
	speech.Parent = folder

	local output = Instance.new("AudioDeviceOutput")
	output.Parent = folder

	local wire = Instance.new("Wire")
	wire.SourceInstance = speech
	wire.TargetInstance = output
	wire.Parent = folder

	return speech
end)
if not ttsOk then
	log("SETUP_FAILED", tostring(tts))
	tts = nil
end

-- 文章を「。！？」と改行の切れ目で、MAX_CHUNK_CHARS文字以内のかたまりに分ける
local function splitIntoChunks(text)
	local sentences = {}
	local current = {}
	for _, codepoint in utf8.codes(text) do
		local ch = utf8.char(codepoint)
		if ch == "\n" then
			if #current > 0 then
				table.insert(sentences, current)
				current = {}
			end
		else
			table.insert(current, ch)
			if ch == "。" or ch == "！" or ch == "？" or ch == "!" or ch == "?" then
				table.insert(sentences, current)
				current = {}
			end
		end
	end
	if #current > 0 then
		table.insert(sentences, current)
	end

	local chunks = {}
	local buffer = {}
	local function flush()
		if #buffer > 0 then
			table.insert(chunks, table.concat(buffer))
			buffer = {}
		end
	end
	for _, sentence in ipairs(sentences) do
		if #buffer + #sentence > MAX_CHUNK_CHARS then
			flush()
		end
		-- 1文だけで上限をこえる場合は、文字数で強制的に区切る
		for _, ch in ipairs(sentence) do
			if #buffer >= MAX_CHUNK_CHARS then
				flush()
			end
			table.insert(buffer, ch)
		end
	end
	flush()
	return chunks
end

local Narrator = {}
local generation = 0 -- Speak/Stopのたびに増やし、古い読み上げを途中で止める目印にする
Narrator.IsSpeaking = false

function Narrator.Stop()
	generation = generation + 1
	Narrator.IsSpeaking = false
	if tts then
		pcall(function() tts:Pause() end)
	end
end

-- text: 読み上げる文章（文字列、または文字列の配列）
-- voiceId: 声の番号（省略すると日本語の女性の声）
-- onFinished: 最後まで読み終わった時、または止められた時に呼ばれる
function Narrator.Speak(text, voiceId, onFinished)
	Narrator.Stop()
	if not tts then
		if onFinished then onFinished(false) end
		return
	end

	local myGeneration = generation
	local parts = (type(text) == "table") and text or { text }
	local chunks = {}
	for _, part in ipairs(parts) do
		for _, chunk in ipairs(splitIntoChunks(part)) do
			table.insert(chunks, chunk)
		end
	end

	Narrator.IsSpeaking = true
	task.spawn(function()
		local completed = true
		for index, chunk in ipairs(chunks) do
			if generation ~= myGeneration then completed = false break end

			local ok, status = pcall(function()
				tts.VoiceId = voiceId or JAPANESE_VOICE
				tts.Text = chunk
				tts.TimePosition = 0
				return tts:LoadAsync()
			end)
			if generation ~= myGeneration then completed = false break end

			if ok and status == Enum.AssetFetchStatus.Success then
				local length = tts.TimeLength
				log("PLAY", index .. "/" .. #chunks, "chars=" .. utf8.len(chunk), "seconds=" .. string.format("%.1f", length))
				tts:Play()
				-- 読み終わるまで待つ（止められたらすぐ抜ける）
				local waited = 0
				while generation == myGeneration and waited < length + 1 and (tts.IsPlaying or waited < 0.3) do
					waited = waited + task.wait(0.1)
				end
			else
				log("LOAD_FAILED", index .. "/" .. #chunks, "ok=" .. tostring(ok), "status=" .. tostring(status))
				-- 回数制限などで失敗した時は、少し待ってから次へ進む
				task.wait(2)
			end
		end

		if generation == myGeneration then
			Narrator.IsSpeaking = false
		else
			completed = false
		end
		if onFinished then onFinished(completed) end
	end)
end

_G.HeritageNarrator = Narrator

-- 現地の人（NPC）に近づいた時、その土地の言葉のあいさつを声で聞かせる
local greetEvent = ReplicatedStorage:WaitForChild("VillagerGreetEvent", 10)
if greetEvent then
	greetEvent.OnClientEvent:Connect(function(spokenText, voiceId)
		-- 解説の読み上げ中は、じゃましない
		if Narrator.IsSpeaking then return end
		Narrator.Speak(spokenText, voiceId)
	end)
end
