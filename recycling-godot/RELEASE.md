# Veröffentlichen: Stand und offene Punkte

Stand: Dezember 2026.

## Die fünf Schritte

| Schritt | Stand |
|---|---|
| 1. Lean Canvas | Fertig, siehe `../recycling-chaos/LEAN_CANVAS.md`. Annahmen sind noch nicht an echten Spielern geprüft. |
| 2. Prototyp | Fertig, im Browser spielbar. |
| 3. Code | Fertig als Godot-Projekt, mit automatischen Tests. Werbung und Käufe sind Platzhalter. |
| 4. Zweites Modell | Fertig: Code von einem anderen KI-Modell geprüft, 9 Fehler und Schwächen gefunden und behoben. |
| 5. Veröffentlichen | Offen, siehe unten. |

## Muss vor dem Play Store passieren

- [ ] Entwicklerkonto anlegen. Neue private Konten brauchen einen geschlossenen Test mit mindestens 12 Testern über 14 Tage am Stück ([Google](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)).
- [x] Godot 4.8: Die Testdatei zielt auf Android 16 (API 36), wie es Google seit 31. August 2026 für neue Apps verlangt ([Google](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)), und passt zu 16-KB-Speicherseiten.
- [ ] Für den Store eine AAB-Datei bauen (die Testdatei ist eine APK). Dafür den Gradle-Weg in Godot einrichten, den auch Werbung und Käufe brauchen.
- [ ] Echte Werbung (zum Beispiel AdMob) samt Einwilligungsabfrage für die EU einbauen.
- [ ] Echte Käufe über den Store einbauen, danach `TEST_SHOP` in `game/stats.gd` abschalten.
- [ ] Datenschutzerklärung und Impressum (auch erwähnen: die App fragt alle paar Sekunden eine leere Google-Seite ab, um Internet zu erkennen, siehe `game/net.gd`), Angaben zur Datensicherheit, Altersfreigabe.
- [ ] Eigener Upload-Schlüssel. Die Testdatei ist nur mit einem Testschlüssel signiert.
- [ ] Name prüfen (Marken, gleiche Namen im Store), Bilder und Text für die Store-Seite.
- [ ] Auf echten Handys testen, auch auf einem günstigen: Bildrate, Akku, Ton.

## Zusätzlich für den App Store

- [ ] Apple-Entwicklerkonto und ein Mac mit Xcode zum Bauen und Hochladen.
- [ ] Abfrage zur Werbe-Verfolgung (App Tracking Transparency), falls das Werbenetz sie braucht.

## Auswertung für den Betreiber

Im Spiel: Technik, dann „Auswertung“. Zeigt nur das eigene Gerät.

Für alle Spieler zusammen:

1. Eigenes Supabase-Projekt anlegen, `admin/schema.sql` im SQL-Editor ausführen.
2. Unter Authentication ein Konto anlegen und mit der Zeile am Ende von `schema.sql` freischalten.
3. Adresse und öffentlichen Schlüssel in `game/stats.gd` (`URL`, `KEY`) und `admin/index.html` eintragen.
4. `admin/index.html` öffnen und anmelden.

Gesendet wird erst, wenn der Spieler zustimmt. Spielername und Kontaktdaten sind nie dabei.
