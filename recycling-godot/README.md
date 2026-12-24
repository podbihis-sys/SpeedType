# Recycling-Chaos (Godot)

Godot-4.4-Fassung des Spiels aus `../recycling-chaos` (Browser-Fassung mit Three.js). Grundlage für App Store und Play Store.

- `game/rules.gd` Spielregeln, `map.gd` Karte, `traffic.gd` Verkehr, `walkers.gd` Leute im Park
- `game/city.gd` sichtbare Welt, `main.gd` Ablauf und Bedienung, `kit.gd` Bausteine der Bedienung, `sfx.gd` Töne
- `shaders/` ein gemeinsames Material für alle Modelle, Kontaktschatten, Förderband
- `models/` fertige Netze, erzeugt aus der Browser-Fassung

## Befehle

```
node test/parity.cjs                                   # Regeln gegen die Browser-Fassung prüfen (GODOT=Pfad)
godot --headless --path . -s res://test/town.gd        # Verkehr und Wege: keine Berührungen
godot --path . --rendering-method gl_compatibility --resolution 390x844 -s res://test/play.gd   # spielt alle Abläufe durch
RC_OUT=/tmp RC_SHOTS="a,0,0,1," godot --path . res://test/shots.tscn   # Bilder: Name,x,z,Zoom,Fenster
web/build.sh                                           # Browser-Fassung nach web/dist
```

Modelle neu erzeugen: `node tools/export_models.cjs`, danach `godot --headless --path . -s res://tools/build_models.gd`.

## Stand

Drin: fünf Welten, Hallen, Automaten, Park, Verkehr mit Ampeln, Ziele, Nebenaufgaben, Truhe, Investoren und Einsätze, Einführung, Shop.
Fehlt noch: Sonderschicht (Sortier-Level) und echte Werbung und Käufe. Beides ist im Spiel als Test gekennzeichnet beziehungsweise ausgelassen.
Der Spielstand der Browser-Fassung wird nicht übernommen.
