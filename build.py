import re
import sys
from pathlib import Path

ROOT = Path(__file__).parent
SRC = ROOT / "src"
OUT = ROOT / "dist" / "Valeria.lua"
ENTRY = "Main"

modules = {
    p.relative_to(SRC).with_suffix("").as_posix(): p.read_text(encoding="utf-8")
    for p in sorted(SRC.rglob("*.lua"))
}

if ENTRY not in modules:
    sys.exit(f"missing entry module: {ENTRY}")

for name, source in modules.items():
    if re.search(r"^\s*--", source, re.M) or "--[[" in source:
        sys.exit(f"comment found in {name}")
    for dep in re.findall(r'require\("([^"]+)"\)', source):
        if dep not in modules:
            sys.exit(f"{name} requires unknown module {dep}")

parts = [
    "local __modules, __cache = {}, {}",
    "local function __require(name)",
    "\tlocal cached = __cache[name]",
    "\tif cached == nil then",
    "\t\tcached = __modules[name](__require)",
    "\t\t__cache[name] = cached",
    "\tend",
    "\treturn cached",
    "end",
]
for name, source in modules.items():
    parts.append(f'__modules["{name}"] = function(require)\n{source.rstrip()}\nend')
parts.append(f'return __require("{ENTRY}")')

OUT.parent.mkdir(exist_ok=True)
OUT.write_text("\n".join(parts) + "\n", encoding="utf-8")
print(f"built {OUT} ({len(modules)} modules)")
