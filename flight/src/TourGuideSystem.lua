-- StarterPlayerScripts/TourGuideSystem.lua
-- 【✈️ 専属フライトガイド「キャプテン・ナビちゃん」のトリビア案内システム】
-- 世界遺産や観光地に近づくと、機内アナウンスのチャイムとともに
-- かわいいガイドが登場し、小学生が「へぇー！」と驚く面白いトリビアを教えてくれます！

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

-- 各地の超面白いトリビアデータ（小学生がワクワクする豆知識）
local TRIVIA_DATA = {
	["Fuji"] = {
		Title = "🗻 富士山のびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『みなさま、富士山が見えてまいりました！\n実は富士山の山頂（8合目から上）は、静岡県でも山梨県でもなく、神社の土地なんだよ！住所がどちらの県にも属していない特別な場所なんだ！』",
		Quiz = {
			Question = "富士山の山頂の石は、冬と夏で重さが変わる？",
			Answers = {"変わる", "変わらない"},
			Correct = 2,
		}
	},
	["Pyramids"] = {
		Title = "🔺 ピラミッドのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『古代エジプトのピラミッド上空です！\n使われている石は1個あたり約2.5トン！なんと軽自動車2台分もあるんだ！200万個以上の巨大な石を、クレーンもない4500年前にどうやって積み上げたのか、今も世界の謎なんだよ！』",
	},
	["Eiffel"] = {
		Title = "🗼 エッフェル塔のびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『花の都パリのエッフェル塔です！\nエッフェル塔は全部鉄でできているから、夏の暑い日には太陽の熱で鉄が伸びて、冬よりも【約15cmも背が高くなる】んだよ！タワーも背伸びするんだね！』",
	},
	["MachuPicchu"] = {
		Title = "🦙 マチュピチュのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『標高2400mの天空都市マチュピチュです！\nこの遺跡の石垣は、セメントなどの接着剤を一切使っていないのに、カミソリの刃1枚すら隙間に入らないほど精密に削ってピッタリ重ねられているんだ！』",
	},
	["StatueOfLiberty"] = {
		Title = "🗽 自由の女神のびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『ニューヨークの自由の女神です！\n今はキレイな緑色をしているけど、建てられた時はピカピカの十円玉と同じ【赤銅色】だったんだよ！何十年も雨風にさらされてサビたことで、今のエメラルドグリーンになったんだ！』",
	},
	["Parthenon"] = {
		Title = "🏛️ パルテノン神殿のびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『古代ギリシャのパルテノン神殿です！\n神殿の柱は真っ直ぐに見えるけど、実は中央が少し太く膨らんでいて、少し内側に傾いているんだ！人間の目の錯覚を計算して、美しく見えるように作られているんだよ！』",
	},
	["GreatWall"] = {
		Title = "🧱 万里の長城のびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『中国の万里の長城です！\n長さはなんと2万キロメートル以上！日本列島をスッポリ往復できる長さだよ！石と石をくっつける接着剤には、なんと【もち米】が混ぜられていたんだ！昔の人の大発明だね！』",
	},
	["GreatBarrierReef"] = {
		Title = "🐠 グレートバリアリーフのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『世界最大のサンゴ礁です！\n日本列島とほぼ同じ大きさがあって、なんと【宇宙からでもハッキリ青く見える】んだ！無数のウミガメやカラフルな熱帯魚たちが暮らす、地球の宝物だよ！』",
	},
	["Himeji"] = {
		Title = "🏯 姫路城のびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『白鷺城とよばれる姫路城です！\n明治時代、このお城は売りに出されて、たった【23円50銭】で買われたことがあるんだ！でも、こわすのにお金がかかりすぎるので、そのまま残されたんだよ。おかげで今も見られるんだね！』",
	},
	["Colosseum"] = {
		Title = "🏟️ コロッセオのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『古代ローマのコロッセオです！\n5万人も入るのに、出入口が【80か所】もあって、全員が15分ほどで外に出られたと言われているよ！今のサッカースタジアムは、2000年前のこの建物をお手本にしているんだ！』",
	},
	["Kilimanjaro"] = {
		Title = "🏔️ キリマンジャロのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『アフリカでいちばん高い山、キリマンジャロです！\n赤道のすぐ近くなのに、山頂には氷があるんだ！ふもとから登ると、熱帯の森から氷の世界まで、【地球を赤道から北極まで旅する】のと同じくらい景色が変わるよ！』",
	},
	["TajMahal"] = {
		Title = "🕌 タージ・マハルのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『インドのタージ・マハルです！\nまわりに立つ4本の塔は、実はわざと【少し外側にかたむけて】建ててあるんだ！地震でたおれても、まん中の大切なお墓に当たらないようにするための、400年前の人の知恵だよ！』",
	},
	["AngkorWat"] = {
		Title = "🛕 アンコール・ワットのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『カンボジアのアンコール・ワットです！\n春分の日と秋分の日には、まん中の塔の【ちょうど真上から朝日がのぼる】ように作られているんだ！約400年前には、日本のおさむらいもお参りに来て、柱に文字を書き残しているよ！』",
	},
	["GrandCanyon"] = {
		Title = "🏜️ グランドキャニオンのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『アメリカのグランドキャニオンです！\nがけのいちばん下の岩は、なんと【約18億年前】のもの！恐竜よりもずっとずっと古いんだ。谷を下りるのは、地球の歴史をさかのぼるタイムトラベルなんだよ！』",
	},
	["Moai"] = {
		Title = "🗿 モアイ像のびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『太平洋のまん中、ラパ・ヌイ島のモアイです！\n島には【モアイは自分で歩いた】という言い伝えがあるんだ。3本のロープで左右にゆらすと、本当にトコトコ歩くように動かせることが実験でわかったよ！』",
	},
	["Stonehenge"] = {
		Title = "🪨 ストーンヘンジのびっくりトリビア！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『イギリスのストーンヘンジです！\nまん中にある石は、【約750キロ】もはなれたスコットランドから運ばれたことが最近わかったんだ！車輪もない4500年前に、東京から広島くらいの距離を運んだんだよ！』",
	},
}

