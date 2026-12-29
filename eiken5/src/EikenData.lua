-- EikenData (ModuleScript in ReplicatedStorage)
-- 英検5級 対策ゲームの「問題データ」と「ゲームの設定（モンスター・ペット・バッジ・ランク）」、
-- 出題・答え合わせの共通ロジック。サーバー（採点）とクライアント（画面）の両方から require される。
--
-- 問題を追加したいときは、下の WORDS / GRAMMAR / KAIWA / NARABE に行を足すだけでOK。
--   GRAMMAR / KAIWA の c = { 正解, まちがい, まちがい, まちがい }（1番目が正解。画面ではシャッフルされる）
--   id は重複しないようにする（にがて問題の記録に使う）
--
-- 英検5級の範囲：be動詞・一般動詞の現在形、現在進行形、can、命令文、Let's、疑問詞（what/who/where など）
-- ※ 過去形・未来形・比べる文（er / est）は4級の範囲なので入れていない。

local Data = {}

---------------------------------------------------------------------------
-- ランク（せいかい数の合計で上がる）
---------------------------------------------------------------------------
Data.RANKS = {
	{ at = 0,   name = "えいごのたまご" },
	{ at = 20,  name = "ひよこ" },
	{ at = 50,  name = "みならい" },
	{ at = 100, name = "チャレンジャー" },
	{ at = 200, name = "エキスパート" },
	{ at = 350, name = "マスター" },
	{ at = 500, name = "えいけん5級はかせ" },
	{ at = 800, name = "レジェンド" },
}

function Data.rankFor(totalCorrect)
	local current, nextRank = Data.RANKS[1], Data.RANKS[2]
	for i, r in ipairs(Data.RANKS) do
		if totalCorrect >= r.at then
			current = r
			nextRank = Data.RANKS[i + 1]
		end
	end
	return current, nextRank
end

---------------------------------------------------------------------------
-- コイン（ごほうび）
---------------------------------------------------------------------------
Data.DAILY_GOAL = 20 -- 1日の もくひょう問題数（たっせいで たからばこ）
Data.COINS_CORRECT = 10
Data.COINS_STREAK_BONUS = 5 -- 5問れんぞくせいかいごと
Data.COINS_WIN = 20 -- モンスターをたおした
Data.COINS_PERFECT = 30 -- ぜんもんせいかい（★3）
Data.COINS_DAILY_CHEST = 50 -- たからばこ

---------------------------------------------------------------------------
-- モンスター（モードごとに1体。問題に正解すると こうげき！）
---------------------------------------------------------------------------
Data.MONSTERS = {
	-- images：ロゴと同じ絵（Roblox にアップロードした画像の ID）。空なら icon（絵文字）を使う
	tango  = { name = "ことばスライム",    icon = "🟢", color = Color3.fromRGB(110, 210, 120),
		images = { happy = "rbxassetid://104271342360158", hit = "rbxassetid://109461655091185", dizzy = "rbxassetid://89876384729634" } },
	bunpo  = { name = "ぶんぽうゴーレム",  icon = "🗿", color = Color3.fromRGB(150, 140, 130) },
	kaiwa  = { name = "おしゃべりドラゴン", icon = "🐉", color = Color3.fromRGB(240, 110, 90) },
	narabe = { name = "パズルロボ",        icon = "🤖", color = Color3.fromRGB(120, 170, 230) },
	moshi  = { name = "えいけんキング",    icon = "👑", color = Color3.fromRGB(250, 200, 60) },
	nigate = { name = "にがてゴースト",    icon = "👻", color = Color3.fromRGB(180, 160, 230) },
}
Data.WIN_RATE = 0.7 -- 7わり正解でモンスターをたおせる

-- 正答数 → ★の数（0 は まけ）
function Data.starsFor(correct, total)
	if total <= 0 then
		return 0
	end
	local rate = correct / total
	if rate >= 1 then
		return 3
	elseif rate >= 0.85 then
		return 2
	elseif rate >= Data.WIN_RATE then
		return 1
	end
	return 0
end

---------------------------------------------------------------------------
-- ペット（コインで買える。いっしょについてくる）
---------------------------------------------------------------------------
Data.PETS = {
	{ id = "chick",   icon = "🐥", name = "ひよこ",     price = 100 },
	{ id = "dog",     icon = "🐶", name = "いぬ",       price = 300 },
	{ id = "cat",     icon = "🐱", name = "ねこ",       price = 300 },
	{ id = "rabbit",  icon = "🐰", name = "うさぎ",     price = 500 },
	{ id = "panda",   icon = "🐼", name = "パンダ",     price = 800 },
	{ id = "fox",     icon = "🦊", name = "きつね",     price = 1200 },
	{ id = "unicorn", icon = "🦄", name = "ユニコーン", price = 2000 },
	{ id = "dragon",  icon = "🐲", name = "ドラゴン",   price = 3000 },
}
Data.PET_BY_ID = {}
for _, p in ipairs(Data.PETS) do
	Data.PET_BY_ID[p.id] = p
end

---------------------------------------------------------------------------
-- バッジ（じっせき）
---------------------------------------------------------------------------
Data.BADGES = {
	{ id = "first",    icon = "👣", name = "はじめの いっぽ",   desc = "はじめて せいかいする" },
	{ id = "streak5",  icon = "🔥", name = "5れんぞく",         desc = "5問 れんぞくで せいかい" },
	{ id = "streak10", icon = "☄️", name = "10れんぞく",        desc = "10問 れんぞくで せいかい" },
	{ id = "win",      icon = "⚔️", name = "はじめての しょうり", desc = "モンスターを はじめて たおす" },
	{ id = "perfect",  icon = "💯", name = "パーフェクト",       desc = "ぜんもん せいかいで ★3" },
	{ id = "daily",    icon = "🎁", name = "きょうの もくひょう", desc = "1日 " .. Data.DAILY_GOAL .. "問 とく" },
	{ id = "monster4", icon = "🗡️", name = "モンスターハンター", desc = "4しゅるいの モンスターを たおす" },
	{ id = "king",     icon = "👑", name = "キングを たおせ",     desc = "もぎテストで えいけんキングを たおす" },
	{ id = "c50",      icon = "🥉", name = "50問 せいかい",       desc = "せいかい数 50" },
	{ id = "c200",     icon = "🥈", name = "200問 せいかい",      desc = "せいかい数 200" },
	{ id = "c500",     icon = "🥇", name = "500問 せいかい",      desc = "せいかい数 500" },
	{ id = "pet",      icon = "🐾", name = "はじめての なかま",   desc = "ペットを かう" },
	{ id = "nigate",   icon = "✨", name = "にがて こくふく",     desc = "にがてゴーストを たおす" },
}
Data.BADGE_BY_ID = {}
for _, b in ipairs(Data.BADGES) do
	Data.BADGE_BY_ID[b.id] = b
end

