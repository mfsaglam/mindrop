# Inlines the symbol PNGs into symbols.css (WebKit refuses masks loaded from file URLs).
# python3 make-symbols-css.py, from this folder, after RenderSymbols.swift.
import base64, pathlib
names = {"checkmark": "s-checkmark", "timer": "s-timer", "chevron.up.chevron.down": "s-chevrons",
         "lock.open": "s-lock-open", "xmark": "s-xmark", "gearshape": "s-gear", "power": "s-power",
         "doc.on.doc": "s-copy", "magnifyingglass": "s-search", "chevron.right": "s-forward"}
lines = ["/* SF Symbols as masks, inlined: WebKit refuses masks loaded from file URLs. Made by RenderSymbols.swift + make-symbols-css.py. */"]
for name, cls in names.items():
    data = base64.b64encode(pathlib.Path(f"symbols/{name}.png").read_bytes()).decode()
    lines.append(f'.{cls} {{ -webkit-mask-image: url("data:image/png;base64,{data}"); }}')
pathlib.Path("symbols.css").write_text("\n".join(lines) + "\n")