-- 地理の仕組みトリビアデータ（山・川・火山・島・街）
local GEOGRAPHY_DATA = {
	["MountainRange"] = {
		Title = "🏔️ 山脈のびっくり地理授業！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『ギザギザの山脈が見えてきたよ！\n山脈は、地球の表面をおおう巨大な「プレート」という岩の板が、ぶつかり合って盛り上がってできるんだ！今でもほんの少しずつ、山は高くなり続けているんだよ！』",
	},
	["Volcano"] = {
		Title = "🌋 火山のびっくり地理授業！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『煙を上げる火山が見えてきたよ！\n火山は、地球の内側のドロドロに溶けた岩「マグマ」が地表に噴き出してできるんだ！噴火で流れ出た溶岩が冷えて固まると、新しい大地になることもあるんだよ！』",
	},
	["IslandChain"] = {
		Title = "🏝️ 島のびっくり地理授業！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『海にぽつぽつ浮かぶ島々が見えてきたよ！\n島は海に囲まれた陸地のことで、できかたはいろいろ！海底火山が噴火して顔を出したり、山の一部が海に沈み残ったりしてできるんだ！』",
	},
	["River"] = {
		Title = "🌊 川のびっくり地理授業！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『山から海へ流れる川が見えてきたよ！\n川は高い山に降った雨や雪がとけた水が、低い海に向かって流れていく道なんだ！川が運んだ土や砂が積もって、平らで肥えた「平野」ができるんだよ！』",
	},
	["City"] = {
		Title = "🏙️ 街のびっくり地理授業！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『高いビルが並ぶ街が見えてきたよ！\n街は、船で物を運びやすい海ぞいや、平らで建物を建てやすい場所にできることが多いんだ！交通の便が良い場所には、どんどん人や建物が集まってくるんだよ！』",
	},
	["Waterfall"] = {
		Title = "💦 滝のびっくり地理授業！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『ゴウゴウと流れ落ちる滝が見えてきたよ！\n滝は、川底にかたい岩とやわらかい岩が混ざっていて、やわらかい岩だけが水に削られてできる段差なんだ！世界一大きいイグアスの滝は、幅がなんと4kmもあるんだよ！』",
	},
	["Glacier"] = {
		Title = "🧊 氷河のびっくり地理授業！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『真っ白な氷河が見えてきたよ！\n氷河は、何年も積もった雪がぎゅうぎゅうに押し固められた、巨大な「氷の川」なんだ！ゆっくり、ゆっくり、1年にほんの数十メートルずつ山を下っていくんだよ！』",
	},
	["Coast"] = {
		Title = "🏖️ 海岸のびっくり地理授業！",
		GuideName = "キャプテン・ナビちゃん ✈️",
		TriviaText = "ピンポーン♪『波が打ちよせる海岸が見えてきたよ！\n海岸の砂は、遠くの山から川に運ばれてきた小さな岩のつぶなんだ！波に何度も何度も洗われて、どんどん丸くて小さな「砂」になっていくんだよ！』",
	},
}

