# generate_full_3d_world.py
# 本格的な3D立体世界（空港ターミナル、高層ビル群、かっこいいVTOL機、管制塔、
# 16の世界遺産を世界各地に見立てて二重の円状に配置し、乗り物選択パッド・街のお土産屋・
# 記念撮影スポット・背景の巨大な地球オブジェクトまで、すべてプログラムで完全自動構築するスクリプト）

import os
import math

output_file = "/Users/mizuno/game/WorldHeritageFlight.rbxlx"
base_dir = "/Users/mizuno/game/src"


def read_file(name):
    with open(os.path.join(base_dir, name), "r", encoding="utf-8") as f:
        return f.read()


flight_client = read_file("FlightClient.lua")
passport = read_file("WorldHeritagePassport.lua")
flight_map = read_file("WorldFlightMap.lua")
tour_guide = read_file("TourGuideSystem.lua")
title_screen = read_file("TitleScreen.lua")
narrator = read_file("Narrator.lua")
encyclopedia = read_file("HeritageEncyclopedia.lua")
plane_server = read_file("PlaneServer.lua")
leaderstats = read_file("Leaderstats.lua")
plane_recall = read_file("PlaneRecallTool.lua")
vehicle_spawner_src = read_file("VehicleSpawner.lua")
photo_spot_src = read_file("PhotoSpot.lua")
souvenir_shop_src = read_file("SouvenirShop.lua")
villager_greeter_src = read_file("VillagerGreeter.lua")
season_system_src = read_file("SeasonSystem.lua")

ref_count = 0


def get_ref():
    global ref_count
    ref_count += 1
    return f"RBX{ref_count}"


def make_cf(x, y, z, rx=0, ry=0, rz=0):
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)

    r00 = cy * cz
    r01 = -cy * sz
    r02 = sy
    r10 = sx * sy * cz + cx * sz
    r11 = -sx * sy * sz + cx * cz
    r12 = -sx * cy
    r20 = -cx * sy * cz + sx * sz
    r21 = cx * sy * sz + sx * cz
    r22 = cx * cy

    return f"""<CoordinateFrame name="CFrame">
        <X>{x:.3f}</X><Y>{y:.3f}</Y><Z>{z:.3f}</Z>
        <R00>{r00:.4f}</R00><R01>{r01:.4f}</R01><R02>{r02:.4f}</R02>
        <R10>{r10:.4f}</R10><R11>{r11:.4f}</R11><R12>{r12:.4f}</R12>
        <R20>{r20:.4f}</R20><R21>{r21:.4f}</R21><R22>{r22:.4f}</R22>
    </CoordinateFrame>"""


def make_part(name, size, pos, color_int=194, material=256, shape=1, anchored=True, can_collide=True, trans=0.0, rot=(0, 0, 0), color3=None, ref=None):
    ref = ref or get_ref()
    rx, ry, rz = rot
    if color3:
        color_xml = f'<Color3 name="Color"><R>{color3[0]}</R><G>{color3[1]}</G><B>{color3[2]}</B></Color3>'
    else:
        color_xml = f'<int name="BrickColor">{color_int}</int>'
    return f"""<Item class="Part" referent="{ref}">
        <Properties>
            <string name="Name">{name}</string>
            <bool name="Anchored">{str(anchored).lower()}</bool>
            <bool name="CanCollide">{str(can_collide).lower()}</bool>
            <float name="Transparency">{trans}</float>
            <token name="shape">{shape}</token>
            {color_xml}
            <token name="Material">{material}</token>
            {make_cf(pos[0], pos[1], pos[2], rx, ry, rz)}
            <Vector3 name="size"><X>{size[0]}</X><Y>{size[1]}</Y><Z>{size[2]}</Z></Vector3>
        </Properties>
    </Item>"""


def make_script(name, source, is_local=False, is_module=False):
    ref = get_ref()
    cls = "ModuleScript" if is_module else ("LocalScript" if is_local else "Script")
    safe = source.replace("]]>", "]]]]><![CDATA[>")
    return f"""<Item class="{cls}" referent="{ref}">
        <Properties>
            <string name="Name">{name}</string>
            <ProtectedString name="Source"><![CDATA[{safe}]]></ProtectedString>
        </Properties>
    </Item>"""


def make_part_with_script(name, size, pos, script_name, script_src, color_int=194, material=256, trans=0.0, can_collide=False, shape=1):
    ref = get_ref()
    inner = make_script(script_name, script_src)
    return f"""<Item class="Part" referent="{ref}">
        <Properties>
            <string name="Name">{name}</string>
            <bool name="Anchored">true</bool>
            <bool name="CanCollide">{str(can_collide).lower()}</bool>
            <float name="Transparency">{trans}</float>
            <token name="shape">{shape}</token>
            <int name="BrickColor">{color_int}</int>
            <token name="Material">{material}</token>
            {make_cf(*pos)}
            <Vector3 name="size"><X>{size[0]}</X><Y>{size[1]}</Y><Z>{size[2]}</Z></Vector3>
        </Properties>
        {inner}
    </Item>"""


def make_sphere_mesh_part(name, pos, scale, color_int=23, material=256, trans=0.0):
    ref = get_ref()
    mesh_ref = get_ref()
    return f"""<Item class="Part" referent="{ref}">
        <Properties>
            <string name="Name">{name}</string>
            <bool name="Anchored">true</bool>
            <bool name="CanCollide">false</bool>
            <float name="Transparency">{trans}</float>
            <int name="BrickColor">{color_int}</int>
            <token name="Material">{material}</token>
            {make_cf(*pos)}
            <Vector3 name="size"><X>4</X><Y>4</Y><Z>4</Z></Vector3>
        </Properties>
        <Item class="SpecialMesh" referent="{mesh_ref}">
            <Properties>
                <token name="MeshType">5</token>
                <Vector3 name="Scale"><X>{scale[0]}</X><Y>{scale[1]}</Y><Z>{scale[2]}</Z></Vector3>
            </Properties>
        </Item>
    </Item>"""


def make_vehicle_spawner_src(vehicle_type):
    return vehicle_spawner_src.replace(
        'local VEHICLE_TYPE = pad:GetAttribute("VehicleType") or "Jet"',
        f'local VEHICLE_TYPE = "{vehicle_type}"',
    )


def make_photo_spot_src(title):
    return photo_spot_src.replace(
        'local SPOT_TITLE = pad:GetAttribute("SpotTitle") or "📸 旅の思い出記念撮影！"',
        f'local SPOT_TITLE = "{title}"',
    )


def make_souvenir_shop_src(item_name, food_trivia="", speed_boost=24):
    src = souvenir_shop_src.replace(
        'local ITEM_NAME = shopPart:GetAttribute("ItemName") or "🥐 パリの焼きたてクロワッサン"',
        f'local ITEM_NAME = "{item_name}"',
    )
    src = src.replace(
        'local SPEED_BOOST = shopPart:GetAttribute("SpeedBoost") or 24 -- 通常の歩行速度は16',
        f'local SPEED_BOOST = {speed_boost} -- 通常の歩行速度は16',
    )
    src = src.replace(
        'local FOOD_TRIVIA = shopPart:GetAttribute("FoodTrivia") or ""',
        f'local FOOD_TRIVIA = "{food_trivia}"',
    )
    return src


# 現地の人のあいさつを声で聞かせる時の「読ませる言葉」と「声の番号」。
# Robloxの音声合成にその土地の言葉の声がある場所は、その言葉・その声で話す。
# 声が無い言葉（ギリシャ語・スワヒリ語・クメール語・ナバホ語・ラパ・ヌイ語）は、
# 日本語の声(702)でカタカナ読みを話す。
GREETING_VOICES = {
    "Fuji": ("こんにちは！", "702"),
    "Eiffel": ("Bonjour !", "402"),
    "Pyramids": ("مرحبا", "802"),
    "MachuPicchu": ("¡Hola!", "102"),
    "GreatWall": ("你好！", "502"),
    "StatueOfLiberty": ("Hello!", "4"),
    "GreatBarrierReef": ("G'day!", "8"),
    "Himeji": ("ようこそ！", "702"),
    "Colosseum": ("Ciao!", "302"),
    "TajMahal": ("नमस्ते!", "602"),
    "Stonehenge": ("Hello!", "2"),
}


