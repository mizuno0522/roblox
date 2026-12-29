-- StarterPlayerScripts/WorldHeritagePassport.lua
-- 【超本格！世界遺産スタンプラリー＆パスポートシステム】
-- ・本物の入国スタンプ風デザイン（日付・打刻アニメーション付き）
-- ・進捗バー（例: 3/16 個集めたよ！）
-- ・「くわしく読む」で、その地域の地理・歴史・文化・産業・食・生きものまで読める（音声読み上げ付き）
-- ・全制覇（コンプリート）で「世界遺産マスター」のお祝い表示

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

-- 地域まるごと図鑑（くわしい解説データ）
local Encyclopedia = require(ReplicatedStorage:WaitForChild("HeritageEncyclopedia"))

-- 世界遺産マスターデータ
local HERITAGE_SITES = {
	{
		Id = "Fuji",
		Name = "🗻 富士山（日本）",
		StampTitle = "MT. FUJI JAPAN",
		Category = "文化遺産",
		Trivia = "標高3,776mの日本一高い山！美しい独立峰として古くから芸術や信仰の象徴とされています。",
		Icon = "🗻",
		Language = "🗣️ 日本語",
		Currency = "💴 円（えん）",
		Industry = "🏭 自動車・電子機器づくり、🗻 登山・温泉の観光業",
		Culture = "🎎 着物・お寿司・お祭りなど、独自の伝統文化が今も息づく島国。",
		Wildlife = "🐦 ライチョウ（高山の固有種）、🐻 ツキノワグマ",
		Food = "🍜 ラーメン・寿司・天ぷら。出汁（だし）の繊細な味わいが特徴。",
		Hook = "📸 一度は見たい、四季折々に姿を変える絶景の山！",
		VideoSearch = "Mount Fuji 4K drone",
	},
	{
		Id = "Pyramids",
		Name = "🔺 ギーザのピラミッド（エジプト）",
		StampTitle = "GIZA PYRAMIDS",
		Category = "文化遺産",
		Trivia = "約4500年前に作られた古代王の墓！現代の建築技術でも再現が難しい驚異の巨石遺跡です。",
		Icon = "🔺",
		Language = "🗣️ アラビア語",
		Currency = "💰 エジプトポンド",
		Industry = "🌾 綿花づくり、🔺 観光・商業（土産物・ガイド業）",
		Culture = "🐫 古代エジプト文明の子孫。砂漠とナイル川に育まれた歴史の国。",
		Wildlife = "🐫 ヒトコブラクダ、🦊 フェネック（砂漠のキツネ）",
		Food = "🧆 コシャリ（米・パスタ・豆の炒め）、ファラフェル。スパイス豊かな料理。",
		Hook = "📸 4500年の時を超えて今も佇む、人類最大の謎！",
		VideoSearch = "Pyramids of Giza 4K",
	},
	{
		Id = "Eiffel",
		Name = "🗼 パリのセーヌ河岸（フランス）",
		StampTitle = "PARIS SEINE",
		Category = "文化遺産",
		Trivia = "歴史ある街並みとセーヌ川。エッフェル塔やルーブル美術館など数々の名所が並ぶ花の都です。",
		Icon = "🗼",
		Language = "🗣️ フランス語",
		Currency = "💶 ユーロ",
		Industry = "👗 ファッション・香水産業、🗼 観光・サービス業",
		Culture = "🥐 美食とアートの国。パンやチーズなど食文化が世界的に有名。",
		Wildlife = "🦢 セーヌ川のハクチョウ、🐿️ ヨーロッパアカリス",
		Food = "🥐 クロワッサン・エスカルゴ・チーズフォンデュ。バターの香る本格フレンチ。",
		Hook = "📸 夜はライトアップでロマンチックに輝く、花の都のシンボル！",
		VideoSearch = "Eiffel Tower Paris 4K drone",
	},
	{
		Id = "MachuPicchu",
		Name = "🦙 マチュピチュ（ペルー）",
		StampTitle = "MACHU PICCHU",
		Category = "複合遺産",
		Trivia = "標高約2,400mの天空に築かれたインカ帝国の都市！なぜ山頂に造られたかは今も大きな謎です。",
		Icon = "🦙",
		Language = "🗣️ スペイン語・ケチュア語",
		Currency = "💰 ソル",
		Industry = "⛏️ 鉱業・じゃがいも農業、🦙 遺跡観光業",
		Culture = "🪢 インカ帝国の末裔。アンデスの織物文化が今も伝わる。",
		Wildlife = "🦙 リャマ・アルパカ（毛皮と運搬に活躍）、メガネグマ",
		Food = "🌽 セビーチェ（魚介のレモン漬け）、じゃがいも料理。アンデスの恵みたっぷり。",
		Hook = "📸 雲の上に浮かぶ、幻の天空都市！",
		VideoSearch = "Machu Picchu 4K drone",
	},
	{
		Id = "Parthenon",
		Name = "🏛️ パルテノン神殿（ギリシャ）",
		StampTitle = "ACROPOLIS ATHENS",
		Category = "文化遺産",
		Trivia = "古代ギリシャ文明の栄華を伝える大理石の神殿！黄金比で作られた美しい柱が有名です。",
		Icon = "🏛️",
		Language = "🗣️ ギリシャ語",
		Currency = "💶 ユーロ",
		Industry = "🚢 海運業、🏛️ 観光・サービス業",
		Culture = "⚡ 古代ギリシャ神話とオリンピックの発祥地。",
		Wildlife = "🐢 ギリシャリクガメ、🦅 ヒゲワシ",
		Food = "🥙 ギロピタ、ムサカ、オリーブオイル。地中海の健康的な味わい。",
		Hook = "📸 2500年前の美の黄金比が今も輝く神殿！",
		VideoSearch = "Acropolis Parthenon 4K",
	},
	{
		Id = "GreatWall",
		Name = "🧱 万里の長城（中国）",
		StampTitle = "GREAT WALL",
		Category = "文化遺産",
		Trivia = "全長2万km以上にも及ぶ世界最大の建造物！山々の尾根に沿って延々と続いています。",
		Icon = "🧱",
		Language = "🗣️ 中国語",
		Currency = "💴 人民元",
		Industry = "🏭 工業・茶の生産、🧱 観光業",
		Culture = "🧧 漢字と茶文化、春節（旧正月）などの伝統行事が盛ん。",
		Wildlife = "🐼 ジャイアントパンダ（中国の固有種、笹を食べる）",
		Food = "🥟 餃子・北京ダック・飲茶。地域ごとに豊かな食文化。",
		Hook = "📸 月からも見えるという伝説の大建造物！",
		VideoSearch = "Great Wall of China 4K drone",
	},
	{
		Id = "StatueOfLiberty",
		Name = "🗽 自由の女神像（アメリカ）",
		StampTitle = "STATUE OF LIBERTY",
		Category = "文化遺産",
		Trivia = "自由と民主主義を象徴する巨像！フランスから友情の印として贈られた世界遺産です。",
		Icon = "🗽",
		Language = "🗣️ 英語",
		Currency = "💵 ドル",
		Industry = "💻 IT・映画産業、🗽 観光業・金融サービス業",
		Culture = "🗽 世界中から移民が集まる多民族国家。自由の精神を大切にする。",
		Wildlife = "🦅 ハクトウワシ（アメリカの国鳥）、🐊 アリゲーター",
		Food = "🍔 ハンバーガー・ベーグル・NYピザ。多民族の味が混ざり合う。",
		Hook = "📸 ニューヨークの港に立つ、自由の象徴！",
		VideoSearch = "Statue of Liberty New York 4K",
	},
	{
		Id = "GreatBarrierReef",
		Name = "🐠 グレートバリアリーフ（豪州）",
		StampTitle = "BARRIER REEF",
		Category = "自然遺産",
		Trivia = "宇宙からも見える地球最大のサンゴ礁！無数の海洋生物が命を育む生命の楽園です。",
		Icon = "🐠",
		Language = "🗣️ 英語",
		Currency = "💵 オーストラリアドル",
		Industry = "🦘 牧畜業、🐠 観光・サービス業（ダイビングツアーなど）",
		Culture = "🪃 アボリジニの伝統文化が今も息づく大陸。",
		Wildlife = "🐨 コアラ・🦘 カンガルー（有袋類の固有種）、🐢 ウミガメ",
		Food = "🦪 シーフード・ミートパイ。南半球の新鮮な海の幸。",
		Hook = "📸 宇宙からも見える、生命あふれる虹色の海！",
		VideoSearch = "Great Barrier Reef 4K drone",
	},
	{
		Id = "Himeji",
		Name = "🏯 姫路城（日本）",
		StampTitle = "HIMEJI CASTLE",
		Category = "文化遺産",
		Trivia = "400年以上前の姿をそのまま残す、日本でいちばん美しいと言われる木造の城。日本で最初の世界文化遺産のひとつです。",
		Icon = "🏯",
		Language = "🗣️ 日本語（播州弁）",
		Currency = "💴 円（えん）",
		Industry = "🏭 鉄鋼・化学工業、革づくり、🏯 城の観光業",
		Culture = "⚔️ 武士の城下町。秋には、みこしをぶつけ合う「灘のけんか祭り」。",
		Wildlife = "🦢 シラサギ（市の鳥）、🦋 ジャコウアゲハ（市のチョウ）",
		Food = "🍢 姫路おでん（しょうがじょうゆ）、穴子めし、そうめん。",
		Hook = "📸 白いサギが羽を広げたような、まっ白な天守！",
		VideoSearch = "Himeji Castle 4K drone",
	},
	{
		Id = "Colosseum",
		Name = "🏟️ コロッセオ（イタリア・ローマ）",
		StampTitle = "ROMA COLOSSEO",
		Category = "文化遺産",
		Trivia = "約2000年前に建てられた、5万人が入る巨大な円形闘技場。今のスタジアムのお手本になりました。",
		Icon = "🏟️",
		Language = "🗣️ イタリア語",
		Currency = "💶 ユーロ",
		Industry = "👗 ファッション・自動車、🏟️ 観光・映画づくり",
		Culture = "🏛️ 古代ローマ帝国の都。ラテン語は今のアルファベットのもと。",
		Wildlife = "🐈 遺跡にくらすネコたち、🐦 冬の空をまうムクドリの大群",
		Food = "🍝 カルボナーラ・ピザ・ジェラート。",
		Hook = "📸 2000年前の歓声が聞こえてきそうな、石の巨大スタジアム！",
		VideoSearch = "Colosseum Rome 4K drone",
	},
	{
		Id = "Kilimanjaro",
		Name = "🏔️ キリマンジャロ（タンザニア）",
		StampTitle = "KILIMANJARO",
		Category = "自然遺産",
		Trivia = "高さ5895mのアフリカ大陸最高峰。赤道のすぐ近くなのに、山頂には氷河があります。",
		Icon = "🏔️",
		Language = "🗣️ スワヒリ語・英語",
		Currency = "💰 タンザニア・シリング",
		Industry = "☕ コーヒー・紅茶の農業、💎 宝石タンザナイト、🦒 登山とサファリの観光業",
		Culture = "🥁 ふもとのチャガの人々と、牛とくらすマサイの人々。",
		Wildlife = "🦒 キリン・🐘 ゾウ、🐒 白黒のサル コロブス、🦎 この山だけのカメレオン",
		Food = "🍌 ウガリ（とうもろこしの主食）、焼き肉ニャマチョマ、バナナの煮こみ。",
		Hook = "📸 サバンナのゾウの向こうにそびえる、雪をかぶった山！",
		VideoSearch = "Mount Kilimanjaro 4K drone",
	},
	{
		Id = "TajMahal",
		Name = "🕌 タージ・マハル（インド）",
		StampTitle = "TAJ MAHAL",
		Category = "文化遺産",
		Trivia = "約400年前、皇帝が亡くなったきさきのために建てた白い大理石のお墓。完成まで約20年かかりました。",
		Icon = "🕌",
		Language = "🗣️ ヒンディー語・英語",
		Currency = "💰 ルピー",
		Industry = "💻 IT産業、🌾 米・紅茶・香辛料の農業、💎 大理石の宝石細工と観光業",
		Culture = "🙏 手を合わせて「ナマステ」。光の祭りディワリ、色あざやかなサリー。",
		Wildlife = "🐅 ベンガルトラ（国の動物）、🦚 インドクジャク（国の鳥）",
		Food = "🍛 カレー・ナン・ビリヤニ・チャイ。",
		Hook = "📸 朝はピンク、昼は白、月夜は青白くかがやく大理石！",
		VideoSearch = "Taj Mahal 4K drone",
	},
	{
		Id = "AngkorWat",
		Name = "🛕 アンコール・ワット（カンボジア）",
		StampTitle = "ANGKOR WAT",
		Category = "文化遺産",
		Trivia = "約900年前にクメール王国が建てた、世界最大級の石の寺院。カンボジアの国旗にもえがかれています。",
		Icon = "🛕",
		Language = "🗣️ クメール語",
		Currency = "💰 リエル",
		Industry = "👕 服づくりの工場、🌾 米づくり・漁業、🛕 遺跡の観光業",
		Culture = "💃 指先をそらせる宮廷舞踊アプサラ・ダンス。仏教の国。",
		Wildlife = "🐟 メコンオオナマズ、🐒 テナガザル、🌳 遺跡を包む巨大な木の根",
		Food = "🍚 アモック（魚のココナッツ蒸し）、米のめんクイティウ。",
		Hook = "📸 朝日を背にうかび上がる、5つの塔のシルエット！",
		VideoSearch = "Angkor Wat sunrise 4K",
	},
	{
		Id = "GrandCanyon",
		Name = "🏜️ グランドキャニオン（アメリカ）",
		StampTitle = "GRAND CANYON",
		Category = "自然遺産",
		Trivia = "コロラド川が500万年以上かけてけずった、深さ約1800mの大峡谷。地層は地球の歴史の教科書です。",
		Icon = "🏜️",
		Language = "🗣️ 英語・ナバホ語など",
		Currency = "💵 ドル",
		Industry = "🥾 国立公園の観光業、💍 先住民の工芸、💧 ダムの水と電気",
		Culture = "🪶 ホピ、ナバホ、ハバスパイなど先住民の聖地。",
		Wildlife = "🦅 カリフォルニアコンドル、🐏 ビッグホーン、🐿️ 谷で分かれて進化したリス",
		Food = "🌽 フライブレッド、とうもろこし・豆・かぼちゃの「三姉妹」。",
		Hook = "📸 夕日で赤くそまる、地球の割れ目のような大峡谷！",
		VideoSearch = "Grand Canyon 4K drone",
	},
	{
		Id = "Moai",
		Name = "🗿 モアイ像・ラパ・ヌイ（チリ）",
		StampTitle = "RAPA NUI",
		Category = "文化遺産",
		Trivia = "太平洋のまん中の島に立つ、約900体の石の巨人。村を守る祖先の姿だと考えられています。",
		Icon = "🗿",
		Language = "🗣️ スペイン語・ラパ・ヌイ語",
		Currency = "💰 チリ・ペソ",
		Industry = "🗿 観光業が中心、🐟 漁業、🪵 木ぼりの工芸",
		Culture = "🛶 星と波を読んで海をわたったポリネシアの人々。",
		Wildlife = "🐦 海鳥アジサシ、🐢 ウミガメ。もとは陸の動物がいない島。",
		Food = "🐟 マグロ、土の中で蒸し焼きにする「ウム」料理、さつまいも。",
		Hook = "📸 絶海の孤島で、村を見守り続ける石の巨人たち！",
		VideoSearch = "Easter Island Moai 4K drone",
	},
	{
		Id = "Stonehenge",
		Name = "🪨 ストーンヘンジ（イギリス）",
		StampTitle = "STONEHENGE",
		Category = "文化遺産",
		Trivia = "約4500年前に巨大な石をならべて作られた、なぞの遺跡。夏至の日の出の方向にぴったり合っています。",
		Icon = "🪨",
		Language = "🗣️ 英語",
		Currency = "💷 ポンド",
		Industry = "🐑 羊と麦の農業、🪨 遺跡の観光業、🏦 ロンドンの金融業",
		Culture = "☀️ 夏至の朝、今も何千人もが日の出を見に集まる。紅茶の国。",
		Wildlife = "🐦 世界一重い飛ぶ鳥のなかまノガン、🦋 青いチョウ アドニスブルー",
		Food = "🐟 フィッシュ・アンド・チップス、スコーンと紅茶、チェダーチーズ。",
		Hook = "📸 草原にぽつんと立つ、4500年前の巨石のサークル！",
		VideoSearch = "Stonehenge 4K drone",
	},
}

