#!/usr/bin/env python3
"""Writes build/install.luau: one script you paste into Roblox Studio's
Command Bar (View > Command Bar) to create every game script in the open place.
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "install.luau")

def lit(src):
    """A one-line Luau string literal (works even if the Command Bar drops new lines)."""
    out = []
    for ch in src:
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\t":
            out.append("\\t")
        elif ch == "\r":
            continue
        elif ord(ch) > 126:
            out.append("".join("\\%d" % b for b in ch.encode("utf-8")))
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


lines = [
    "local function folder(parent, name)",
    "\tlocal f = parent:FindFirstChild(name)",
    "\tif not f then f = Instance.new('Folder'); f.Name = name; f.Parent = parent end",
    "\treturn f",
    "end",
    "local function put(parent, className, name, source)",
    "\tlocal old = parent:FindFirstChild(name)",
    "\tif old then old:Destroy() end",
    "\tlocal s = Instance.new(className); s.Name = name; s.Source = source; s.Parent = parent",
    "end",
    "local RS = game:GetService('ReplicatedStorage')",
    "local SSS = game:GetService('ServerScriptService')",
    "local SPS = game:GetService('StarterPlayer'):WaitForChild('StarterPlayerScripts')",
    "local roots = { shared = folder(RS, 'Shared'), server = SSS, client = SPS }",
]

def emit(root_key, directory, parent_expr):
    for entry in sorted(os.listdir(directory)):
        path = os.path.join(directory, entry)
        if os.path.isdir(path):
            var = "f_" + entry
            lines.append(f"local {var} = folder({parent_expr}, '{entry}')")
            emit(root_key, path, var)
        elif entry.endswith(".luau"):
            src = open(path, encoding="utf-8").read()
            for suffix, cls in ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript")):
                if entry.endswith(suffix):
                    name = entry[: -len(suffix)]
                    lines.append(f"put({parent_expr}, '{cls}', '{name}', {lit(src)})")
                    break

for key in ("shared", "server", "client"):
    emit(key, os.path.join(ROOT, "src", key), f"roots.{key}")
lines.append("print('Cloud Snatchers installed! Press Play to test.')")

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf-8") as f:
    f.write(" ".join(line.strip() for line in lines) + "\n")
print("Wrote", OUT, os.path.getsize(OUT), "bytes")
