# Recycling-Chaos

Spielbarer 3D-Prototyp eines Idle-Spiels: Hof ausbauen, Automaten kaufen, Park verschönern, dazu 20 Sortier-Level
als Sonderschicht. Werbung und Käufe sind nur Testbetrieb (kein Geld, keine echte Werbung). In diesem Ordner `python3 -m http.server` starten und
http://localhost:8000 öffnen (die 3D-Engine Three.js kommt aus dem Netz).

- `LEAN_CANVAS.md`: Geschäftsidee auf einer Seite
- `logic.js`: Spielregeln und Leveldaten
- `models.js`: 3D-Modelle
- `idle.js`: Idle-Wirtschaft (Hallen, Automaten, Park, Boost, Ziele, Welten, Nebenaufgaben)
- `site.js`, `deco.js`: Gelände, Hallen und Parkteile
- `map.js`: Straßennetz, Park-Standorte und Verkehr, der sich nie berührt
- `themes.js`: Aussehen der fünf Welten (Stadt, Strand, Wüste, Winter, Mond)
- `city.js`: Ampeln, Polizei, Feuerwehr, Rettungswagen, Hubschrauber, Flugzeug
- `tour.js`: Einführung mit Mia, `jobs.js`: Personen mit Aufgaben
- `tycoon.js`: Bedienung des Hofs, Menüs, Test-Werbung und Test-Shop
- `audio.js`: Töne und Musik, Aufnahmen in `sounds/` (alle CC0)
- `game.js`: 3D-Szene, Eingabe, Menüs
- Tests: in diesem Ordner `node --test` ausführen

Tasten am Computer: 1 bis 4 für die Tonnen, Leertaste für Batterien und Becher, Esc für Pause.