local visitedSites = {}
local totalSites = #HERITAGE_SITES
local progressBarFill = nil
local progressText = nil
local siteCards = {}

-- スタンプ打刻音
local stampSound = Instance.new("Sound")
stampSound.SoundId = "rbxassetid://9069609200"
stampSound.Volume = 1
stampSound.Parent = player:WaitForChild("PlayerGui")

local function updateProgress()
	local count = 0
	for _ in pairs(visitedSites) do count = count + 1 end

	local ratio = math.clamp(count / totalSites, 0, 1)
	if progressBarFill then
		TweenService:Create(progressBarFill, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(ratio, 0, 1, 0)
		}):Play()
	end
	if progressText then
		progressText.Text = "世界制覇の進捗: " .. count .. " / " .. totalSites .. " 箇所 (" .. math.floor(ratio * 100) .. "%)"
	end

	-- 全制覇のお祝い
	if count >= totalSites and not _G.HeritageMasterAnnounced then
		_G.HeritageMasterAnnounced = true
		task.delay(1, function()
			local pGui = player:FindFirstChild("PlayerGui")
			if not pGui then return end
			local winGui = Instance.new("ScreenGui")
			winGui.Parent = pGui

			local winFrame = Instance.new("Frame")
			winFrame.Size = UDim2.new(0, 480, 0, 180)
			winFrame.Position = UDim2.new(0.5, -240, 0.4, -90)
			winFrame.BackgroundColor3 = Color3.fromRGB(25, 20, 35)
			winFrame.Parent = winGui

			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.fromRGB(255, 215, 0)
			stroke.Thickness = 4
			stroke.Parent = winFrame

			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 20)
			corner.Parent = winFrame

			local title = Instance.new("TextLabel")
			title.Size = UDim2.new(1, 0, 0.4, 0)
			title.BackgroundTransparency = 1
			title.Font = Enum.Font.FredokaOne
			title.TextColor3 = Color3.fromRGB(255, 220, 50)
			title.TextSize = 28
			title.Text = "👑 世界遺産マスター達成！"
			title.Parent = winFrame

			local msg = Instance.new("TextLabel")
			msg.Size = UDim2.new(1, 0, 0.5, 0)
			msg.Position = UDim2.new(0, 0, 0.4, 0)
			msg.BackgroundTransparency = 1
			msg.Font = Enum.Font.SourceSansBold
			msg.TextColor3 = Color3.fromRGB(255, 255, 255)
			msg.TextSize = 18
			msg.Text = "すべての世界遺産を制覇しました！\n世界中の文化と自然を知る、本物の世界遺産マスターです！"
			msg.Parent = winFrame

			task.delay(7, function() winGui:Destroy() end)
		end)
	end
