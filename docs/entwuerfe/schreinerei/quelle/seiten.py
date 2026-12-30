"""Erzeugt die Entwurfsseiten für P5-01 samt canvas.json und index.html. Von Claude geschrieben.

Aufruf: python docs/entwuerfe/schreinerei/quelle/seiten.py docs/entwuerfe/schreinerei
"""
import json
import sys

OUT = sys.argv[1]
TITLE = 'Schreinerei und Fertighaus-Werk: Entwürfe'
CSS = '''body{margin:0;font-family:system-ui,"Segoe UI",sans-serif;color:#1d1d1d}
.b{min-height:44px;padding:0 16px;border:0;border-radius:8px;background:#f4f1ea;color:#1d1d1d;font:600 16px system-ui,"Segoe UI",sans-serif;cursor:pointer}
.b[aria-pressed="true"]{background:#f2c24f}
.b:focus-visible{outline:3px solid #7db8ff;outline-offset:2px}
.row{display:flex;justify-content:space-between;gap:16px}
.key{display:inline-block;min-width:26px;padding:2px 6px;box-sizing:border-box;border-radius:6px;background:#f4f1ea;color:#1d1d1d;text-align:center;font-weight:700}'''
PIC = 'position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover'
BOX = ('position: absolute; right: 16px; top: 16px; width: 290px; box-sizing: border-box; padding: 14px 16px; border-radius: 10px; '
       'background: rgba(29,29,29,0.9); color: #f4f1ea; font-size: 16px; display: flex; flex-direction: column; gap: 8px')
BAR = ('position: absolute; left: 0; right: 0; bottom: 0; height: 76px; box-sizing: border-box; padding: 14px 20px; '
       'background: #1d1d1d; color: #f4f1ea; font-size: 18px; line-height: 1.35; display: flex; align-items: center; gap: 12px')
PLAIN = 'class Component extends DCLogic {\nrenderVals() { return {}; }\n}'
W, H = 960, 616


def board(name, title, body, script=PLAIN, w=W, h=H):
    html = f'''<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
{CSS}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
{script}
</script>
</body>
</html>
'''
    open(f'{OUT}/{name}.dc.html', 'w', encoding='utf-8', newline='\n').write(html)


def frame(pictures, box, bar):
    """Oben das Bild mit dem Kasten rechts, darunter die Leiste. Die Leiste verdeckt nichts vom Bild."""
    return (f'<div style="position: relative; width: {W}px; height: {H}px; overflow: hidden; background: #1d1d1d">\n'
            f'<div style="position: absolute; left: 0; top: 0; width: {W}px; height: 540px">{pictures}</div>'
            f'<div style="{BOX}">{box}</div><div style="{BAR}">{bar}</div>\n</div>')


def img(name, alt):
    return f'<img src="bilder/{name}.jpg" alt="{alt}" style="{PIC}">'


def maybe(flag, inner, first=False):
    return f'<sc-if value="{{{{{flag}}}}}" hint-placeholder-val="{{{{ {str(first).lower()} }}}}">{inner}</sc-if>'


def rows(pairs):
    return ''.join(f'<div class="row"><span>{a}</span><b>{b}</b></div>' for a, b in pairs)


def picks(name, count):
    return (f'<sc-for list="{{{{{name}}}}}" as="p" hint-placeholder-count="{count}">'
            '<button class="b" aria-pressed="{{p.on}}" onClick="{{p.pick}}">{{p.name}}</button></sc-for>')


# Frage 1: Was baut die Schreinerei?
board('Main', 'Schreinerei A: Immer Stühle', frame(
    img('moebel_a', 'Vier gleiche Stühle in den Farben von Tanne, Birke, Kiefer und Eiche'),
    rows([('Tanne', '48 €'), ('Birke', '80 €'), ('Kiefer', '64 €'), ('Eiche', '240 €')]),
    '<span>8 Bretter werden in 10 Sekunden ein Stuhl. Nur Farbe und Preis hängen am Holz.</span>'))
