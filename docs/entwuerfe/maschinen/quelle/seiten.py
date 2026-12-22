"""Erzeugt die Entwurfsseiten für P5-02 samt canvas.json und index.html. Von Claude geschrieben.

Aufruf: python docs/entwuerfe/maschinen/quelle/seiten.py docs/entwuerfe/maschinen
"""
import json
import sys

OUT = sys.argv[1]
CSS = '''body{margin:0;font-family:system-ui,"Segoe UI",sans-serif;color:#1d1d1d}
.b{min-height:44px;padding:0 16px;border:0;border-radius:8px;background:#f4f1ea;color:#1d1d1d;font:600 16px system-ui,"Segoe UI",sans-serif;cursor:pointer}
.b[aria-pressed="true"]{background:#f2c24f}
.b:focus-visible{outline:3px solid #7db8ff;outline-offset:2px}
.row{display:flex;justify-content:space-between;gap:16px}
.key{display:inline-block;min-width:26px;padding:2px 6px;box-sizing:border-box;border-radius:6px;background:#f4f1ea;color:#1d1d1d;text-align:center;font-weight:700}'''
PIC = 'position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover'
BOX = ('position: absolute; right: 16px; top: 16px; width: 300px; box-sizing: border-box; padding: 14px 16px; border-radius: 10px; '
       'background: rgba(29,29,29,0.9); color: #f4f1ea; font-size: 16px; display: flex; flex-direction: column; gap: 8px')
BAR = ('position: absolute; left: 0; right: 0; bottom: 0; box-sizing: border-box; min-height: 76px; padding: 14px 20px; '
       'background: rgba(29,29,29,0.9); color: #f4f1ea; font-size: 18px; line-height: 1.4; display: flex; align-items: center; gap: 12px')
PLAIN = 'class Component extends DCLogic {\nrenderVals() { return {}; }\n}'


def board(name, title, body, script=PLAIN, w=960, h=540):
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


def frame(inner, w=960, h=540, bg='#f0c8a8'):
    return f'<div style="position: relative; width: {w}px; height: {h}px; overflow: hidden; background: {bg}">\n{inner}\n</div>'


def img(name, alt):
    return f'<img src="bilder/{name}.jpg" alt="{alt}" style="{PIC}">'


def rows(pairs):
    return ''.join(f'<div class="row"><span>{a}</span><b>{b}</b></div>' for a, b in pairs)


# Frage 1: Wer fährt?
board('Main', 'Wer fährt A: Nur du', frame(
    img('faellen_2', 'Blick aus der Kabine: Der Kran greift eine Tanne')
    + f'<div style="{BOX}">' + rows([('Harvester', '15 Bäume / min'), ('Ohne dich', 'steht er'), ('Lohn', 'keiner')]) + '</div>'
    + f'<div style="{BAR}"><span class="key">E</span><span>Einsteigen und selbst fällen, wie beim Rückewagen.</span></div>'))
board('FahrerElf', 'Wer fährt B: Nur Elfen', frame(
    img('elf_harvester', 'Ein Elf fährt den Harvester im Revier mit der roten Fahne')
    + f'<div style="{BOX}">' + rows([('Harvester', '8 Bäume / min'), ('Ohne dich', 'läuft er'), ('Lohn', '10 € / min')]) + '</div>'
    + f'<div style="{BAR}"><span>Du steckst nur die Fahne. Ein Elf fällt alles im Kreis.</span></div>'))