def make_villager_greeter_src(site_id, greeting, greeting_jp):
    spoken, voice_id = GREETING_VOICES.get(site_id, (greeting_jp, "702"))
    src = villager_greeter_src.replace(
        'local GREETING = script:GetAttribute("Greeting") or "Hello! 👋"',
        f'local GREETING = "{greeting}"',
    )
    src = src.replace(
        'local GREETING_JP = script:GetAttribute("GreetingJp") or "こんにちは！"',
        f'local GREETING_JP = "{greeting_jp}"',
    )
    src = src.replace(
        'local GREETING_SPOKEN = script:GetAttribute("GreetingSpoken") or "こんにちは！"',
        f'local GREETING_SPOKEN = "{spoken}"',
    )
    src = src.replace(
        'local GREETING_VOICE_ID = script:GetAttribute("GreetingVoiceId") or "702"',
        f'local GREETING_VOICE_ID = "{voice_id}"',
    )
    return src


def make_npc(site_id, pos, cloth_color, greeting, greeting_jp):
    model_ref = get_ref()
    # pos[1]はMainGroundの中心基準(0)で渡ってくるので、+2して地表面に脚の下端を合わせる
    ground_y = pos[1] + 2
    parts = []
    parts.append(make_part("Legs", (3, 3, 2), (pos[0], ground_y + 1.5, pos[2]), color_int=194, material=256, anchored=True, can_collide=False))
    parts.append(make_part("Torso", (3, 4, 2), (pos[0], ground_y + 5, pos[2]), color_int=cloth_color, material=256, anchored=True, can_collide=False))
    parts.append(make_part("Head", (2, 2, 2), (pos[0], ground_y + 8, pos[2]), color_int=24, material=256, shape=0, anchored=True, can_collide=False))
    parts_str = "\n".join(parts)
    inner_script = make_script("VillagerGreeter", make_villager_greeter_src(site_id, greeting, greeting_jp))
    return f"""<Item class="Model" referent="{model_ref}">
        <Properties>
            <string name="Name">{site_id}_Villager</string>
        </Properties>
        {parts_str}
        {inner_script}
    </Item>"""


def make_geography_trigger(geo_id, pos, size):
    script_src = f"""local sitePart = script.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local visited = {{}}
sitePart.Touched:Connect(function(hit)
    local char = hit.Parent
    local player = game.Players:GetPlayerFromCharacter(char) or (char.Parent and game.Players:GetPlayerFromCharacter(char.Parent))
    if player and not visited[player.UserId] then
        visited[player.UserId] = true
        local ev = ReplicatedStorage:FindFirstChild("GeographyFactEvent")
        if ev then ev:FireClient(player, "{geo_id}") end
        local ls = player:FindFirstChild("leaderstats")
        local coins = ls and ls:FindFirstChild("Coins")
        if coins then coins.Value = coins.Value + 30 end
    end
end)"""
    ref = get_ref()
    return f"""<Item class="Part" referent="{ref}">
        <Properties>
            <string name="Name">{geo_id}_GeoTrigger</string>
            <bool name="Anchored">true</bool>
            <bool name="CanCollide">false</bool>
            <float name="Transparency">0.85</float>
            <token name="Material">288</token>
            <int name="BrickColor">37</int>
            {make_cf(*pos)}
            <Vector3 name="size"><X>{size[0]}</X><Y>{size[1]}</Y><Z>{size[2]}</Z></Vector3>
        </Properties>
        {make_script("GeographyTriggerScript", script_src)}
    </Item>"""


def make_stamp_trigger(site_id, pos, size):
    script_src = f"""local sitePart = script.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local visited = {{}}
sitePart.Touched:Connect(function(hit)
    local char = hit.Parent
    local player = game.Players:GetPlayerFromCharacter(char) or (char.Parent and game.Players:GetPlayerFromCharacter(char.Parent))
    if player and not visited[player.UserId] then
        visited[player.UserId] = true
        local ev = ReplicatedStorage:FindFirstChild("HeritageStampEvent")
        if ev then ev:FireClient(player, "{site_id}") end
        local ls = player:FindFirstChild("leaderstats")
        local coins = ls and ls:FindFirstChild("Coins")
        if coins then coins.Value = coins.Value + 100 end
    end
end)"""
    ref = get_ref()
    return f"""<Item class="Part" referent="{ref}">
        <Properties>
            <string name="Name">{site_id}_StampTrigger</string>
            <bool name="Anchored">true</bool>
            <bool name="CanCollide">false</bool>
            <float name="Transparency">0.85</float>
            <token name="Material">288</token>
            <int name="BrickColor">24</int>
            {make_cf(*pos)}
            <Vector3 name="size"><X>{size[0]}</X><Y>{size[1]}</Y><Z>{size[2]}</Z></Vector3>
        </Properties>
        {make_script("HeritageTriggerScript", script_src)}
    </Item>"""


# =========================================================
# 世界遺産を空港中心に8方位・円状に配置するための座標計算
# =========================================================
WORLD_RADIUS = 2200


def site_center(angle_deg, radius=WORLD_RADIUS):
    rad = math.radians(angle_deg)
    x = radius * math.sin(rad)
    z = -radius * math.cos(rad)
    return x, z


def toward_airport(cx, cz):
    dist = math.hypot(cx, cz)
    if dist == 0:
        return 0.0, 1.0
    return -cx / dist, -cz / dist


items = []

# =========================================================
# 1. 巨大な大地・グラウンド（緑の草原と滑走路）
# =========================================================
# 外周（半径3500）の世界遺産まで地面が届くよう、9000四方にしている
items.append(make_part("MainGround", (9000, 4, 9000), (0, 0, 0), color_int=37, material=1280))  # Grass

items.append(make_part("RunwayAsphalt", (180, 2, 800), (0, 2, 0), color_int=199, material=256))  # Concrete

for z in range(-350, 360, 60):
    items.append(make_part(f"RunwayStripe_{z}", (8, 0.4, 30), (0, 3.2, z), color_int=1, material=288))

for z in range(-380, 390, 50):
    items.append(make_part(f"RunwayLight_L_{z}", (2, 2, 2), (-95, 3.5, z), color_int=24, material=288))
    items.append(make_part(f"RunwayLight_R_{z}", (2, 2, 2), (95, 3.5, z), color_int=24, material=288))

# =========================================================
# 2. 空港ターミナルビル＆管制塔（本格3D建築）
# =========================================================
items.append(make_part("TerminalBuilding", (160, 40, 100), (160, 22, -100), color_int=1001, material=1536, trans=0.3))
items.append(make_part("TerminalRoof", (170, 4, 110), (160, 43, -100), color_int=194, material=256))

items.append(make_part("TowerPillar", (20, 120, 20), (160, 62, 50), color_int=194, material=256))
items.append(make_part("TowerCabin", (36, 18, 36), (160, 125, 50), color_int=1001, material=1536, trans=0.2))
items.append(make_part("TowerRoof", (40, 4, 40), (160, 135, 50), color_int=199, material=256))
items.append(make_part("TowerAntenna", (2, 30, 2), (160, 152, 50), color_int=21, material=288))

items.append(make_part("HelipadBase", (50, 1, 50), (160, 3, 140), color_int=199, material=256))
items.append(make_part("HelipadLine_H1", (4, 0.4, 28), (160 - 8, 3.7, 140), color_int=24, material=288))
items.append(make_part("HelipadLine_H2", (4, 0.4, 28), (160 + 8, 3.7, 140), color_int=24, material=288))
items.append(make_part("HelipadLine_HBar", (16, 0.4, 4), (160, 3.7, 140), color_int=24, material=288))

# =========================================================
# 3. 周囲のリアルな高層ビル群（摩天楼スカイライン）
# =========================================================
buildings_data = [
    ("Building_A", (60, 180, 60), (280, 92, -150), 1001, 1536),
    ("Building_B", (70, 130, 50), (280, 67, -30), 199, 256),
    ("Building_C", (50, 220, 50), (290, 112, 90), 23, 1536),
    ("Building_D", (80, 150, 60), (270, 77, 200), 194, 256),
    ("Building_E", (70, 100, 70), (370, 52, 0), 102, 256),
]
for b_name, b_size, b_pos, b_col, b_mat in buildings_data:
    items.append(make_part(b_name, b_size, b_pos, color_int=b_col, material=b_mat))
    items.append(make_part(f"{b_name}_Light", (3, 3, 3), (b_pos[0], b_pos[1] + b_size[1] / 2 + 2, b_pos[2]), color_int=21, material=288))

# =========================================================
# 4. プレイヤー初期スポーン地点
# =========================================================
ref_spawn = get_ref()
items.append(f"""<Item class="SpawnLocation" referent="{ref_spawn}">
    <Properties>
        <string name="Name">AirportSpawn</string>
        <bool name="Anchored">true</bool>
        <bool name="CanCollide">true</bool>
        <int name="BrickColor">212</int>
        {make_cf(0, 3.5, 80)}
        <Vector3 name="size"><X>12</X><Y>1</Y><Z>12</Z></Vector3>
    </Properties>
</Item>""")