board('MoebelWahl', 'Schreinerei B: Du stellst ein, was sie baut', frame(
    maybe('p0', img('moebel_stuhl', 'Drei Stühle vor der Schreinerei'), True) + maybe('p1', img('moebel_tisch', 'Ein Tisch vor der Schreinerei'))
    + maybe('p2', img('moebel_schrank', 'Ein Schrank vor der Schreinerei')),
    rows([('Braucht', '{{need}}'), ('Dauert', '{{time}}'), ('Aus Tanne', '{{price}}'), ('Je Brett', '{{each}}')]),
    picks('list', 3) + '<span style="margin-left: 8px">{{text}}</span>'),
    '''class Component extends DCLogic {
state = { at: 0 };
renderVals() {
const at = this.state.at;
const all = [
['Stuhl', '4 Bretter', '4 s', '20 €', '5 €', 'Schnell fertig, holt am wenigsten aus dem Holz.'],
['Tisch', '8 Bretter', '10 s', '48 €', '6 €', 'Die Mitte.'],
['Schrank', '16 Bretter', '24 s', '112 €', '7 €', 'Holt am meisten aus dem Holz, dauert.'],
];
const [, need, time, price, each, text] = all[at];
return {
p0: at === 0, p1: at === 1, p2: at === 2, need, time, price, each, text,
list: all.map(([name], i) => ({ name, on: i === at, pick: () => this.setState({ at: i }) })),
};
}
}''')
board('MoebelHolz', 'Schreinerei C: Das Holz entscheidet (Empfehlung)', frame(
    maybe('p0', img('moebel_tanne', 'Ein Schaukelpferd aus Tanne'), True) + maybe('p1', img('moebel_birke', 'Helle Stühle aus Birke'))
    + maybe('p2', img('moebel_kiefer', 'Ein Schrank aus Kiefer')) + maybe('p3', img('moebel_eiche', 'Ein dunkler Tisch aus Eiche')),
    rows([('Wird', '{{name}}'), ('8 Bretter roh', '{{raw}}'), ('Fertig', '{{price}}'), ('Dauert', '10 s')]),
    picks('list', 4) + '<span style="margin-left: 8px">Nichts einzustellen. Was du bringst, wird gebaut.</span>'),
    '''class Component extends DCLogic {
state = { at: 0 };
renderVals() {
const at = this.state.at;
// Brettpreise aus game/data/balance.gd, acht Bretter je Möbel, fertig das Doppelte.
const all = [['Tanne', 'Schaukelpferd', 3], ['Birke', 'Stuhl', 5], ['Kiefer', 'Schrank', 4], ['Eiche', 'Tisch', 15]];
const [, name, board] = all[at];
return {
p0: at === 0, p1: at === 1, p2: at === 2, p3: at === 3,
name, raw: 8 * board + ' €', price: 16 * board + ' €',
list: all.map(([wood], i) => ({ name: wood, on: i === at, pick: () => this.setState({ at: i }) })),
};
}
}''')

