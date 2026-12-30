"""Erzeugt die Entwurfsseiten für P5-03 samt canvas.json und index.html. Von Claude geschrieben.

Aufruf: python docs/entwuerfe/foerderstrecken/quelle/seiten.py docs/entwuerfe/foerderstrecken
"""
import json
import sys

OUT = sys.argv[1]
TITLE = 'Förderstrecken: Entwürfe'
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


ELVES = [('12 Elfen', 32), ('15 Elfen', 40), ('24 Elfen', 64)]
# Gemessen mit den Regeln des Spiels: nur Tanne, alle drei Gebäude, Sägewerk auf Stufe 3, 20 Minuten, vor Lohn, €/min.
TODAY = [790, 820, 820]


def money(values):
    """Umschalter für die Zahl der Elfen, dazu die Einnahmen heute und mit dieser Variante."""
    return """class Component extends DCLogic {
state = { at: 1 };
renderVals() {
const at = this.state.at;
const now = %s, then = %s;
const more = then[at] - now[at];
return {
now: 'rund ' + now[at] + ' €', then: 'rund ' + then[at] + ' €', more: (more < 10 ? 'nichts' : '+ ' + more + ' €'),
list: ['12 Elfen', '15 Elfen', '24 Elfen'].map((name, i) => ({ name, on: i === at, pick: () => this.setState({ at: i }) })),
};
}
}""" % (TODAY, values)


MONEY = '<div class="row"><span>Heute je Minute</span><b>{{now}}</b></div><div class="row"><span>Damit</span><b>{{then}}</b></div><div class="row"><span>Mehr</span><b>{{more}}</b></div>'


def text(t):
    return f'<span style="margin-left: 8px">{t}</span>'


# Frage 1: Was wird verbunden?
board('Main', 'Verbinden A: Nur Stämme', frame(img('was_a', 'Ein Band vom Polter zum Sägewerk'), MONEY,
      picks('list', 3) + text('Polter zum Sägewerk. Den Rest fährt der LKW.')), money([780, 930, 930]))
board('VerbindenKette', 'Verbinden B: Die ganze Kette (Empfehlung)', frame(img('was_b', 'Bänder vom Polter über Sägewerk und Schreinerei zum Fertighaus-Werk'), MONEY,
      picks('list', 3) + text('Drei Strecken, jede einzeln. Du fängst mit einer an.')), money([880, 970, 940]))
board('VerbindenZentrale', 'Verbinden C: Bis in die Zentrale', frame(img('was_c', 'Bänder durch die ganze Kette und weiter zur Zentrale'), MONEY,
      picks('list', 3) + text('Auch der Verkauf läuft übers Band. Der LKW steht fast nur noch.')), money([870, 970, 940]))

# Frage 2: Wie baut man eine Strecke?
board('BauKlick', 'Bauen A: Zwei Klicks (Empfehlung)', frame(
    maybe('p0', img('bau_klick_1', 'Das Polter leuchtet grün'), True) + maybe('p1', img('bau_klick_2', 'Ein grüner Umriss des Bands bis zum Sägewerk')) + maybe('p2', img('bau_klick_3', 'Das fertige Band')),
    rows([('Schritt', '{{step}}'), ('Preis', '{{price}}')]),
    picks('list', 3) + text('{{text}}')),
    '''class Component extends DCLogic {
state = { at: 0 };
renderVals() {
const at = this.state.at;
const texts = ['Du klickst an, wo es losgeht.', 'Du siehst Strecke und Preis. Bäumen weicht sie aus.', 'Zweiter Klick, sie läuft.'];
return {
p0: at === 0, p1: at === 1, p2: at === 2, step: (at + 1) + ' von 3', price: at === 0 ? '50 € je Meter' : '750 €', text: texts[at],
list: ['Start', 'Ziel', 'Fertig'].map((name, i) => ({ name, on: i === at, pick: () => this.setState({ at: i }) })),
};
}
}''')
board('BauStueck', 'Bauen B: Stück für Stück', frame(img('bau_stueck', 'Drei Stücke stehen, das vierte hängt grün in der Luft'),
      rows([('Je Stück', '4 Meter, 200 €'), ('Diese Strecke', '4 bis 5 Klicks'), ('Freiheit', 'am größten')]),
      '<span>Du setzt jedes Teil selbst und bestimmst jede Kurve. Dauert und braucht genaues Zielen.</span>'))
