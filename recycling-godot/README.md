# Recycling-Chaos (Godot)

Godot-4.8-Fassung des Spiels aus `../recycling-chaos` (Browser-Fassung mit Three.js). Grundlage für App Store und Play Store.

- `game/rules.gd` Spielregeln, `map.gd` Karte, `traffic.gd` Verkehr, `walkers.gd` Leute im Park
- `game/city.gd` sichtbare Welt, `main.gd` Ablauf und Bedienung, `kit.gd` Bausteine der Bedienung, `sfx.gd` Töne
- `game/plants.gd`, `plant.gd` Hallen und Maschinen der fünf Welten, `sort.gd`, `shift.gd` Sonderschicht, `stats.gd` Zählung, `net.gd` Internet ja oder nein
- `admin/` Datenbank und Seite für die Auswertung, `RELEASE.md` was zum Veröffentlichen fehlt
- `shaders/` ein gemeinsames Material für alle Modelle, Kontaktschatten, Förderband
- `models/` fertige Netze, erzeugt aus der Browser-Fassung

## Befehle

```
node test/parity.cjs                                   # Regeln gegen die Browser-Fassung prüfen (GODOT=Pfad)
node test/sort.cjs                                     # Sonderschicht gegen die Browser-Fassung prüfen
PGURL=postgresql://... node test/admin.cjs              # Auswertung prüfen. Leert das Schema public: nur Wegwerf-Datenbank!
godot --headless --path . --export-debug Android build/recycling-chaos.apk   # Android-Testdatei
godot --headless --path . -s res://test/town.gd        # Verkehr und Wege: keine Berührungen
godot --headless --path . -s res://test/harbor.gd      # Hafen: Schiffe und LKW berühren sich nie
godot --headless --path . -s res://test/map.gd         # Karten: Viertel überlappen nicht, keine Kurve zu eng
godot --headless --path . -s res://test/pace.gd        # Spieltempo: wann welches Viertel frei wird (RC_WORLD=0 bis 4, etwa 30 s)
node tools/show.mjs                                       # Start-Show neu berechnen (Takt, Liedzeilen, Figuren) -> intro/show.json
python3 tools/sheet.py                                     # Schriftzüge der Show neu malen -> intro/show.webp
tools/film.sh VIDEO.mp4                                   # Intro-Video für Browser und App umwandeln
godot --path . --rendering-method gl_compatibility --resolution 390x844 -s res://test/play.gd   # spielt alle Abläufe durch
RC_OUT=/tmp RC_SHOTS="a,0,0,1," godot --path . res://test/shots.tscn   # Bilder: Name,x,z,Zoom,Fenster
web/build.sh                                           # Browser-Fassung nach web/dist
node test/web.cjs                                      # Browser-Fassung prüfen: Ladezähler, Namenseingabe, Speichern
```

Modelle neu erzeugen: `node tools/export_models.cjs`, danach `godot --headless --path . -s res://tools/build_models.gd`.

## Stand

Drin: fünf Welten mit je 20 Hallen und eigenen Themen, Automaten, Maschinen, Park, Verkehr mit Ampeln, Ziele, Nebenaufgaben, Truhe, Investoren und Einsätze, Einführung, Sonderschicht mit 20 Leveln, Shop, Auswertung.
Fehlt noch: echte Werbung und echte Käufe, beides ist im Spiel als Test gekennzeichnet. Siehe `RELEASE.md`.
Jede Welt hat fünf Viertel und einen Park auf einer eigenen, unregelmäßigen Karte (`game/map.gd`, Landschaft in `game/land.gd`). Je Viertel vier Hallen und vier Häuser mit Miete; ist alles gebaut, verdient das Viertel 25 % mehr. Der grüne Knopf kennt immer den besten Kauf.

Sprachen: Deutsch und Englisch. Beim ersten Start zählt die Sprache des Handys, umstellen geht unter Technik. Deutsch steht im Code, Übersetzungen liegen in `lang/*.json`; `game/lang.gd` erklärt, wie eine neue dazukommt, `test/lang.gd` meldet fehlende Texte.

Wochen-Event: Jede Woche (Montag bis Sonntag) läuft ein anderes von fünf Themen. Punkte bringen Fundstücke in der Stadt, Parkteile, Ziele, Schichten, Hilfe für Besucher und bis zu fünf Videos am Tag; eine Sache zählt in jeder Woche doppelt. Zehn Preise, der letzte ist ein goldener Pokal im Park mit dauerhaft +5 % Verdienst. Offene Preise werden am Montag gutgeschrieben. Alles steht in `game/weekly.gd` und braucht keinen Server.

Werbung und Käufe (alles Test): Bestimmte Stufen (10, 25, 50 …) gibt es nach den ersten 25 Bauten nur gegen ein Werbevideo, ohne Internet normal für Münzen. Nach zwölf Bauten wird eine Vollbild-Werbung fällig. Sie kommt nur in ruhigen Momenten (nach einer Schicht, einer Reise oder einem Besucher), nie mitten im Bauen, höchstens alle drei Minuten. Statt fester Münzpakete gibt es wechselnde Aktionen mit echter Laufzeit, dazu Tagesbonus und Glücksrad. „Werbefrei“ gibt es nicht. Vor dem Start prüfen: Glücksrad und Pflichtwerbung nach den Regeln der Stores und Werbenetze.

Ohne Internet läuft das Spiel weiter, aber ohne Werbung, Investoren, Besucher, Extra-Münzen und Shop.
Der Spielstand der Browser-Fassung wird nicht übernommen.
