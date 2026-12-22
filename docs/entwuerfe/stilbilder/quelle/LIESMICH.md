# Stilbilder nachbauen

Zwei Skripte, beide von Claude (Anthropic) geschrieben, ohne fremde Modelle oder Texturen:

- `modelle.py` baut alle Modelle in Blender 5.2 und speichert sie als `.glb`.
- `stilbild.gd` lädt die echte Hauptszene des Spiels, tauscht nur für das Bild Licht und Modelle aus und nimmt es auf.

```
bash docs/entwuerfe/stilbilder/quelle/bilder.sh                # alles, dauert einige Minuten
bash docs/entwuerfe/stilbilder/quelle/bilder.sh zentrale_neu   # nur ein Bild
OHNE_BLENDER=1 bash docs/entwuerfe/stilbilder/quelle/bilder.sh klein   # nur Tempo messen, 1280 x 720
```

Liegt Blender woanders, die Variable `BLENDER` auf das Programm setzen. Die Skripte arbeiten in `game/_stil/`.
Der Ordner gehört nicht ins Repo und kann danach weg. Der echte Spielstand wird nicht angefasst.

Kommen Modelle davon ins Spiel, gehören sie in `game/assets/LIZENZEN.md` (mit KI erzeugt, E17).
