# build_tetris_rbxlx.py
# Reads the .lua sources in src/ and embeds them into a Roblox .rbxlx
# (XML place file), wiring up ReplicatedStorage RemoteEvents,
# ServerScriptService and StarterPlayerScripts.

import os

output_file = "/Users/mizuno/roblox/tetris/Tetris.rbxlx"
base_dir = "/Users/mizuno/roblox/tetris/src"


def read_file(name):
    with open(os.path.join(base_dir, name), "r", encoding="utf-8") as f:
        return f.read()


server_src = read_file("TetrisServer.lua")
client_src = read_file("TetrisClient.lua")

ref_count = 0


def get_ref():
    global ref_count
    ref_count += 1
    return f"RBX{ref_count}"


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


def make_remote_event(name):
    ref = get_ref()
    return f"""<Item class="RemoteEvent" referent="{ref}">
        <Properties><string name="Name">{name}</string></Properties>
    </Item>"""


full_xml = f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
	<Meta name="ExplicitAutoJoints">true</Meta>
	<Item class="Workspace" referent="{get_ref()}">
		<Properties>
			<string name="Name">Workspace</string>
			<bool name="FilteringEnabled">true</bool>
		</Properties>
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
		{make_remote_event("BlockDropInput")}
		{make_remote_event("BlockDropState")}
	</Item>
	<Item class="ServerScriptService" referent="{get_ref()}">
		<Properties><string name="Name">ServerScriptService</string></Properties>
		{make_script("BlockDropServer", server_src)}
	</Item>
	<Item class="StarterPlayer" referent="{get_ref()}">
		<Properties><string name="Name">StarterPlayer</string></Properties>
		<Item class="StarterPlayerScripts" referent="{get_ref()}">
			<Properties><string name="Name">StarterPlayerScripts</string></Properties>
			{make_script("BlockDropClient", client_src, is_local=True)}
		</Item>
	</Item>
</roblox>"""

with open(output_file, "w", encoding="utf-8") as f:
    f.write(full_xml)

print(f"Wrote {output_file} ({len(full_xml)} bytes, {ref_count} refs)")
