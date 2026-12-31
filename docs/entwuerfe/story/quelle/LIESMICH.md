# Quelle der Entwürfe für P5-04

`bilder.gd` rendert die Bilder im Spiel selbst, mit den echten Gebäuden und dem echten Wald. Dafür in `game/` einen Ordner
`_mess` anlegen, die Datei hineinkopieren und daneben eine Szene `bilder.tscn` mit einem `Node` und diesem Skript. Dann je Welt
einmal (`wald`, `mitte`, `leer`, `tag`, `neu`):

`bash game/tools/godot.sh --path game res://_mess/bilder.tscn -- <Zielordner> <Welt>`

Den Ordner danach löschen. Die Seite `index.html` ist von Hand geschrieben und braucht keine Laufzeit.

Alles von Claude geschrieben, ohne fremde Modelle.