# Frage 2: Wie entsteht ein Haus?
STEPS = ['Boden', 'Wände', 'Dach', 'Einrichten', 'Abholen']
board('HausHof', 'Hausbau A: Wächst auf dem Hof (Empfehlung)', frame(
    ''.join(maybe(f'p{i}', img(f'haus_{i + 1}', f'Schritt {i + 1}: {s}'), i == 0) for i, s in enumerate(STEPS)),
    rows([('Bretter', '{{boards}} / 60'), ('Möbel', '{{goods}} / 4')]) + '<div>{{text}}</div>',
    picks('list', 5) + '<button class="b" onClick="{{play}}" style="margin-left: auto; background: #7fc490">Abspielen (4x)</button>'),
    '''class Component extends DCLogic {
state = { at: 0 };
componentWillUnmount() { clearTimeout(this.timer); }
go(at) {
// Sekunden je Schritt, zusammen 60. Zum Ansehen viermal so schnell.
const seconds = [15, 20, 15, 10];
this.setState({ at });
if (at < 4) this.timer = setTimeout(() => this.go(at + 1), seconds[at] * 250);
}
renderVals() {
const at = this.state.at;
const names = ['Boden', 'Wände', 'Dach', 'Einrichten', 'Abholen'];
const texts = ['15 s: Der Boden liegt.', '20 s: Der Kran setzt die Wände.', '15 s: Das Dach kommt drauf.', '10 s: Möbel rein, Licht an.', 'Weg damit, das nächste fängt an.'];
const stop = () => clearTimeout(this.timer);
return {
p0: at === 0, p1: at === 1, p2: at === 2, p3: at === 3, p4: at === 4,
boards: [15, 36, 60, 60, 0][at], goods: [0, 0, 1, 4, 0][at], text: texts[at],
list: names.map((name, i) => ({ name, on: i === at, pick: () => { stop(); this.setState({ at: i }); } })),
play: () => { stop(); this.go(0); },
};
}
}''')
board('HausTor', 'Hausbau B: Fertig aus dem Tor', frame(
    img('haus_tor', 'Ein fertiges Haus rollt aus der Halle'),
    rows([('Dauert', '60 s'), ('Du siehst', 'nur das Ende'), ('Aufwand', 'am kleinsten')]),
    '<span>In der Halle rumpelt es eine Minute, dann rollt ein fertiges Haus heraus.</span>'))
board('HausHammer', 'Hausbau C: Du hämmerst mit', frame(
    img('haus_hammer', 'Aus deinen Augen: Du nagelst ein Brett an das Haus'),
    rows([('Je Haus', '20 Schläge'), ('Ohne dich', 'steht es still'), ('Läuft allein', 'nein')]),
    '<span>Fünf Schläge je Bauabschnitt. Beim ersten Haus super, beim zwanzigsten Arbeit.</span>'))

# Frage 3: Wohin mit dem fertigen Haus?
SELL = [('Geld', '744 €'), ('Einzeln wären es', '372 €'), ('Elfen-Plätze', 'keine')]
KEEP = [('Geld', 'keins'), ('Elfen-Plätze', '+ 4'), ('Spart', 'eine Hütte, 1.000 €')]
board('HausVerkauf', 'Fertiges Haus A: Immer verkaufen', frame(
    img('haus_5', 'Ein Tieflader holt das fertige Haus ab'), rows(SELL),
    '<span>Ein Tieflader holt es ab, dann kommt der große Zahltag.</span>'))
board('HausDorf', 'Fertiges Haus B: Immer stehen lassen', frame(
    img('dorf', 'Fünf Häuser auf der gerodeten Fläche, davor Elfen'), rows(KEEP),
    '<span>Du stellst es auf, wo der Wald weg ist. Elfen ziehen ein, ein Dorf wächst.</span>'))
board('HausWahl', 'Fertiges Haus C: Du entscheidest (Empfehlung)', frame(
    maybe('sell', img('haus_5', 'Ein Tieflader holt das fertige Haus ab'), True) + maybe('keep', img('dorf', 'Häuser auf der gerodeten Fläche, davor Elfen')),
    '<div class="row"><span>Geld</span><b>{{money}}</b></div><div class="row"><span>Elfen-Plätze</span><b>{{places}}</b></div>',
    '<button class="b" aria-pressed="{{sell}}" onClick="{{pickSell}}">Nichts tun</button>'
    '<button class="b" aria-pressed="{{keep}}" onClick="{{pickKeep}}">E drücken</button><span style="margin-left: 8px">{{text}}</span>'),
    '''class Component extends DCLogic {
state = { keep: false };
renderVals() {
const keep = this.state.keep;
return {
sell: !keep, keep, money: keep ? 'keins' : '744 €', places: keep ? '+ 4' : 'keine',
text: keep ? 'Du nimmst das Haus und stellst es für deine Elfen auf.' : 'Es wird von allein verkauft. So läuft die Kette ohne dich.',
pickSell: () => this.setState({ keep: false }), pickKeep: () => this.setState({ keep: true }),
};
}
}''')

