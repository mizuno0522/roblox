-- ReplicatedStorage/BootyConfig (ModuleScript)
-- ゲーム名・文言・数値はここだけ直せば全体に反映されます（ゲーム内の表示と音声は英語）。
local C = {
	TITLE = "SHIRI ZUMO",
	TAGLINE = "Dodge, push, and keep your balance!",

	MUSIC_ID = "", -- 動画と同じ曲を流すときは、Robloxにアップロードした音声の番号を入れる

	-- 行司の声（文章の説明だけから作った架空の声。作り方は voice/README.md）
	GYOJI = {
		miatte = "110893645735084", -- 見合って、見合って（構え）
		start = "109164746883076", -- はっけよーい、のこったぁっ（立ち合い）
		nokotta = "101175555275860", -- のこった、のこった（落ちそうなとき）
		hakkeyoi = "81165869481949", -- はっけよーい（動きが止まったとき）
	},
	CALL_FIRST = 3, -- 立ち合いの声が終わるまで、次の掛け声を待つ秒数
	CALL_GAP = 4, -- 掛け声と掛け声の間
	CALL_QUIET = 5, -- 押し合いがこの秒数なければ「はっけよーい」

	NAMES = { "Blue", "Yellow" },
	WINS_NEEDED = 2, -- 2本先取

	STAND = 2.1, -- 足場の半径。2人が背中合わせでやっと立てる大きさ

	-- 時間（秒）
	SHAKE_LIMIT = 5, -- この時間で自動的に握手
	SHAKE_TIME = 1.6,
	TURN_TIME = 1.1,
	READY_MIN = 1.9, -- 「見合って、見合って」を言い終えてから合図が出る長さ
	READY_MAX = 3.1,
	FIGHT_LIMIT = 45, -- ここまで決まらなければ、傾きの小さい側の勝ち
	RESULT_TIME = 3.2,
	GOODGAME_TIME = 2.4,
	REMATCH_LIMIT = 10,
	CPU_WAIT = 8, -- 相手がいないとき、練習用CPUが来るまで
	CPU_DODGE = 0.35, -- CPUが押しをかわす確率（大きいほど強い）
	CPU_COUNTER = 0.3, -- かわしたあと、すぐ押し返す確率
	CPU_STEADY = 0.6, -- CPUがよろけを立て直すうまさ（0〜1）
	CPU_PAUSE = 1.5, -- CPUが次に押すまでの長さ（大きいほど弱い）

	-- 試合の時間の流れ（1=もとの速さ）。人は約1秒に1回しか判断できないので、予備動作が1秒より長くなるようにゆるめる
	-- 下の「バランス」「押す・かわす」とCPUの秒数は、実際にはこの値で割った長さになる（例: WINDUP 0.42 → 1.2秒）
	PACE = 0.35,

	-- バランス。体の傾きは 0=まっすぐ、1=台から落ちる
	LEAN = 16, -- 矢印で体をかたむける力
	STRAIN = 0.35, -- かたむけ続けると、1秒ごとにこの割合ずつ倒れやすくなる
	SNAP = 3.2, -- 押した瞬間にすばやく体を引く勢い
	SNAP_WAIT = 0.45, -- 続けて素早く引けるまでの時間
	SPRING = 40, -- まっすぐに戻ろうとする力
	DAMP = 7,
	SAFE = 0.5, -- ここまでは自然に戻る
	TIP = 0.72, -- ここを越えると、立て直さないかぎり倒れていく
	FALL = 20, -- 越えたあと倒れていく速さ（小さいほど、こらえる時間が長い）
	SWAY = 1.6, -- 立っているだけで生まれる揺れ
	TIRE_START = 15, -- この秒数から足もとがだんだん不安定になる
	TIRE_END = 40,
	TIRE_MIN = 0.4,

	-- 押す・かわす
	WINDUP = 0.42, -- 押す前の予備動作。相手はこれを見てかわせる
	COOLDOWN = 0.9,
	HIT = 7, -- 当たったとき相手が受ける勢い
	RECOIL = 2.6, -- 当てた側にも返ってくる勢い
	OPEN = 1.35, -- 押そうとしている相手に先に当てたときの倍率
	WHIFF = 4, -- かわされたとき、支えを失って前へよろける勢い
	WHIFF_PULL = 15, -- よろけている間、流され続ける力。離れる向きの矢印を押すと早く立て直せる
	WHIFF_TIME = 1.0, -- よろけている時間＝かわした側が押し返すチャンス
	QUICK = 0.2, -- かわした直後の押し返しの予備動作（ふつうの押しより速い）
	CRUSH = 2.2, -- よろけている相手に当てたときの倍率
	HIT_WIDTH = 0.3, -- 左右にこれ以上ずれると当たらない
	HIT_REACH = 0.3, -- 2人のお尻がこれ以上離れると届かない
	GLANCE = 5, -- 中心を外して当たったとき、横へよろける強さ
	-- 必殺技（1本に1回）
	STEADY_KEEP = 0.4, -- STEADY: 傾きがこの割合まで戻る
	PHANTOM_TIME = 0.36, -- PHANTOM: 押すふりのあと、すばやく押せる時間
	SWEEP_WIND = 1.2, -- SWEEP: 予備動作が長くなる倍率（相手に見えやすい）
	SWEEP_WIDE = 2.6, -- SWEEP: 左右に届く広さの倍率
	SWEEP_MISS = 1.0, -- SWEEP: 空振りしたときのよろけの倍率
	FALSE_START = 5.5, -- フライングすると、よろけた状態で始まる
	-- 音楽の速さ（1分間の拍数）。握手からじわじわ速くなり、「HAKKEYOI! NOKOTTA!」で頂点。試合中はその速さを保つ
	TEMPO_CALM = 60, -- 待ち時間・握手の始まり・終わりのあいさつ
	TEMPO_FIGHT = 120, -- 試合中
}

-- CPU戦の難しさ。set に書いた数値だけが変わる。normal は上の値のまま（人どうしの試合もこれ）
C.LEVEL_ORDER = { "easy", "normal", "hard" }
C.LEVELS = {
	easy = { name = "EASY", set = { PACE = 0.25, CPU_PAUSE = 3, CPU_COUNTER = 0.05, CPU_STEADY = 0.3 } },
	normal = { name = "NORMAL", set = {} },
	hard = { name = "HARD", set = { PACE = 0.45, CPU_PAUSE = 1.0, CPU_COUNTER = 0.5, CPU_STEADY = 0.85, CPU_DODGE = 0.4 } },
}

-- 場面ごとに「何秒かけて、どの速さまで変えるか」。前の場面の速さから続けて変わるので、急に飛ばない
C.TEMPO = {
	shake = { 76, C.SHAKE_LIMIT },
	shaking = { 90, C.SHAKE_TIME },
	turn = { 104, C.TURN_TIME },
	ready = { 116, C.READY_MAX }, -- 合図の時刻はくじで決まる。曲で先読みできないよう、いちばん長い場合に合わせる
	fight = { C.TEMPO_FIGHT, 0 },
	result = { 84, C.RESULT_TIME }, -- 歓声の中で落ち着き、次の1本へまた上がっていく
}
function C.tempo(phase, t, from)
	local to = C.TEMPO[phase] or { C.TEMPO_CALM, 1.5 }
	local k = to[2] <= 0 and 1 or math.clamp(t / to[2], 0, 1)
	return from + (to[1] - from) * k
end

return C