end

local function createPassportGui()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "HeritagePassportGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = player:WaitForChild("PlayerGui")

	-- 1. 開閉ボタン（画面左上に常時表示）
	local openBtn = Instance.new("TextButton")
	openBtn.Name = "OpenPassportBtn"
	openBtn.Size = UDim2.new(0, 160, 0, 46)
	openBtn.Position = UDim2.new(0, 15, 0, 15)
	openBtn.BackgroundColor3 = Color3.fromRGB(160, 30, 30)
	openBtn.Font = Enum.Font.FredokaOne
	openBtn.TextColor3 = Color3.fromRGB(255, 240, 200)
	openBtn.TextSize = 16
	openBtn.Text = "📖 世界遺産パスポート"
	openBtn.Parent = screenGui

	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 12)
	bCorner.Parent = openBtn

	local bStroke = Instance.new("UIStroke")
	bStroke.Color = Color3.fromRGB(255, 215, 100)
	bStroke.Thickness = 2
	bStroke.Parent = openBtn

	-- 2. パスポート本体
	local book = Instance.new("Frame")
	book.Name = "PassportBook"
	book.Size = UDim2.new(0, 560, 0, 440)
	book.Position = UDim2.new(0.5, -280, 0.5, -220)
	book.BackgroundColor3 = Color3.fromRGB(248, 244, 235)
	book.BorderSizePixel = 0
	book.Visible = false
	book.Parent = screenGui

	local bookCorner = Instance.new("UICorner")
	bookCorner.CornerRadius = UDim.new(0, 16)
	bookCorner.Parent = book

	local bookStroke = Instance.new("UIStroke")
	bookStroke.Color = Color3.fromRGB(140, 35, 35)
	bookStroke.Thickness = 4
	bookStroke.Parent = book

	-- ヘッダー
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 50)
	header.BackgroundColor3 = Color3.fromRGB(150, 28, 28)
	header.BorderSizePixel = 0
	header.Parent = book

	local hCorner = Instance.new("UICorner")
	hCorner.CornerRadius = UDim.new(0, 16)
	hCorner.Parent = header

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -50, 1, 0)
	titleLabel.Position = UDim2.new(0, 15, 0, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextColor3 = Color3.fromRGB(255, 245, 210)
	titleLabel.TextSize = 20
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Text = "🌍 世界遺産スタンプラリー パスポート"
	titleLabel.Parent = header

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 34, 0, 34)
	closeBtn.Position = UDim2.new(1, -42, 0, 8)
	closeBtn.BackgroundColor3 = Color3.fromRGB(210, 40, 40)
	closeBtn.Font = Enum.Font.FredokaOne
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.TextSize = 18
	closeBtn.Text = "✕"
	closeBtn.Parent = header

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 17)
	cCorner.Parent = closeBtn

	-- プログレスバー枠
	local progressContainer = Instance.new("Frame")
	progressContainer.Size = UDim2.new(1, -28, 0, 36)
	progressContainer.Position = UDim2.new(0, 14, 0, 58)
	progressContainer.BackgroundColor3 = Color3.fromRGB(230, 225, 215)
	progressContainer.BorderSizePixel = 0
	progressContainer.Parent = book

	local pcCorner = Instance.new("UICorner")
	pcCorner.CornerRadius = UDim.new(0, 8)
	pcCorner.Parent = progressContainer

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -16, 0, 10)
	barBg.Position = UDim2.new(0, 8, 0, 20)
	barBg.BackgroundColor3 = Color3.fromRGB(200, 195, 185)
	barBg.BorderSizePixel = 0
	barBg.Parent = progressContainer

	local bbCorner = Instance.new("UICorner")
	bbCorner.CornerRadius = UDim.new(0, 5)
	bbCorner.Parent = barBg

	progressBarFill = Instance.new("Frame")
	progressBarFill.Size = UDim2.new(0, 0, 1, 0)
	progressBarFill.BackgroundColor3 = Color3.fromRGB(230, 140, 30)
	progressBarFill.BorderSizePixel = 0
	progressBarFill.Parent = barBg

	local bfCorner = Instance.new("UICorner")
	bfCorner.CornerRadius = UDim.new(0, 5)
	bfCorner.Parent = progressBarFill

	progressText = Instance.new("TextLabel")
	progressText.Size = UDim2.new(1, 0, 0, 18)
	progressText.BackgroundTransparency = 1
	progressText.Font = Enum.Font.FredokaOne
	progressText.TextColor3 = Color3.fromRGB(90, 70, 60)
	progressText.TextSize = 13
	progressText.Text = "世界制覇の進捗: 0 / " .. totalSites .. " 箇所 (0%)"
	progressText.Parent = progressContainer

	-- スクロール枠
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -28, 1, -108)
	scroll.Position = UDim2.new(0, 14, 0, 100)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new(0, 0, 0, #HERITAGE_SITES * 272)
	scroll.ScrollBarThickness = 6
	scroll.Parent = book

	local uiList = Instance.new("UIListLayout")
	uiList.Padding = UDim.new(0, 8)
	uiList.Parent = scroll

	-- 3. 「くわしく読む」画面（地域まるごと図鑑）
	local reader = Instance.new("Frame")
	reader.Name = "EncyclopediaReader"
	reader.Size = UDim2.new(0, 620, 0, 470)
	reader.Position = UDim2.new(0.5, -310, 0.5, -235)
	reader.BackgroundColor3 = Color3.fromRGB(255, 252, 244)
	reader.BorderSizePixel = 0
	reader.Visible = false
	reader.ZIndex = 10
	reader.Parent = screenGui

	local readerCorner = Instance.new("UICorner")
	readerCorner.CornerRadius = UDim.new(0, 16)
	readerCorner.Parent = reader

	local readerStroke = Instance.new("UIStroke")
	readerStroke.Color = Color3.fromRGB(40, 90, 160)
	readerStroke.Thickness = 4
	readerStroke.Parent = reader

	local readerTitle = Instance.new("TextLabel")
	readerTitle.Size = UDim2.new(1, -250, 0, 40)
	readerTitle.Position = UDim2.new(0, 18, 0, 10)
	readerTitle.BackgroundTransparency = 1
	readerTitle.Font = Enum.Font.FredokaOne
	readerTitle.TextColor3 = Color3.fromRGB(30, 60, 120)
	readerTitle.TextSize = 20
	readerTitle.TextXAlignment = Enum.TextXAlignment.Left
	readerTitle.TextTruncate = Enum.TextTruncate.AtEnd
	readerTitle.Text = ""
	readerTitle.ZIndex = 11
	readerTitle.Parent = reader

	local speakBtn = Instance.new("TextButton")
	speakBtn.Name = "SpeakButton"
	speakBtn.Size = UDim2.new(0, 150, 0, 36)
	speakBtn.Position = UDim2.new(1, -212, 0, 12)
	speakBtn.BackgroundColor3 = Color3.fromRGB(40, 140, 90)
	speakBtn.Font = Enum.Font.FredokaOne
	speakBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	speakBtn.TextSize = 15
	speakBtn.Text = "🔊 読み上げる"
	speakBtn.ZIndex = 11
	speakBtn.Parent = reader

	local speakCorner = Instance.new("UICorner")
	speakCorner.CornerRadius = UDim.new(0, 10)
	speakCorner.Parent = speakBtn

	local readerCloseBtn = Instance.new("TextButton")
	readerCloseBtn.Size = UDim2.new(0, 36, 0, 36)
	readerCloseBtn.Position = UDim2.new(1, -50, 0, 12)
	readerCloseBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
	readerCloseBtn.Font = Enum.Font.FredokaOne
	readerCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	readerCloseBtn.TextSize = 18
	readerCloseBtn.Text = "✕"
	readerCloseBtn.ZIndex = 11
	readerCloseBtn.Parent = reader

	local readerCloseCorner = Instance.new("UICorner")
	readerCloseCorner.CornerRadius = UDim.new(0, 10)
	readerCloseCorner.Parent = readerCloseBtn

	local readerScroll = Instance.new("ScrollingFrame")
	readerScroll.Size = UDim2.new(1, -28, 1, -70)
	readerScroll.Position = UDim2.new(0, 14, 0, 58)
	readerScroll.BackgroundTransparency = 1
	readerScroll.BorderSizePixel = 0
	readerScroll.ScrollBarThickness = 8
	readerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	readerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	readerScroll.ZIndex = 11
	readerScroll.Parent = reader

	local readerList = Instance.new("UIListLayout")
	readerList.Padding = UDim.new(0, 6)
	readerList.SortOrder = Enum.SortOrder.LayoutOrder
	readerList.Parent = readerScroll

	local readerSite = nil

	local function setSpeaking(speaking)
		speakBtn.Text = speaking and "⏹ 読み上げを止める" or "🔊 読み上げる"
		speakBtn.BackgroundColor3 = speaking and Color3.fromRGB(200, 110, 30) or Color3.fromRGB(40, 140, 90)
	end

	local function stopReading()
		if _G.HeritageNarrator then
			_G.HeritageNarrator.Stop()
		end
		setSpeaking(false)
	end

	local function openReader(site)
		stopReading()
		readerSite = site
		readerTitle.Text = site.Name .. " まるごと図鑑"

		for _, child in ipairs(readerScroll:GetChildren()) do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local sections = Encyclopedia[site.Id] or {}
		for index, section in ipairs(sections) do
			local heading = Instance.new("TextLabel")
			heading.Size = UDim2.new(1, -14, 0, 28)
			heading.BackgroundColor3 = Color3.fromRGB(225, 236, 250)
			heading.BorderSizePixel = 0
			heading.Font = Enum.Font.FredokaOne
			heading.TextColor3 = Color3.fromRGB(30, 60, 120)
			heading.TextSize = 17
			heading.TextXAlignment = Enum.TextXAlignment.Left
			heading.Text = "  " .. section[1] .. " " .. section[2]
			heading.LayoutOrder = index * 2 - 1
			heading.ZIndex = 12
			heading.Parent = readerScroll

			local body = Instance.new("TextLabel")
			body.Size = UDim2.new(1, -14, 0, 0)
			body.AutomaticSize = Enum.AutomaticSize.Y
			body.BackgroundTransparency = 1
			body.Font = Enum.Font.SourceSans
			body.TextColor3 = Color3.fromRGB(40, 40, 50)
			body.TextSize = 17
			body.LineHeight = 1.25
			body.TextWrapped = true
			body.TextXAlignment = Enum.TextXAlignment.Left
			body.TextYAlignment = Enum.TextYAlignment.Top
			body.Text = section[3]
			body.LayoutOrder = index * 2
			body.ZIndex = 12
			body.Parent = readerScroll
		end

		readerScroll.CanvasPosition = Vector2.new(0, 0)
		reader.Visible = true
	end

	speakBtn.MouseButton1Click:Connect(function()
		local narrator = _G.HeritageNarrator
		if not narrator or not readerSite then return end
		if narrator.IsSpeaking then
			stopReading()
			return
		end

		-- 見出し→本文の順に、全部の項目を続けて読み上げる
		local lines = {}
		for _, section in ipairs(Encyclopedia[readerSite.Id] or {}) do
			table.insert(lines, section[2] .. "。")
			table.insert(lines, section[3])
		end
		setSpeaking(true)
		narrator.Speak(lines, nil, function()
			setSpeaking(false)
		end)
	end)

	readerCloseBtn.MouseButton1Click:Connect(function()
		stopReading()
		reader.Visible = false
	end)

	-- カード群
	for _, site in ipairs(HERITAGE_SITES) do
		local card = Instance.new("Frame")
		card.Name = site.Id
		card.Size = UDim2.new(1, -8, 0, 264)
		card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		card.BorderSizePixel = 0
		card.Parent = scroll

		local cardCorner = Instance.new("UICorner")
		cardCorner.CornerRadius = UDim.new(0, 12)
		cardCorner.Parent = card

		local iconLabel = Instance.new("TextLabel")
		iconLabel.Size = UDim2.new(0, 65, 1, 0)
		iconLabel.BackgroundTransparency = 1
		iconLabel.Font = Enum.Font.FredokaOne
		iconLabel.TextSize = 34
		iconLabel.Text = "❓"
		iconLabel.Parent = card

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -190, 0, 26)
		nameLabel.Position = UDim2.new(0, 70, 0, 8)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.FredokaOne
		nameLabel.TextColor3 = Color3.fromRGB(80, 80, 90)
		nameLabel.TextSize = 16
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.Text = "？？？（未訪問の世界遺産）"
		nameLabel.Parent = card

		local triviaLabel = Instance.new("TextLabel")
		triviaLabel.Size = UDim2.new(1, -190, 0, 40)
		triviaLabel.Position = UDim2.new(0, 70, 0, 32)
		triviaLabel.BackgroundTransparency = 1
		triviaLabel.Font = Enum.Font.SourceSans
		triviaLabel.TextColor3 = Color3.fromRGB(130, 130, 140)
		triviaLabel.TextSize = 13
		triviaLabel.TextWrapped = true
		triviaLabel.TextXAlignment = Enum.TextXAlignment.Left
		triviaLabel.TextYAlignment = Enum.TextYAlignment.Top
		triviaLabel.Text = "飛行機で冒険してスタンプを押してもらおう！"
		triviaLabel.Parent = card

		-- 言語・貨幣・産業（人文地理メモ）
		local infoLabel = Instance.new("TextLabel")
		infoLabel.Name = "InfoLabel"
		infoLabel.Size = UDim2.new(1, -24, 0, 36)
		infoLabel.Position = UDim2.new(0, 70, 0, 76)
		infoLabel.BackgroundTransparency = 1
		infoLabel.Font = Enum.Font.SourceSansBold
		infoLabel.TextColor3 = Color3.fromRGB(150, 150, 160)
		infoLabel.TextSize = 12
		infoLabel.TextWrapped = true
		infoLabel.TextXAlignment = Enum.TextXAlignment.Left
		infoLabel.TextYAlignment = Enum.TextYAlignment.Top
		infoLabel.Text = ""
		infoLabel.Parent = card

		-- 文化・固有の生き物・名物料理メモ
		local wildlifeLabel = Instance.new("TextLabel")
		wildlifeLabel.Name = "WildlifeLabel"
		wildlifeLabel.Size = UDim2.new(1, -24, 0, 56)
		wildlifeLabel.Position = UDim2.new(0, 70, 0, 114)
		wildlifeLabel.BackgroundTransparency = 1
		wildlifeLabel.Font = Enum.Font.SourceSansBold
		wildlifeLabel.TextColor3 = Color3.fromRGB(150, 150, 160)
		wildlifeLabel.TextSize = 12
		wildlifeLabel.TextWrapped = true
		wildlifeLabel.TextXAlignment = Enum.TextXAlignment.Left
		wildlifeLabel.TextYAlignment = Enum.TextYAlignment.Top
		wildlifeLabel.Text = ""
		wildlifeLabel.Parent = card

		-- 行ってみたくなるキャッチコピー
		local hookLabel = Instance.new("TextLabel")
		hookLabel.Name = "HookLabel"
		hookLabel.Size = UDim2.new(1, -24, 0, 22)
		hookLabel.Position = UDim2.new(0, 14, 0, 174)
		hookLabel.BackgroundTransparency = 1
		hookLabel.Font = Enum.Font.FredokaOne
		hookLabel.TextColor3 = Color3.fromRGB(230, 130, 20)
		hookLabel.TextSize = 13
		hookLabel.TextWrapped = true
		hookLabel.TextXAlignment = Enum.TextXAlignment.Left
		hookLabel.Text = ""
		hookLabel.Parent = card

		-- 映像で見たい人向けのYouTube検索キーワード案内
		local videoLabel = Instance.new("TextLabel")
		videoLabel.Name = "VideoLabel"
		videoLabel.Size = UDim2.new(1, -24, 0, 20)
		videoLabel.Position = UDim2.new(0, 14, 0, 198)
		videoLabel.BackgroundTransparency = 1
		videoLabel.Font = Enum.Font.SourceSans
		videoLabel.TextColor3 = Color3.fromRGB(120, 140, 170)
		videoLabel.TextSize = 11
		videoLabel.TextXAlignment = Enum.TextXAlignment.Left
		videoLabel.Text = ""
		videoLabel.Parent = card

		-- 訪れた世界遺産だけ押せる「くわしく読む」ボタン
		local readBtn = Instance.new("TextButton")
		readBtn.Name = "ReadMoreButton"
		readBtn.Size = UDim2.new(0, 250, 0, 32)
		readBtn.Position = UDim2.new(0, 14, 0, 224)
		readBtn.BackgroundColor3 = Color3.fromRGB(40, 90, 160)
		readBtn.Font = Enum.Font.FredokaOne
		readBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		readBtn.TextSize = 14
		readBtn.Text = "📖 くわしく読む・🔊 聞く"
		readBtn.Visible = false
		readBtn.Parent = card

		local readCorner = Instance.new("UICorner")
		readCorner.CornerRadius = UDim.new(0, 10)
		readCorner.Parent = readBtn

		readBtn.MouseButton1Click:Connect(function()
			openReader(site)
		end)

		-- 朱肉風スタンプ枠
		local stampFrame = Instance.new("Frame")
		stampFrame.Name = "StampFrame"
		stampFrame.Size = UDim2.new(0, 100, 0, 64)
		stampFrame.Position = UDim2.new(1, -112, 0.5, -32)
		stampFrame.BackgroundTransparency = 1
		stampFrame.Parent = card

		local stampBorder = Instance.new("UIStroke")
		stampBorder.Color = Color3.fromRGB(200, 200, 200)
		stampBorder.Thickness = 2
		stampBorder.Parent = stampFrame

		local sfCorner = Instance.new("UICorner")
		sfCorner.CornerRadius = UDim.new(0, 10)
		sfCorner.Parent = stampFrame

		local stampText = Instance.new("TextLabel")
		stampText.Name = "StampText"
		stampText.Size = UDim2.new(1, 0, 1, 0)
		stampText.BackgroundTransparency = 1
		stampText.Font = Enum.Font.FredokaOne
		stampText.TextColor3 = Color3.fromRGB(180, 180, 180)
		stampText.TextSize = 13
		stampText.Text = "未 到 着"
		stampText.Parent = stampFrame

		siteCards[site.Id] = {
			Card = card,
			Icon = iconLabel,
			Name = nameLabel,
			Trivia = triviaLabel,
			Info = infoLabel,
			Wildlife = wildlifeLabel,
			Hook = hookLabel,
			Video = videoLabel,
			ReadBtn = readBtn,
			StampFrame = stampFrame,
			StampBorder = stampBorder,
			StampText = stampText,
			Data = site,
		}
	end

	openBtn.MouseButton1Click:Connect(function() book.Visible = not book.Visible end)
	closeBtn.MouseButton1Click:Connect(function() book.Visible = false end)
	openBtn.MouseButton1Click:Connect(function()
		if not book.Visible then
			stopReading()
			reader.Visible = false
		end
	end)

	return siteCards