---------------------------------------------------------------------------
-- たんご（g = グループ。まちがいの選択肢は同じグループから選ばれる）
---------------------------------------------------------------------------
local WORDS = {
	-- 動物
	{ "dog", "いぬ", "animal" }, { "cat", "ねこ", "animal" }, { "bird", "鳥", "animal" },
	{ "fish", "魚", "animal" }, { "rabbit", "うさぎ", "animal" }, { "horse", "馬", "animal" },
	{ "lion", "ライオン", "animal" }, { "bear", "くま", "animal" }, { "monkey", "さる", "animal" },
	{ "elephant", "ぞう", "animal" },
	-- 色
	{ "red", "赤", "color" }, { "blue", "青", "color" }, { "yellow", "黄色", "color" },
	{ "green", "緑", "color" }, { "white", "白", "color" }, { "black", "黒", "color" },
	{ "pink", "ピンク", "color" }, { "brown", "茶色", "color" }, { "purple", "むらさき", "color" },
	-- 数
	{ "one", "1", "number" }, { "two", "2", "number" }, { "three", "3", "number" },
	{ "four", "4", "number" }, { "five", "5", "number" }, { "six", "6", "number" },
	{ "seven", "7", "number" }, { "eight", "8", "number" }, { "nine", "9", "number" },
	{ "ten", "10", "number" }, { "eleven", "11", "number" }, { "twelve", "12", "number" },
	{ "twenty", "20", "number" }, { "fifty", "50", "number" }, { "hundred", "100", "number" },
	-- たべもの
	{ "apple", "りんご", "food" }, { "banana", "バナナ", "food" }, { "orange", "オレンジ", "food" },
	{ "bread", "パン", "food" }, { "egg", "たまご", "food" }, { "milk", "牛乳（ぎゅうにゅう）", "food" },
	{ "breakfast", "朝ごはん", "food" }, { "lunch", "昼ごはん", "food" }, { "dinner", "夕ごはん", "food" },
	{ "water", "水", "food" }, { "rice", "ごはん・米", "food" }, { "cake", "ケーキ", "food" },
	-- 学校
	{ "teacher", "先生", "school" }, { "student", "生徒", "school" }, { "classroom", "教室", "school" },
	{ "library", "図書館", "school" }, { "homework", "宿題", "school" }, { "pencil", "えんぴつ", "school" },
	{ "eraser", "消しゴム", "school" }, { "desk", "つくえ", "school" }, { "notebook", "ノート", "school" },
	{ "science", "理科", "school" }, { "math", "算数", "school" }, { "music", "音楽", "school" },
	{ "English", "英語", "school" }, { "P.E.", "体育", "school" },
	-- 家族・人
	{ "mother", "お母さん", "people" }, { "father", "お父さん", "people" }, { "sister", "姉・妹", "people" },
	{ "brother", "兄・弟", "people" }, { "grandmother", "おばあさん", "people" },
	{ "grandfather", "おじいさん", "people" }, { "friend", "友だち", "people" }, { "boy", "男の子", "people" },
	{ "girl", "女の子", "people" }, { "baby", "赤ちゃん", "people" },
	-- 曜日・時
	{ "Monday", "月曜日", "time" }, { "Tuesday", "火曜日", "time" }, { "Wednesday", "水曜日", "time" },
	{ "Thursday", "木曜日", "time" }, { "Friday", "金曜日", "time" }, { "Saturday", "土曜日", "time" },
	{ "Sunday", "日曜日", "time" }, { "morning", "朝", "time" }, { "afternoon", "午後", "time" },
	{ "night", "夜", "time" }, { "today", "きょう", "time" }, { "week", "週", "time" },
	-- 月
	{ "January", "1月", "month" }, { "February", "2月", "month" }, { "March", "3月", "month" },
	{ "April", "4月", "month" }, { "May", "5月", "month" }, { "June", "6月", "month" },
	{ "July", "7月", "month" }, { "August", "8月", "month" }, { "September", "9月", "month" },
	{ "October", "10月", "month" }, { "November", "11月", "month" }, { "December", "12月", "month" },
	-- 場所・もの
	{ "park", "公園", "place" }, { "station", "駅", "place" }, { "house", "家", "place" },
	{ "school", "学校", "place" }, { "zoo", "動物園", "place" }, { "store", "店", "place" },
	{ "kitchen", "台所", "place" }, { "room", "へや", "place" }, { "pool", "プール", "place" },
	{ "bike", "自転車", "thing" }, { "car", "車", "thing" }, { "bag", "かばん", "thing" },
	{ "cap", "ぼうし", "thing" }, { "clock", "時計（とけい）", "thing" }, { "umbrella", "かさ", "thing" },
	{ "book", "本", "thing" }, { "chair", "いす", "thing" }, { "window", "まど", "thing" },
	-- 動作（動詞）
	{ "eat", "食べる", "verb" }, { "drink", "飲む", "verb" }, { "run", "走る", "verb" },
	{ "swim", "泳ぐ", "verb" }, { "read", "読む", "verb" }, { "write", "書く", "verb" },
	{ "sing", "歌う", "verb" }, { "study", "勉強する", "verb" }, { "cook", "料理する", "verb" },
	{ "walk", "歩く", "verb" }, { "sleep", "ねむる", "verb" }, { "dance", "おどる", "verb" },
	{ "listen", "聞く", "verb" }, { "speak", "話す", "verb" }, { "open", "開ける", "verb" },
	{ "close", "閉める", "verb" }, { "help", "手伝う", "verb" }, { "use", "使う", "verb" },
	{ "come", "来る", "verb" }, { "go", "行く", "verb" }, { "make", "作る", "verb" },
	{ "wash", "洗う", "verb" }, { "jump", "ジャンプする", "verb" }, { "sit", "すわる", "verb" },
	-- ようす（形容詞）
	{ "big", "大きい", "adj" }, { "small", "小さい", "adj" }, { "tall", "背が高い", "adj" },
	{ "long", "長い", "adj" }, { "new", "新しい", "adj" }, { "old", "古い", "adj" },
	{ "hot", "暑い・熱い", "adj" }, { "cold", "寒い・冷たい", "adj" }, { "hungry", "おなかがすいた", "adj" },
	{ "happy", "うれしい", "adj" }, { "sad", "悲しい", "adj" }, { "cute", "かわいい", "adj" },
	{ "beautiful", "美しい", "adj" }, { "fast", "速い", "adj" }, { "good", "よい", "adj" },
	{ "busy", "いそがしい", "adj" },
	-- 天気・季節
	{ "sunny", "晴れた", "weather" }, { "rainy", "雨の", "weather" }, { "cloudy", "くもりの", "weather" },
	{ "snowy", "雪の", "weather" }, { "spring", "春", "weather" }, { "summer", "夏", "weather" },
	{ "fall", "秋", "weather" }, { "winter", "冬", "weather" },
	-- しゅみ・スポーツ
	{ "soccer", "サッカー", "hobby" }, { "baseball", "野球", "hobby" }, { "tennis", "テニス", "hobby" },
	{ "basketball", "バスケットボール", "hobby" }, { "piano", "ピアノ", "hobby" }, { "guitar", "ギター", "hobby" },
	{ "picture", "絵・写真", "hobby" }, { "movie", "映画", "hobby" }, { "song", "歌", "hobby" },
	-- しごと
	{ "doctor", "医者", "job" }, { "nurse", "かんごし", "job" }, { "pilot", "パイロット", "job" },
	{ "singer", "歌手", "job" }, { "farmer", "農家の人", "job" }, { "police officer", "警察官", "job" },
	{ "dancer", "ダンサー", "job" }, { "dentist", "歯医者", "job" },
	-- ▼ 追加分
	-- 動物
	{ "pig", "ぶた", "animal" }, { "cow", "牛", "animal" }, { "duck", "あひる", "animal" },
	{ "tiger", "トラ", "animal" }, { "frog", "カエル", "animal" }, { "sheep", "ひつじ", "animal" },
	{ "mouse", "ねずみ", "animal" }, { "panda", "パンダ", "animal" },
	-- たべもの
	{ "pizza", "ピザ", "food" }, { "salad", "サラダ", "food" }, { "soup", "スープ", "food" },
	{ "ice cream", "アイスクリーム", "food" }, { "cookie", "クッキー", "food" }, { "tomato", "トマト", "food" },
	{ "potato", "じゃがいも", "food" }, { "carrot", "にんじん", "food" }, { "strawberry", "いちご", "food" },
	{ "lemon", "レモン", "food" }, { "juice", "ジュース", "food" }, { "coffee", "コーヒー", "food" },
	{ "tea", "お茶", "food" }, { "sandwich", "サンドイッチ", "food" }, { "chicken", "とり肉", "food" },
	-- 体
	{ "head", "頭", "body" }, { "hand", "手", "body" }, { "foot", "足", "body" },
	{ "eye", "目", "body" }, { "ear", "耳", "body" }, { "nose", "鼻", "body" },
	{ "mouth", "口", "body" }, { "hair", "かみの毛", "body" }, { "face", "顔", "body" },
	-- 服
	{ "shirt", "シャツ", "clothes" }, { "shoes", "くつ", "clothes" }, { "jacket", "上着", "clothes" },
	{ "skirt", "スカート", "clothes" }, { "sweater", "セーター", "clothes" }, { "socks", "くつ下", "clothes" },
	{ "T-shirt", "Tシャツ", "clothes" }, { "dress", "ドレス・ワンピース", "clothes" },
	-- 場所
	{ "hospital", "病院", "place" }, { "restaurant", "レストラン", "place" }, { "bookstore", "本屋", "place" },
	{ "city", "市・都市", "place" }, { "river", "川", "place" }, { "mountain", "山", "place" },
	{ "sea", "海", "place" }, { "garden", "庭", "place" }, { "farm", "農場", "place" },
	{ "country", "国", "place" }, { "gym", "体育館", "place" },
	-- もの・乗り物
	{ "box", "箱", "thing" }, { "ball", "ボール", "thing" }, { "computer", "コンピューター", "thing" },
	{ "phone", "電話", "thing" }, { "table", "テーブル", "thing" }, { "door", "ドア", "thing" },
	{ "bed", "ベッド", "thing" }, { "cup", "カップ", "thing" }, { "dish", "皿", "thing" },
	{ "key", "かぎ", "thing" }, { "letter", "手紙", "thing" }, { "camera", "カメラ", "thing" },
	{ "doll", "人形", "thing" }, { "bus", "バス", "thing" }, { "train", "電車", "thing" },
	-- 動作（動詞）
	{ "play", "（スポーツを）する・遊ぶ", "verb" }, { "like", "好きだ", "verb" }, { "have", "持っている・飼っている", "verb" },
	{ "watch", "（テレビなどを）見る", "verb" }, { "know", "知っている", "verb" }, { "want", "ほしい", "verb" },
	{ "stand", "立つ", "verb" }, { "buy", "買う", "verb" }, { "ride", "乗る", "verb" },
	{ "fly", "飛ぶ", "verb" }, { "climb", "登る", "verb" }, { "draw", "（絵を）かく", "verb" },
	{ "live", "住む", "verb" }, { "start", "始める", "verb" }, { "clean", "そうじする", "verb" },
	{ "get up", "起きる", "verb" }, { "enjoy", "楽しむ", "verb" }, { "practice", "練習する", "verb" },
	{ "teach", "教える", "verb" }, { "visit", "訪ねる", "verb" },
	{ "wait", "待つ", "verb" }, { "catch", "つかまえる", "verb" },
	-- ようす
	{ "short", "短い・背が低い", "adj" }, { "young", "若い", "adj" },
	{ "nice", "すてきな", "adj" }, { "fine", "元気な", "adj" }, { "kind", "親切な", "adj" },
	{ "easy", "かんたんな", "adj" }, { "difficult", "むずかしい", "adj" }, { "slow", "おそい", "adj" },
	{ "warm", "暖かい", "adj" }, { "cool", "すずしい・かっこいい", "adj" }, { "sleepy", "ねむい", "adj" },
	{ "tired", "つかれた", "adj" }, { "interesting", "おもしろい", "adj" }, { "favorite", "いちばん好きな", "adj" },
	{ "high", "高い", "adj" },
	-- 天気
	{ "windy", "風の強い", "weather" },
	-- 時
	{ "evening", "夕方", "time" }, { "tomorrow", "あした", "time" }, { "year", "年", "time" },
	{ "hour", "1時間", "time" }, { "minute", "分", "time" }, { "weekend", "週末", "time" },
	{ "now", "今", "time" }, { "every day", "毎日", "time" },
	-- 何番目
	{ "first", "1番目", "order" }, { "second", "2番目", "order" }, { "third", "3番目", "order" },
	{ "fifth", "5番目", "order" }, { "tenth", "10番目", "order" },
	-- 数（追加）
	{ "thirteen", "13", "number" }, { "fifteen", "15", "number" }, { "thirty", "30", "number" },
	{ "forty", "40", "number" },
	-- 家族・人（追加）
	{ "parents", "両親", "people" }, { "family", "家族", "people" }, { "son", "むすこ", "people" },
	{ "daughter", "むすめ", "people" }, { "man", "男の人", "people" }, { "woman", "女の人", "people" },
	{ "cousin", "いとこ", "people" }, { "aunt", "おばさん", "people" }, { "uncle", "おじさん", "people" },
	-- 学校（追加）
	{ "Japanese", "国語・日本語", "school" }, { "social studies", "社会", "school" }, { "art", "図工", "school" },
	{ "class", "授業・クラス", "school" }, { "test", "テスト", "school" }, { "ruler", "じょうぎ", "school" },
	{ "textbook", "教科書", "school" }, { "pen", "ペン", "school" },
	-- しゅみ（追加）
	{ "badminton", "バドミントン", "hobby" }, { "volleyball", "バレーボール", "hobby" }, { "swimming", "水泳", "hobby" },
	{ "camping", "キャンプ", "hobby" }, { "shopping", "買い物", "hobby" }, { "violin", "バイオリン", "hobby" },
	{ "drum", "たいこ", "hobby" }, { "comic book", "まんが", "hobby" },
	-- しごと（追加）
	{ "baker", "パン屋さん", "job" }, { "musician", "音楽家", "job" }, { "artist", "画家", "job" },
	{ "driver", "運転手", "job" }, { "astronaut", "宇宙飛行士", "job" },
}