# =========================================================
# 5. 【目の前に最初から止まっている本物のVTOLジェット機】
# =========================================================
jet_parts = []
jet_ref = get_ref()
seat_ref = get_ref()

jet_parts.append(f"""<Item class="VehicleSeat" referent="{seat_ref}">
    <Properties>
        <string name="Name">PilotSeat</string>
        <bool name="Anchored">true</bool>
        <bool name="CanCollide">true</bool>
        <int name="BrickColor">23</int>
        <token name="Material">288</token>
        {make_cf(0, 5, 40)}
        <Vector3 name="size"><X>4</X><Y>1.4</Y><Z>6</Z></Vector3>
    </Properties>
</Item>""")

jet_body_refs = []

jet_nose_ref = get_ref()
jet_parts.append(make_part("JetNose", (3.6, 2.2, 8), (0, 5.2, 33), color_int=1, material=256, anchored=True, can_collide=False, ref=jet_nose_ref))
jet_body_refs.append(jet_nose_ref)

jet_canopy_ref = get_ref()
jet_parts.append(make_part("JetCanopy", (3.2, 1.8, 5), (0, 6.4, 37), color_int=1001, material=1536, trans=0.4, anchored=True, can_collide=False, ref=jet_canopy_ref))
jet_body_refs.append(jet_canopy_ref)

jet_wings_ref = get_ref()
jet_parts.append(make_part("JetMainWings", (22, 0.4, 6), (0, 5.4, 41), color_int=23, material=256, anchored=True, can_collide=False, ref=jet_wings_ref))
jet_body_refs.append(jet_wings_ref)

jet_wl_ref = get_ref()
jet_parts.append(make_part("WingLight_Left", (0.8, 0.8, 0.8), (-11, 5.5, 41), color_int=21, material=288, anchored=True, can_collide=False, ref=jet_wl_ref))
jet_body_refs.append(jet_wl_ref)

jet_wr_ref = get_ref()
jet_parts.append(make_part("WingLight_Right", (0.8, 0.8, 0.8), (11, 5.5, 41), color_int=28, material=288, anchored=True, can_collide=False, ref=jet_wr_ref))
jet_body_refs.append(jet_wr_ref)

jet_tail_ref = get_ref()
jet_parts.append(make_part("JetTailFin", (0.4, 5, 4), (0, 7.8, 44), color_int=23, material=256, anchored=True, can_collide=False, ref=jet_tail_ref))
jet_body_refs.append(jet_tail_ref)

jet_el_ref = get_ref()
jet_parts.append(make_part("JetEngine_L", (2, 2, 3), (-1.8, 5.2, 44), color_int=199, material=288, anchored=True, can_collide=False, ref=jet_el_ref))
jet_body_refs.append(jet_el_ref)

jet_er_ref = get_ref()
jet_parts.append(make_part("JetEngine_R", (2, 2, 3), (1.8, 5.2, 44), color_int=199, material=288, anchored=True, can_collide=False, ref=jet_er_ref))
jet_body_refs.append(jet_er_ref)

# 機体パーツの溶接は、ファイルにWeldConstraintを書き込まず、起動時にサーバースクリプトで行う。
# （.rbxlxに手書きしたWeldConstraintは正しく読み込まれる保証がなく、溶接が外れると
#   CanCollide=falseの機体パーツが地面をすり抜けて消えてしまうため）
# 溶接が終わるまで全パーツをAnchoredにしておき、溶接後に固定を外す。
jet_weld_src = """local model = script.Parent
local seat = model:WaitForChild("PilotSeat")
model.PrimaryPart = seat

for _, part in ipairs(model:GetChildren()) do
	if part:IsA("BasePart") and part ~= seat then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = seat
		weld.Part1 = part
		weld.Parent = seat
	end
end

for _, part in ipairs(model:GetChildren()) do
	if part:IsA("BasePart") then
		part.Anchored = false
	end
end
"""
weld_str = make_script("JetWeldScript", jet_weld_src)

jet_parts_str = "\n".join(jet_parts)

items.append(f"""<Item class="Model" referent="{jet_ref}">
    <Properties>
        <string name="Name">VTOL_Jet_ReadyToFly</string>
    </Properties>
    {jet_parts_str}
    {weld_str}
</Item>""")

# =========================================================
# 5.5 乗り物選択パッド（VTOLジェット／飛行船／気球／パラグライダー／プテラノドンから選べる！）
# =========================================================
vehicle_pads = [
    ("Jet", 80, 23, "✈️ VTOLジェット パッド"),
    ("Airship", 50, 194, "🚢 飛行船パッド"),
    ("Balloon", 20, 21, "🎈 気球パッド"),
    ("Paraglider", -10, 106, "🪂 パラグライダーパッド"),
    ("Pteranodon", -40, 192, "🦕 プテラノドン パッド"),
]
for vtype, pz, col, label in vehicle_pads:
    # スポーン(X=0, Z=80)の左側(X=-45)に縦一列で配置。スポーンから停まっているジェット
    # (X=0, Z=33~44)へまっすぐ歩く道の上に置くと、意図せず踏んで乗り物が出てしまうため。
    # 乗り物はパッドのさらに左(X=-67)に出る。飛行船は前後22studあるので間隔は30stud。
    # shape=1(Block)にしているのは、shape=2(Cylinder)だとデフォルトの軸がX方向のため
    # 横倒しの円柱になってしまうのを避けるため。
    items.append(make_part_with_script(
        f"{vtype}SpawnPad", (16, 1, 16), (-45, 3, pz),
        "VehicleSpawnerScript", make_vehicle_spawner_src(vtype),
        color_int=col, material=288, can_collide=True, shape=1,
    ))

# =========================================================
# 6. 【世界遺産の巨大3Dモニュメント × 8箇所（世界各地を模した円状配置）】
# =========================================================


def build_fuji(cx, cz):
    out = []
    out.append(make_part("FujiBase_Layer1", (500, 70, 500), (cx, 35, cz), color_int=141, material=1280))
    out.append(make_part("FujiBase_Layer2", (380, 80, 380), (cx, 110, cz), color_int=199, material=256))
    out.append(make_part("FujiSnow_Layer3", (260, 90, 260), (cx, 195, cz), color_int=1, material=256))
    out.append(make_part("FujiCrater", (100, 20, 100), (cx, 245, cz), color_int=199, material=256))
    ux, uz = toward_airport(cx, cz)
    tx, tz = cx + ux * 300, cz + uz * 300
    out.append(make_part("ToriiPillar_L", (3, 24, 3), (tx - 15, 14, tz), color_int=21, material=256))
    out.append(make_part("ToriiPillar_R", (3, 24, 3), (tx + 15, 14, tz), color_int=21, material=256))
    out.append(make_part("ToriiTopBar", (38, 3, 4), (tx, 26, tz), color_int=21, material=256))
    return out


def build_eiffel(cx, cz):
    out = []
    out.append(make_part("EiffelLeg_1", (12, 80, 12), (cx - 40, 42, cz - 40), color_int=199, material=256))
    out.append(make_part("EiffelLeg_2", (12, 80, 12), (cx + 40, 42, cz - 40), color_int=199, material=256))
    out.append(make_part("EiffelLeg_3", (12, 80, 12), (cx - 40, 42, cz + 40), color_int=199, material=256))
    out.append(make_part("EiffelLeg_4", (12, 80, 12), (cx + 40, 42, cz + 40), color_int=199, material=256))
    out.append(make_part("EiffelPlatform_1", (100, 8, 100), (cx, 84, cz), color_int=199, material=256))
    out.append(make_part("EiffelTower_Body", (45, 120, 45), (cx, 148, cz), color_int=199, material=256))
    out.append(make_part("EiffelPlatform_2", (55, 6, 55), (cx, 211, cz), color_int=199, material=256))
    out.append(make_part("EiffelSpire", (8, 90, 8), (cx, 259, cz), color_int=199, material=256))
    out.append(make_part("EiffelBeacon", (4, 4, 4), (cx, 305, cz), color_int=24, material=288))
    return out


def build_pyramids(cx, cz):
    out = []
    out.append(make_part("PyramidLayer_1", (300, 40, 300), (cx, 22, cz), color_int=105, material=256))
    out.append(make_part("PyramidLayer_2", (220, 40, 220), (cx, 62, cz), color_int=105, material=256))
    out.append(make_part("PyramidLayer_3", (140, 40, 140), (cx, 102, cz), color_int=105, material=256))
    out.append(make_part("PyramidCapGold", (60, 30, 60), (cx, 137, cz), color_int=24, material=288))
    return out


