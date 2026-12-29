# src/ の Lua を Roblox Studio で開ける ShiriZumo.rbxlx にまとめる
from pathlib import Path
here = Path(__file__).resolve().parent
refs = iter(range(1, 10_000))


def item(cls, name, props="", children=""):
    return f'<Item class="{cls}" referent="RBX{next(refs)}"><Properties><string name="Name">{name}</string>{props}</Properties>{children}</Item>\n'


def script(cls, name):
    src = (here / "src" / f"{name}.lua").read_text(encoding="utf-8").replace("]]>", "]]]]><![CDATA[>")
    return item(cls, name, f'<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>')


def color(name, r, g, b):
    return f'<Color3 name="{name}"><R>{r}</R><G>{g}</G><B>{b}</B></Color3>'


light = ('<float name="Brightness">3</float><float name="ExposureCompensation">0.45</float><string name="TimeOfDay">13:00:00</string><float name="GeographicLatitude">-35</float><token name="Technology">3</token><bool name="GlobalShadows">true</bool>'
         '<float name="FogEnd">420</float><float name="FogStart">90</float>'
         + color("Ambient", .56, .42, .36) + color("OutdoorAmbient", .72, .56, .48) + color("FogColor", .86, .42, .2))
xml = ('<roblox version="4">\n'
       + item("Workspace", "Workspace") + item("Lighting", "Lighting", light, item("BloomEffect", "Bloom", '<float name="Intensity">0.5</float><float name="Size">20</float><float name="Threshold">1.4</float>'))
       + item("ReplicatedStorage", "ReplicatedStorage", "", item("RemoteEvent", "BootyInput") + item("RemoteEvent", "BootyState") + item("RemoteEvent", "BootyShopEvent")
              + script("ModuleScript", "BootyConfig") + script("ModuleScript", "BootyLogic") + script("ModuleScript", "BootyShop") + script("ModuleScript", "BootyPanel") + script("ModuleScript", "BootyGuide") + script("ModuleScript", "BootyLava") + script("ModuleScript", "BootyStage"))
       + item("ServerScriptService", "ServerScriptService", "", script("Script", "BootyServer") + script("ModuleScript", "BootyBank"))
       + item("Players", "Players", '<bool name="CharacterAutoLoads">false</bool>')
       + item("StarterPlayer", "StarterPlayer", "", item("StarterPlayerScripts", "StarterPlayerScripts", "", script("LocalScript", "BootyClient")))
       + '</roblox>\n')
out = here / "ShiriZumo.rbxlx"
out.write_text(xml, encoding="utf-8")
print(out, len(xml))
