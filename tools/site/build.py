#!/usr/bin/env python3
"""Builds every core list of the site from docs/data/cores.json + docs/data/releases.json.

  python3 tools/site/build.py            regenerate the pages (no network)
  python3 tools/site/build.py --fetch    first refresh releases.json from GitHub
  python3 tools/site/build.py --discover print repos with the 'analogizer' topic not listed yet

GITHUB_TOKEN is used when set. Standard library only.
"""
import hashlib, html, json, os, pathlib, re, sys, urllib.error, urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
DATA = ROOT / 'docs/data'
OWNER = 'RndMnkIII'
TOPIC = 'analogizer'

def api(path):
    req = urllib.request.Request('https://api.github.com' + path, headers={
        'Accept': 'application/vnd.github+json', 'User-Agent': 'analogizer-site'})
    if os.environ.get('GITHUB_TOKEN'):
        req.add_header('Authorization', 'Bearer ' + os.environ['GITHUB_TOKEN'])
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)

def release_info(releases):
    """Newest and oldest published release. Pre-releases count, drafts do not."""
    pub = sorted((r for r in releases if not r['draft'] and r.get('published_at')),
                 key=lambda r: r['published_at'])
    if not pub:
        return None
    new = pub[-1]
    return {'version': re.sub(r'^(?:(?:[A-Za-z]+-)?[vV]|an-)(?=\d)', '', new['tag_name']), 'url': new['html_url'],
            'latest': new['published_at'][:10], 'first': pub[0]['published_at'][:10],
            'prerelease': bool(new['prerelease'])}

def fetch(cores, old):
    out, failed = {}, []
    for c in cores:
        repo = c['repo']
        if c.get('track') is False:
            continue
        try:
            releases = []
            for page in range(1, 11):
                batch = api(f'/repos/{repo}/releases?per_page=100&page={page}')
                releases += batch
                if len(batch) < 100:
                    break
            info = release_info(releases)
            if info:
                out[repo] = info
        except (urllib.error.URLError, TimeoutError, ValueError) as e:
            failed.append(f'{repo}: {e}')
            if repo in old:              # keep what we knew
                out[repo] = old[repo]
    for f in failed:
        print('::warning::' + f)
    if cores and len(failed) > len(cores) // 2:
        sys.exit('Too many repositories failed, nothing written')
    return out

def discover(cfg):
    known = {c['repo'].lower() for c in cfg['cores']} | {r.lower() for r in cfg['exclude']}
    items = api(f'/search/repositories?q=user:{OWNER}+topic:{TOPIC}+fork:true&per_page=100')['items']
    return [r['full_name'] for r in items if r['full_name'].lower() not in known]

def merge(cfg, rel):
    excluded = {r.lower() for r in cfg['exclude']}
    cores = []
    for c in cfg['cores']:
        if c['repo'].lower() in excluded:
            continue
        r = rel.get(c['repo'], {})
        base = f"https://github.com/{c['repo']}"
        cores.append(dict(c, version=c.get('pin_version') or r.get('version') or c.get('version', ''),
                          url=c.get('url') or r.get('url') or (base + '/releases' if r else base),
                          latest=r.get('latest', ''), first=r.get('first', '')))
    return cores

def replace_block(path, name, body):
    s = path.read_text(encoding='utf-8')
    a, b = f'<!-- cores:{name} -->', f'<!-- /cores:{name} -->'
    if a not in s or b not in s:
        sys.exit(f'{path}: markers {a} ... {b} not found')
    s = s[:s.index(a) + len(a)] + body + s[s.index(b):]
    path.write_text(s, encoding='utf-8')

# ---------- product pages ----------
SNAC = {'db15': 'DB15', 'nes': 'NES', 'snes': 'SNES', 'pce': 'PC Engine', 'psx': 'PSX', 'n64': 'N64',
        'ps2kb': 'PS/2', 'genesis': 'Mega Drive'}
GUN = {'guncon': 'GunCon', 'zapper': 'Zapper', 'phaser': 'Light Phaser'}
TXT = {
    'en': {'cats': {'consoles': 'Consoles', 'computers': 'Computers', 'arcade': 'Arcade', 'native': 'Native games'},
           'head': ['Core', 'SNAC controllers', 'Light gun', 'Video output', 'Notes'], 'sort': 'Sort by', 'pre': 'pre-release',
           'opts': [('cat', 'Category'), ('az', 'A–Z'), ('latest', 'Latest update'), ('first', 'Newest cores')]},
    'es': {'cats': {'consoles': 'Consolas', 'computers': 'Ordenadores', 'arcade': 'Arcade', 'native': 'Juegos nativos'},
           'head': ['Core', 'Mandos SNAC', 'Pistola', 'Salida de vídeo', 'Notas'], 'sort': 'Ordenar por', 'pre': 'pre-release',
           'opts': [('cat', 'Categoría'), ('az', 'A–Z'), ('latest', 'Última actualización'), ('first', 'Cores más nuevos')]},
}
SORT_JS = """<script>
(function(){
var t=document.getElementById('core-table'),s=document.getElementById('core-sort');
var all=Array.prototype.slice.call(t.querySelectorAll('.r:not(.h)'));
function name(a,b){return a.dataset.name.localeCompare(b.dataset.name)}
s.addEventListener('change',function(){
var k=s.value,list=all.slice();
if(k!=='cat'){list=list.filter(function(r){return !r.classList.contains('g')});
list.sort(k==='az'?name:function(a,b){return (b.dataset[k]||'').localeCompare(a.dataset[k]||'')||name(a,b)});}
all.forEach(function(r){if(r.parentNode)r.parentNode.removeChild(r)});
list.forEach(function(r){t.appendChild(r)});
});
s.value='cat';
})();
</script>"""