board('FahrerBeide', 'Wer fährt C: Erst du, dann ein Elf (Empfehlung)', frame(
    '<sc-if value="{{me}}" hint-placeholder-val="{{ true }}">' + img('faellen_2', 'Blick aus der Kabine: Du fällst selbst') + '</sc-if>'
    '<sc-if value="{{elf}}" hint-placeholder-val="{{ false }}">' + img('elf_harvester', 'Ein Elf fährt den Harvester im Revier') + '</sc-if>'
    + f'<div style="{BOX}"><div class="row"><span>Harvester</span><b>{{{{speed}}}}</b></div><div class="row"><span>Ohne dich</span><b>{{{{alone}}}}</b></div><div class="row"><span>Lohn</span><b>{{{{wage}}}}</b></div></div>'
    + f'<div style="{BAR}"><button class="b" aria-pressed="{{{{me}}}}" onClick="{{{{pickMe}}}}">Du fährst</button><button class="b" aria-pressed="{{{{elf}}}}" onClick="{{{{pickElf}}}}">Elf fährt</button><span style="margin-left: 8px">{{{{text}}}}</span></div>'),
    '''class Component extends DCLogic {
state = { elf: false };
renderVals() {
const elf = this.state.elf;
return {
me: !elf, elf,
speed: elf ? '8 Bäume / min' : '15 Bäume / min', alone: elf ? 'läuft er' : 'steht er', wage: elf ? '10 € / min' : 'keiner',
text: elf ? 'Halb so schnell wie du, dafür von allein.' : 'Kaufen, einsteigen, loslegen.',
pickMe: () => this.setState({ elf: false }), pickElf: () => this.setState({ elf: true }),
};
}
}''')

# Frage 2: Wofür der Skidder?
board('SkidderBuendel', 'Skidder A: Bündel ziehen (Empfehlung)', frame(
    img('stamm_buendel', 'Der Skidder zieht ein Bündel Stämme zum Polter')
    + f'<div style="{BOX}"><div style="font-weight: 700">Stämme pro Minute</div>'
      '<sc-for list="{{bars}}" as="b" hint-placeholder-count="2"><div><div class="row"><span>{{b.name}}</span><b>{{b.value}}</b></div><div style="height: 12px; margin-top: 4px; border-radius: 6px; background: #4a4a4a"><div style="width: {{b.width}}%; height: 12px; border-radius: 6px; background: {{b.color}}"></div></div></div></sc-for></div>'
    + f'<div style="{BAR}"><span>Weg zum Polter</span><sc-for list="{{{{ways}}}}" as="w" hint-placeholder-count="3"><button class="b" aria-pressed="{{{{w.on}}}}" onClick="{{{{w.pick}}}}">{{{{w.name}}}}</button></sc-for><span style="margin-left: 8px">{{{{text}}}}</span></div>'),
    '''class Component extends DCLogic {
state = { way: 20 };
renderVals() {
const way = this.state.way;
// Skidder: 20 Stämme, 2 s greifen, 1 s ablegen, leer 10 m/s, beladen 7 m/s.
const skidder = Math.round(1200 / (3 + way / 10 + way / 7));
// Rückewagen: 60 Stämme zu je 0,5 s, 2 s abladen, 15 m/s.
const forwarder = Math.round(3600 / (32 + 2 * way / 15));
const bar = (name, value, color) => ({ name, value, color, width: Math.round(value / 1.6) });
return {
bars: [bar('Skidder', skidder, '#f2c24f'), bar('Rückewagen', forwarder, '#7fc490')],
text: way < 40 ? 'Nah gewinnt der Skidder.' : way > 40 ? 'Weit gewinnt der Rückewagen.' : 'Hier sind beide gleich gut.',
ways: [20, 40, 80].map((m) => ({ name: m + ' m', on: m === way, pick: () => this.setState({ way: m }) })),
};
}
}''')
board('SkidderBaeume', 'Skidder B: Ganze Bäume ziehen', frame(
    img('ganze_baeume', 'Der Skidder zieht drei ganze Bäume mit Krone')
    + f'<div style="{BOX}">' + rows([('Pro Fahrt', '3 ganze Bäume'), ('Danach', 'entasten und sägen'), ('Neu nötig', 'Platz zum Entasten')]) + '</div>'
    + f'<div style="{BAR}"><span>Sieht am besten aus, braucht aber einen Arbeitsschritt mehr. Der Harvester passt nicht dazu.</span></div>'))
board('SkidderKeiner', 'Skidder C: Weglassen', frame(
    img('elf_rueckewagen', 'Ein Elf fährt den Rückewagen')
    + f'<div style="{BOX}">' + rows([('Pro Fahrt', '60 Stämme'), ('Neues Fahrzeug', 'keins'), ('Fährt', 'ein Elf')]) + '</div>'
    + f'<div style="{BAR}"><span>Ein Elf fährt den Rückewagen hinter dem Harvester her. Am schnellsten gebaut.</span></div>'))