board('BauAuto', 'Bauen C: Nebeneinander bauen genügt', frame(img('bau_auto', 'Polter und Sägewerk stehen dicht beieinander, dazwischen ein kurzes Band'),
      rows([('Abstand', 'höchstens 20 m'), ('Preis', 'keiner'), ('Schon Gebautes', 'steht zu weit weg')]),
      '<span>Stehen zwei Gebäude nah genug, ist das Band einfach da. Versetzen kann man Gebäude bisher nicht.</span>'))

# Frage 3: Was macht der LKW danach?
board('LkwLuecken', 'LKW A: Er macht, was übrig ist (Empfehlung)', frame(img('lkw_a', 'Der LKW holt Holz aus einem abgelegenen Polter ohne Band und verkauft'),
      rows([('Eine Strecke reicht', 'ja'), ('Mit 15 Elfen', 'rund 970 €'), ('Verkauft', 'ja')]),
      '<span>Wo ein Band liegt, lässt er die Finger davon. Er holt Holz ohne Band, liefert, wo eins fehlt, und verkauft den Rest.</span>'))
board('LkwVerkauf', 'LKW B: Er verkauft nur noch', frame(img('lkw_b', 'Der LKW fährt nur zwischen Sägewerk, Schreinerei und Zentrale'),
      rows([('Eine Strecke reicht', 'nein'), ('Mit 15 Elfen', 'rund 970 €'), ('Verkauft', 'ja')]),
      '<span>Ab der ersten Strecke fährt er nur noch Ware zur Zentrale. Fehlt irgendwo ein Band, steht die Kette, bis du es baust.</span>'))
board('LkwWieHeute', 'LKW C: Er fährt weiter wie heute', frame(img('lkw_c', 'Der LKW fährt die ganze Runde neben den Bändern her'),
      rows([('Nur Stamm-Band', 'rund 550 €'), ('Alle Strecken', 'rund 860 €'), ('Heute, ohne Band', 'rund 820 €')]),
      '<span>Nichts zu ändern, aber er steht dann mit Stämmen vor dem vollen Sägewerk. Mit einem Band verdienst du weniger als ohne.</span>'))

# Frage 4: Aussehen
LOOKS = [('a', 'A: Hochband', 'Gelbe Stützen wie am Kran. Du gehst drunter durch, nur an den Enden kommt es herunter.'),
         ('b', 'B: Rollenbahn am Boden', 'Wie am Sägewerk. Versperrt aber LKW und Elfen den Weg, du steigst über eine Treppe.'),
         ('c', 'C: Seilbahn (Empfehlung)', 'Das Holz hängt an Haken über dir. Unten bleibt alles frei, und du siehst immer, was kommt.')]
cards = ''.join(
    f'<div style="display: flex; flex-direction: column; background: #ffffff; border-radius: 12px; overflow: hidden"><img src="bilder/aussehen_{c}.jpg" alt="{t}" style="display: block; width: 100%; height: 304px; object-fit: cover">'
    f'<div style="padding: 14px 18px 18px"><div style="font-size: 22px; font-weight: 700">{t}</div><div style="margin-top: 4px; font-size: 17px; line-height: 1.4">{d}</div></div></div>' for c, t, d in LOOKS)
board('Aussehen', 'Aussehen: Drei Arten von Strecken', f'<div style="width: 1680px; height: 500px; box-sizing: border-box; padding: 32px; background: #e3e8ea; display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 24px; align-items: start">{cards}</div>', w=1680, h=500)