def esc(s):
    return html.escape(s, quote=True)

def video(c, lang):
    """Video outputs of a core; page.<lang>.video overrides the wiki text."""
    return c.get('page', {}).get(lang, {}).get('video') or c.get('wiki', {}).get('video', '')

def product(cores, lang):
    t = TXT[lang]
    head = t['head']
    opts = ''.join(f'<option value="{k}">{v}</option>' for k, v in t['opts'])
    out = [f'\n<p class="lead" style="font-size:14px"><label for="core-sort">{t["sort"]}</label> '
           f'<select id="core-sort" style="background:#13181D;color:#E9EDF0;border:1px solid #3A444D;border-radius:8px;padding:6px 10px;font:inherit">{opts}</select></p>\n'
           '<div class="t" id="core-table" style="--cols:1.2fr 2fr .9fr 1.6fr 1.6fr;--minw:1080px">'
           '<div class="r h">' + ''.join(f'<div>{h}</div>' for h in head) + '</div>']
    for cat, title in t['cats'].items():
        rows = [c for c in cores if c['category'] == cat]
        if not rows:
            continue
        out.append(f'<div class="r g"><div>{title}</div><div></div><div></div><div></div><div></div></div>')
        for c in rows:
            p = c.get('page', {}).get(lang, {})
            name = p.get('name') or c['name']
            snac = p.get('snac') or ', '.join(SNAC[x] for x in c['snac'] if x in SNAC)
            gun = p.get('gun') or ', '.join(GUN[x] for x in c['snac'] if x in GUN)
            # notes may carry markup, so they are inserted as written
            note = p.get('note', '' if 'page' in c else esc(c['note'].get(lang, '')))
            rel = ' · '.join(x for x in (c['version'], c['latest']) if x)
            if rel and c['latest']:
                rel = 'v' + rel if re.match(r'\d', rel) else rel
            cells = [f'<b><a href="{esc(c["url"])}" target="_blank" rel="noopener">{esc(name)}</a></b>'
                     + (f'<br><span class="m" style="font-size:13px">{esc(rel)}</span>' if c['latest'] else ''),
                     esc(snac), esc(gun) if gun else '<span class="m">—</span>',
                     esc(video(c, lang).replace(',', ', ')) or '<span class="m">—</span>',
                     f'<span class="m">{note}</span>' if note else '']
            out.append(f'<div class="r " data-name="{esc(name)}" data-latest="{c["latest"]}" data-first="{c["first"]}">'
                       + ''.join(f'<div data-l="{h}">{v}</div>' for h, v in zip(head, cells)) + '</div>')
    out.append('</div>\n' + SORT_JS + '\n')
    return ''.join(out)

# ---------- wiki ----------
CFG = {'pocket': ('Pocket Menu', 'pocket-menu'), 'file': ('Analogizer File', 'analogizer-file'), 'jt': ('JT Config File', 'jt-config-file'),
       'fixed': ('Nothing to configure', '')}
PAGE = 'https://github.com/RndMnkIII/Analogizer/wiki/Supported-Cores-and-How-to-Configure-Them'

def wiki(cores):
    out = ['\n| Core Repository | Latest Release | Config. Type | Supported SNAC controllers | Supported Video output |',
           '|---|:---:|---|---|---|']
    for c in cores:
        w = c.get('wiki', {})
        label, anchor = CFG[c['config']]
        default = f'[{label}]({PAGE}#{anchor})' if anchor else label
        link = c['url'] if c['latest'] else w.get('link', c['url'])
        config = w.get('config') or default
        snac = w.get('snac') or ', '.join(SNAC.get(x, GUN.get(x, x)) for x in c['snac'])
        out.append(f"| {link} | {c['version']} | {config} | {snac} | {w.get('video', '')} |")
    return '\n'.join(out) + '\n'

# ---------- news ----------
KINDS = ('news', 'press', 'core', 'tool')