# Frage 4: Aussehen
LOOKS = [('a', 'A: Rot wie das Sägewerk (Empfehlung)', 'Eine Familie. Man erkennt sofort, was zu dir gehört.'),
         ('b', 'B: Holz mit grünem Dach', 'Passt zum Wald, fällt dort aber weniger auf.'),
         ('c', 'C: Graue Fabrikhalle', 'Wirkt modern und groß, aber auch kühl.')]
cards = ''.join(
    f'<div style="display: flex; flex-direction: column; background: #ffffff; border-radius: 12px; overflow: hidden"><img src="bilder/aussehen_{c}.jpg" alt="{t}" style="display: block; width: 100%; height: 304px; object-fit: cover">'
    f'<div style="padding: 14px 18px 18px"><div style="font-size: 22px; font-weight: 700">{t}</div><div style="margin-top: 4px; font-size: 17px; line-height: 1.4">{d}</div></div></div>' for c, t, d in LOOKS)
board('Aussehen', 'Aussehen: Schreinerei und Fertighaus-Werk', f'<div style="width: 1560px; height: 456px; box-sizing: border-box; padding: 32px; background: #e3e8ea; display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 24px; align-items: start">{cards}</div>', w=1560, h=456)

# Zum Rechnen
board('Rechner', 'Zum Rechnen: Was bringt es?', '''<div style="width: 1200px; height: 420px; box-sizing: border-box; padding: 36px 40px; background: #1f3a2e; color: #f4f1ea; display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 56px">
<div style="display: flex; flex-direction: column; gap: 24px; font-size: 18px">
<div style="display: flex; flex-direction: column; gap: 10px"><span>Elfen im Wald</span><div style="display: flex; gap: 10px">''' + picks('elves', 3) + '''</div></div>
<div style="display: flex; flex-direction: column; gap: 10px"><span>Gebäude</span><div style="display: flex; gap: 10px">''' + picks('stages', 3) + '''</div></div>
<div><div>Bleibt nach Lohn</div><div style="font-size: 64px; font-weight: 800; line-height: 1.15">{{money}}</div><div>{{houses}}</div></div>
</div>
<div style="display: flex; flex-direction: column; gap: 18px; font-size: 18px"><div style="font-weight: 700; font-size: 20px">So viel bringt ein Stamm Tanne</div>
<sc-for list="{{bars}}" as="b" hint-placeholder-count="4"><div><div class="row"><span>{{b.name}}</span><b>{{b.value}} €</b></div><div style="height: 18px; margin-top: 6px; border-radius: 9px; background: #35513f"><div style="width: {{b.width}}%; height: 18px; border-radius: 9px; background: {{b.color}}"></div></div></div></sc-for>
</div>
</div>''', '''class Component extends DCLogic {
state = { elves: 12, stage: 2 };
renderVals() {
const { elves, stage } = this.state;
// Zwölf Elfen: rund 8 Bäume in der Minute (docs/specs/grosser-wald.md), im Schnitt 4 Stämme, je Stamm 4 Bretter.
const boards = elves / 12 * 8 * 4 * 4;
// Ein Haus: 60 Bretter und 4 Möbel zu je 8 Brettern, höchstens eins in der Minute. Schreinerei: 48 Bretter in der Minute.
const houses = stage === 2 ? Math.min(1, boards / 92) : 0;
const used = stage > 0 ? Math.min(48, boards - 60 * houses) : 0;
const income = houses * 744 + (used / 8 - 4 * houses) * 48 + (boards - 60 * houses - used) * 3 - elves * 10;
const pick = (key, list) => list.map(([name, value]) => ({ name, on: this.state[key] === value, pick: () => this.setState({ [key]: value }) }));
const bar = (name, value, color, on) => ({ name, value, color: on ? color : '#8aa394', width: Math.round(value / 32 * 100) });
return {
elves: pick('elves', [['4', 4], ['8', 8], ['12', 12]]),
stages: pick('stage', [['Nur Sägewerk', 0], ['+ Schreinerei', 1], ['+ Fertighaus-Werk', 2]]),
money: 'rund ' + Math.round(income / 10) * 10 + ' € / min',
houses: houses > 0 ? 'Etwa alle ' + Math.round(60 / houses / 5) * 5 + ' Sekunden ein Haus' : 'Noch keine Häuser',
bars: [bar('Roh verkauft', 5, '#f2c24f', false), bar('Als Bretter', 12, '#f2c24f', stage === 0), bar('Als Möbel', 24, '#f2c24f', stage === 1), bar('Im Haus', 32, '#f2c24f', stage === 2)],
};
}
}''', 1200, 420)