def build_machu_picchu(cx, cz):
    out = []
    out.append(make_part("MachuMountain", (380, 100, 380), (cx, 50, cz), color_int=141, material=1280))
    terrace_sizes = [320, 260, 200, 140]
    for i, sz in enumerate(terrace_sizes):
        y = 100 + i * 22
        out.append(make_part(f"MachuTerrace_{i}", (sz, 16, int(sz * 0.6)), (cx, y, cz), color_int=137, material=1280))
    hut_offsets = [(-50, -30), (30, 20), (-10, 50)]
    top_y = 100 + len(terrace_sizes) * 22
    for i, (ox, oz) in enumerate(hut_offsets):
        out.append(make_part(f"MachuHut_{i}", (24, 14, 18), (cx + ox, top_y + 7, cz + oz), color_int=199, material=256))
        out.append(make_part(f"MachuHutRoof_{i}", (26, 4, 20), (cx + ox, top_y + 15, cz + oz), color_int=105, material=256))
    return out


def build_parthenon(cx, cz):
    out = []
    out.append(make_part("ParthenonHill", (300, 30, 300), (cx, 15, cz), color_int=141, material=1280))
    out.append(make_part("ParthenonBase", (200, 10, 110), (cx, 35, cz), color_int=1, material=256))
    col_positions = []
    for i in range(6):
        ox = -80 + i * 32
        col_positions.append((ox, -45))
        col_positions.append((ox, 45))
    for i, (ox, oz) in enumerate(col_positions):
        out.append(make_part(f"ParthenonColumn_{i}", (8, 50, 8), (cx + ox, 65, cz + oz), color_int=1, material=256))
    out.append(make_part("ParthenonRoofBase", (210, 6, 120), (cx, 92, cz), color_int=1, material=256))
    out.append(make_part("ParthenonRoofPeak", (190, 14, 20), (cx, 102, cz), color_int=194, material=256))
    return out


def build_great_wall(cx, cz):
    out = []
    ux, uz = toward_airport(cx, cz)
    tx, tz = -uz, ux  # 接線方向（尾根に沿う向き）
    seg_len = 40
    # パーツの長辺(X軸)を尾根の向きに合わせる
    ry = math.atan2(-tz, tx)
    for i in range(10):
        offset = (i - 4.5) * seg_len
        px = cx + tx * offset
        pz = cz + tz * offset
        out.append(make_part(f"GreatWallSeg_{i}", (seg_len, 30, 20), (px, 15, pz), color_int=105, material=256, rot=(0, ry, 0)))
    for j, offset in enumerate([-180, 180]):
        px = cx + tx * offset
        pz = cz + tz * offset
        out.append(make_part(f"GreatWallTower_{j}", (30, 50, 30), (px, 25, pz), color_int=199, material=256))
    return out


def build_statue_of_liberty(cx, cz):
    out = []
    out.append(make_part("LibertyIsland", (160, 10, 160), (cx, 5, cz), color_int=141, material=1280))
    out.append(make_part("LibertyPedestal", (50, 60, 50), (cx, 40, cz), color_int=199, material=256))
    out.append(make_part("LibertyBody", (26, 70, 26), (cx, 105, cz), color_int=141, material=256))
    out.append(make_part("LibertyHead", (16, 16, 16), (cx, 145, cz), color_int=141, material=256))
    out.append(make_part("LibertyArm", (6, 30, 6), (cx + 16, 160, cz), color_int=141, material=256))
    out.append(make_part("LibertyTorch", (10, 10, 10), (cx + 16, 178, cz), color_int=24, material=288))
    return out


def build_great_barrier_reef(cx, cz):
    out = []
    out.append(make_part("ReefOcean", (400, 6, 400), (cx, 2, cz), color_int=23, material=1536, trans=0.3))
    out.append(make_part("ReefIsland", (80, 8, 80), (cx - 100, 4, cz - 100), color_int=105, material=256))
    coral_colors = [21, 24, 28, 23]
    for i in range(10):
        angle = i * 36
        rx = 60 * math.cos(math.radians(angle))
        rz = 60 * math.sin(math.radians(angle))
        col = coral_colors[i % len(coral_colors)]
        out.append(make_part(f"Coral_{i}", (10, 14, 10), (cx + rx, 6, cz + rz), color_int=col, material=288))
    return out


# ---------------------------------------------------------
# 外周（半径3500）に置く世界遺産 × 8箇所の建物
# どれも中心から半径250stud以内に収め、撮影スポットやお店と重ならないようにする
# ---------------------------------------------------------
OUTER_RADIUS = 3500


def build_himeji(cx, cz):
    out = []
    out.append(make_part("HimejiStoneBase", (160, 30, 160), (cx, 17, cz), color_int=194, material=256))
    # (幅, 高さ) の白い階と、その上の灰色の屋根を下から順に積む
    y = 32
    for i, (w, h) in enumerate([(120, 24), (90, 22), (60, 20), (36, 18)]):
        out.append(make_part(f"HimejiTier_{i}", (w, h, w), (cx, y + h / 2, cz), color_int=1, material=256))
        out.append(make_part(f"HimejiRoof_{i}", (w + 18, 5, w + 18), (cx, y + h + 2.5, cz), color_int=199, material=256))
        y += h + 5
    out.append(make_part("HimejiShachi_L", (4, 7, 4), (cx - 20, y + 3.5, cz), color_int=24, material=288))
    out.append(make_part("HimejiShachi_R", (4, 7, 4), (cx + 20, y + 3.5, cz), color_int=24, material=288))
    return out


def build_colosseum(cx, cz):
    out = []
    out.append(make_part("ColosseumArena", (220, 4, 170), (cx, 4, cz), color_int=105, material=256))
    # 外壁：だ円の上に柱を並べる。片側は崩れて低くなっている（今の姿）
    for i in range(28):
        t = math.radians(i * 360 / 28)
        height = 84 if i < 16 else 50
        out.append(make_part(f"ColosseumOuter_{i}", (32, height, 32),
                             (cx + 150 * math.cos(t), 2 + height / 2, cz + 120 * math.sin(t)), color_int=5, material=256))
    # 内側の観客席（低い段）
    for i in range(20):
        t = math.radians(i * 360 / 20)
        out.append(make_part(f"ColosseumSeats_{i}", (30, 34, 30),
                             (cx + 108 * math.cos(t), 19, cz + 80 * math.sin(t)), color_int=194, material=256))
    return out


def build_kilimanjaro(cx, cz):
    out = []
    out.append(make_part("KilimanjaroForest", (460, 60, 460), (cx, 32, cz), color_int=141, material=1280))
    out.append(make_part("KilimanjaroMoorland", (340, 70, 340), (cx, 97, cz), color_int=192, material=256))
    out.append(make_part("KilimanjaroRock", (220, 60, 220), (cx, 162, cz), color_int=199, material=256))
    out.append(make_part("KilimanjaroGlacier", (150, 24, 150), (cx, 204, cz), color_int=1, material=256))
    out.append(make_part("KilimanjaroCrater", (70, 8, 70), (cx, 213, cz), color_int=194, material=256))
    # ふもとのサバンナに生えるアカシアの木（平たい傘の形）
    for i, (ox, oz) in enumerate([(245, 0), (-245, 30), (0, 248), (30, -246)]):
        out.append(make_part(f"AcaciaTrunk_{i}", (4, 22, 4), (cx + ox, 13, cz + oz), color_int=192, material=256))
        out.append(make_part(f"AcaciaCanopy_{i}", (34, 5, 34), (cx + ox, 26, cz + oz), color_int=141, material=1280))
    return out


def build_taj_mahal(cx, cz):
    out = []
    out.append(make_part("TajPlinth", (230, 12, 230), (cx, 8, cz), color_int=1, material=256))
    out.append(make_part("TajBody", (120, 60, 120), (cx, 44, cz), color_int=1, material=256))
    out.append(make_part("TajDome", (76, 76, 76), (cx, 98, cz), color_int=1, material=256, shape=0))
    out.append(make_part("TajFinial", (4, 22, 4), (cx, 145, cz), color_int=24, material=288))
    for i, (ox, oz) in enumerate([(-42, -42), (42, -42), (-42, 42), (42, 42)]):
        out.append(make_part(f"TajSmallDome_{i}", (28, 28, 28), (cx + ox, 84, cz + oz), color_int=1, material=256, shape=0))
    # 4つの面にあるアーチ形の入口（イーワーン）
    out.append(make_part("TajArch_N", (34, 44, 2), (cx, 38, cz - 61), color_int=199, material=256))
    out.append(make_part("TajArch_S", (34, 44, 2), (cx, 38, cz + 61), color_int=199, material=256))
    out.append(make_part("TajArch_W", (2, 44, 34), (cx - 61, 38, cz), color_int=199, material=256))
    out.append(make_part("TajArch_E", (2, 44, 34), (cx + 61, 38, cz), color_int=199, material=256))
    # 四隅のミナレット（塔）
    for i, (ox, oz) in enumerate([(-105, -105), (105, -105), (-105, 105), (105, 105)]):
        out.append(make_part(f"TajMinaret_{i}", (10, 90, 10), (cx + ox, 59, cz + oz), color_int=1, material=256))
        out.append(make_part(f"TajMinaretCap_{i}", (14, 14, 14), (cx + ox, 109, cz + oz), color_int=1, material=256, shape=0))
    return out


