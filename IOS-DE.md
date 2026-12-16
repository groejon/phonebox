# PhoneBox für iOS im Fork groejon/phonebox

**Build-Branch ist ios-release.** Der Branch main enthält den täglichen Update-Check. Build-Anpassungen aus anderen Branches per Pull Request nach ios-release übernehmen. Der vollständige Fork enthält auch das gemeinsam genutzte Dashboard unter android/app/src/main/assets/www. Dieser Ordner ist für den Build erforderlich.

## Updates prüfen

Der [Update-Check](https://github.com/groejon/phonebox/actions/workflows/ios-upstream.yml) vergleicht jeden Tag um 05:21 UTC den Originalbranch mit ios-release. Ein offener PR aus ersinkoc:main wächst mit jedem neuen Upstream-Commit. Bei GitHub ist das Erstellen von PRs durch Actions im Fork aktuell gesperrt. Fehlt ein PR, liefert die Zusammenfassung des Laufs den [Vergleich zum Öffnen eines PR](https://github.com/groejon/phonebox/compare/ios-release...ersinkoc:phonebox:main?expand=1). Der Workflow schreibt keine Branches und führt keine Merges durch.

Vor dem Merge Änderungen an Workflows, Abhängigkeiten, Agent und Panel prüfen. Den ursprünglichen Merge-Commit beibehalten, damit Git die Upstream-Historie erkennt. Kein Squash oder Rebase für diese Synchronisation. Nur geprüfte Commits signieren. Der [iOS-Workflow](https://github.com/groejon/phonebox/actions/workflows/ios.yml) prüft das Swift-Paket sowie beide Simulator-Varianten und stellt die Standard-App als Artefakt bereit.

## Builds

Für die Standard-App ab iOS 15 im Ordner ios/PhoneBox wie bisher `xcodegen generate` ausführen. Die App hat ein einziges Signing-Target. Die Speech- und Mikrofonberechtigungen fragt sie erst beim Diktieren ab. Beim Zusammenführen mit einem anderen Build-Branch darauf achten, dass das Privacy Manifest nur einmal im App-Target enthalten ist.

Für den optionalen Widget-Build im selben Ordner `IOS_BUNDLE_ID=de.beispiel.phonebox xcodegen generate --spec widgets.yml` ausführen. Dafür werden zwei Bundle-IDs und passende Profile benötigt, die App-ID und dieselbe ID mit Suffix .widget. Version und Buildnummer müssen in App und Erweiterung übereinstimmen. Das Widget ab iOS 16.2 öffnet das Panel. Die optionale Live Activity zeigt CPU und RAM auf dem Sperrbildschirm, aktualisiert im Vordergrund höchstens alle 15 Sekunden und markiert Werte nach 45 Sekunden als veraltet. Es gibt keinen Push-Dienst. App und Erweiterung teilen weder Token noch Zertifikat.

## Gerätetest

1. Agent starten, Wi-Fi & Tailscale aktivieren, QR-Code scannen und Prüfcode bestätigen. Unter ⋯ die Verbindung prüfen. USB verbinden und trennen. Die Werte sollen weiterlaufen. Bei deaktiviertem Stream muss das Panel per Polling aktualisieren.
2. Unter ⋯ die Displaysperre optional deaktivieren und den Pixelversatz aktivieren. Der gesamte Bildschirm inklusive Menü verschiebt sich minütlich um bis zu zwei Punkte. Bei aktivierter Verschiebung im Webpanel können sich die Effekte addieren. Der Versatz garantiert keinen Schutz vor Einbrennen.
3. Nachtmodus ein- und ausschalten, dann die App verlassen. Die vorherige Helligkeit muss zurückkehren. Haptik und Stummschaltung auf dem iPhone prüfen.
4. Zum Test des Diktierwidgets ein leeres Textdokument auf dem PC öffnen. Bei freigegebener Texteingabe schreibt das Widget das erkannte Ergebnis in die aktive PC-App. Mikrofon und Spracherkennung erlauben. Abbrechen, Seitenwechsel, Zeitlimit und verweigerte Berechtigungen prüfen. Nur lokal unterstützte Sprachen funktionieren.
5. Unter ⋯ die Ethernet-MAC des PCs eingeben. Wake-on-LAN am PC aktivieren und im selben WLAN testen. Die App sendet per UDP an Port 9 der gekoppelten LAN-Adressen. Unicast setzt eine noch gültige Adresszuordnung voraus. Ein Sendeversuch bestätigt kein Aufwachen.
6. Über „Copy Shortcuts link“ den Rechnerlink kopieren und in Kurzbefehle mit „URLs öffnen“ verwenden. Er enthält die Rechnerkennung und kein Anmeldetoken. Vergessene Rechner lassen sich darüber nicht mehr öffnen.
7. Im Widget-Build den Launcher hinzufügen und die Anzeige von CPU und RAM ausdrücklich unter ⋯ aktivieren. Sperrbildschirm, Dynamic Island auf geeigneten Geräten und Beenden über den Schalter prüfen.

iOS reserviert die Lautstärketasten für das System. Zur Navigation stehen Wischgesten und bei angeschlossener Tastatur Pfeiltasten zur Verfügung. Für die Fixierung auf eine App unterstützt iOS den geführten Zugriff. Hintergrundbetrieb, USB-Pairing ohne vorherige WLAN-Kopplung und mehrere iPhones gleichzeitig per USB sind weiterhin eingeschränkt.