# Frage 3: Wie fällt der Harvester?
STEPS = [('Greifen', 0.4), ('Sägen', 0.4), ('Kippen', 0.6), ('Entasten', 0.75), ('Ablegen', 0.0)]
pics = ''.join(f'<sc-if value="{{{{p{i}}}}}" hint-placeholder-val="{{{{ {"true" if i == 1 else "false"} }}}}">' + img(f'faellen_{i}', STEPS[i - 1][0]) + '</sc-if>'
               for i in range(1, 6))
board('Faellen', 'Wie der Harvester fällt', frame(
    f'<div style="position: absolute; left: 0; top: 0; width: 1200px; height: 675px">{pics}</div>'
    '<div style="position: absolute; left: 20px; right: 20px; top: 20px; display: flex; gap: 8px"><sc-for list="{{steps}}" as="s" hint-placeholder-count="5"><button class="b" aria-pressed="{{s.on}}" onClick="{{s.pick}}" style="flex: 1 1 0">{{s.name}}</button></sc-for></div>'
    '<div style="position: absolute; left: 0; right: 0; top: 675px; height: 185px; box-sizing: border-box; padding: 20px; background: #1d1d1d; color: #f4f1ea; display: flex; flex-direction: column; gap: 14px">'
    '<div style="display: flex; gap: 12px; align-items: center"><sc-for list="{{ways}}" as="w" hint-placeholder-count="3"><button class="b" aria-pressed="{{w.on}}" onClick="{{w.pick}}">{{w.name}}</button></sc-for><button class="b" onClick="{{play}}" style="margin-left: auto; background: #7fc490">Im echten Tempo abspielen</button></div>'
    '<div style="font-size: 20px; font-weight: 700">{{what}}</div><div style="font-size: 17px">{{feel}}</div></div>', 1200, 860, '#1d1d1d'),
    '''class Component extends DCLogic {
state = { step: 0, way: 0 };
componentWillUnmount() { clearTimeout(this.timer); }
go(step) {
const seconds = [[0.4, 0.4, 0.6, 0.75], [1.5, 1, 1.5, 2], [0.4, 0.4, 0.6, 0.75]][this.state.way];
this.setState({ step });
if (step < 4) this.timer = setTimeout(() => this.go(step + 1), seconds[step] * 1000);
}
renderVals() {
const { step, way } = this.state;
const names = ['Greifen', 'Sägen', 'Kippen', 'Entasten', 'Ablegen'];
const ways = ['A: Ein Klick (Empfehlung)', 'B: Arm selbst steuern', 'C: Ganz von selbst'];
const what = ['Baum ansehen, klicken, fertig. 2,2 Sekunden je Tanne.', 'Maus bewegt den Arm, Klick greift, Klick sägt. Rund 6 Sekunden je Tanne.', 'Du fährst nur. Im Stand holt er sich jeden Baum bis 10 m, wie der Kran.'];
const feel = ['Du wählst jeden Baum selbst, die Maschine macht die Arbeit.', 'Fühlt sich am echtesten an, wird bei Hunderten Bäumen aber zäh.', 'Bequem, aber du schaust vor allem zu. Das macht später schon der Elf.'];
const stop = () => clearTimeout(this.timer);
return {
p1: step === 0, p2: step === 1, p3: step === 2, p4: step === 3, p5: step === 4,
steps: names.map((name, i) => ({ name, on: i === step, pick: () => { stop(); this.setState({ step: i }); } })),
ways: ways.map((name, i) => ({ name, on: i === way, pick: () => { stop(); this.setState({ way: i, step: 0 }); } })),
what: what[way], feel: feel[way],
play: () => { stop(); this.go(0); },
};
}
}''', 1200, 860)

# Frage 4: Aussehen
tiles = ''.join(
    f'<div style="display: flex; flex-direction: column; background: #ffffff; border-radius: 12px; overflow: hidden"><img src="bilder/{n}.jpg" alt="{t}" style="display: block; width: 100%; height: 312px; object-fit: cover"><div style="padding: 14px 18px 18px"><div style="font-size: 22px; font-weight: 700">{t}</div><div style="margin-top: 4px; font-size: 17px; line-height: 1.4">{d}</div></div></div>'
    for n, t, d in [('harvester_a', 'A: Radharvester (Empfehlung)', 'Der Klassiker. Passt zum Rückewagen.'),
                    ('harvester_b', 'B: Raupenharvester', 'Wuchtig, wie ein Bagger. Wirkt langsam.'),
                    ('harvester_c', 'C: Kompakter Harvester', 'Klein und wendig, weniger beeindruckend.'),
                    ])
