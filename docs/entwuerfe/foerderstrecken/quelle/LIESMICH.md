# Quelle der Entwürfe für P5-03

- `bilder.gd` rendert die Bilder im Spiel selbst, mit den echten Gebäuden. Dafür in `game/` einen Ordner `_mess` anlegen,
  die Datei hineinkopieren und daneben eine Szene `bilder.tscn` mit einem `Node` und diesem Skript. Dann:
  `bash game/tools/godot.sh --path game res://_mess/bilder.tscn -- <Zielordner> [Bildname ...]`. Den Ordner danach löschen.
- `seiten.py` erzeugt die Seiten, `canvas.json` und `index.html`:
  `python docs/entwuerfe/foerderstrecken/quelle/seiten.py docs/entwuerfe/foerderstrecken`

Beides von Claude geschrieben, ohne fremde Modelle.
