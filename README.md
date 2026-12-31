# Klar

Schlichtes Zifferblatt für die Garmin fēnix 8 43 mm (AMOLED, 416 × 416).

![Vorschau](docs/preview.png) ![Always-on](docs/preview-always-on.png)

Es zeigt Uhrzeit, Datum und drei runde Anzeigen (Akku, Schritte, Puls). Datumsfarbe
und Anzeigen lassen sich in Garmin Connect ändern; jede Anzeige lässt sich
ausschalten oder auf Etagen umstellen.

## Bauen

Benötigt das Connect IQ SDK (gebaut mit 9.3.1), die Gerätedatei `fenix843mm` aus
dem SDK Manager und einen eigenen Entwicklerschlüssel.

    monkeyc -d fenix843mm -f monkey.jungle -o bin/klar.prg -y <schlüssel>.der -w -l 3
    monkeyc -e -r -f monkey.jungle -o bin/klar.iq -y <schlüssel>.der

Den Schlüssel gut aufbewahren und nie einchecken: Updates müssen mit demselben
Schlüssel signiert sein.

Schriften, Symbole und Vorschaubilder erzeugt `tools/make_fonts.py`. Es prüft auch,
dass die Always-on-Ansicht Garmins Einbrennschutz einhält. Die Vorschaubilder sind
gerechnet, nicht aus dem Garmin-Simulator.

Schrift: Nunito, SIL Open Font License ([OFL.txt](resources/fonts/OFL.txt)).
