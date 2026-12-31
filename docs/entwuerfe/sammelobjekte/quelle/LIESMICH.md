# Quelle der Entwürfe für P3-13

`bilder.gd` rendert die Bilder im Spiel selbst, `stuecke.gd` baut die zwölf Schmuckstücke, den Brief und die beiden Tiere im
Code. Dafür in `game/` einen Ordner `_mess` anlegen, beide Dateien hineinkopieren und daneben eine Szene `bilder.tscn` mit
einem `Node` und dem Skript `bilder.gd`. Dann je Welt einmal (`teile`, `wald`, `hof`, `nacht`):

`bash game/tools/godot.sh --path game res://_mess/bilder.tscn -- <Zielordner> <Welt>`

Im Zielordner muss es den Ordner `teile` geben. `_mess` danach löschen. Die Seite `index.html` ist von Hand geschrieben und
braucht keine Laufzeit.

Alles von Claude geschrieben, ohne fremde Modelle.
