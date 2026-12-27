"""Builds lib/l10n/app_*.arb from tool/strings.txt and fails on any missing key."""
import json, re, pathlib, sys
root = pathlib.Path(__file__).resolve().parent.parent
langs, cur = {}, None
for line in (root / "tool/strings.txt").read_text(encoding="utf-8").splitlines():
    if line.startswith("#"):
        cur = line[1:].strip(); langs[cur] = {}
    elif "=" in line:
        k, v = line.split("=", 1); langs[cur][k] = v
ref = langs["en"]
bad = False
for code, data in langs.items():
    miss, extra = ref.keys() - data.keys(), data.keys() - ref.keys()
    ph = [k for k in ref if k in data and set(re.findall(r"{\w+}", ref[k])) != set(re.findall(r"{\w+}", data[k]))]
    if miss or extra or ph:
        print(code, "missing", miss, "extra", extra, "placeholders", ph); bad = True
    out = {"@@locale": code}
    for k in ref:
        v = data.get(k, ref[k])
        out[k] = v.replace("'", "'") 
        if code == "en":
            names = re.findall(r"{(\w+)}", v)
            if names:
                out["@" + k] = {"placeholders": {n: {"type": "int" if n == "count" else "String"} for n in names}}
    (root / f"lib/l10n/app_{code}.arb").write_text(json.dumps(out, ensure_ascii=False, indent=2), encoding="utf-8")
print(len(langs), "languages,", len(ref), "keys")
sys.exit(bad)