def build_angkor_wat(cx, cz):
    out = []
    out.append(make_part("AngkorMoat", (430, 3, 430), (cx, 2.5, cz), color_int=23, material=1536, trans=0.25, can_collide=False))
    out.append(make_part("AngkorTier_1", (260, 10, 260), (cx, 7, cz), color_int=194, material=256))
    out.append(make_part("AngkorTier_2", (190, 14, 190), (cx, 19, cz), color_int=194, material=256))
    out.append(make_part("AngkorTier_3", (120, 16, 120), (cx, 34, cz), color_int=199, material=256))

    def tower(name, ox, oz, base_y, levels):
        y = base_y
        for i, (w, h) in enumerate(levels):
            out.append(make_part(f"{name}_{i}", (w, h, w), (cx + ox, y + h / 2, cz + oz), color_int=199, material=256))
            y += h

    # 中央の塔（神々の山・須弥山）と、四隅の塔
    tower("AngkorCentralTower", 0, 0, 42, [(40, 30), (30, 26), (20, 22), (10, 16)])
    for i, (ox, oz) in enumerate([(-75, -75), (75, -75), (-75, 75), (75, 75)]):
        tower(f"AngkorCornerTower{i}", ox, oz, 26, [(28, 24), (20, 20), (12, 16)])
    return out


def build_grand_canyon(cx, cz):
    out = []
    # 谷底を流れるコロラド川
    out.append(make_part("CanyonRiver", (70, 3, 400), (cx, 3.5, cz), color_int=23, material=1536, trans=0.2, can_collide=False))
    # 両岸の崖：色の違う地層を、上にいくほど奥へずらして段々に積む
    layers = [(180, 150, 192), (150, 165, 101), (120, 180, 106)]
    for side_name, side in (("W", -1), ("E", 1)):
        for i, (width, offset, color) in enumerate(layers):
            out.append(make_part(f"CanyonWall_{side_name}_{i}", (width, 40, 400), (cx + side * offset, 22 + i * 40, cz), color_int=color, material=256))
    return out


def build_moai(cx, cz):
    out = []
    out.append(make_part("RapaNuiGrass", (360, 4, 360), (cx, 4, cz), color_int=141, material=1280))
    out.append(make_part("MoaiPlatform", (240, 10, 50), (cx, 11, cz), color_int=199, material=256))
    for i in range(7):
        x = cx + (i - 3) * 32
        out.append(make_part(f"MoaiBody_{i}", (16, 40, 12), (x, 36, cz), color_int=194, material=256))
        out.append(make_part(f"MoaiHead_{i}", (18, 24, 14), (x, 68, cz), color_int=194, material=256))
        out.append(make_part(f"MoaiBrow_{i}", (19, 4, 16), (x, 74, cz), color_int=199, material=256))
        if i % 2 == 0:
            # 頭にのせた赤い石「プカオ」
            out.append(make_part(f"MoaiPukao_{i}", (14, 9, 14), (x, 84.5, cz), color_int=192, material=256))
    return out


def build_stonehenge(cx, cz):
    out = []
    out.append(make_part("StonehengeMound", (320, 4, 320), (cx, 4, cz), color_int=141, material=1280))

    def lintel(name, x0, z0, x1, z1, y):
        # 2本の立石の上に横石をわたす。長辺(X軸)を2点を結ぶ向きに合わせる
        dx, dz = x1 - x0, z1 - z0
        length = math.hypot(dx, dz) + 12
        out.append(make_part(name, (length, 8, 12), ((x0 + x1) / 2, y, (z0 + z1) / 2),
                             color_int=194, material=256, rot=(0, math.atan2(-dz, dx), 0)))

    # 外側の円（立石16本。となり同士を横石でつなぐ。一部は今は失われている）
    ring = []
    for i in range(16):
        t = math.radians(i * 360 / 16)
        x, z = cx + 95 * math.cos(t), cz + 95 * math.sin(t)
        ring.append((x, z))
        out.append(make_part(f"SarsenUpright_{i}", (12, 44, 12), (x, 28, z), color_int=194, material=256))
    for i in range(16):
        if i % 4 != 3:
            x0, z0 = ring[i]
            x1, z1 = ring[(i + 1) % 16]
            lintel(f"SarsenLintel_{i}", x0, z0, x1, z1, 54)

    # 内側の馬てい形に並ぶ、ひときわ高い5組の「三石塔」
    for i, deg in enumerate([200, 235, 270, 305, 340]):
        t0, t1 = math.radians(deg - 9), math.radians(deg + 9)
        x0, z0 = cx + 48 * math.cos(t0), cz + 48 * math.sin(t0)
        x1, z1 = cx + 48 * math.cos(t1), cz + 48 * math.sin(t1)
        out.append(make_part(f"Trilithon_{i}_A", (12, 60, 12), (x0, 36, z0), color_int=194, material=256))
        out.append(make_part(f"Trilithon_{i}_B", (12, 60, 12), (x1, 36, z1), color_int=194, material=256))
        lintel(f"Trilithon_{i}_Lintel", x0, z0, x1, z1, 70)
    return out



def build_site_amenities(site_id, cx, cz, base_y, photo_title, shop_item, food_trivia, cloth_color, greeting, greeting_jp):
    out = []
    ux, uz = toward_airport(cx, cz)
    # どの遺産の建物（最大半径~250stud）にも埋まらないよう、十分な距離を確保
    photo_pos = (cx + ux * 320, 4, cz + uz * 320)
    shop_pos = (cx + ux * 370, 4, cz + uz * 370)
    npc_pos = (cx + ux * 345, 0, cz + uz * 345)
    out.append(make_part_with_script(
        f"{site_id}_PhotoSpot", (10, 1, 10), photo_pos,
        "PhotoSpot", make_photo_spot_src(photo_title),
        color_int=24, material=288, can_collide=False,
    ))
    out.append(make_part_with_script(
        f"{site_id}_SouvenirShop", (10, 4, 10), shop_pos,
        "SouvenirShop", make_souvenir_shop_src(shop_item, food_trivia),
        color_int=105, material=256, can_collide=True,
    ))
    out.append(make_npc(site_id, npc_pos, cloth_color, greeting, greeting_jp))
    return out