end

siteCards = createPassportGui()

-- 発見時に「絵はがき風ポスター」を画面上部に表示（実写動画は使えないので、ここで一番の魅力を伝える）
local function showDiscoveryPoster(site)
	local pGui = player:FindFirstChild("PlayerGui")
	if not pGui then return end

	local posterGui = Instance.new("ScreenGui")
	posterGui.Name = "DiscoveryPosterGui"
	posterGui.Parent = pGui

	local poster = Instance.new("Frame")
	poster.Size = UDim2.new(0, 440, 0, 210)
	poster.Position = UDim2.new(0.5, -220, 0.08, 0)
	poster.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
	poster.BackgroundTransparency = 0.05
	poster.BorderSizePixel = 0
	poster.Parent = posterGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = poster

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 215, 60)
	stroke.Thickness = 4
	stroke.Parent = poster

	local categoryBadge = Instance.new("TextLabel")
	categoryBadge.Size = UDim2.new(0, 120, 0, 28)
	categoryBadge.Position = UDim2.new(0, 16, 0, 14)
	categoryBadge.BackgroundColor3 = (site.Category == "自然遺産") and Color3.fromRGB(40, 150, 90) or Color3.fromRGB(150, 70, 40)
	categoryBadge.Font = Enum.Font.FredokaOne
	categoryBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
	categoryBadge.TextSize = 13
	categoryBadge.Text = site.Category or "世界遺産"
	categoryBadge.Parent = poster

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(0, 8)
	badgeCorner.Parent = categoryBadge

	local iconBig = Instance.new("TextLabel")
	iconBig.Size = UDim2.new(0, 80, 0, 80)
	iconBig.Position = UDim2.new(0, 16, 0, 55)
	iconBig.BackgroundTransparency = 1
	iconBig.Font = Enum.Font.FredokaOne
	iconBig.TextSize = 56
	iconBig.Text = site.Icon or "🌍"
	iconBig.Parent = poster

	local nameBig = Instance.new("TextLabel")
	nameBig.Size = UDim2.new(1, -110, 0, 30)
	nameBig.Position = UDim2.new(0, 104, 0, 55)
	nameBig.BackgroundTransparency = 1
	nameBig.Font = Enum.Font.FredokaOne
	nameBig.TextColor3 = Color3.fromRGB(255, 230, 150)
	nameBig.TextSize = 20
	nameBig.TextXAlignment = Enum.TextXAlignment.Left
	nameBig.Text = site.Name
	nameBig.Parent = poster

	local hookBig = Instance.new("TextLabel")
	hookBig.Size = UDim2.new(1, -116, 0, 60)
	hookBig.Position = UDim2.new(0, 104, 0, 90)
	hookBig.BackgroundTransparency = 1
	hookBig.Font = Enum.Font.SourceSansBold
	hookBig.TextColor3 = Color3.fromRGB(255, 255, 255)
	hookBig.TextSize = 15
	hookBig.TextWrapped = true
	hookBig.TextXAlignment = Enum.TextXAlignment.Left
	hookBig.TextYAlignment = Enum.TextYAlignment.Top
	hookBig.Text = (site.Hook or "") .. "\n📖 パスポートの「くわしく読む」で、歴史や文化、食べものまでわかるよ！"
	hookBig.Parent = poster

	local videoHint = Instance.new("TextLabel")
	videoHint.Size = UDim2.new(1, -32, 0, 24)
	videoHint.Position = UDim2.new(0, 16, 1, -34)
	videoHint.BackgroundTransparency = 1
	videoHint.Font = Enum.Font.SourceSans
	videoHint.TextColor3 = Color3.fromRGB(150, 180, 220)
	videoHint.TextSize = 12
	videoHint.TextXAlignment = Enum.TextXAlignment.Left
	videoHint.Text = "🎥 YouTubeで「" .. (site.VideoSearch or "") .. "」と検索すると実写映像が見られるよ！"
	videoHint.Parent = poster

	poster.Size = UDim2.new(0, 10, 0, 10)
	TweenService:Create(poster, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 440, 0, 210)
	}):Play()

	task.delay(7, function()
		if posterGui then posterGui:Destroy() end
	end)