# Frage 5: Die Säge
board('Saege', 'Säge: Damit sich die Strecken lohnen', '''<div style="width: 1200px; height: 420px; box-sizing: border-box; padding: 36px 40px; background: #1f3a2e; color: #f4f1ea; display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 56px">
<div style="display: flex; flex-direction: column; gap: 24px; font-size: 18px">
<div style="display: flex; flex-direction: column; gap: 10px"><span>Elfen im Wald</span><div style="display: flex; flex-wrap: wrap; gap: 10px">''' + picks('elves', 4) + '''</div></div>
<div style="display: flex; flex-direction: column; gap: 10px"><span>Sägewerk</span><div style="display: flex; flex-wrap: wrap; gap: 10px">''' + picks('saws', 3) + '''</div></div>
<div><div style="font-size: 20px; font-weight: 700">{{title}}</div><div style="margin-top: 6px; line-height: 1.45">{{text}}</div></div>
</div>
<div style="display: flex; flex-direction: column; gap: 18px; font-size: 18px"><div style="font-weight: 700; font-size: 20px">Einnahmen je Minute, vor Lohn</div>
<sc-for list="{{bars}}" as="b" hint-placeholder-count="3"><div><div class="row"><span>{{b.name}}</span><b>rund {{b.value}} €</b></div><div style="height: 18px; margin-top: 6px; border-radius: 9px; background: #35513f"><div style="width: {{b.width}}%; height: 18px; border-radius: 9px; background: {{b.color}}"></div></div></div></sc-for>
<div>{{hint}}</div>
</div>
</div>''', '''class Component extends DCLogic {
state = { at: 2, saw: 1 };
renderVals() {
const { at, saw } = this.state;
// Gemessen, nicht gespielt. Zeilen: ohne Strecken, nur Stamm-Band, ganze Kette. Spalten: 32, 40, 64, 80 Stämme je Minute.
const slow = [[790, 820, 820, 820], [780, 930, 930, 930], [880, 970, 940, 940]];
const fast = [[790, 850, 830, 830], [780, 930, 1160, 1220], [890, 940, 1250, 1410]];
const values = saw === 0 ? slow : fast;
const saws = [
['A: Bleibt', 'A: Die Säge bleibt, wie sie ist', 'Sie schafft 40 Stämme in der Minute, also etwa 15 Elfen. Mehr Elfen bringen dann nichts, auch nicht mit Strecken.'],
['B: Stufe 4 (Empfehlung)', 'B: Eine Ausbaustufe mehr', 'Stufe 4 sägt doppelt so schnell. Mein Vorschlag: 6.000 € und 30 Birkenstämme.'],
['C: Zweites Sägewerk', 'C: Ein zweites Sägewerk', 'Sägt zusammen genauso viel wie B. Braucht Platz und eine weitere Strecke, und der LKW muss zwei Sägewerke kennen. Nicht eigens gemessen.'],
];
const bar = (name, value, color) => ({ name, value, color, width: Math.round(value / 1450 * 100) });
return {
elves: ['12', '15', '24', '24 + Harvester'].map((name, i) => ({ name, on: i === at, pick: () => this.setState({ at: i }) })),
saws: saws.map(([name], i) => ({ name, on: i === saw, pick: () => this.setState({ saw: i }) })),
title: saws[saw][1], text: saws[saw][2],
bars: [bar('Nur LKW, wie heute', values[0][at], '#8aa394'), bar('Eine Strecke zum Sägewerk', values[1][at], '#f2c24f'), bar('Die ganze Kette', values[2][at], '#f2c24f')],
hint: 'Etwa ' + [32, 40, 64, 80][at] + ' Stämme je Minute.',
};
}
}''', 1200, 420)

