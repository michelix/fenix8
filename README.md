# Rund

Schlichtes Zifferblatt für die Garmin fēnix 8 43 mm (416 × 416) sowie die Venu 4
mit 41 mm (390 × 390) und 45 mm (454 × 454).

![Vorschau](docs/preview.png) ![Always-on](docs/preview-always-on.png)

Es zeigt Uhrzeit, Datum und drei runde Anzeigen (Akku, Schritte, Puls). Datumsfarbe
und Anzeigen lassen sich in Garmin Connect ändern. Dort lässt sich jede Anzeige auch
ausschalten.

Direkt auf der Uhr: Finger länger auf eine Anzeige halten, dann wechselt sie zum
nächsten Wert. Reihenfolge: Akku, Schritte, Puls, Body Battery, Etagen. Die Auswahl
bleibt gespeichert.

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

Schrift: Nunito, SIL Open Font License ([OFL.txt](resources/fonts/OFL.txt)).
