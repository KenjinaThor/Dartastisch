# Dart Scorer – Web-App (PWA)

## Zwei Zugänge, ein Code
- **claude.ai** (sofort nutzbar, kein Setup): https://claude.ai/artifact/CRLUUiPwyopZWAqMvZnqhJ
  Statistiken synchronisieren hier automatisch über dein Claude-Konto.
  Der Link ist privat; nur wer ihn von dir bekommt, kann die Seite öffnen.
- **GitHub Pages** (öffentlich erreichbar, auf den Bildschirm installierbar):
  nach Einrichtung (siehe unten) unter `https://<dein-github-name>.github.io/Dartastisch/`.
  Dort läuft echtes Google-Login über Firebase statt des Claude-Kontos.

Beides ist dieselbe `index.html`; welcher Weg für die Cloud-Statistik läuft, erkennt
die Seite selbst (innerhalb von claude.ai das Claude-Konto, sonst Firebase, falls
eingerichtet – sonst bleibt alles lokal auf dem Gerät).

## Als App auf den Bildschirm installieren
Auf der GitHub-Pages-URL (nicht bei claude.ai, dort ist die Seite in einen Rahmen
eingebettet):
- **Android/Chrome:** Menü → „Zum Startbildschirm hinzufügen" bzw. „App installieren".
- **iPhone/Safari:** Teilen-Symbol → „Zum Home-Bildschirm".
- **Desktop/Chrome:** Install-Symbol in der Adressleiste.

Danach startet die Seite wie eine eigene App (eigenes Icon, kein Browser-Rahmen)
und funktioniert dank Service Worker auch offline – außer dem Cloud-Sync, der
braucht eine Verbindung.

## GitHub Pages einrichten (einmalig)
1. Dieses Repository auf GitHub öffnen → **Settings → Pages**.
2. Unter „Build and deployment" → **Source: GitHub Actions** auswählen.
   (Mehr ist nicht nötig – der Workflow `.github/workflows/pages.yml` liegt schon
   im Repo und veröffentlicht bei jedem Push automatisch den Ordner `html_app/`.)
3. Nach dem nächsten Push erscheint die Seite unter der dort angezeigten URL
   (voraussichtlich `https://<dein-github-name>.github.io/Dartastisch/`).

## Echtes Google-Login + Cloud-Statistik einrichten (für die GitHub-Version)
Ohne diese Schritte läuft die GitHub-Version einfach lokal pro Gerät – wie die
Flutter-App auch. Mit diesen Schritten gibt es echtes "Mit Google anmelden" und
Statistiken, die über alle Geräte synchronisieren:

1. Auf https://console.firebase.google.com ein Projekt anlegen.
2. **Authentication → Anmeldemethode → Google** aktivieren.
3. **Authentication → Settings → Authorized domains:** die GitHub-Pages-Domain
   eintragen (z. B. `<dein-github-name>.github.io`).
4. **Firestore Database** erstellen und den Inhalt von `firestore.rules` unter
   „Regeln" einfügen.
5. **Projekteinstellungen → Meine Apps → Web-App hinzufügen** (das `</>`-Symbol).
   Das angezeigte Konfigurationsobjekt in `firebase-config.js` einsetzen
   (ersetzt die Zeile `export const firebaseConfig = null;`).
6. Änderungen committen und pushen – danach steht auf der Statistik-Seite
   „Mit Google anmelden".

Diese Werte (apiKey usw.) sind nicht geheim, sie stehen in jeder Firebase-Web-App
offen im Quelltext; der Schutz kommt über die Firestore-Regeln, nicht über
Geheimhaltung.

## Funktionen
- 01er (101–1501) mit Single/Double In, Single/Double/Master Out,
  Legs pro Satz und Sätzen zum Sieg, Checkout-Vorschlag.
- Partyspiele: Cricket (Standard, Cut-Throat, No Score, Tactic, Random),
  Around the Clock, Shanghai, Killer, Hammer-Cricket, Catch 40, Bermuda.
- DartBot (5 Stufen, 01er und Cricket).
- Einzelne Würfe lassen sich antippen und korrigieren.
- Statistiken pro Spieler (Average, Checkout-Quote, höchstes Finish,
  100+/140+/180, Marks pro Runde, Siegquote).

## Grenzen
- Der Cloud-Sync setzt eine Internetverbindung voraus; Spielen selbst geht offline.
- Auf GitHub Pages ist die Seite öffentlich erreichbar (jeder mit dem Link kann
  sie öffnen und, falls Google-Login eingerichtet ist, sich mit seinem eigenen
  Google-Konto anmelden – die Firestore-Regeln sorgen dafür, dass jeder nur seine
  eigenen Statistiken sieht).