# Zeichenfläche
pos = {}
for y, line in ((0, [('Main', 'Schreinerei A: Immer Stühle', 0), ('MoebelWahl', 'Schreinerei B: Du stellst ein, was sie baut', 1), ('MoebelHolz', 'Schreinerei C: Das Holz entscheidet (Empfehlung)', 1)]),
                (1080, [('HausHof', 'Hausbau A: Wächst auf dem Hof (Empfehlung)', 1), ('HausTor', 'Hausbau B: Fertig aus dem Tor', 0), ('HausHammer', 'Hausbau C: Du hämmerst mit', 0)]),
                (2160, [('HausVerkauf', 'Fertiges Haus A: Immer verkaufen', 0), ('HausDorf', 'Fertiges Haus B: Immer stehen lassen', 0), ('HausWahl', 'Fertiges Haus C: Du entscheidest (Empfehlung)', 1)])):
    for i, (name, text, live) in enumerate(line):
        pos[name] = (i * 1040, y, W, H, text, live)
pos['Aussehen'] = (0, 3240, 1560, 456, 'Aussehen A, B oder C: links Schreinerei, rechts Fertighaus-Werk', 0)
pos['Rechner'] = (0, 4160, 1200, 420, 'Zum Rechnen: Was bringt es?', 1)
boards = {f'{n}.dc.html': {'x': x, 'y': y, 'w': w, 'h': h, 'title': t, **({'is_interactive': True} if live else {})}
          for n, (x, y, w, h, t, live) in pos.items()}


def title(y, text, w=3040):
    return {'x': 0, 'y': y, 'text': text, 'kind': 'title1', 'maxW': w}


def note(x, y, text, fill, w=440):
    return {'x': x, 'y': y, 'w': w, 'fill': fill, 'text': text}