def load_news():
    """Reads docs/data/news.json, stopping with a readable message on any mistake."""
    try:
        items = json.loads((DATA / 'news.json').read_text(encoding='utf-8'))['news']
    except json.JSONDecodeError as e:
        sys.exit(f'news.json, line {e.lineno}, column {e.colno}: {e.msg} (a missing or extra comma?)')
    errors = []
    for i, n in enumerate(items, 1):
        where = f'news.json, entry {i} ({n.get("title", "no title")})'
        if n.get('kind') not in KINDS:
            errors.append(f'{where}: "kind" must be one of {", ".join(KINDS)}')
        if not re.fullmatch(r'(\d{4}-\d{2}(-\d{2})?)?', n.get('date', '')):
            errors.append(f'{where}: "date" must be YYYY-MM-DD, YYYY-MM or ""')
        if not n.get('title'):
            errors.append(f'{where}: "title" is missing')
        if not str(n.get('url', '')).startswith(('https://', 'http://')):
            errors.append(f'{where}: "url" must start with https://')
        if not isinstance(n.get('sum'), dict) or not n['sum'].get('en'):
            errors.append(f'{where}: "sum" must be {{"en": "...", "es": "..."}} with at least "en"')
    if errors:
        sys.exit('\n'.join(errors))
    return items

def write_data(name, var, source, data):
    """Writes assets/js/<name>.js and refreshes its cache-busting version in the pages."""
    js = (f'/* Generated by tools/site/build.py from {source}. Do not edit. */\n'
          f'window.{var} = ' + json.dumps(data, ensure_ascii=False, indent=1) + ';\n')
    (ROOT / f'docs/guide/assets/js/{name}.js').write_text(js, encoding='utf-8')
    v = hashlib.sha1(js.encode()).hexdigest()[:8]
    for page in (ROOT / 'docs/guide').glob('*.html'):
        s = page.read_text(encoding='utf-8')
        n = re.sub(re.escape(name) + r'\.js(\?v=\w+)?', f'{name}.js?v={v}', s)
        if n != s:
            page.write_text(n, encoding='utf-8')

# ---------- guide ----------
def guide(cores):
    data = [{'n': c['name'], 'v': c['version'], 'c': c['config'], 's': c['snac'], 'u': c['url'],
             'o': {l: video(c, l).replace(',', ', ') for l in ('en', 'es')},
             'note': c['note'], 'latest': c['latest'], 'first': c['first']} for c in cores]
    write_data('cores-data', 'AZ_CORES', 'docs/data/cores.json', data)

# ---------- what each core can do (read by Analogizer Toolbox too) ----------
READS = ('none', 'settings', 'lines', 'profile')
CAP_VIDEO = ('rgbs', 'rgsb', 'ypbpr', 'yc', 'sd', 'hq2x')
CAP_PICTURE = ('480i', '480p', '480i+rot', '480p+rot')

def check_caps(cores):
    """Stops on a value nobody would understand: these fields decide what a user may choose."""
    errors, ids = [], set()
    for c in cores:
        if c.get('reads') not in READS:
            errors.append(f'{c["name"]}: "reads" must be one of {", ".join(READS)}')
        k = c.get('caps')
        if k is None:
            continue
        if not re.fullmatch(r'[a-z0-9_]{1,22}', k.get('id', '')) or k['id'] in ids:
            errors.append(f'{c["name"]}: caps.id must be unique, lower case letters, digits and _, 22 at most')
        ids.add(k.get('id'))
        if not k.get('video') or not set(k['video']) <= set(CAP_VIDEO):
            errors.append(f'{c["name"]}: caps.video is a list of {", ".join(CAP_VIDEO)}')
        for v, modes in k.get('picture', {}).items():
            if v not in CAP_VIDEO[:3] or v not in k.get('video', []) or not set(modes) <= set(CAP_PICTURE):
                errors.append(f'{c["name"]}: caps.picture.{v} must belong to an output of the core and list {", ".join(CAP_PICTURE)}')
        if not set(k.get('some_games', [])) <= set(CAP_VIDEO) | set(CAP_PICTURE):
            errors.append(f'{c["name"]}: caps.some_games has an unknown value')
    if errors:
        sys.exit('cores.json\n' + '\n'.join(errors))

def build(cfg, rel):
    check_caps(cfg['cores'])
    cores = merge(cfg, rel)
    count = f'{len(cores) // 5 * 5}+'
    for lang, f in (('en', 'docs/index.html'), ('es', 'docs/es/index.html')):
        path = ROOT / f
        replace_block(path, 'table', product(cores, lang))
        replace_block(path, 'count', count)
    replace_block(ROOT / 'wiki/Supported-Cores-and-How-to-Configure-Them.md', 'table', wiki(cores))
    guide(cores)
    write_data('news-data', 'AZ_NEWS', 'docs/data/news.json', load_news())
    return len(cores)

def main():
    cfg = json.loads((DATA / 'cores.json').read_text(encoding='utf-8'))
    if '--discover' in sys.argv:
        for repo in discover(cfg):
            print(repo)
        return
    path = DATA / 'releases.json'
    rel = json.loads(path.read_text(encoding='utf-8')) if path.exists() else {}
    if '--fetch' in sys.argv:
        excluded = {r.lower() for r in cfg['exclude']}
        rel = fetch([c for c in cfg['cores'] if c['repo'].lower() not in excluded], rel)
        path.write_text(json.dumps(rel, indent=2, sort_keys=True) + '\n', encoding='utf-8')
    print(build(cfg, rel), 'cores')

if __name__ == '__main__':
    main()