# Zeichenfläche
pos = {}
for y, line in ((0, [('Main', 'Verbinden A: Nur Stämme', 1), ('VerbindenKette', 'Verbinden B: Die ganze Kette (Empfehlung)', 1), ('VerbindenZentrale', 'Verbinden C: Bis in die Zentrale', 1)]),
                (1080, [('BauKlick', 'Bauen A: Zwei Klicks (Empfehlung)', 1), ('BauStueck', 'Bauen B: Stück für Stück', 0), ('BauAuto', 'Bauen C: Nebeneinander bauen genügt', 0)]),
                (2160, [('LkwLuecken', 'LKW A: Er macht, was übrig ist (Empfehlung)', 0), ('LkwVerkauf', 'LKW B: Er verkauft nur noch', 0), ('LkwWieHeute', 'LKW C: Er fährt weiter wie heute', 0)])):
    for i, (name, text_, live) in enumerate(line):
        pos[name] = (i * 1040, y, W, H, text_, live)
pos['Aussehen'] = (0, 3240, 1680, 500, 'Aussehen A, B oder C', 0)
pos['Saege'] = (0, 4160, 1200, 420, 'Säge A, B oder C: Was bringt es?', 1)
boards = {f'{n}.dc.html': {'x': x, 'y': y, 'w': w, 'h': h, 'title': t, **({'is_interactive': True} if live else {})}
          for n, (x, y, w, h, t, live) in pos.items()}


def title(y, text, w=3040):
    return {'x': 0, 'y': y, 'text': text, 'kind': 'title1', 'maxW': w}


def note(x, y, text, fill, w=440):
    return {'x': x, 'y': y, 'w': w, 'fill': fill, 'text': text}


notes = {
    't1': title(-300, '1. Was wird verbunden?'),
    'n1': note(-520, 0, 'Ich würde B nehmen.\n\nDas meiste bringt schon die erste Strecke vom Polter zum Sägewerk. Mit B kannst du danach weiterbauen, wenn mehr Elfen da sind.\n\nC bringt gemessen nichts extra, weil der LKW mit dem Verkauf allein locker hinterherkommt.', 'green'),
    't2': title(780, '2. Wie baust du eine Strecke?'),
    'n2': note(-520, 1080, 'Ich würde A nehmen.\n\nZwei Klicks, der Preis steht vorher da, und um Bäume und Gebäude geht die Strecke von selbst herum.\n\n750 € gilt für die 15 Meter auf dem Bild.', 'green'),
    't3': title(1860, '3. Was macht der LKW danach?'),
    'n3': note(-520, 2160, 'Ich würde A nehmen.\n\nSo hilft schon eine einzige Strecke, und der LKW bleibt nützlich.\n\nC habe ich gemessen: Mit nur einem Band fällst du von rund 820 auf 550 € in der Minute.', 'green'),
    't4': title(2940, '4. Wie sieht eine Strecke aus?', 1680),
    'n4': note(-520, 3240, 'Ich würde C nehmen.\n\nSo eine Seilbahn gibt es im echten Forst auch. Am Boden stehen nur die Masten, LKW und Elfen fahren und gehen einfach drunter durch.\n\nAuf den anderen Bildern siehst du A, das ist noch keine Entscheidung. Helles Licht nur, damit man mehr erkennt.', 'green'),
    't5': title(3860, '5. Und die Säge?', 1200),
    'n5': note(-520, 4160, 'Ich würde B nehmen.\n\nBeim Messen kam heraus: Nach dem LKW ist sofort die Säge die Grenze, bei 40 Stämmen in der Minute. Ohne schnellere Säge bringen die Strecken mit 24 Elfen nur rund 120 € mehr, mit ihr rund 420 €.\n\nGerechnet nur mit Tanne und ohne Bäume im Weg, nicht gespielt.', 'green'),
    'plan': note(1280, 4160, 'So plane ich den Rest\n\n50 € je Meter, eine Strecke kostet meist 750 bis 1.500 €.\n\nIm Laden steht sie in der Reihe Produktion, sobald ein Sägewerk da ist.\n\nAbreißen gibt das Geld zurück, damit man sich nicht verbaut.\n\nEine Strecke braucht keinen Strom und keinen Elf.', 'gray'),
    'recherche': note(1800, 4160, 'Was ich gefunden habe\n\nSatisfactory: Ein Spieler findet es mühsam, dass man bei jedem Band Anfang und Ende ganz genau treffen muss. Deshalb wählst du bei A Gebäude und keine Anschlüsse.\n\nEchte Sägewerke bewegen Stämme und Bretter auf Ketten- und Rollenbahnen. Wer darüber muss, braucht eine Treppe. Das ist der Haken an der Rollenbahn am Boden.\n\nDas sind einzelne Fundstellen, keine Umfrage. Quellen: steamcommunity.com (Satisfactory, Diskussionen), osha.gov (Sawmills, Conveyor Images)', 'blue', 520),
}
index = {'v': 3, 'createdOnFiles': {'v': 1, 'at': '2026-12-30T22:00:00Z'}, 'title': TITLE,
         'launch': {'view': 'canvas'}, 'pages': [], 'boards': boards, 'order': list(boards), 'notes': notes, 'designSystems': []}