-- チャイム音
local chimeSound = Instance.new("Sound")
chimeSound.SoundId = "rbxassetid://9069609200"
chimeSound.Volume = 0.9
chimeSound.Parent = player:WaitForChild("PlayerGui")

local guideGui = nil
local dialogFrame = nil
local guideText = nil
local guideTitle = nil
local isShowing = false
local announcedSites = {}

-- ガイドUIの作成
local function createGuideUi()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "TourGuideGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = player:WaitForChild("PlayerGui")

	dialogFrame = Instance.new("Frame")
	dialogFrame.Name = "GuideDialog"
	dialogFrame.Size = UDim2.new(0, 460, 0, 130)
	dialogFrame.Position = UDim2.new(0.5, -230, 0.72, 0)
	dialogFrame.BackgroundColor3 = Color3.fromRGB(20, 26, 42)
	dialogFrame.BackgroundTransparency = 0.15
	dialogFrame.BorderSizePixel = 0
	dialogFrame.Visible = false
	dialogFrame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = dialogFrame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(80, 180, 255)
	stroke.Thickness = 3
	stroke.Parent = dialogFrame

	-- ガイドの顔アイコン
	local avatar = Instance.new("TextLabel")
	avatar.Size = UDim2.new(0, 60, 0, 60)
	avatar.Position = UDim2.new(0, 12, 0, 15)
	avatar.BackgroundColor3 = Color3.fromRGB(40, 120, 220)
	avatar.Font = Enum.Font.FredokaOne
	avatar.TextSize = 36
	avatar.Text = "👩‍✈️"
	avatar.Parent = dialogFrame

	local aCorner = Instance.new("UICorner")
	aCorner.CornerRadius = UDim.new(0, 30)
	aCorner.Parent = avatar

	-- タイトル
	guideTitle = Instance.new("TextLabel")
	guideTitle.Size = UDim2.new(1, -90, 0, 28)
	guideTitle.Position = UDim2.new(0, 80, 0, 10)
	guideTitle.BackgroundTransparency = 1
	guideTitle.Font = Enum.Font.FredokaOne
	guideTitle.TextColor3 = Color3.fromRGB(255, 220, 80)
	guideTitle.TextSize = 16
	guideTitle.TextXAlignment = Enum.TextXAlignment.Left
	guideTitle.Text = "✈️ キャプテン・ナビちゃん"
	guideTitle.Parent = dialogFrame

	-- 本文
	guideText = Instance.new("TextLabel")
	guideText.Size = UDim2.new(1, -90, 0, 80)
	guideText.Position = UDim2.new(0, 80, 0, 38)
	guideText.BackgroundTransparency = 1
	guideText.Font = Enum.Font.SourceSansBold
	guideText.TextColor3 = Color3.fromRGB(240, 245, 255)
	guideText.TextSize = 15
	guideText.TextWrapped = true
	guideText.TextXAlignment = Enum.TextXAlignment.Left
	guideText.TextYAlignment = Enum.TextYAlignment.Top
	guideText.Text = ""
	guideText.Parent = dialogFrame

	-- 閉じるボタン
	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 26, 0, 26)
	closeBtn.Position = UDim2.new(1, -34, 0, 8)
	closeBtn.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
	closeBtn.Font = Enum.Font.FredokaOne
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.TextSize = 14
	closeBtn.Text = "✕"
	closeBtn.Parent = dialogFrame

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 13)
	cCorner.Parent = closeBtn

	closeBtn.MouseButton1Click:Connect(function()
		dialogFrame.Visible = false
		isShowing = false
		if _G.HeritageNarrator then
			_G.HeritageNarrator.Stop()
		end
	end)

	guideGui = screenGui
