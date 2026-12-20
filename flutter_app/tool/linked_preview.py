"""Build a single-file offline copy of the Android planner for browser review."""
import base64
import json
from pathlib import Path
import sys

ASSETS = Path(__file__).resolve().parents[1] / 'assets'
APP = ASSETS / 'linked'

def data(path, mime='image/webp'):
    return f'data:{mime};base64,' + base64.b64encode(path.read_bytes()).decode()

def read_json(name):
    return json.loads((ASSETS / name).read_text(encoding='utf-8'))

def build():
    payload = dict(
        catalog=[{k:row.get(k) for k in ("id","grade","title","kind","chapter","chapterName","lesson","book","record")}
                 for row in read_json("catalog.json")],
        content=read_json("linked/lessons.json"),
        figures={p.stem: data(p) for p in sorted((ASSETS / 'talk').glob('*.webp'))},
        art=data(ASSETS / 'planner.webp'),
        papers=read_json('linked/papers.json'),
        folios={p.stem:data(p) for p in sorted((ASSETS / 'folio').glob('*.webp'))},
        thumbs={p.stem:data(p) for p in sorted((ASSETS / 'gallery').glob('*.webp'))},
    )
    html = (APP / 'index.html').read_text(encoding='utf-8')
    css = (APP / 'style.css').read_text(encoding='utf-8')
    for weight in (400, 500, 700):
        font = f'ReadexPro-{weight}.ttf'
        css = css.replace('../' + font, data(ASSETS / font, 'font/ttf'))
    for weight in (400, 700):
        font = f'Alexandria-{weight}.ttf'
        css = css.replace('../' + font, data(ASSETS / font, 'font/ttf'))
    lic = '\n'.join((ASSETS / (font+'-OFL.txt')).read_text(encoding='utf-8')
                    for font in ('ReadexPro', 'Alexandria'))
    html = html.replace('<link rel="stylesheet" href="style.css">', f'<style>/*{lic}*/\n{css}</style>')
    encoded = json.dumps(payload, ensure_ascii=False, separators=(',', ':')).replace('<', r'\u003c')
    html = html.replace('<!-- bundle -->', f'<script>window.BUNDLE={encoded};</script>')
    for name in ('model.js','paper.js','ui.js'):
        text = (APP / name).read_text(encoding='utf-8')
        html = html.replace(f'<script src="{name}"></script>', f'<script>{text}</script>')
    return html

if __name__ == '__main__':
    Path(sys.argv[1]).write_text(build(), encoding='utf-8')
