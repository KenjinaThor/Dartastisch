# Dart Scorer (Stufe 1 und 2)

## Web-App / PWA (sofort nutzbar, installierbar, Details: `html_app/README.md`)
- **claude.ai** (privat, kein Setup): https://claude.ai/artifact/CRLUUiPwyopZWAqMvZnqhJ
- **GitHub Pages** (öffentlich, auf den Bildschirm installierbar):
  `https://<dein-github-name>.github.io/Dartastisch/`, sobald unter
  *Settings → Pages → Source: GitHub Actions* einmalig aktiviert (Workflow liegt
  schon bereit).

Läuft direkt im Browser, auch auf dem Handy, und lässt sich von der
GitHub-Pages-Adresse auf den Startbildschirm installieren. Enthält 01er,
Partyspiele (Cricket-Varianten, Around the Clock, Shanghai, Killer,
Hammer-Cricket, Catch 40, Bermuda), DartBot und Checkout-Vorschläge.
Statistiken werden pro Spieler gespeichert: bei claude.ai automatisch über das
Claude-Konto, auf GitHub Pages wahlweise über echtes Google-Login + Firebase
(Einrichtung in `html_app/README.md`). Ohne Einrichtung bleibt alles lokal auf
dem Gerät. Quelle: `html_app/`.

## Flutter-App

### Starten
1. Flutter installieren: https://docs.flutter.dev/get-started/install
2. Im Projektordner: `flutter pub get`, dann `flutter run`
Lokale Spiele, Statistiken und Face ID gehen sofort, ohne Konto.

## Google-Login und Online-Duell einrichten
1. Auf https://console.firebase.google.com ein Projekt anlegen.
2. Authentication → Anmeldemethode → Google aktivieren.
3. Firestore Database erstellen und den Inhalt von `firestore.rules` unter "Regeln" einfügen.
4. `dart pub global activate flutterfire_cli`, dann `flutterfire configure`
   (braucht die Firebase CLI).
5. Android: den SHA-1-Schlüssel (`cd android && ./gradlew signingReport`) in den
   Firebase-Projekteinstellungen eintragen, danach Schritt 4 wiederholen.
   Meldet der Login eine fehlende serverClientId:
   `flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<Web-Client-ID>`
6. iPhone: `REVERSED_CLIENT_ID` aus `ios/Runner/GoogleService-Info.plist` als
   URL-Schema in Xcode eintragen (braucht einen Mac).

## Vor dem App Store
Apple verlangt bei Google-Login in der Regel zusätzlich eine gleichwertige,
datenschutzfreundliche Anmeldung (z. B. "Mit Apple anmelden"). Noch nicht enthalten.

## Regeln
- Master Out: letzter Pfeil Double oder Triple.
- Killer: erst das eigene Double treffen, dann gegnerische Doubles.
- Shanghai: 7 Runden; Single, Double und Triple in einer Aufnahme gewinnt sofort.
- Hammer-Cricket (nach Arachnid): 8 Runden (20–15 und zwei Zufallsziele),
  Pfeil 1/2/3 zählt 1×/2×/3× (letzte Runde 1×/3×/5×), dreimal daneben
  kostet das Dreifache der Zielzahl. Automaten anderer Marken können abweichen.

## Grenzen
- Statistiken der Flutter-App liegen nur auf dem jeweiligen Gerät.
- Online-Regeln werden in der App geprüft, nicht auf dem Server: gedacht für
  Spiele unter Freunden.
- Die Kamera-Erkennung (Stufe 3) ist noch nicht enthalten.