notes = {
    't1': title(-300, '1. Was baut die Schreinerei?'),
    'n1': note(-520, 0, 'Ich würde C nehmen.\n\nJede Holzart hat dann ihren eigenen Zweck, und es braucht kein Menü.\n\nDie Preise sind dieselben wie bei A. C kostet nur drei Modelle mehr.\n\nBei den Baumarten hattest du eigene Produkte je Holz erst mal nicht genommen. Hier passt es wieder.', 'green'),
    't2': title(780, '2. Wie entsteht ein Haus?'),
    'n2': note(-520, 1080, 'Ich würde A nehmen.\n\nMan sieht im Vorbeigehen, wie weit es ist, und es läuft ohne dich.\n\nEin Haus braucht 60 Bretter und 4 Möbel. Beides steht von Anfang an auf der Tafel.', 'green'),
    't3': title(1860, '3. Was passiert mit dem fertigen Haus?'),
    'n3': note(-520, 2160, 'Ich würde C nehmen.\n\nGeld oder mehr Elfen: endlich eine echte Entscheidung. Ohne dich wird verkauft, es bleibt also nie etwas stehen.\n\nDamit wäre auch die offene Frage O12 beantwortet, wofür das Holz da ist.', 'green'),
    't4': title(2940, '4. Wie sehen die Gebäude aus?', 1560),
    'n4': note(-520, 3240, 'Ich würde A nehmen.\n\nEs geht nur um Form und Farbe. Der schöne Look kommt später im Design-Schritt.', 'green'),
    't5': title(3860, 'Was bringt es?', 1200),
    'n5': note(-520, 4160, 'Hier musst du nichts wählen.\n\nRegel: Schreinerei und Werk verdoppeln jeweils den Wert von dem, was hineingeht. So ist keine Holzart verschwendet.\n\nGerechnet mit Tanne und Zentrale auf Stufe 1, nicht gespielt.', 'green'),
    'plan': note(1280, 4160, 'So plane ich den Rest\n\nSchreinerei 3.000 €\nFertighaus-Werk 10.000 €\n\nDer Holz-LKW fährt beide von allein mit an, so wie heute das Sägewerk. Du kannst auch selbst liefern.\n\nOb ein LKW dafür reicht, messe ich beim Bauen.\n\nFörderstrecken kommen danach als eigene Aufgabe.', 'gray'),
    'recherche': note(1800, 4160, 'Was ich gefunden habe\n\nFarming Simulator 25: Spieler ärgern sich über Baustellen, die immer neues Material wollen, ohne die ganze Menge zu zeigen. Deshalb die Tafel.\n\nDort teilt sich die Leistung auch auf, wenn ein Betrieb mehrere Produkte zugleich macht, und Spieler finden das unklar. Deshalb baut unsere Schreinerei immer nur ein Stück zur Zeit.\n\nSatisfactory: Mit jeder Lieferung wächst eine Station sichtbar weiter. Das spricht für A bei Frage 2.\n\nDas sind einzelne Beiträge, keine Umfrage. Quellen: steamcommunity.com (Farming Simulator 25, zwei Themen), satisfactory.wiki.gg (Space Elevator)', 'blue', 520),
}
index = {'v': 3, 'createdOnFiles': {'v': 1, 'at': '2026-12-22T23:55:00Z'}, 'title': TITLE,
         'launch': {'view': 'canvas'}, 'pages': [], 'boards': boards, 'order': list(boards), 'notes': notes, 'designSystems': []}
json.dump(index, open(f'{OUT}/canvas.json', 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)

# Übersicht fürs Repo
cards = ''.join(f'<div class="board">\n<h2>{b["title"]}</h2>\n<iframe src="{f}" width="{b["w"]}" height="{b["h"]}" title="{b["title"]}"></iframe>\n<a href="{f}">In voller Größe öffnen</a>\n</div>\n' for f, b in boards.items())
FILL = {'green': '#dff1e1', 'blue': '#dbe9f8', 'gray': '#e6e4df'}
HEAD = {'n1': 'Frage 1', 'n2': 'Frage 2', 'n3': 'Frage 3', 'n4': 'Frage 4', 'n5': 'Rechner'}
texts = ''.join(f'<div class="note" style="background:{FILL[n["fill"]]}">' + (f'<b>{HEAD[k]}</b>\n' if k in HEAD else '') + n['text'] + '</div>\n' for k, n in notes.items() if 'fill' in n)
open(f'{OUT}/index.html', 'w', encoding='utf-8', newline='\n').write(f'''<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{TITLE}</title>
<style>
body{{margin:0;padding:32px;font-family:system-ui,"Segoe UI",sans-serif;background:#f4f1ea;color:#1d1d1d;line-height:1.5}}
h1{{margin:0 0 4px;font-size:28px}}
h2{{margin:0 0 8px;font-size:18px}}
p.lead{{margin:0 0 28px;max-width:70ch}}
.boards{{display:flex;flex-wrap:wrap;gap:28px}}
.board iframe{{display:block;border:1px solid #cfc9bd;border-radius:6px;background:#fff;zoom:.6}}
.board a{{font-size:14px;color:#1d5fa8}}
.notes{{display:flex;flex-wrap:wrap;gap:16px;margin-top:32px}}
.note{{max-width:60ch;padding:14px 16px;border-radius:6px;white-space:pre-line;font-size:15px}}
</style>
</head>
<body>
<h1>{TITLE}</h1>
<p class="lead">Entwürfe für P5-01. Noch nichts gewählt und nichts gebaut. Die Vorschauen sind verkleinert, über den Link darunter öffnet sich jede in voller Größe.</p>
<div class="boards">
{cards}</div>
<div class="notes">
{texts}</div>
</body>
</html>
''')
