#!/usr/bin/env python3
"""Builds CloudSnatchers.rbxlx from the src/ folder, so you can open the game in
Roblox Studio without installing Rojo.

Usage:  python3 tools/build_place.py

It follows the same layout as default.project.json:
  src/shared -> ReplicatedStorage/Shared
  src/server -> ServerScriptService
  src/client -> StarterPlayer/StarterPlayerScripts
Files ending in .server.luau become Scripts, .client.luau become LocalScripts,
other .luau files become ModuleScripts, and folders become Folders.
"""
import itertools
import os
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "CloudSnatchers.rbxlx")
_ids = itertools.count(1)


def ref():
    return "RBX%08X" % next(_ids)


def item(class_name, name, children="", source=None):
    props = '<string name="Name">%s</string>' % escape(name)
    if source is not None:
        if "]]>" in source:
            sys.exit("Source for %s contains ']]>' which cannot be stored" % name)
        props += '<ProtectedString name="Source"><![CDATA[%s]]></ProtectedString>' % source
    return '<Item class="%s" referent="%s"><Properties>%s</Properties>%s</Item>' % (
        class_name, ref(), props, children)


def script_item(path, filename):
    with open(path, encoding="utf-8") as f:
        source = f.read()
    for suffix, cls in ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript")):
        if filename.endswith(suffix):
            return item(cls, filename[: -len(suffix)], source=source)
    return ""


def children_of(directory):
    out = []
    for entry in sorted(os.listdir(directory)):
        path = os.path.join(directory, entry)
        if os.path.isdir(path):
            out.append(item("Folder", entry, "".join(children_of(path))))
        elif entry.endswith(".luau"):
            out.append(script_item(path, entry))
    return out


def main():
    src = os.path.join(ROOT, "src")
    shared = item("Folder", "Shared", "".join(children_of(os.path.join(src, "shared"))))
    parts = [
        item("Workspace", "Workspace"),
        item("ReplicatedStorage", "ReplicatedStorage", shared),
        item("ServerScriptService", "ServerScriptService", "".join(children_of(os.path.join(src, "server")))),
        item("StarterPlayer", "StarterPlayer",
             item("StarterPlayerScripts", "StarterPlayerScripts", "".join(children_of(os.path.join(src, "client"))))),
    ]
    xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
           'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
           'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
           + "".join(parts) + "</roblox>\n")
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(xml)
    print("Wrote", OUT)


if __name__ == "__main__":
    main()
