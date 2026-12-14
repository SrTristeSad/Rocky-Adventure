"""Verify the 90 rendered PNGs and build a portable HTML contact sheet."""
from pathlib import Path
import html
import json
import struct
import sys

root = Path(sys.argv[1])
levels = Path(__file__).resolve().parents[1] / "levels"
views = (("spawn","Início"),("middle","Cenário intermediário"),("goal","Final"))
sections = []
for i in range(1,31):
    data = json.loads((levels / f"{i:02d}.json").read_text(encoding="utf-8"))
    images = []
    for view,label in views:
        name = f"stage_{i:02d}_{view}.png"
        raw = (root/name).read_bytes()
        assert raw[:8] == b"\x89PNG\r\n\x1a\n" and raw[12:16] == b"IHDR", name
        width,height = struct.unpack(">II", raw[16:24])
        assert width >= 480 and height >= 270, (name,width,height)
        images.append(f'<figure><a href="{name}"><img loading="lazy" src="{name}" alt="{label}"></a><figcaption>{label}</figcaption></figure>')
    title = html.escape(data["name"])
    sections.append(f'<section><h2>{i:02d} — {title}</h2><div class="views">{"".join(images)}</div></section>')
assert len(list(root.glob("stage_*.png")))==90
page = """<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Rocky Adventure — revisão visual</title><style>body{font:16px system-ui;background:#171b24;color:#eef0f5;margin:24px}section{margin:24px 0 40px}.views{display:grid;grid-template-columns:repeat(auto-fit,minmax(250px,1fr));gap:12px}figure{margin:0}img{width:100%;image-rendering:pixelated}figcaption{color:#aeb9c9;margin-top:6px}</style><h1>Rocky Adventure — 30 fases</h1><p>Capturas do jogo real. O início mostra o HUD; os outros pontos são enquadramentos de câmera para revisão, não uma partida concluída.</p>"""+"".join(sections)+"</html>"
(root/"index.html").write_text(page,encoding="utf-8")
print("Visual gallery: 90 PNGs verified.")