---------------------------------------------------------------------------
-- ぶんぽう（英検5級 大問1 の形：( ) に入るものをえらぶ）
---------------------------------------------------------------------------
local GRAMMAR = {
	{ id = "g01", q = "My sister (     ) tennis every Sunday.", c = { "plays", "play", "playing", "to play" },
		h = "My sister は「自分・相手いがいの1人」。毎週のことなので play に s をつけて plays。" },
	{ id = "g02", q = "I (     ) a student.", c = { "am", "is", "are", "be" },
		h = "I のときの be動詞は am。I am ＝ I'm。" },
	{ id = "g03", q = "A: (     ) you like apples?  B: Yes, I do.", c = { "Do", "Are", "Is", "Does" },
		h = "答えが Yes, I do. なので Do you 〜? でたずねる。" },
	{ id = "g04", q = "Ken is (     ) TV now.", c = { "watching", "watch", "watches", "to watch" },
		h = "is ＋ 〜ing で「今〜している」。now があるのもヒント。" },
	{ id = "g05", q = "A: (     ) you swim?  B: Yes, I can.", c = { "Can", "Do", "Are", "Is" },
		h = "答えが Yes, I can. なので Can you 〜?（〜できますか）でたずねる。" },
	{ id = "g06", q = "Tom and I (     ) good friends.", c = { "are", "is", "am", "be" },
		h = "Tom and I（2人）はふくすうなので are。" },
	{ id = "g07", q = "My mother (     ) like coffee.", c = { "doesn't", "don't", "isn't", "aren't" },
		h = "My mother は1人なので、like の打ち消しは doesn't。" },
	{ id = "g08", q = "A: (     ) is your birthday?  B: It's May 5.", c = { "When", "Where", "Who", "How" },
		h = "答えが日付（May 5）なので「いつ？」の When。" },
	{ id = "g09", q = "A: (     ) book is this?  B: It's Yuki's.", c = { "Whose", "Who", "Where", "How" },
		h = "Yuki's（ユキのもの）と答えているので「だれの？」の Whose。" },
	{ id = "g10", q = "A: (     ) do you go to school?  B: By bus.", c = { "How", "What", "Who", "Which" },
		h = "By bus（バスで）は方法。「どうやって？」は How。" },
	{ id = "g11", q = "(     ) many pencils do you have?", c = { "How", "What", "Which", "Where" },
		h = "How many 〜? で「いくつ〜？」と数をたずねる。" },
	{ id = "g12", q = "A: (     ) is that girl?  B: She's my sister.", c = { "Who", "What", "Where", "When" },
		h = "「あの女の子はだれ？」なので Who。" },
	{ id = "g13", q = "A: (     ) is my bag?  B: It's under the desk.", c = { "Where", "Who", "When", "How" },
		h = "under the desk（つくえの下）は場所。「どこ？」は Where。" },
	{ id = "g14", q = "A: (     ) time do you get up?  B: At six.", c = { "What", "Who", "Where", "How" },
		h = "What time 〜? で「何時に〜？」。" },
	{ id = "g15", q = "Let's (     ) soccer.", c = { "play", "plays", "playing", "to play" },
		h = "Let's ＋ 動詞の元の形 で「〜しましょう」。" },
	{ id = "g16", q = "(     ) run in the classroom.", c = { "Don't", "Doesn't", "Isn't", "Not" },
		h = "Don't ＋ 動詞 で「〜してはいけません」。" },
	{ id = "g17", q = "Please (     ) the window.", c = { "open", "opens", "opening", "to open" },
		h = "Please ＋ 動詞の元の形 で「〜してください」。" },
	{ id = "g18", q = "I get up (     ) six thirty.", c = { "at", "on", "in", "for" },
		h = "時こく（6時30分）の前は at。" },
	{ id = "g19", q = "My birthday is (     ) July.", c = { "in", "on", "at", "to" },
		h = "月（July）の前は in。" },
	{ id = "g20", q = "We have no school (     ) Sunday.", c = { "on", "in", "at", "of" },
		h = "曜日（Sunday）の前は on。" },
	{ id = "g21", q = "This is a picture (     ) my family.", c = { "of", "on", "at", "to" },
		h = "a picture of 〜 で「〜の写真」。" },
	{ id = "g22", q = "I like dogs, (     ) my brother likes cats.", c = { "but", "because", "so", "or" },
		h = "「わたしは犬が好き、でも兄はネコが好き」。反対のことをつなぐ but（でも）。" },
	{ id = "g23", q = "A: Is this your bag?  B: No, (     ) isn't.", c = { "it", "he", "she", "this" },
		h = "this（これ）で聞かれたら、答えでは it を使う。" },
	{ id = "g24", q = "A: Whose umbrella is this?  B: It's (     ).", c = { "mine", "my", "me", "I" },
		h = "「わたしのもの」は mine。" },
	{ id = "g25", q = "I know (     ). She is my classmate.", c = { "her", "she", "hers", "they" },
		h = "know のあと（〜を）に来る形は her。" },
	{ id = "g26", q = "Look! The cat (     ) on the bed.", c = { "is sleeping", "sleeps", "sleep", "to sleep" },
		h = "Look!（見て！）は今起きていること。is 〜ing を使う。" },
	{ id = "g27", q = "A: Are you a teacher?  B: Yes, I (     ).", c = { "am", "do", "are", "is" },
		h = "Are you 〜? と聞かれたら Yes, I am. で答える。" },
	{ id = "g28", q = "A: What (     ) your sister doing?  B: She's cooking.", c = { "is", "are", "does", "do" },
		h = "「今〜している？」は be動詞 ＋ 〜ing。your sister には is。" },
	{ id = "g29", q = "My brother (     ) a new bike.", c = { "has", "have", "is", "are" },
		h = "My brother は1人なので have が has にかわる。" },
	{ id = "g30", q = "Do you have (     ) pets?", c = { "any", "a", "one", "an" },
		h = "pets（ふくすう）で「何か〜いる？」とたずねるときは any。" },
	{ id = "g31", q = "Yumi can (     ) the piano well.", c = { "play", "plays", "playing", "to play" },
		h = "can のあとは動詞の元の形。" },
	{ id = "g32", q = "I usually walk (     ) school.", c = { "to", "at", "on", "in" },
		h = "walk to 〜 で「〜へ歩いて行く」。" },
	{ id = "g33", q = "A: (     ) sport do you like?  B: I like soccer.", c = { "What", "Where", "Who", "How" },
		h = "What sport 〜? で「何のスポーツ？」。" },
	{ id = "g34", q = "A: How (     ) is this cap?  B: It's 500 yen.", c = { "much", "many", "old", "long" },
		h = "How much 〜? で「いくら？」とねだんをたずねる。" },
	{ id = "g35", q = "A: How (     ) are you?  B: I'm ten years old.", c = { "old", "much", "many", "long" },
		h = "How old 〜? で「何さい？」。" },
	{ id = "g36", q = "Kenta (     ) his homework every day.", c = { "does", "do", "doing", "is" },
		h = "Kenta は1人なので do が does にかわる。" },
	{ id = "g37", q = "These (     ) my books.", c = { "are", "is", "am", "this" },
		h = "These（これら）はふくすうなので are。" },
	{ id = "g38", q = "Which do you like, tea (     ) coffee?", c = { "or", "and", "but", "so" },
		h = "A or B で「A か B か」。どちらかをえらぶときは or。" },
	{ id = "g39", q = "A: Where are you from?  B: I'm (     ) Australia.", c = { "from", "to", "at", "of" },
		h = "I'm from 〜 で「〜の出身です」。" },
	{ id = "g40", q = "Can I (     ) your eraser?", c = { "use", "uses", "using", "to use" },
		h = "Can のあとは動詞の元の形。" },
	{ id = "g41", q = "A: (     ) is this?  B: It's a pen.", c = { "What", "Who", "Where", "When" },
		h = "「これは何？」なので What。" },
	{ id = "g42", q = "My father (     ) to work by car.", c = { "goes", "go", "going", "to go" },
		h = "My father は1人なので go に es をつけて goes。" },
	{ id = "g43", q = "(     ) your hands before lunch.", c = { "Wash", "Washes", "Washing", "To wash" },
		h = "「〜しなさい」は動詞の元の形で文を始める（命令文）。" },
	{ id = "g44", q = "Mike and Ken (     ) playing soccer now.", c = { "are", "is", "am", "does" },
		h = "Mike and Ken（2人）なので are ＋ 〜ing。" },
	{ id = "g45", q = "A: Is your brother a student?  B: Yes, (     ) is.", c = { "he", "she", "it", "they" },
		h = "your brother（男の人1人）は答えでは he になる。" },
	{ id = "g46", q = "A: Do you have a pet?  B: No, I (     ).", c = { "don't", "doesn't", "isn't", "aren't" },
		h = "Do you 〜? には No, I don't. で答える。" },
	{ id = "g47", q = "A: Does Emi like music?  B: Yes, she (     ).", c = { "does", "do", "is", "are" },
		h = "Does 〜? には does で答える。Yes, she does.。" },
	{ id = "g48", q = "I go to the library (     ) Saturdays.", c = { "on", "at", "in", "to" },
		h = "曜日の前は on。on Saturdays ＝ 毎週土曜日に。" },
	{ id = "g49", q = "Let's go (     ) the park.", c = { "to", "at", "on", "of" },
		h = "go to 〜 で「〜へ行く」。" },
	{ id = "g50", q = "A: (     ) do you live?  B: In Osaka.", c = { "Where", "When", "Who", "What" },
		h = "In Osaka（大阪に）は場所。「どこ？」は Where。" },
	{ id = "g51", q = "A: (     ) are you?  B: I'm fine.", c = { "How", "Who", "What", "Where" },
		h = "How are you?（元気？）。" },
	{ id = "g52", q = "This is (     ) apple.", c = { "an", "a", "two", "many" },
		h = "apple は a, i, u, e, o の音で始まるので a ではなく an。" },
	{ id = "g53", q = "Look at (     ) birds in the tree.", c = { "those", "that", "this", "a" },
		h = "birds（ふくすう）には those（あれらの）を使う。" },
	{ id = "g54", q = "Kumi often (     ) her grandmother.", c = { "visits", "visit", "visiting", "to visit" },
		h = "Kumi は1人なので visit に s をつけて visits。often ＝ よく。" },
	{ id = "g55", q = "A: Who (     ) the piano in your family?  B: My mother does.", c = { "plays", "play", "playing", "to play" },
		h = "Who（だれが）は1人としてあつかうので plays。" },
	{ id = "g56", q = "My sister is a good (     ). She cooks every day.", c = { "cook", "cooks", "cooking", "to cook" },
		h = "a good cook で「料理がじょうずな人」。a のあとなので名詞の cook。" },
	{ id = "g57", q = "A: What do you do on Sundays?  B: I usually (     ) TV.", c = { "watch", "watches", "watching", "to watch" },
		h = "I のときは動詞はそのまま。watch TV ＝ テレビを見る。" },
	{ id = "g58", q = "There are many books in (     ) room.", c = { "my", "I", "me", "mine" },
		h = "「わたしの へや」は my room。" },
	{ id = "g59", q = "This is my friend. (     ) name is Lisa.", c = { "Her", "She", "Hers", "He" },
		h = "「彼女の名前」は her name。" },
	{ id = "g60", q = "A: How many brothers do you have?  B: I have (     ) brothers.", c = { "two", "a", "one", "an" },
		h = "brothers（ふくすう）なので 2人以上。two brothers。" },
	{ id = "g61", q = "(     ) quiet in the library, please.", c = { "Be", "Are", "Is", "Am" },
		h = "「静かにしなさい」の命令文は be動詞の元の形 Be で始める。" },
	{ id = "g62", q = "A: What time is it?  B: It's seven (     ).", c = { "o'clock", "hour", "time", "clock" },
		h = "「7時ちょうど」は seven o'clock。" },
	{ id = "g63", q = "We (     ) not hungry now.", c = { "are", "is", "am", "do" },
		h = "We のときの be動詞は are。" },
	{ id = "g64", q = "I listen (     ) music every night.", c = { "to", "at", "in", "for" },
		h = "listen to 〜 で「〜を聞く」。" },
	{ id = "g65", q = "A: Is that your bike?  B: No, it's (     ).", c = { "his", "he", "him", "they" },
		h = "「彼のもの」は his。" },
	{ id = "g66", q = "I am (     ) the tennis club.", c = { "in", "on", "at", "to" },
		h = "be in 〜 club で「〜部に入っている」。" },
	{ id = "g67", q = "Please come (     ) my house.", c = { "to", "at", "in", "on" },
		h = "come to 〜 で「〜に来る」。" },
	{ id = "g68", q = "A: Are these your pencils?  B: Yes, (     ) are.", c = { "they", "it", "this", "we" },
		h = "these（これら）で聞かれたら、答えでは they を使う。" },
	{ id = "g69", q = "A: What (     ) do you like?  B: I like red.", c = { "color", "time", "day", "sport" },
		h = "red（赤）と答えているので What color（何色）。" },
	{ id = "g70", q = "A: Can your brother ski?  B: No, he (     ).", c = { "can't", "doesn't", "isn't", "don't" },
		h = "Can 〜? には can / can't で答える。" },
}