SITES = [
    ("Fuji", 0, 160, build_fuji, "🗻 富士山でハイチーズ！", "🍡 富士山ふもとのお団子",
     "🍜 ラーメン・寿司・天ぷら。出汁（だし）の繊細な味わいが特徴。", 21, "こんにちは！👋", "こんにちは！", WORLD_RADIUS),
    ("Eiffel", 45, 160, build_eiffel, "🗼 エッフェル塔でハイチーズ！", "🥐 パリの焼きたてクロワッサン",
     "🥐 クロワッサン・エスカルゴ・チーズフォンデュ。バターの香る本格フレンチ。", 23, "Bonjour ! 👋", "ボンジュール！", WORLD_RADIUS),
    ("Pyramids", 90, 100, build_pyramids, "🔺 ピラミッドでハイチーズ！", "🍯 エジプトの蜂蜜菓子バクラヴァ",
     "🧆 コシャリ（米・パスタ・豆の炒め）、ファラフェル。スパイス豊かな料理。", 24, "مرحبا！👋", "マルハバ！", WORLD_RADIUS),
    ("MachuPicchu", 135, 120, build_machu_picchu, "🦙 マチュピチュでハイチーズ！", "🌽 アンデスの焼きとうもろこし",
     "🌽 セビーチェ（魚介のレモン漬け）、じゃがいも料理。アンデスの恵みたっぷり。", 28, "¡Hola! 👋", "オラ！", WORLD_RADIUS),
    ("Parthenon", 180, 80, build_parthenon, "🏛️ パルテノン神殿でハイチーズ！", "🫒 ギリシャのオリーブ菓子",
     "🥙 ギロピタ、ムサカ、オリーブオイル。地中海の健康的な味わい。", 1, "Γειά σου! 👋", "ヤス！", WORLD_RADIUS),
    ("GreatWall", 225, 60, build_great_wall, "🧱 万里の長城でハイチーズ！", "🥟 中国の点心セット",
     "🥟 餃子・北京ダック・飲茶。地域ごとに豊かな食文化。", 21, "你好！👋", "ニーハオ！", WORLD_RADIUS),
    ("StatueOfLiberty", 270, 110, build_statue_of_liberty, "🗽 自由の女神像でハイチーズ！", "🌭 NYの屋台ホットドッグ",
     "🍔 ハンバーガー・ベーグル・NYピザ。多民族の味が混ざり合う。", 23, "Hello! 👋", "ハロー！", WORLD_RADIUS),
    ("GreatBarrierReef", 315, 20, build_great_barrier_reef, "🐠 グレートバリアリーフでハイチーズ！", "🥥 南国のココナッツジュース",
     "🦪 シーフード・ミートパイ。南半球の新鮮な海の幸。", 24, "G'day! 👋", "グダイ！", WORLD_RADIUS),
    # ---- 外周（半径3500）の8箇所。内側の8箇所の間（22.5度ずらした位置）に置く ----
    ("Himeji", 22.5, 80, build_himeji, "🏯 姫路城でハイチーズ！", "🍢 姫路おでん（しょうがじょうゆ味）",
     "🍢 姫路おでん・穴子めし・たこ焼き。瀬戸内海の魚と、だしの文化。", 21, "ようこそ！👋", "ようこそ！", OUTER_RADIUS),
    ("Colosseum", 67.5, 60, build_colosseum, "🏟️ コロッセオでハイチーズ！", "🍝 ローマのカルボナーラ",
     "🍝 カルボナーラ・ピザ・ジェラート。小麦とオリーブ、トマトの料理。", 21, "Ciao! 👋", "チャオ！", OUTER_RADIUS),
    ("Kilimanjaro", 112.5, 120, build_kilimanjaro, "🏔️ キリマンジャロでハイチーズ！", "☕ キリマンジャロ・コーヒー",
     "🍌 ウガリ（とうもろこしの粉を練った主食）、バナナの煮込み、焼き肉ニャマチョマ。", 28, "Jambo! 👋", "ジャンボ！", OUTER_RADIUS),
    ("TajMahal", 157.5, 70, build_taj_mahal, "🕌 タージ・マハルでハイチーズ！", "🍛 北インドのカレーとナン",
     "🍛 カレー・ナン・ビリヤニ・チャイ。たくさんのスパイスを組み合わせる料理。", 24, "नमस्ते! 👋", "ナマステ！", OUTER_RADIUS),
    ("AngkorWat", 202.5, 70, build_angkor_wat, "🛕 アンコール・ワットでハイチーズ！", "🥭 カンボジアのマンゴー",
     "🍚 アモック（魚のココナッツ蒸し）、クイティウ（米のめん）。米と川魚の食文化。", 24, "សួស្តី! 👋", "スオスダイ！", OUTER_RADIUS),
    ("GrandCanyon", 247.5, 70, build_grand_canyon, "🏜️ グランドキャニオンでハイチーズ！", "🌽 ナバホのフライブレッド",
     "🌽 フライブレッド（揚げパン）、とうもろこし・豆・かぼちゃ。先住民が育ててきた作物。", 192, "Yá'át'ééh! 👋", "ヤーアッテー！", OUTER_RADIUS),
    ("Moai", 292.5, 50, build_moai, "🗿 モアイ像でハイチーズ！", "🐟 ラパ・ヌイのマグロ料理",
     "🐟 マグロやさつまいも、タロイモを地面の穴で蒸し焼きにする「ウム」料理。", 21, "Iorana! 👋", "イオラナ！", OUTER_RADIUS),
    ("Stonehenge", 337.5, 40, build_stonehenge, "🪨 ストーンヘンジでハイチーズ！", "🫖 イギリスの紅茶とスコーン",
     "🫖 フィッシュ・アンド・チップス、スコーンと紅茶、ローストビーフ。", 23, "Hello! 👋", "ハロー！", OUTER_RADIUS),
]

for site_id, angle, base_y, build_fn, photo_title, shop_item, food_trivia, cloth_color, greeting, greeting_jp, radius in SITES:
    cx, cz = site_center(angle, radius)
    items.extend(build_fn(cx, cz))
    trigger_pos = (cx, base_y, cz)
    trigger_size = (450, 350, 450)
    items.append(make_stamp_trigger(site_id, trigger_pos, trigger_size))
    items.extend(build_site_amenities(site_id, cx, cz, base_y, photo_title, shop_item, food_trivia, cloth_color, greeting, greeting_jp))

# =========================================================
# 6.6 【地理を学べるランドマーク × 4箇所（山脈・火山・島・川）】
#     世界遺産（文化）とは別に、地形そのものの仕組みを学べるポイントを
#     世界遺産8箇所の隙間（22.5度ずつずらした位置）に配置します。
# =========================================================


def build_mountain_range(cx, cz):
    out = []
    peaks = [(-120, 0, 90, 220), (-20, 20, 70, 170), (90, -10, 85, 260), (170, 30, 60, 140)]
    for i, (ox, oz, radius, height) in enumerate(peaks):
        out.append(make_part(f"MountainPeak_{i}_Base", (radius, height * 0.5, radius), (cx + ox, height * 0.25, cz + oz), color_int=199, material=256))
        out.append(make_part(f"MountainPeak_{i}_Top", (radius * 0.45, height * 0.5, radius * 0.45), (cx + ox, height * 0.75, cz + oz), color_int=1, material=256))
    return out


def build_volcano(cx, cz):
    out = []
    out.append(make_part("VolcanoBase", (420, 90, 420), (cx, 45, cz), color_int=199, material=256))
    out.append(make_part("VolcanoSlope", (260, 90, 260), (cx, 125, cz), color_int=105, material=256))
    out.append(make_part("VolcanoCraterRim", (110, 30, 110), (cx, 180, cz), color_int=199, material=256))
    out.append(make_part("VolcanoLava", (70, 14, 70), (cx, 178, cz), color_int=21, material=288))
    out.append(make_part("VolcanoSmoke", (40, 60, 40), (cx, 230, cz), color_int=194, material=1536, trans=0.6))
    return out


def build_island_chain(cx, cz):
    out = []
    out.append(make_part("IslandChainOcean", (900, 6, 900), (cx, 1, cz), color_int=23, material=1536, trans=0.25))
    island_offsets = [(-250, -150, 60), (-50, 120, 45), (200, -50, 70), (320, 150, 35)]
    for i, (ox, oz, radius) in enumerate(island_offsets):
        out.append(make_part(f"VolcanicIsland_{i}_Base", (radius, 20, radius), (cx + ox, 10, cz + oz), color_int=105, material=256))
        out.append(make_part(f"VolcanicIsland_{i}_Peak", (radius * 0.5, 40, radius * 0.5), (cx + ox, 40, cz + oz), color_int=141, material=1280))
    return out


def build_river(from_pos, to_pos, segments=14, name="RiverSeg"):
    out = []
    fx, fz = from_pos
    tx, tz = to_pos
    for i in range(segments):
        t0 = i / segments
        t1 = (i + 1) / segments
        x0 = fx + (tx - fx) * t0
        z0 = fz + (tz - fz) * t0
        x1 = fx + (tx - fx) * t1
        z1 = fz + (tz - fz) * t1
        wiggle = 60 * math.sin(t0 * math.pi * 3)
        perp_x, perp_z = -(tz - fz), (tx - fx)
        plen = math.hypot(perp_x, perp_z) or 1
        wx0 = x0 + perp_x / plen * wiggle
        wz0 = z0 + perp_z / plen * wiggle
        mx, mz = (x0 + x1) / 2 + perp_x / plen * wiggle, (z0 + z1) / 2 + perp_z / plen * wiggle
        seg_len = math.hypot(x1 - x0, z1 - z0) * 1.15
        ry = math.atan2(x1 - x0, z1 - z0)
        out.append(make_part(f"{name}_{i}", (40, 3, seg_len), (mx, 1.5, mz), color_int=23, material=1536, trans=0.2, rot=(0, ry, 0), can_collide=False))
    return out


geo_sites = [
    ("MountainRange", 22.5, build_mountain_range),
    ("Volcano", 112.5, build_volcano),
    ("IslandChain", 202.5, build_island_chain),
]
geo_centers = {}
for geo_id, angle, build_fn in geo_sites:
    gx, gz = site_center(angle, radius=1900)
    geo_centers[geo_id] = (gx, gz)
    items.extend(build_fn(gx, gz))
    items.append(make_geography_trigger(geo_id, (gx, 120, gz), (500, 300, 500)))

