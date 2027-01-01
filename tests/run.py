import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).parent.parent
subprocess.run([sys.executable, str(ROOT / "build.py")], check=True)

bundle = (ROOT / "dist" / "Valeria.lua").read_text(encoding="utf-8")
assert "]==]" not in bundle
mock = (Path(__file__).parent / "mock.lua").read_text(encoding="utf-8")
code = 0
for name in ("test.lua", "stage6.lua", "stage7.lua", "stage8.lua", "stage9.lua", "stage10.lua"):
    test = (Path(__file__).parent / name).read_text(encoding="utf-8")
    out = Path("/tmp") / ("valeria_" + name)
    out.write_text(f"{mock}\nBUNDLE = [==[\n{bundle}]==]\n{test}", encoding="utf-8")
    result = subprocess.run(["luau", str(out)], text=True, capture_output=True)
    print(f"[{name}] " + (result.stdout.strip() or result.stderr.strip()))
    code = code or result.returncode
sys.exit(code)