small = ''.join(
    f'<div style="display: flex; align-items: center; gap: 18px; background: #ffffff; border-radius: 12px; overflow: hidden"><img src="bilder/{n}.jpg" alt="{t}" style="display: block; width: 330px; height: 205px; object-fit: cover"><div style="padding: 12px 16px 12px 0"><div style="font-size: 20px; font-weight: 700">{t}</div><div style="margin-top: 4px; font-size: 17px; line-height: 1.4">{d}</div></div></div>'
    for n, t, d in [('skidder', 'Skidder dazu', 'Große Räder, Schild vorn, Greifer hinten. Die Farbe folgt dem Harvester.'),
                    ('rueckewagen', 'Rückewagen, gibt es schon', 'Trägt das Holz, der Skidder zieht es.')])
board('Aussehen', 'Aussehen: drei Harvester', f'<div style="width: 1560px; height: 700px; box-sizing: border-box; padding: 32px; background: #e3e8ea; display: flex; flex-direction: column; gap: 24px"><div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 24px">{tiles}</div><div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 24px">{small}</div></div>', w=1560, h=700)

# Rechner: Wie lange reicht der Wald?
board('Wald', 'Wie lange reicht der Wald?', '''<div style="width: 1200px; height: 480px; box-sizing: border-box; padding: 36px 40px; background: #1f3a2e; color: #f4f1ea; display: flex; flex-direction: column; gap: 26px">
<div style="display: flex; flex-direction: column; gap: 14px; font-size: 18px">
<div style="display: flex; align-items: center; gap: 10px"><span style="width: 150px">Elfen im Wald</span><sc-for list="{{elves}}" as="e" hint-placeholder-count="4"><button class="b" aria-pressed="{{e.on}}" onClick="{{e.pick}}">{{e.name}}</button></sc-for></div>
<div style="display: flex; align-items: center; gap: 10px"><span style="width: 150px">Harvester</span><sc-for list="{{drivers}}" as="d" hint-placeholder-count="3"><button class="b" aria-pressed="{{d.on}}" onClick="{{d.pick}}">{{d.name}}</button></sc-for></div>
<div style="display: flex; align-items: center; gap: 10px"><span style="width: 150px">Sägewerke</span><sc-for list="{{mills}}" as="m" hint-placeholder-count="2"><button class="b" aria-pressed="{{m.on}}" onClick="{{m.pick}}">{{m.name}}</button></sc-for><span style="margin-left: 8px">auf Stufe 3</span></div>
</div>
<div style="display: flex; align-items: flex-end; gap: 56px"><div><div style="font-size: 18px">Der volle Wald reicht</div><div style="font-size: 72px; font-weight: 800; line-height: 1.1">{{time}}</div></div><div style="padding-bottom: 10px"><div style="font-size: 18px">Bäume pro Minute</div><div style="font-size: 40px; font-weight: 700; line-height: 1.2">{{rate}}</div></div></div>
<div style="display: grid; grid-template-columns: repeat(50, minmax(0, 1fr)); gap: 4px"><sc-for list="{{trees}}" as="t" hint-placeholder-count="0"><div style="height: 18px; background: {{t.c}}; clip-path: polygon(50% 0, 100% 100%, 0 100%)"></div></sc-for></div>
<div style="display: flex; justify-content: space-between; gap: 24px; font-size: 18px"><span>So viel steht nach einer Stunde noch: <b>{{left}}</b></span><span>Sägewerk: <b>{{mill}}</b></span></div>
</div>''', '''class Component extends DCLogic {
state = { elves: 12, driver: 1, mills: 1 };
renderVals() {
const { elves, driver, mills } = this.state;
// Rund 2.000 Bäume mit 8.100 Stämmen. Elfen: Messung aus docs/specs/grosser-wald.md, zwölf brauchen rund vier Stunden.
const rate = elves * 8 / 12 + [0, 8, 15][driver];
const minutes = rate > 0 ? 2000 / rate : 0;
const quarters = Math.round(minutes / 15);
const hours = Math.floor(quarters / 4), rest = (quarters % 4) * 15;
const left = Math.max(0, 1 - 60 * rate / 2000);
const load = rate * 8100 / 2000 / (40 * mills);
const pick = (key, list) => list.map(([name, value]) => ({ name, on: this.state[key] === value, pick: () => this.setState({ [key]: value }) }));
return {
elves: pick('elves', [['0', 0], ['4', 4], ['8', 8], ['12', 12]]),
drivers: pick('driver', [['Keiner', 0], ['Elf fährt', 1], ['Du fährst', 2]]),
mills: pick('mills', [['1', 1], ['2', 2]]),
rate: String(Math.round(rate)),
time: rate > 0 ? 'rund ' + hours + (rest ? ':' + rest : '') + ' Std.' : 'für immer',
left: Math.round(left * 100) + ' %',
mill: rate === 0 ? 'steht' : load > 1.05 ? 'kommt nicht nach' : 'schafft alles',
trees: Array.from({ length: 100 }, (_, i) => ({ c: i < Math.round(left * 100) ? '#7fc490' : '#35513f' })),
};
}
}''', 1200, 480)