end

createGuideUi()

-- タイプライター風テキスト送り関数
local function typewriteText(fullText)
	guideText.Text = ""
	for i = 1, #fullText do
		guideText.Text = string.sub(fullText, 1, i)
		task.wait(0.015) -- カタカタと文字が出る速度
	end
end

-- トリビアの案内を実行（世界遺産トリビア／地理トリビアの両方に対応）
local function announceTrivia(siteId)
	local data = TRIVIA_DATA[siteId] or GEOGRAPHY_DATA[siteId]
	if not data then return end
	if isShowing then return end
	isShowing = true

	chimeSound:Play()
	guideTitle.Text = "👩‍✈️ " .. data.GuideName .. " : " .. data.Title
	dialogFrame.Visible = true

	-- ポンッと弾むUIアニメーション
	dialogFrame.Size = UDim2.new(0, 480, 0, 140)
	TweenService:Create(dialogFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 460, 0, 130)
	}):Play()

	local function closeDialog()
		if dialogFrame and dialogFrame.Visible then
			dialogFrame.Visible = false
			isShowing = false
		end
	end

	-- ガイドの声で読み上げる（読み上げにいらない記号は取りのぞく）
	local narrator = _G.HeritageNarrator
	local speaking = false
	if narrator then
		local spoken = data.TriviaText
		for _, symbol in ipairs({"ピンポーン♪", "『", "』", "【", "】"}) do
			spoken = string.gsub(spoken, symbol, "")
		end
		speaking = true
		narrator.Speak(spoken, nil, function(completed)
			speaking = false
			-- 最後まで読み終わったら、少し余韻を残して閉じる
			if completed then
				task.delay(2, closeDialog)
			end
		end)
	end

	-- 文字をカタカタ表示
	typewriteText(data.TriviaText)

	-- 読み上げが無い時は12秒後、ある時も長くて60秒後には自動で閉じる
	task.delay(12, function()
		if not speaking then closeDialog() end
	end)
	task.delay(60, closeDialog)
end

-- サーバー（WorldHeritageSite）からスタンプが押された時に自動でトリビア解説を開始
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local stampEvent = ReplicatedStorage:WaitForChild("HeritageStampEvent", 5)
if stampEvent then
	stampEvent.OnClientEvent:Connect(function(siteId)
		if not announcedSites[siteId] then
			announcedSites[siteId] = true
			task.wait(1.5) -- スタンプ演出の直後にガイドが喋り始める
			announceTrivia(siteId)
		end
	end)
end

-- 地理ランドマーク（山・川・火山・島・街）に到着した時も同じガイドが解説
local geoEvent = ReplicatedStorage:WaitForChild("GeographyFactEvent", 5)
if geoEvent then
	geoEvent.OnClientEvent:Connect(function(geoId)
		if not announcedSites[geoId] then
			announcedSites[geoId] = true
			task.wait(1)
			announceTrivia(geoId)
		end
	end)
end

-- 手動呼び出し用
_G.GuideAnnounceTrivia = function(siteId)
	announceTrivia(siteId)
end
