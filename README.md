# Trio Rings

Schlichtes Zifferblatt für runde Garmin-Uhren mit AMOLED-Display: Uhrzeit, Datum und
drei runde Anzeigen.

![Vorschau](docs/preview.png) ![Always-on](docs/preview-always-on.png)

## Uhren und Sprachen

Unterstützt werden 23 Modelle mit 390, 416, 454 und 466 Pixeln, die Garmins
Zifferblatt-Editor haben: fēnix 8, 8 Pro, 9, 9 Pro und E, Venu 4, vívoactive 6,
Forerunner 70, 170, 570 und 970, MARQ (Gen 3), D2 Mach 2 und Approach S72. Die genaue
Liste steht in `manifest.xml`. Solar-Modelle (wenige Farben, kleinere Auflösung) und
die eckige Venu X1 fehlen, weil das Layout dort nicht passt.

Datum, Dezimalzeichen und Optionen gibt es auf Englisch, Deutsch, Französisch, Spanisch,
Italienisch, Niederländisch, Portugiesisch, Polnisch, Schwedisch, Dänisch und Norwegisch
(`resources*/strings`). Jede andere Sprache zeigt Englisch.

## Bereiche öffnen

Den Finger länger auf eine Anzeige halten öffnet den passenden Bereich der Uhr,
zum Beispiel Body Battery oder Puls (`Complications.exitTo`). Welcher Bereich
aufgeht, entscheidet die Uhr.

## Anpassen

Mit Garmins eigenem Editor: mittlere linke Taste halten, „Watch Face“ wählen, „Trio Rings“
auswählen und auf den Stift (Bearbeiten) gehen. Alle Optionen stehen in
`resources/configs/watchface.xml`.

- Schriftart (Style): Rund, Schmal oder Serif
- Farbe des Datums (Accent Color)
- Farbe von Uhrzeit und Werten (Data Color)
- Anzeigen (Data): Akku, Schritte, Puls, Body Battery, Etagen, Kalorien,
  Intensitätsminuten, Stress und Temperatur

Der Editor kennt nur diese zwei Farben, deshalb teilen sich Uhrzeit und Werte eine.

![Schmal](docs/preview-narrow.png) ![Serif](docs/preview-serif.png)

## Bauen

Benötigt das Connect IQ SDK (gebaut mit 9.3.1), die Gerätedateien aus dem SDK Manager
und einen eigenen Entwicklerschlüssel.

    monkeyc -d fenix843mm -f monkey.jungle -o bin/trio-rings.prg -y <schlüssel>.der -w -l 3
    monkeyc -e -r -f monkey.jungle -o bin/trio-rings.iq -y <schlüssel>.der

Jede Fassung hat eine eigene App-ID:

| Datei | Zweck |
| --- | --- |
| `store.jungle` | öffentliche Version im Connect IQ Store |
| `monkey.jungle` | private Beta zum Testen |
| `second-account.jungle` | private Beta für ein zweites Garmin-Konto |

Änderungen an `manifest.xml` (außer der ID) gehören auch in die beiden anderen Manifeste.

Den Schlüssel gut aufbewahren und nie einchecken: Updates müssen mit demselben
Schlüssel signiert sein.

Schriften, Symbole und Vorschaubilder erzeugt `tools/make_fonts.py`. Es prüft auch,
dass die Always-on-Ansicht Garmins Einbrennschutz einhält. Die Vorschaubilder sind
gerechnet, nicht aus dem Garmin-Simulator.

Schriften: Nunito, Barlow Condensed und Bitter, SIL Open Font License ([OFL.txt](resources/fonts/OFL.txt)).