---------------------------------------------------------------------------
-- かいわ（英検5級 大問2 の形：会話の (  ) に入るものをえらぶ）
---------------------------------------------------------------------------
local KAIWA = {
	{ id = "k01", a = "How are you?", c = { "I'm fine, thank you.", "I'm ten years old.", "It's sunny.", "Yes, I am." },
		h = "How are you?（元気？）には I'm fine.（元気です）と答える。" },
	{ id = "k02", a = "Thank you for the present.", c = { "You're welcome.", "I'm sorry.", "See you.", "Good night." },
		h = "お礼を言われたら You're welcome.（どういたしまして）。" },
	{ id = "k03", a = "What time is it?", c = { "It's three o'clock.", "It's Monday.", "It's sunny.", "It's mine." },
		h = "What time 〜? は時こくをたずねている。" },
	{ id = "k04", a = "Can I use your pen?", c = { "Sure. Here you are.", "No, I'm not.", "Yes, I do.", "I'm fine." },
		h = "Can I 〜?（〜してもいい？）には Sure.（いいよ）。Here you are. は「はい、どうぞ」。" },
	{ id = "k05", a = "How is the weather today?", c = { "It's cloudy.", "It's Friday.", "It's ten.", "It's my bag." },
		h = "天気をたずねているので It's cloudy.（くもりです）。" },
	{ id = "k06", a = "Nice to meet you.", c = { "Nice to meet you, too.", "You're welcome.", "I'm sorry.", "Good night." },
		h = "はじめて会ったときは Nice to meet you, too.（こちらこそ よろしく）と返す。" },
	{ id = "k07", a = "Let's go to the park.", c = { "Yes, let's.", "No, I'm not.", "You're welcome.", "It's mine." },
		h = "Let's 〜.（〜しよう）にさんせいするときは Yes, let's.（うん、そうしよう）。" },
	{ id = "k08", a = "What color do you like?", c = { "I like blue.", "It's Monday.", "Yes, I do.", "I'm fine." },
		h = "What color（何色？）と聞かれているので色を答える。" },
	{ id = "k09", a = "Mom, where is my cap?", c = { "It's on your bed.", "It's blue.", "It's five dollars.", "It's Sunday." },
		h = "Where（どこ？）と聞いているので場所を答える。" },
	{ id = "k10", a = "How much is this T-shirt?", c = { "It's 1,000 yen.", "It's yours.", "It's three o'clock.", "It's on Sunday." },
		h = "How much 〜? はねだんをたずねている。" },
	{ id = "k11", a = "Whose bike is this?", c = { "It's my brother's.", "It's new.", "It's by the door.", "Yes, it is." },
		h = "Whose（だれの？）には「〜のもの」と答える。my brother's ＝ 兄（弟）のもの。" },
	{ id = "k12", a = "What are you doing?", c = { "I'm doing my homework.", "I'm fine.", "Yes, I am.", "It's on the desk." },
		h = "What are you doing?（何をしているの？）には I'm 〜ing. で答える。" },
	{ id = "k13", a = "See you tomorrow!", c = { "See you.", "Nice to meet you.", "I'm sorry.", "Here you are." },
		h = "「またあした！」と言われたら See you.（またね）。" },
	{ id = "k14", a = "Which do you like, dogs or cats?", c = { "I like cats.", "Yes, I do.", "No, I don't.", "I have a dog." },
		h = "Which（どっち？）には Yes / No ではなく、どちらかを答える。" },
	{ id = "k15", a = "How many cats do you have?", c = { "I have two.", "I'm two.", "Yes, I do.", "They're black." },
		h = "How many（いくつ？）には数を答える。" },
	{ id = "k16", a = "Who is that tall boy?", c = { "He's my cousin, Ken.", "He's playing soccer.", "He's fine.", "He's in the gym." },
		h = "Who（だれ？）には、その人がだれかを答える。cousin ＝ いとこ。" },
	{ id = "k17", a = "Let's play soccer after school.", c = { "Sorry, I can't. I'm busy today.", "You're welcome.", "It's mine.", "Good night." },
		h = "さそいをことわるときは Sorry, I can't.（ごめん、できないんだ）。" },
	{ id = "k18", a = "Here you are.", c = { "Thank you.", "Good night.", "I'm ten.", "No, it isn't." },
		h = "物をわたされたら Thank you.（ありがとう）。" },
	{ id = "k19", a = "When is your birthday?", c = { "It's April 10.", "It's ten o'clock.", "It's sunny.", "It's mine." },
		h = "When（いつ？）＋ birthday なので日付を答える。" },
	{ id = "k20", a = "Good night, Mom.", c = { "Good night.", "Good morning.", "Nice to meet you.", "Here you are." },
		h = "夜、ねる前のあいさつには Good night. で返す。" },
	{ id = "k21", a = "Is this your notebook?", c = { "No, it isn't. It's Mike's.", "No, I don't.", "Yes, I am.", "Yes, you can." },
		h = "Is this 〜? には Yes, it is. / No, it isn't. で答える。" },
	{ id = "k22", a = "Do you play the piano?", c = { "Yes, I do.", "Yes, I am.", "Yes, it is.", "Yes, you are." },
		h = "Do you 〜? には Yes, I do. / No, I don't. で答える。" },
	{ id = "k23", a = "What day is it today?", c = { "It's Wednesday.", "It's sunny.", "It's three.", "It's July 5." },
		h = "What day（何曜日？）なので曜日を答える。" },
	{ id = "k24", a = "Where do you live?", c = { "I live in Kobe.", "I'm fine.", "At seven.", "By bike." },
		h = "Where（どこ？）なので場所を答える。" },
	{ id = "k25", a = "How do you go to school?", c = { "I walk.", "At eight.", "I'm a student.", "It's big." },
		h = "How（どうやって？）なので方法を答える。walk ＝ 歩く。" },
	{ id = "k26", a = "Do you like baseball?", c = { "Yes, I do. I play it every day.", "Yes, I am.", "No, it isn't.", "I'm ten." },
		h = "Do you 〜? には Yes, I do. / No, I don't.。" },
	{ id = "k27", a = "Can you swim?", c = { "Yes, I can.", "Yes, I do.", "Yes, it is.", "No, I'm not." },
		h = "Can you 〜? には Yes, I can. / No, I can't.。" },
	{ id = "k28", a = "Excuse me. Where is the station?", c = { "It's over there.", "It's ten o'clock.", "It's 200 yen.", "It's Monday." },
		h = "場所を聞かれているので It's over there.（あそこです）。" },
	{ id = "k29", a = "What's this?", c = { "It's a present for you.", "It's three o'clock.", "Yes, it is.", "It's Friday." },
		h = "What's this?（これは何？）には物の名前を答える。" },
	{ id = "k30", a = "Good morning, Mr. Brown.", c = { "Good morning.", "Good night.", "See you.", "You're welcome." },
		h = "朝のあいさつには Good morning. で返す。" },
	{ id = "k31", a = "What do you want for your birthday?", c = { "I want a new bike.", "It's in May.", "I'm ten.", "Yes, I do." },
		h = "「誕生日に何がほしい？」なので I want 〜.（〜がほしい）。" },
	{ id = "k32", a = "What's your favorite subject?", c = { "I like science.", "It's Tuesday.", "Yes, it is.", "I'm in the classroom." },
		h = "subject ＝ 教科。好きな教科を答える。" },
	{ id = "k33", a = "How old is your sister?", c = { "She's twelve.", "She's tall.", "She's at home.", "She's my sister." },
		h = "How old（何さい？）なので年れいを答える。" },
	{ id = "k34", a = "Are you hungry?", c = { "Yes. Let's eat lunch.", "Yes, I do.", "No, it isn't.", "It's lunch." },
		h = "Are you 〜? には Yes / No ＋ I am のなかま で答える。ここでは「うん、昼ごはんを食べよう」。" },
	{ id = "k35", a = "Is it cold today?", c = { "Yes, it is.", "Yes, I am.", "No, I don't.", "It's Monday." },
		h = "Is it 〜? には Yes, it is. / No, it isn't.。" },
	{ id = "k36", a = "Which pencil is yours?", c = { "The red one.", "Yes, it is.", "I have two.", "At school." },
		h = "Which（どれ？）には「赤いの」のように、どれかを答える。" },
	{ id = "k37", a = "Can you help me, Dad?", c = { "Sure. What is it?", "You're welcome.", "Me, too.", "Good night." },
		h = "「手伝って」に「いいよ、何？」と答えるのが自然。" },
	{ id = "k38", a = "I'm sorry.", c = { "That's all right.", "Thank you.", "Here you are.", "Nice to meet you." },
		h = "あやまられたら That's all right.（だいじょうぶだよ）。" },
	{ id = "k39", a = "What time do you go to bed?", c = { "At nine thirty.", "In my room.", "Every day.", "With my dog." },
		h = "What time（何時に？）なので時こくを答える。" },
	{ id = "k40", a = "Who is your English teacher?", c = { "Ms. Green is.", "In the classroom.", "On Monday.", "It's English." },
		h = "Who（だれ？）なので人を答える。" },
	{ id = "k41", a = "Where are you, Tom?", c = { "I'm in the kitchen.", "I'm fine.", "I'm eleven.", "I'm a student." },
		h = "Where（どこ？）なので、いる場所を答える。" },
	{ id = "k42", a = "What are you eating?", c = { "A sandwich.", "In the park.", "At noon.", "Yes, I am." },
		h = "What（何を？）なので食べている物を答える。" },
	{ id = "k43", a = "How many students are in your class?", c = { "Thirty.", "Ten years old.", "At school.", "Every day." },
		h = "How many（何人？）なので数を答える。" },
	{ id = "k44", a = "Do you have a pen?", c = { "Yes. Here you are.", "Yes, I am.", "No, it isn't.", "You're welcome." },
		h = "「ペン持ってる？」に「うん、はいどうぞ」。" },
	{ id = "k45", a = "Let's sing a song together.", c = { "OK. Let's sing.", "Thank you.", "I'm fine.", "See you." },
		h = "Let's 〜.（〜しよう）に OK. で答える。" },
}