# 川：山脈のふもとから海（島エリア）まで蛇行して流れる。
# まっすぐ結ぶと空港のまん中（滑走路や乗り物パッドの上）を通ってしまうので、
# 空港の西側を大きく回りこむ経由地を通す。
river_points = [
    (geo_centers["MountainRange"][0] - 130, geo_centers["MountainRange"][1] + 300),  # 山脈のふもと
    (-500, -700),
    (-650, 300),
    geo_centers["IslandChain"],
]
for leg, (leg_from, leg_to) in enumerate(zip(river_points, river_points[1:])):
    leg_length = math.hypot(leg_to[0] - leg_from[0], leg_to[1] - leg_from[1])
    items.extend(build_river(leg_from, leg_to, segments=max(4, round(leg_length / 170)), name=f"RiverSeg_{leg}"))
river_mid = ((river_points[1][0] + river_points[2][0]) / 2, (river_points[1][1] + river_points[2][1]) / 2)
items.append(make_geography_trigger("River", (river_mid[0], 10, river_mid[1]), (300, 60, 300)))

# 街：空港周辺の高層ビル群そのものに「街の地理」トリガーを重ねる
items.append(make_geography_trigger("City", (300, 90, 20), (260, 260, 420)))


# =========================================================
# 6.8 【季節の装飾】8つの世界遺産すべてに、春夏秋冬で切り替わる景色を配置
#     SeasonSystem.lua（サーバー起動時）が、今の季節以外を非表示にします。
#     南半球（MachuPicchu・GreatBarrierReef）は季節が逆転して判定されます。
# =========================================================
def build_season_decorations(site_id, cx, cz, flower_color, lantern_color, autumn_color, winter_style="snowman"):
    out = []
    ux, uz = toward_airport(cx, cz)
    base_x = cx + ux * 440
    base_z = cz + uz * 440

    spring_parts = []
    for i, (ox, oz) in enumerate([(-30, 0), (30, 10), (-10, -25)]):
        spring_parts.append(make_part(f"{site_id}FlowerTrunk_{i}", (3, 16, 3), (base_x + ox, 8, base_z + oz), color_int=105, material=256))
        spring_parts.append(make_part(f"{site_id}FlowerLeaves_{i}", (18, 14, 18), (base_x + ox, 20, base_z + oz), color3=flower_color, material=256, shape=0, can_collide=False))
    out.append(f'<Item class="Folder" referent="{get_ref()}"><Properties><string name="Name">SeasonDecor_{site_id}_Spring</string></Properties>{"".join(spring_parts)}</Item>')

    summer_parts = []
    for i, (ox, oz) in enumerate([(-20, 5), (0, 15), (20, 5), (-10, -10), (10, -10)]):
        summer_parts.append(make_part(f"{site_id}Lantern_{i}", (4, 6, 4), (base_x + ox, 14, base_z + oz), color_int=lantern_color, material=288, can_collide=False))
    out.append(f'<Item class="Folder" referent="{get_ref()}"><Properties><string name="Name">SeasonDecor_{site_id}_Summer</string></Properties>{"".join(summer_parts)}</Item>')

    autumn_parts = []
    for i, (ox, oz) in enumerate([(-30, 0), (30, 10), (-10, -25)]):
        autumn_parts.append(make_part(f"{site_id}AutumnTrunk_{i}", (3, 16, 3), (base_x + ox, 8, base_z + oz), color_int=105, material=256))
        autumn_parts.append(make_part(f"{site_id}AutumnLeaves_{i}", (18, 14, 18), (base_x + ox, 20, base_z + oz), color3=autumn_color, material=256, shape=0, can_collide=False))
    out.append(f'<Item class="Folder" referent="{get_ref()}"><Properties><string name="Name">SeasonDecor_{site_id}_Autumn</string></Properties>{"".join(autumn_parts)}</Item>')

    winter_parts = []
    if winter_style == "mist":
        for i, (ox, oz) in enumerate([(-25, 0), (25, 15), (0, -20)]):
            winter_parts.append(make_part(f"{site_id}Mist_{i}", (40, 14, 40), (base_x + ox, 10, base_z + oz), color_int=1, material=1536, trans=0.55, can_collide=False))
    else:
        for i, (ox, oz) in enumerate([(-20, 0), (20, 10), (0, -20)]):
            winter_parts.append(make_part(f"{site_id}SnowBody_{i}", (8, 8, 8), (base_x + ox, 4, base_z + oz), color_int=1, material=256, shape=0))
            winter_parts.append(make_part(f"{site_id}SnowHead_{i}", (5, 5, 5), (base_x + ox, 10, base_z + oz), color_int=1, material=256, shape=0))
    out.append(f'<Item class="Folder" referent="{get_ref()}"><Properties><string name="Name">SeasonDecor_{site_id}_Winter</string></Properties>{"".join(winter_parts)}</Item>')

    return out


# サイトごとの季節テーマ（その土地らしい花・装飾・紅葉色・冬の演出）
SEASON_THEMES = {
    "Fuji": {"flower": (1.0, 0.75, 0.85), "lantern": 21, "autumn": (0.85, 0.4, 0.1), "winter": "snowman"},  # 桜・夏祭り提灯・紅葉・雪だるま
    "Eiffel": {"flower": (0.85, 0.3, 0.6), "lantern": 24, "autumn": (0.75, 0.55, 0.15), "winter": "snowman"},  # チューリップ・イルミネーション・落ち葉・雪
    "Pyramids": {"flower": (0.95, 0.85, 0.5), "lantern": 24, "autumn": (0.8, 0.65, 0.3), "winter": "mist"},  # ナツメヤシの花・強い日差し・麦畑・朝霧
    "MachuPicchu": {"flower": (0.9, 0.55, 0.85), "lantern": 28, "autumn": (0.6, 0.75, 0.4), "winter": "mist"},  # ラン・雨季の緑・乾季・雲霧（南半球）
    "Parthenon": {"flower": (0.8, 0.75, 0.95), "lantern": 24, "autumn": (0.55, 0.25, 0.35), "winter": "snowman"},  # アネモネ・オリーブ収穫・ぶどう収穫・冬
    "GreatWall": {"flower": (1.0, 0.7, 0.75), "lantern": 21, "autumn": (0.8, 0.35, 0.15), "winter": "snowman"},  # 桃の花・避暑の緑・紅葉・雪の長城
    "StatueOfLiberty": {"flower": (0.95, 0.8, 0.9), "lantern": 23, "autumn": (0.75, 0.3, 0.1), "winter": "snowman"},  # 桜祭り・独立記念日・紅葉・ホリデー
    "GreatBarrierReef": {"flower": (0.4, 0.85, 0.75), "lantern": 24, "autumn": (0.3, 0.55, 0.8), "winter": "mist"},  # サンゴの産卵・夏のビーチ・渡り鳥・鯨（南半球）
    "Himeji": {"flower": (1.0, 0.75, 0.85), "lantern": 21, "autumn": (0.85, 0.35, 0.1), "winter": "snowman"},  # 桜の名所・ゆかたまつり・紅葉・雪の白鷺城
    "Colosseum": {"flower": (0.9, 0.4, 0.5), "lantern": 24, "autumn": (0.8, 0.5, 0.15), "winter": "mist"},  # ローマのバラ・夏の夜の見学・ぶどうの収穫・雨の冬
    "Kilimanjaro": {"flower": (0.7, 0.5, 0.9), "lantern": 28, "autumn": (0.75, 0.7, 0.35), "winter": "mist"},  # ジャカランダ・小雨季・乾季のサバンナ・山の霧（南半球）
    "TajMahal": {"flower": (1.0, 0.6, 0.2), "lantern": 24, "autumn": (0.9, 0.7, 0.2), "winter": "mist"},  # マリーゴールド・モンスーン・灯りの祭りディワリ・冬の朝霧
    "AngkorWat": {"flower": (1.0, 0.7, 0.85), "lantern": 24, "autumn": (0.5, 0.75, 0.35), "winter": "mist"},  # ハスの花・雨季の緑・田んぼの実り・乾季の朝もや
    "GrandCanyon": {"flower": (0.95, 0.85, 0.3), "lantern": 106, "autumn": (0.9, 0.7, 0.15), "winter": "snowman"},  # サボテンの花・夏の雷雨・ポプラの黄葉・雪の峡谷
    "Moai": {"flower": (0.95, 0.4, 0.4), "lantern": 21, "autumn": (0.7, 0.65, 0.35), "winter": "mist"},  # ハイビスカス・タパティ祭り・草原・海の霧（南半球）
    "Stonehenge": {"flower": (0.4, 0.5, 0.9), "lantern": 24, "autumn": (0.75, 0.45, 0.15), "winter": "snowman"},  # ブルーベル・夏至の日の出・秋の野原・冬至の日の入り
}