end

-- スタンプ打刻の豪華演出
_G.DiscoverHeritageSite = function(siteId)
	if visitedSites[siteId] then return end
	visitedSites[siteId] = true

	local c = siteCards[siteId]
	if c then
		c.Icon.Text = c.Data.Icon
		c.Name.Text = c.Data.Name
		c.Name.TextColor3 = Color3.fromRGB(160, 25, 25)
		c.Trivia.Text = c.Data.Trivia
		c.Trivia.TextColor3 = Color3.fromRGB(50, 50, 60)
		c.Info.Text = (c.Data.Language or "") .. "　" .. (c.Data.Currency or "") .. "\n" .. (c.Data.Industry or "")
		c.Info.TextColor3 = Color3.fromRGB(60, 110, 150)
		c.Wildlife.Text = (c.Data.Culture or "") .. "\n🐾 " .. (c.Data.Wildlife or "") .. "\n🍽️ " .. (c.Data.Food or "")
		c.Wildlife.TextColor3 = Color3.fromRGB(70, 130, 70)
		c.Hook.Text = c.Data.Hook or ""
		c.ReadBtn.Visible = true
		c.Video.Text = "🎥 もっと見たい人は YouTubeで「" .. (c.Data.VideoSearch or "") .. "」と検索してみよう！"

		-- 朱肉風の打刻アニメーション（上からドンッと押される）
		c.StampBorder.Color = Color3.fromRGB(210, 40, 40)
		c.StampBorder.Thickness = 3
		c.StampText.TextColor3 = Color3.fromRGB(210, 40, 40)
		c.StampText.Text = "★ PASSED\n" .. c.Data.StampTitle
		c.StampFrame.Rotation = -12 -- 少し斜めに押されるリアルなスタンプ感

		-- ポンッと弾む演出
		c.StampFrame.Size = UDim2.new(0, 140, 0, 85)
		TweenService:Create(c.StampFrame, TweenInfo.new(0.3, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 100, 0, 64)
		}):Play()

		stampSound:Play()
		showDiscoveryPoster(c.Data)
	end

	updateProgress()
end

local stampEvent = ReplicatedStorage:FindFirstChild("HeritageStampEvent")
if stampEvent then
	stampEvent.OnClientEvent:Connect(function(siteId)
		if _G.DiscoverHeritageSite then
			_G.DiscoverHeritageSite(siteId)
		end
	end)
end