---------------------------------------------------------------------------
-- ならべかえ（英検5級 大問3 の形：日本語に合うように単語をならべる）
---------------------------------------------------------------------------
local NARABE = {
	{ id = "n01", jp = "わたしは毎朝7時に起きます。", en = "I get up at seven every morning." },
	{ id = "n02", jp = "あなたは何のスポーツが好きですか。", en = "What sport do you like?" },
	{ id = "n03", jp = "わたしの兄はギターをひくことができます。", en = "My brother can play the guitar." },
	{ id = "n04", jp = "わたしたちは放課後、公園でサッカーをします。", en = "We play soccer in the park after school." },
	{ id = "n05", jp = "これはわたしの新しい自転車です。", en = "This is my new bike." },
	{ id = "n06", jp = "今、何時ですか。", en = "What time is it now?" },
	{ id = "n07", jp = "彼女は今、本を読んでいます。", en = "She is reading a book now." },
	{ id = "n08", jp = "わたしはねこがとても好きです。", en = "I like cats very much." },
	{ id = "n09", jp = "あなたには兄弟がいますか。", en = "Do you have any brothers?" },
	{ id = "n10", jp = "あなたはどこに住んでいますか。", en = "Where do you live?" },
	{ id = "n11", jp = "まどを開けてください。", en = "Please open the window." },
	{ id = "n12", jp = "ケンは何時にねますか。", en = "What time does Ken go to bed?" },
	{ id = "n13", jp = "夏はわたしのいちばん好きな季節です。", en = "Summer is my favorite season." },
	{ id = "n14", jp = "夕ごはんの前に宿題をしなさい。", en = "Do your homework before dinner." },
	{ id = "n15", jp = "わたしの父は車で仕事に行きます。", en = "My father goes to work by car." },
	{ id = "n16", jp = "このペンはだれのものですか。", en = "Whose pen is this?" },
	{ id = "n17", jp = "いっしょに昼ごはんを食べましょう。", en = "Let's eat lunch together." },
	{ id = "n18", jp = "わたしは朝はテレビを見ません。", en = "I don't watch TV in the morning." },
	{ id = "n19", jp = "あなたはピアノをひくことができますか。", en = "Can you play the piano?" },
	{ id = "n20", jp = "わたしの母は料理がじょうずです。", en = "My mother is a good cook." },
	{ id = "n21", jp = "わたしは毎日、英語を勉強します。", en = "I study English every day." },
	{ id = "n22", jp = "あなたのお姉さんは何さいですか。", en = "How old is your sister?" },
	{ id = "n23", jp = "わたしのかばんはつくえの下にあります。", en = "My bag is under the desk." },
	{ id = "n24", jp = "トムはサッカーがじょうずです。", en = "Tom is a good soccer player." },
	{ id = "n25", jp = "あなたは何色が好きですか。", en = "What color do you like?" },
	{ id = "n26", jp = "わたしは自転車で学校に行きます。", en = "I go to school by bike." },
	{ id = "n27", jp = "あなたはねこを何びき飼っていますか。", en = "How many cats do you have?" },
	{ id = "n28", jp = "わたしの父は今、料理をしています。", en = "My father is cooking now." },
	{ id = "n29", jp = "図書館では静かにしなさい。", en = "Be quiet in the library." },
	{ id = "n30", jp = "ケンは毎週日曜日にテニスをします。", en = "Ken plays tennis on Sundays." },
	{ id = "n31", jp = "あなたの誕生日はいつですか。", en = "When is your birthday?" },
	{ id = "n32", jp = "わたしの妹は泳ぐことができません。", en = "My sister cannot swim." },
	{ id = "n33", jp = "あれはだれの自転車ですか。", en = "Whose bike is that?" },
	{ id = "n34", jp = "わたしは夕ごはんのあとにテレビを見ます。", en = "I watch TV after dinner." },
	{ id = "n35", jp = "わたしの家族は東京に住んでいます。", en = "My family lives in Tokyo." },
	{ id = "n36", jp = "公園へ行きましょう。", en = "Let's go to the park." },
	{ id = "n37", jp = "あなたはどこでテニスをしますか。", en = "Where do you play tennis?" },
	{ id = "n38", jp = "これはわたしのお気に入りの本です。", en = "This is my favorite book." },
	{ id = "n39", jp = "あなたは朝ごはんに何を食べますか。", en = "What do you eat for breakfast?" },
	{ id = "n40", jp = "わたしの母は毎朝コーヒーを飲みます。", en = "My mother drinks coffee every morning." },
}