# Zeichenfläche
W, G = 960, 80
pos = {
    'Main': (0, 0, W, 540, 'Wer fährt A: Nur du', False),
    'FahrerElf': (1040, 0, W, 540, 'Wer fährt B: Nur Elfen', False),
    'FahrerBeide': (2080, 0, W, 540, 'Wer fährt C: Erst du, dann ein Elf (Empfehlung)', True),
    'SkidderBuendel': (0, 1000, W, 540, 'Skidder A: Bündel ziehen (Empfehlung)', True),
    'SkidderBaeume': (1040, 1000, W, 540, 'Skidder B: Ganze Bäume ziehen', False),
    'SkidderKeiner': (2080, 1000, W, 540, 'Skidder C: Weglassen', False),
    'Faellen': (0, 2000, 1200, 860, 'Fällen A, B oder C: oben die Schritte, unten die Varianten', True),
    'Aussehen': (1280, 2000, 1560, 700, 'Aussehen: Harvester A, B oder C', False),
    'Wald': (0, 3320, 1200, 480, 'Zum Rechnen: Wie lange reicht der Wald?', True),
}
boards = {}
for name, (x, y, w, h, title, live) in pos.items():
    boards[f'{name}.dc.html'] = {'x': x, 'y': y, 'w': w, 'h': h, 'title': title, **({'is_interactive': True} if live else {})}


def title(x, y, text, w):
    return {'x': x, 'y': y, 'text': text, 'kind': 'title1', 'maxW': w}


def note(x, y, text, fill, w=440):
    return {'x': x, 'y': y, 'w': w, 'fill': fill, 'text': text}


