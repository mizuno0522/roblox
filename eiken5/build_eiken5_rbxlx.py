# build_eiken5_rbxlx.py
# src/*.lua を Roblox の .rbxlx（XML プレースファイル）に埋めこむ。
#   ReplicatedStorage/EikenData (ModuleScript), EikenRemotes (RemoteFunction x6)
#   ServerScriptService/EikenServer (Script)
#   StarterPlayer/StarterPlayerScripts/EikenClient (LocalScript)
#   Workspace/Baseplate

import os

here = os.path.dirname(os.path.abspath(__file__))
output_file = os.path.join(here, "Eiken5MonsterIsland.rbxlx")
src_dir = os.path.join(here, "src")


def read_file(name):
    with open(os.path.join(src_dir, name), "r", encoding="utf-8") as f:
        return f.read()


ref_count = 0


def get_ref():
    global ref_count
    ref_count += 1
    return f"RBX{ref_count}"


def make_script(name, source, cls="Script"):
    safe = source.replace("]]>", "]]]]><![CDATA[>")
    return f"""<Item class="{cls}" referent="{get_ref()}">
        <Properties>
            <string name="Name">{name}</string>
            <ProtectedString name="Source"><![CDATA[{safe}]]></ProtectedString>
        </Properties>
    </Item>"""


def make_simple(cls, name):
    return f"""<Item class="{cls}" referent="{get_ref()}">
        <Properties><string name="Name">{name}</string></Properties>
    </Item>"""


REMOTE_FUNCTIONS = ["GetProfile", "StartSet", "SubmitAnswer", "FinishSet", "BuyPet", "EquipPet"]
remotes_xml = "\n".join(make_simple("RemoteFunction", n) for n in REMOTE_FUNCTIONS)

baseplate = f"""<Item class="Part" referent="{get_ref()}">
        <Properties>
            <string name="Name">Baseplate</string>
            <bool name="Anchored">true</bool>
            <bool name="Locked">true</bool>
            <token name="Material">1280</token>
            <Color3uint8 name="Color3uint8">4287017830</Color3uint8>
            <CoordinateFrame name="CFrame">
                <X>0</X><Y>-5</Y><Z>0</Z>
                <R00>1</R00><R01>0</R01><R02>0</R02>
                <R10>0</R10><R11>1</R11><R12>0</R12>
                <R20>0</R20><R21>0</R21><R22>1</R22>
            </CoordinateFrame>
            <Vector3 name="size"><X>240</X><Y>10</Y><Z>240</Z></Vector3>
        </Properties>
    </Item>"""

full_xml = f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
	<Meta name="ExplicitAutoJoints">true</Meta>
	<Item class="Workspace" referent="{get_ref()}">
		<Properties>
			<string name="Name">Workspace</string>
			<bool name="FilteringEnabled">true</bool>
		</Properties>
		{baseplate}
	</Item>
	<Item class="Lighting" referent="{get_ref()}">
		<Properties>
			<string name="Name">Lighting</string>
			<float name="Brightness">2</float>
			<float name="ClockTime">14</float>
		</Properties>
	</Item>
	<Item class="ReplicatedStorage" referent="{get_ref()}">
		<Properties><string name="Name">ReplicatedStorage</string></Properties>
		{make_script("EikenData", read_file("EikenData.lua"), "ModuleScript")}
		<Item class="Folder" referent="{get_ref()}">
			<Properties><string name="Name">EikenRemotes</string></Properties>
			{remotes_xml}
		</Item>
	</Item>
	<Item class="ServerScriptService" referent="{get_ref()}">
		<Properties><string name="Name">ServerScriptService</string></Properties>
		{make_script("EikenServer", read_file("EikenServer.lua"))}
	</Item>
	<Item class="StarterPlayer" referent="{get_ref()}">
		<Properties><string name="Name">StarterPlayer</string></Properties>
		<Item class="StarterPlayerScripts" referent="{get_ref()}">
			<Properties><string name="Name">StarterPlayerScripts</string></Properties>
			{make_script("EikenClient", read_file("EikenClient.lua"), "LocalScript")}
		</Item>
	</Item>
</roblox>"""

with open(output_file, "w", encoding="utf-8") as f:
    f.write(full_xml)

print(f"Wrote {output_file} ({len(full_xml)} bytes, {ref_count} refs)")