---------------------------------------------------------------------------
-- 索引づくり
---------------------------------------------------------------------------
Data.WORDS = {}
Data.WORD_BY_EN = {}
Data.WORDS_BY_GROUP = {}
for _, w in ipairs(WORDS) do
	local entry = { en = w[1], ja = w[2], g = w[3] }
	assert(not Data.WORD_BY_EN[entry.en], "duplicate word " .. entry.en)
	table.insert(Data.WORDS, entry)
	Data.WORD_BY_EN[entry.en] = entry
	Data.WORDS_BY_GROUP[entry.g] = Data.WORDS_BY_GROUP[entry.g] or {}
	table.insert(Data.WORDS_BY_GROUP[entry.g], entry)
end

Data.GRAMMAR, Data.KAIWA, Data.NARABE = GRAMMAR, KAIWA, NARABE
Data.BY_ID = {}
for _, list in ipairs({ GRAMMAR, KAIWA, NARABE }) do
	for _, item in ipairs(list) do
		assert(not Data.BY_ID[item.id], "duplicate question id " .. item.id)
		Data.BY_ID[item.id] = item
	end
end

-- "I get up at seven every morning." → { "I","get",... }, "."
function Data.splitSentence(en)
	local body, punct = en:match("^(.-)([%.%?!])$")
	if not body then
		body, punct = en, ""
	end
	local words = {}
	for word in body:gmatch("%S+") do
		table.insert(words, word)
	end
	return words, punct