json.dump(index, open(f'{OUT}/canvas.json', 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)

# Übersicht fürs Repo: je Frage erst meine Empfehlung, dann die Varianten nebeneinander.
FILL = {'green': '#dff1e1', 'blue': '#dbe9f8', 'gray': '#e6e4df'}


def shown(f):
    b = boards[f + '.dc.html']
    return (f'<div class="board">\n<h3>{b["title"]}</h3>\n<iframe src="{f}.dc.html" width="{b["w"]}" height="{b["h"]}" title="{b["title"]}" scrolling="no"></iframe>\n'
            f'<a href="{f}.dc.html">In voller Größe öffnen</a>\n</div>\n')


def box(key):
    return f'<div class="note" style="background:{FILL[notes[key]["fill"]]}">{notes[key]["text"]}</div>\n'


groups = [('t1', 'n1', ['Main', 'VerbindenKette', 'VerbindenZentrale']), ('t2', 'n2', ['BauKlick', 'BauStueck', 'BauAuto']),
          ('t3', 'n3', ['LkwLuecken', 'LkwVerkauf', 'LkwWieHeute']), ('t4', 'n4', ['Aussehen']), ('t5', 'n5', ['Saege'])]
sections = ''.join(f'<section>\n<h2>{notes[t]["text"]}</h2>\n{box(n)}<div class="boards">\n{"".join(shown(f) for f in files)}</div>\n</section>\n' for t, n, files in groups)
open(f'{OUT}/index.html', 'w', encoding='utf-8', newline='\n').write(f'''<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{TITLE}</title>
<style>
body{{margin:0;padding:32px;font-family:system-ui,"Segoe UI",sans-serif;background:#f4f1ea;color:#1d1d1d;line-height:1.5}}
h1{{margin:0 0 4px;font-size:28px}}
h2{{margin:0 0 12px;font-size:24px}}
h3{{margin:0 0 8px;font-size:17px}}
p.lead{{margin:0;max-width:70ch}}
section{{margin-top:44px}}
.boards{{display:flex;flex-wrap:wrap;gap:28px;margin-top:20px}}
.board iframe{{display:block;border:1px solid #cfc9bd;border-radius:6px;background:#fff;zoom:.6}}
.board a{{font-size:14px;color:#1d5fa8}}
.notes{{display:flex;flex-wrap:wrap;gap:16px;margin-top:44px}}
.note{{max-width:70ch;padding:14px 16px;border-radius:6px;white-space:pre-line;font-size:15px}}
</style>
</head>
<body>
<h1>{TITLE}</h1>
<p class="lead">Entwürfe für P5-03. Gewählt am 30.12.2026: Verbinden B, Bauen A, LKW A, Aussehen C, Säge B. Die Vorschauen sind verkleinert, über den Link darunter öffnet sich jede in voller Größe.</p>
{sections}<div class="notes">
{box('plan')}{box('recherche')}</div>
</body>
</html>
''')
