# Rund

Schlichtes Zifferblatt für die Garmin fēnix 8 43 mm (416 × 416) sowie die Venu 4
mit 41 mm (390 × 390) und 45 mm (454 × 454).

![Vorschau](docs/preview.png) ![Always-on](docs/preview-always-on.png)

Es zeigt Uhrzeit, Datum und drei runde Anzeigen.

## Bereiche öffnen

Den Finger länger auf eine Anzeige halten öffnet den passenden Bereich der Uhr,
zum Beispiel Body Battery oder Puls (`Complications.exitTo`). Welcher Bereich
aufgeht, entscheidet die Uhr.

## Anpassen

Mit Garmins eigenem Editor: mittlere linke Taste halten, „Watch Face“ wählen, „Rund“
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

Benötigt das Connect IQ SDK (gebaut mit 9.3.1), die Gerätedateien `fenix843mm`,
`venu441mm` und `venu445mm` aus dem SDK Manager und einen eigenen Entwicklerschlüssel.

    monkeyc -d fenix843mm -f monkey.jungle -o bin/rund.prg -y <schlüssel>.der -w -l 3
    monkeyc -e -r -f monkey.jungle -o bin/rund.iq -y <schlüssel>.der

Eine Beta-App sieht nur das Konto, das sie hochgeladen hat. Für ein zweites
Garmin-Konto gibt es deshalb dieselbe App mit eigener App-ID:

    monkeyc -e -r -f second-account.jungle -o bin/rund-zweites-konto.iq -y <schlüssel>.der

Änderungen an `manifest.xml` (außer der ID) gehören auch in
`manifest-second-account.xml`.

Den Schlüssel gut aufbewahren und nie einchecken: Updates müssen mit demselben
Schlüssel signiert sein.

Schriften, Symbole und Vorschaubilder erzeugt `tools/make_fonts.py`. Es prüft auch,
dass die Always-on-Ansicht Garmins Einbrennschutz einhält. Die Vorschaubilder sind
gerechnet, nicht aus dem Garmin-Simulator.

Schriften: Nunito, Barlow Condensed und Bitter, SIL Open Font License ([OFL.txt](resources/fonts/OFL.txt)).