for site_id, angle, radius in [(s[0], s[1], s[10]) for s in SITES]:
    cx, cz = site_center(angle, radius)
    theme = SEASON_THEMES[site_id]
    items.extend(build_season_decorations(site_id, cx, cz, theme["flower"], theme["lantern"], theme["autumn"], theme["winter"]))


# =========================================================
# 6.7 【自然の地形をもっと学べるランドマーク × 3箇所（滝・氷河・海岸）】
#     世界遺産・既存の地理ポイントとは別の内周（半径1500）に配置します。
# =========================================================


def build_waterfall(cx, cz):
    out = []
    out.append(make_part("WaterfallCliffTop", (220, 20, 160), (cx, 140, cz - 60), color_int=199, material=256))
    out.append(make_part("WaterfallCliffFace", (220, 120, 20), (cx, 80, cz), color_int=194, material=256))
    out.append(make_part("WaterfallFlow", (90, 118, 10), (cx, 81, cz + 8), color_int=23, material=1536, trans=0.15, can_collide=False))
    out.append(make_part("WaterfallMist", (110, 30, 40), (cx, 24, cz + 25), color_int=1, material=1536, trans=0.55, can_collide=False))
    out.append(make_part("WaterfallPool", (160, 8, 140), (cx, 18, cz + 60), color_int=23, material=1536, trans=0.2, can_collide=False))
    return out


def build_glacier(cx, cz):
    out = []
    out.append(make_part("GlacierMountain_L", (200, 260, 200), (cx - 170, 130, cz), color_int=1, material=256))
    out.append(make_part("GlacierMountain_R", (200, 300, 200), (cx + 170, 150, cz), color_int=1, material=256))
    for i in range(10):
        t = i / 9
        x = cx - 170 + 340 * t
        z = cz + 40 * math.sin(t * math.pi)
        out.append(make_part(f"GlacierIce_{i}", (70, 10, 90), (x, 20 - t * 10, z), color_int=1001, material=1536, trans=0.1, can_collide=False))
    out.append(make_part("GlacierCrevasse", (16, 14, 200), (cx, 12, cz), color_int=23, material=1536, trans=0.3, can_collide=False))
    return out


def build_coast(cx, cz):
    out = []
    out.append(make_part("CoastSand", (320, 8, 220), (cx, 4, cz - 60), color_int=105, material=256))
    out.append(make_part("CoastOcean", (500, 6, 260), (cx, 2, cz + 140), color_int=23, material=1536, trans=0.25, can_collide=False))
    wave_colors = [1, 23]
    for i in range(6):
        z_off = -50 + i * 25
        out.append(make_part(f"CoastWave_{i}", (420 - i * 15, 1.5, 10), (cx, 3, cz + z_off), color_int=wave_colors[i % 2], material=1536, trans=0.4, can_collide=False))
    rock_offsets = [(-120, 40), (90, 70), (150, 10)]
    for i, (ox, oz) in enumerate(rock_offsets):
        out.append(make_part(f"CoastRock_{i}", (24, 30, 24), (cx + ox, 15, cz + oz), color_int=199, material=256))
    return out


natural_sites = [
    ("Waterfall", 60, build_waterfall),
    ("Glacier", 180, build_glacier),
    ("Coast", 300, build_coast),
]
for geo_id, angle, build_fn in natural_sites:
    gx, gz = site_center(angle, radius=1500)
    items.extend(build_fn(gx, gz))
    items.append(make_geography_trigger(geo_id, (gx, 80, gz), (420, 260, 420)))

# =========================================================
# 6.5 背景の巨大な「地球」オブジェクト（Google Earth風の丸いドーム演出）
#     SpecialMesh(Sphere)で見た目だけ巨大化し、衝突判定は小さいまま。
# =========================================================
items.append(make_sphere_mesh_part(
    "DistantEarth", (0, -9400, 0), (18000, 18000, 18000),
    color_int=23, material=256, trans=0.0,
))
items.append(make_sphere_mesh_part(
    "DistantEarthClouds", (0, -9400, 0), (18120, 18120, 18120),
    color_int=1, material=1536, trans=0.85,
))

workspace_xml = "\n".join(items)

# =========================================================
# XMLドキュメント全体の出力
# =========================================================
full_xml = f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
	<Meta name="ExplicitAutoJoints">true</Meta>
	<Item class="Workspace" referent="{get_ref()}">
		<Properties>
			<string name="Name">Workspace</string>
			<bool name="FilteringEnabled">true</bool>
		</Properties>
		{workspace_xml}
	</Item>
	<Item class="Lighting" referent="{get_ref()}">
		<Properties>
			<string name="Name">Lighting</string>
			<token name="Technology">3</token>
			<float name="Brightness">2.4</float>
			<float name="ClockTime">16.2</float>
			<float name="ExposureCompensation">0.15</float>
			<float name="ShadowSoftness">0.15</float>
			<float name="EnvironmentDiffuseScale">1</float>
			<float name="EnvironmentSpecularScale">1</float>
		</Properties>
		<Item class="Atmosphere" referent="{get_ref()}">
			<Properties>
				<float name="Density">0.32</float>
				<float name="Offset">0.25</float>
				<float name="Glare">0.45</float>
				<float name="Haze">0.75</float>
				<Color3 name="Color"><R>0.82</R><G>0.88</G><B>0.96</B></Color3>
				<Color3 name="Decay"><R>0.47</R><G>0.43</G><B>0.39</B></Color3>
			</Properties>
		</Item>
		<Item class="SunRaysEffect" referent="{get_ref()}">
			<Properties>
				<float name="Intensity">0.18</float>
				<float name="Spread">0.85</float>
			</Properties>
		</Item>
		<Item class="BloomEffect" referent="{get_ref()}">
			<Properties>
				<float name="Intensity">0.45</float>
				<float name="Size">24</float>
				<float name="Threshold">0.95</float>
			</Properties>
		</Item>
		<Item class="ColorCorrectionEffect" referent="{get_ref()}">
			<Properties>
				<float name="Contrast">0.12</float>
				<float name="Saturation">0.18</float>
			</Properties>
		</Item>
		<Item class="DepthOfFieldEffect" referent="{get_ref()}">
			<Properties>
				<float name="FarIntensity">0.15</float>
				<float name="InFocusRadius">100</float>
				<float name="NearIntensity">0.05</float>
			</Properties>
		</Item>
	</Item>
	<Item class="ReplicatedStorage" referent="{get_ref()}">
		<Properties><string name="Name">ReplicatedStorage</string></Properties>
		<Item class="RemoteEvent" referent="{get_ref()}">
			<Properties><string name="Name">HeritageStampEvent</string></Properties>
		</Item>
		<Item class="RemoteEvent" referent="{get_ref()}">
			<Properties><string name="Name">GeographyFactEvent</string></Properties>
		</Item>
		<Item class="RemoteEvent" referent="{get_ref()}">
			<Properties><string name="Name">VillagerGreetEvent</string></Properties>
		</Item>
		{make_script("HeritageEncyclopedia", encyclopedia, is_module=True)}
	</Item>
	<Item class="ServerScriptService" referent="{get_ref()}">
		<Properties><string name="Name">ServerScriptService</string></Properties>
		{make_script("Leaderstats", leaderstats)}
		{make_script("PlaneServer", plane_server)}
		{make_script("SeasonSystem", season_system_src)}
	</Item>
	<Item class="StarterPack" referent="{get_ref()}">
		<Properties><string name="Name">StarterPack</string></Properties>
		<Item class="Tool" referent="{get_ref()}">
			<Properties>
				<string name="Name">PlaneRecall</string>
				<bool name="RequiresHandle">false</bool>
			</Properties>
			{make_script("RecallScript", plane_recall, is_local=True)}
		</Item>
	</Item>
	<Item class="StarterPlayer" referent="{get_ref()}">
		<Properties><string name="Name">StarterPlayer</string></Properties>
		<Item class="StarterPlayerScripts" referent="{get_ref()}">
			<Properties><string name="Name">StarterPlayerScripts</string></Properties>
			{make_script("FlightClient", flight_client, is_local=True)}
			{make_script("WorldHeritagePassport", passport, is_local=True)}
			{make_script("WorldFlightMap", flight_map, is_local=True)}
			{make_script("TourGuideSystem", tour_guide, is_local=True)}
			{make_script("TitleScreen", title_screen, is_local=True)}
			{make_script("Narrator", narrator, is_local=True)}
		</Item>
	</Item>
</roblox>"""

with open(output_file, "w", encoding="utf-8") as f:
    f.write(full_xml)

print(f"🎉 Fully generated 3D World with {len(SITES)} heritage sites: {output_file}")