notes = {
    't1': title(0, -300, '1. Wer fährt die Maschinen?', 3040),
    'n1': note(-520, 0, 'Ich würde C nehmen.\n\nDu fährst zuerst selbst. Später setzt du einen eingestellten Elf ans Steuer, und er fällt im Revier mit der Fahne. So bleibt es aktiv, bis du automatisieren willst.\n\nSelbst fahren ist etwa doppelt so schnell, lohnt sich also weiter.', 'green'),
    't2': title(0, 700, '2. Wofür ist der Skidder da?', 3040),
    'n2': note(-520, 1000, 'Ich würde A nehmen.\n\nDer Harvester legt Bündel ab, der Skidder greift eins auf einmal und zieht es ins Polter.\n\nDer Rückewagen bleibt wichtig: für weite Wege, einzelne Stämme, Bretter und den Verkauf.\n\nElfen müssten dann weniger tragen und könnten mehr fällen.', 'green'),
    'r2': note(-1040, 1000, 'So ist es in echt: Der Harvester arbeitet mit dem Rückewagen zusammen. Der Skidder zieht sonst ganze Bäume zu einem Platz, wo sie entastet werden.\n\nA ist also eine Vereinfachung, B wäre das Original, C das echte Paar.\n\nQuelle: extension.unh.edu, Timber Harvesting Systems', 'blue'),
    't3': title(0, 1700, '3. Wie fällt der Harvester?', 1200),
    'n3': note(-520, 2000, 'Ich würde A nehmen.\n\nWichtig: Mit der Kettensäge fällst du eine Tanne schon in 1 Sekunde. Der Harvester muss sich deshalb anders lohnen: kein Laufen, 10 m Reichweite, fertige Bündel, und eine Eiche dauert rund 3 statt 8 Sekunden.', 'green'),
    't4': title(1280, 1700, '4. Wie sieht er aus?', 1560),
    'n4': note(2920, 2000, 'Ich würde A nehmen.\n\nEs geht nur um die Form. Die Bilder sind grobe Klötze wie jetzt im Spiel, der schöne Look kommt im Design-Schritt.', 'green'),
    't5': title(0, 3020, 'Wie schnell ist der Wald leer?', 1200),
    'n5': note(-520, 3320, 'Hier musst du nichts wählen, nur sagen, ob dir das Tempo passt.\n\nMein Vorschlag: nur ein Harvester. Mit zwölf Elfen und einem Elf am Steuer reicht der volle Wald noch rund zwei Stunden, vorher rund vier.\n\nEin Sägewerk kommt dann nicht mehr nach. Ein zweites ist das nächste Ziel.', 'green'),
    'zahlen': note(1280, 3320, 'Preise (Vorschlag)\nSkidder 5.000 €\nHarvester 12.000 €\nZum Vergleich: Rückewagen 2.500 €, Holz-LKW 3.500 €\n\nAlle Zahlen für die neuen Maschinen sind gerechnet, nicht gespielt.', 'gray'),
    'recherche': note(1800, 3320, 'Was ich gefunden habe\n\nFarming Simulator macht es wie C bei Frage 1: selbst fahren und mit einer Taste an einen Helfer übergeben. Beschwert wird sich, wenn Helfer Hindernissen nicht ausweichen. Unser LKW kann das schon.\n\nZu Harvestern selbst habe ich kaum brauchbare Spielermeinungen gefunden. Dass B bei Frage 3 zäh wird, ist meine Einschätzung.\n\nQuellen: farming-simulator.com (Introduction To AI Helper), steamcommunity.com (Farming Simulator 22 und 25)', 'blue', 520),
}
index = {'v': 3, 'createdOnFiles': {'v': 1, 'at': '2026-12-22T14:00:00Z'}, 'title': 'Harvester und Skidder: Entwürfe',
         'launch': {'view': 'canvas'}, 'pages': [], 'boards': boards, 'order': list(boards), 'notes': notes, 'designSystems': []}
json.dump(index, open(f'{OUT}/canvas.json', 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)

# Übersicht fürs Repo
cards = ''.join(f'<div class="board">\n<h2>{b["title"]}</h2>\n<iframe src="{f}" width="{b["w"]}" height="{b["h"]}" title="{b["title"]}"></iframe>\n<a href="{f}">In voller Größe öffnen</a>\n</div>\n' for f, b in boards.items())
FILL = {'green': '#dff1e1', 'blue': '#dbe9f8', 'gray': '#e6e4df'}
HEAD = {'n1': 'Frage 1', 'n2': 'Frage 2', 'n3': 'Frage 3', 'n4': 'Frage 4', 'n5': 'Wald', 'r2': 'Frage 2, in echt'}
texts = ''.join(f'<div class="note" style="background:{FILL[n["fill"]]}">' + (f'<b>{HEAD[k]}</b>\n' if k in HEAD else '') + n['text'] + '</div>\n' for k, n in notes.items() if 'fill' in n)
open(f'{OUT}/index.html', 'w', encoding='utf-8', newline='\n').write(f'''<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Harvester und Skidder: Entwürfe</title>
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
<h1>Harvester und Skidder: Entwürfe</h1>
<p class="lead">Entwürfe für P5-02. Noch nichts gewählt und nichts gebaut. Die Vorschauen sind verkleinert, über den Link darunter öffnet sich jede in voller Größe.</p>
<div class="boards">
{cards}</div>
<div class="notes">
{texts}</div>
</body>
</html>
''')