end

local function shuffle(t)
	for i = #t, 2, -1 do
		local j = math.random(i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end
Data.shuffle = shuffle

---------------------------------------------------------------------------
-- 出題: id から画面に出す問題を作る
--   choice 問題 → { id, kind="choice", sub, prompt, choices, answer, speakBefore, speakAfter, hint }
--   ならべかえ  → { id, kind="order", sub, prompt, tiles, answer, punct, speakAfter, hint }
-- word の id は "w|<英語>|e2j" または "w|<英語>|j2e"
---------------------------------------------------------------------------
function Data.buildQuestion(id)
	local wordEn, dir = id:match("^w|(.+)|([ej]2[ej])$")
	if wordEn then
		local entry = Data.WORD_BY_EN[wordEn]
		if not entry then
			return nil
		end
		local key = dir == "e2j" and "ja" or "en"
		local pool = {}
		local seen = { [entry.ja] = true, [entry.en] = true }
		for _, other in ipairs(shuffle(table.clone(Data.WORDS_BY_GROUP[entry.g]))) do
			if not seen[other.ja] and not seen[other.en] then
				seen[other.ja], seen[other.en] = true, true
				table.insert(pool, other[key])
				if #pool == 3 then
					break
				end
			end
		end
		local choices = { entry[key] }
		for _, c in ipairs(pool) do
			table.insert(choices, c)
		end
		return {
			id = id,
			kind = "choice",
			sub = dir == "e2j" and "この英語の いみは どれかな？" or "英語で なんと言う？",
			prompt = dir == "e2j" and entry.en or entry.ja,
			choices = shuffle(choices),
			answer = entry[key],
			speakBefore = dir == "e2j" and entry.en or nil,
			speakAfter = entry.en,
			hint = entry.en .. "  ＝  " .. entry.ja,
		}
	end

	local item = Data.BY_ID[id]
	if not item then
		return nil
	end
	if item.q then
		local filled = item.q:gsub("%(%s*%)", function()
			return item.c[1]
		end)
		filled = filled:gsub("[AB]: ", "")
		return {
			id = id,
			kind = "choice",
			sub = "(     ) に入るものを えらぼう",
			prompt = item.q,
			choices = shuffle(table.clone(item.c)),
			answer = item.c[1],
			speakAfter = filled,
			hint = item.h,
		}
	elseif item.a then
		return {
			id = id,
			kind = "choice",
			sub = "会話の (     ) に入るものを えらぼう",
			prompt = "A: " .. item.a .. "\nB: (          )",
			choices = shuffle(table.clone(item.c)),
			answer = item.c[1],
			speakBefore = item.a,
			speakAfter = item.a .. " ... " .. item.c[1],
			hint = item.h,
		}
	else
		local words, punct = Data.splitSentence(item.en)
		local tiles = table.clone(words)
		-- 正解と同じ順にならないようにシャッフル
		for _ = 1, 10 do
			shuffle(tiles)
			if table.concat(tiles, " ") ~= table.concat(words, " ") then
				break
			end
		end
		return {
			id = id,
			kind = "order",
			sub = "日本語に合うように、ことばを ならべよう",
			prompt = item.jp,
			tiles = tiles,
			answer = table.concat(words, " "),
			punct = punct,
			speakAfter = item.en,
			hint = "せいかい： " .. item.en,
		}
	end
end

-- 採点（サーバーが使う）。given は選んだ選択肢の文字列、ならべかえはスペース区切りの文。
function Data.check(id, given)
	if type(id) ~= "string" or type(given) ~= "string" then
		return false, nil
	end
	local wordEn, dir = id:match("^w|(.+)|([ej]2[ej])$")
	local answer
	if wordEn then
		local entry = Data.WORD_BY_EN[wordEn]
		if entry then
			answer = dir == "e2j" and entry.ja or entry.en
		end
	else
		local item = Data.BY_ID[id]
		if item and item.c then
			answer = item.c[1]
		elseif item and item.en then
			answer = table.concat((Data.splitSentence(item.en)), " ")
		end
	end
	if not answer then
		return false, nil
	end
	return given == answer, answer
end

---------------------------------------------------------------------------
-- モードごとの問題セット（id のリスト）
---------------------------------------------------------------------------
local function pickIds(list, n)
	local ids = {}
	for _, item in ipairs(shuffle(table.clone(list))) do
		table.insert(ids, item.id)
		if #ids == n then
			break
		end
	end
	return ids
end

local function pickWordIds(n)
	local ids = {}
	for _, w in ipairs(shuffle(table.clone(Data.WORDS))) do
		table.insert(ids, "w|" .. w.en .. "|" .. (math.random() < 0.5 and "e2j" or "j2e"))
		if #ids == n then
			break
		end
	end
	return ids
end

Data.MODES = {
	{ key = "tango",  icon = "🍎", name = "たんご",           desc = "ことばの いみ 10問",       color = Color3.fromRGB(255, 140, 90) },
	{ key = "bunpo",  icon = "✏️", name = "ぶんぽう",         desc = "(  ) をうめよう 10問",      color = Color3.fromRGB(90, 170, 255) },
	{ key = "kaiwa",  icon = "💬", name = "かいわ",           desc = "会話の こたえ 10問",       color = Color3.fromRGB(120, 205, 110) },
	{ key = "narabe", icon = "🧩", name = "ならべかえ",       desc = "文を つくろう 5問",        color = Color3.fromRGB(190, 130, 255) },
	{ key = "moshi",  icon = "🏆", name = "もぎテスト",       desc = "ぜんぶ まぜて 20問",       color = Color3.fromRGB(255, 200, 60) },
	{ key = "nigate", icon = "🔁", name = "にがて ふくしゅう", desc = "まちがえた問題に リベンジ", color = Color3.fromRGB(255, 110, 150) },
}

-- weakIds: にがてモード用（プロフィールから渡す）
function Data.makeSet(mode, weakIds)
	if mode == "tango" then
		return pickWordIds(10)
	elseif mode == "bunpo" then
		return pickIds(GRAMMAR, 10)
	elseif mode == "kaiwa" then
		return pickIds(KAIWA, 10)
	elseif mode == "narabe" then
		return pickIds(NARABE, 5)
	elseif mode == "moshi" then
		local ids = {}
		for _, part in ipairs({ pickWordIds(6), pickIds(GRAMMAR, 6), pickIds(KAIWA, 4), pickIds(NARABE, 4) }) do
			for _, id in ipairs(part) do
				table.insert(ids, id)
			end
		end
		return ids
	elseif mode == "nigate" then
		local ids = {}
		for _, id in ipairs(shuffle(table.clone(weakIds or {}))) do
			if Data.buildQuestion(id) then
				table.insert(ids, id)
				if #ids == 10 then
					break
				end
			end
		end
		return ids
	end
	return {}
end

return Data
