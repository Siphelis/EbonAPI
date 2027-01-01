# 🧩 EbonAPI

**Gemeinsame Dienste für Ebonhold-Addons.**

[EbonAPI](https://github.com/Siphelis/EbonAPI) ist ein Addon, das gemeinsame Funktionen bereitstellt, die andere Addons direkt nutzen können.

Es bietet unter anderem Dienste, um mit dem Server zu kommunizieren, Daten zwischen Spielern auszutauschen, gespeicherte Daten zu verwalten, eine gemeinsame Sprache zu teilen, Updates zu erkennen und die Leistung zu überwachen.

Addons können nur die Dienste nutzen, die sie brauchen. Sie behalten ihre Funktionen und Daten und können ihre Oberfläche ganz oder teilweise dem Fenster von [EbonAPI](https://github.com/Siphelis/EbonAPI) überlassen.

[EbonAPI](https://github.com/Siphelis/EbonAPI) wird mit neun Modulen geliefert. Jedes ist ein eigenständiges Addon: Sie schalten nur die ein, die Sie möchten, die anderen werden nie geladen.

| Modul                                                                    | Was es tut                                                                                                                                                 |
| ------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [AutoCallboard](https://github.com/Siphelis/autocallboard)               | Nimmt die Aufträge an, die Sie auf dem Brett des Heldenrufs möchten, bringt Sie dorthin und zeichnet Ihre Routen auf.                                      |
| [EbonBuilds](https://github.com/Siphelis/EbonBuilds)                     | Bewertet die Echos für Ihre Builds, wählt sie für Sie aus und teilt Ihre Builds mit anderen Spielern.                                                      |
| [SkillTreeAutoLoad](https://github.com/Siphelis/SkillTreeAutoLoad)       | Speichert Ihre Konfigurationen des Aschebaums und stellt eine davon mit einem Klick wieder her.                                                            |
| [ActionBars](https://siphelis.github.io/EbonAPI/modules/actionbars/)     | Bis zu zehn zusätzliche Aktionsleisten mit je zwölf Tasten, frei platziert und mit Ihren eigenen Tastenbelegungen.                                         |
| [EbonRoad](https://siphelis.github.io/EbonAPI/modules/ebonroad/)         | Am Boden zeigt der Pfeil von AutoCallboard den schnellsten Weg zu Ihrem Ziel: über Straßen und Brücken, mit Aufzügen oder schwimmend, wenn das Zeit spart. |
| [EbonSpecs](https://siphelis.github.io/EbonAPI/modules/ebonspecs/)       | Zeigt im Talentfenster die Talentbäume und Glyphen, die andere Spieler verwenden.                                                                          |
| [EbonVault](https://siphelis.github.io/EbonAPI/modules/ebonvault/)       | Ein Fenster für alle Ihre Taschen und je ein Fenster für jede Ihrer Banken, mit Suche und Filtern.                                                         |
| [MerchantTabs](https://siphelis.github.io/EbonAPI/modules/merchanttabs/) | Öffnet die Händler mit mehreren Menüs in einem einzigen Fenster: Jedes Menü wird zu einem Reiter.                                                          |
| [Toolbelt](https://siphelis.github.io/EbonAPI/modules/toolbelt/)         | Fenster für den Händler und das Auge des Aasfressers des Werkzeugkastens.                                                                                  |

[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md)

Entwickler: Die [Entwicklerdokumentation](https://siphelis.github.io/EbonAPI/), auf Englisch, erklärt, wie ein Addon an [EbonAPI](https://github.com/Siphelis/EbonAPI) angebunden wird.

---

## Inhaltsverzeichnis

- [Warum EbonAPI](#-warum-ebonapi)
- [Funktionen](#-funktionen)
- [Installation](#-installation)
- [Das EbonAPI-Fenster](#-das-ebonapi-fenster)
- [Code-Aufbau](#-code-aufbau--wie-es-funktioniert)
- [Sprachen](#-sprachen)
- [Lizenz & Danksagung](#-lizenz--danksagung)

---

## 🔥 Warum EbonAPI

Mehrere Addons können dieselben Funktionen brauchen: mit dem Ebonhold-Server kommunizieren, Daten an andere Spieler senden, eine gemeinsame Sprache verwalten, Daten speichern oder prüfen, ob eine neue Version verfügbar ist.

[EbonAPI](https://github.com/Siphelis/EbonAPI) bündelt diese Funktionen und stellt sie den Addons zur Verfügung, die sie nutzen möchten.

Ein Addon kann sich so mit den Diensten von [EbonAPI](https://github.com/Siphelis/EbonAPI) verbinden, statt diese Funktionen selbst neu umsetzen zu müssen.

[EbonAPI](https://github.com/Siphelis/EbonAPI) übernimmt dann ihren gemeinsamen Betrieb: Empfang von Servernachrichten, Verwaltung der Sendewarteschlangen, Austausch zwischen Spielern, gemeinsame Daten, Sprache, Diagnose und Update-Benachrichtigungen.

Jedes Addon bleibt in seiner Funktionsweise unabhängig und wählt selbst, welche Dienste von [EbonAPI](https://github.com/Siphelis/EbonAPI) es nutzen möchte.

Wird derselbe Dienst von mehreren Addons genutzt, kann [EbonAPI](https://github.com/Siphelis/EbonAPI) ihn außerdem zentral verwalten. Eine gemeinsame Servernachricht kann zum Beispiel einmal verarbeitet und dann an die betroffenen Addons weitergegeben werden.

## ✨ Funktionen

### Kommunikation mit dem Server

[EbonAPI](https://github.com/Siphelis/EbonAPI) bietet Addons eine gemeinsame Schnittstelle, um mit den Funktionen des Ebonhold-Servers und von ProjectEbonhold zu kommunizieren.

Die empfangenen Daten können von [EbonAPI](https://github.com/Siphelis/EbonAPI) verarbeitet und dann den Addons zur Verfügung gestellt werden, die sie brauchen.

Das betrifft unter anderem Daten zu Runs, Echo-Builds, Seelenasche und weiteren Funktionen des Servers.

### Kommunikation zwischen Spielern

Addons können [EbonAPI](https://github.com/Siphelis/EbonAPI) nutzen, um Daten mit anderen Spielern auszutauschen, die dieselben Funktionen verwenden.

[AutoCallboard](https://github.com/Siphelis/autocallboard) nutzt diesen Dienst insbesondere, um von Spielern gespeicherte Routen mit den anderen Nutzern des Addons zu teilen.

[EbonAPI](https://github.com/Siphelis/EbonAPI) übernimmt die Übertragung dieser Daten und ihre Zustellung an das betroffene Addon.

Der technische Austausch bleibt in den Chatfenstern des Spielers unsichtbar.

### Verwaltung der Sendungen

Die von Addons gesendeten Nachrichten laufen über eine gemeinsame Warteschlange, die [EbonAPI](https://github.com/Siphelis/EbonAPI) verwaltet.

Die Sendungen werden getaktet, um die Flood-Grenzen von World of Warcraft einzuhalten und zu verhindern, dass mehrere Addons gleichzeitig ihre eigenen Nachrichtenströme senden.

### Gemeinsame Daten

[EbonAPI](https://github.com/Siphelis/EbonAPI) kann bestimmte gemeinsame Daten aufbewahren und bereitstellen, damit mehrere Addons sie nutzen können, ohne dass jedes sie einzeln abrufen oder verarbeiten muss.

Jedes Addon behält dennoch seine eigenen Daten, wenn sie nur seine eigene Funktionsweise betreffen.

### Gemeinsame Sprache

Addons können das Sprachsystem von [EbonAPI](https://github.com/Siphelis/EbonAPI) nutzen.

Es folgt der Sprache Ihres Spielclients, für jedes Addon, das diesen Dienst nutzt.

Hat ein Addon keine Übersetzung für diese Sprache, verwendet es automatisch Englisch, ohne die Sprache der anderen Addons zu ändern.

### Update-Benachrichtigungen

Ein Addon kann [EbonAPI](https://github.com/Siphelis/EbonAPI) seine Version und seinen Downloadlink mitteilen.

[EbonAPI](https://github.com/Siphelis/EbonAPI) kann dann erkennen, wenn unter den Spielern eine neuere Version im Umlauf ist, und eine Update-Benachrichtigung anzeigen.

Diese Benachrichtigung wird pro Sitzung nur einmal für jede neu erkannte Version angezeigt.

### Echo-Builds

[EbonAPI](https://github.com/Siphelis/EbonAPI) kann Addons die nötigen Funktionen bereitstellen, um Informationen zu Echo-Builds abzurufen und auszutauschen.

[EbonBuilds](https://github.com/Siphelis/EbonBuilds) nutzt diesen Dienst insbesondere, um die Klasse und die Builds eines Spielers mit anderen Nutzern zu teilen.

Die Informationen werden nur erneut gesendet, wenn eine Änderung erkannt wird.

### Gemeinsame Oberfläche

[EbonAPI](https://github.com/Siphelis/EbonAPI) hat ein eigenes Einstellungsfenster, das Sie über das Spielmenü öffnen.

Addons können dort ihre Einstellungen anzeigen, mit demselben Aussehen für alle, oder ihre eigene Oberfläche behalten und dem in [EbonAPI](https://github.com/Siphelis/EbonAPI) gewählten Erscheinungsbild folgen: Farben, Skalierung, Deckkraft, Schatten, Ecken und Seite der Reiter.

Ihre Wahl hat immer Vorrang vor den Werten, die ein Addon für sich selbst festlegt.

### Diagnose und Leistung

[EbonAPI](https://github.com/Siphelis/EbonAPI) enthält mehrere Werkzeuge, um seine eigene Funktion und die der Addons zu überprüfen, die seine Dienste nutzen.

Die Seite **Leistung** zeigt die CPU-Zeit und den Speicher, die die Oberfläche und ihre Addons verbrauchen.

Die Seite **Probleme** listet auf, was [EbonAPI](https://github.com/Siphelis/EbonAPI) und seine Addons abgelehnt haben oder nicht ausführen konnten.

## 📦 Installation

1. Laden Sie die neueste Version von [**EbonAPI**](https://github.com/Siphelis/EbonAPI/releases/latest) herunter.
2. Entpacken Sie **alle** Ordner des Archivs nach:
   `Interface/AddOns/`
3. Prüfen Sie im AddOn-Auswahlbildschirm von World of Warcraft, dass **[EbonAPI](https://github.com/Siphelis/EbonAPI)** aktiviert ist.
4. Öffnen Sie im Spiel das Fenster von [EbonAPI](https://github.com/Siphelis/EbonAPI) (**Esc → EbonAPI**), Reiter **Addons**. Aktivieren Sie **Aktiviert** bei den gewünschten Modulen und klicken Sie dann auf **Oberfläche neu laden**.

Der Ordner `EbonAPI` ist das Addon selbst. Die Ordner `EbonAPI-*` sind seine Module.

[EbonAPI](https://github.com/Siphelis/EbonAPI) stellt seine Funktionen den installierten Addons zur Verfügung, die sie nutzen möchten. Seine Einstellungen befinden sich in einem eigenen Fenster: siehe [Das EbonAPI-Fenster](#-das-ebonapi-fenster).

Kompatible Addons erkennen [EbonAPI](https://github.com/Siphelis/EbonAPI) und können sich dann mit den Diensten verbinden, die sie unterstützen.

## 🪟 Das EbonAPI-Fenster

[EbonAPI](https://github.com/Siphelis/EbonAPI) hat keine Slash-Befehle: Alles läuft über sein Fenster.

Öffnen Sie es über das Spielmenü (**Esc → EbonAPI**) oder über die Interface-Optionen, Reiter AddOns.

Die Addons sind Reiter am unteren Rand des Fensters. **Leistung**, **Sendewarteschlange** und **Probleme** sind runde Schaltflächen an der Seite.

| Reiter oder Schaltfläche | Inhalt                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Addons**               | Die Addons, die [EbonAPI](https://github.com/Siphelis/EbonAPI) nutzen, und ihre Versionen. Die Module, die mit [EbonAPI](https://github.com/Siphelis/EbonAPI) geliefert werden, haben außerdem ein Kästchen zum Ein- und Ausschalten.                                                                                                                                                                                                          |
| **EbonAPI**              | Die Minimap-Schaltfläche von [EbonAPI](https://github.com/Siphelis/EbonAPI), die Anzeigeoptionen des Journals von ProjectEbonhold, Laufgeschwindigkeit und Bilder pro Sekunde im Fenster von [AutoCallboard](https://github.com/Siphelis/autocallboard), der Skin und seine Animationen, die Farben, die Skalierung, die Deckkraft, der Schatten unter den Fenstern, die Ecken, die Seite der runden Schaltflächen und die Sperre der Fenster. |
| Die übrigen Reiter       | Die Einstellungen, die jedes Addon [EbonAPI](https://github.com/Siphelis/EbonAPI) überlässt.                                                                                                                                                                                                                                                                                                                                                   |
| **Leistung**             | Die CPU-Zeit und der Speicher, die die Oberfläche und ihre Addons verbrauchen.                                                                                                                                                                                                                                                                                                                                                                 |
| **Sendewarteschlange**   | Die Nachrichten, die auf den Versand warten, und die bereits gesendeten.                                                                                                                                                                                                                                                                                                                                                                       |
| **Probleme**             | Was [EbonAPI](https://github.com/Siphelis/EbonAPI) und seine Addons abgelehnt haben oder nicht ausführen konnten.                                                                                                                                                                                                                                                                                                                              |

Vier Symbole oben rechts zeigen die Einstellungen einer Seite als Liste, Mosaik, Kartenstapel oder Karten zum Umdrehen. Jede Seite merkt sich ihre Wahl. Das Suchfeld findet eine Einstellung in allen Reitern.

Um ein Problem zu melden, fügen Sie bitte einen Screenshot der Seite **Probleme** bei.

Er zeigt, welches Addon betroffen ist, seine Version und was schiefgelaufen ist.

## 🧠 Code-Aufbau — wie es funktioniert

[EbonAPI](https://github.com/Siphelis/EbonAPI) ist in mehrere Module gegliedert, die den Diensten entsprechen, die es den Addons bereitstellt.

| Ordner / Datei          | Aufgabe                                                                                                                                                                                                                                     |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Core/`                 | Gemeinsame Funktionen von [EbonAPI](https://github.com/Siphelis/EbonAPI): Ereignisse, Timer, gespeicherte Daten, internes Protokoll und Leistungsmessung.                                                                                   |
| `Server/`               | Dienste zur Kommunikation mit dem Ebonhold-Server und ProjectEbonhold sowie Verwaltung der Serverdaten, die den Addons bereitgestellt werden können: Runs, Builds, Seelenasche usw.                                                         |
| `Net/`                  | Dienste zur Kommunikation zwischen Spielern: Sendewarteschlange, Flüsternachrichten, Echo-Profile, zwischen Addons geteilte Daten und Update-Benachrichtigungen.                                                                            |
| `Language/`, `Locales/` | Verwaltung des gemeinsamen Sprachdienstes und der eigenen Übersetzungen von [EbonAPI](https://github.com/Siphelis/EbonAPI).                                                                                                                 |
| `UI/`                   | Das Fenster von [EbonAPI](https://github.com/Siphelis/EbonAPI): sein Aussehen, die gemeinsamen Einstellungen des Erscheinungsbilds, die Einstellungen der Addons und die eigenen Seiten von [EbonAPI](https://github.com/Siphelis/EbonAPI). |
| `Boot.lua`              | Initialisierung von [EbonAPI](https://github.com/Siphelis/EbonAPI) und Einrichtung seiner Dienste.                                                                                                                                          |
| `EbonAPI.toc`           | Manifest des Addons: Metadaten, gespeicherte Variable `EbonAPIDB` und Ladereihenfolge der Dateien.                                                                                                                                          |

Addons, die [EbonAPI](https://github.com/Siphelis/EbonAPI) nutzen, können sich so je nach Bedarf mit den verschiedenen Diensten verbinden, ohne sich um deren interne Funktionsweise kümmern zu müssen.

## 🌍 Sprachen

[EbonAPI](https://github.com/Siphelis/EbonAPI) ist vollständig verfügbar auf:

- Englisch
- Französisch
- Deutsch
- Spanisch

Die Sprache ist die Ihres Spielclients: Sie müssen nichts wählen. Bei einem Client in einer anderen Sprache wird [EbonAPI](https://github.com/Siphelis/EbonAPI) auf Englisch angezeigt.

Es bietet außerdem einen Sprachdienst, den andere Addons nutzen können.

Hat ein Addon keine Übersetzung für Ihre Sprache, verwendet es automatisch seine englische Fassung.

## 📜 Lizenz & Danksagung

Addon entwickelt von **Siphelis**.

Entwickelt für ProjectEbonhold, die Client-Oberfläche des Ebonhold-Servers.

[EbonAPI](https://github.com/Siphelis/EbonAPI) wird unter der [PolyForm Strict License 1.0.0](LICENSE) veröffentlicht.

Sie dürfen es für nichtkommerzielle Zwecke nutzen, es aber **weder verkaufen noch verändern noch weiterverbreiten**.

Dazu gehören insbesondere:

- die Veröffentlichung auf einer Addon-Seite
- die Aufnahme in ein Addon-Paket
- die Weitergabe einer Kopie
- die Verbreitung einer veränderten Version

Jede solche Nutzung erfordert eine vorherige Erlaubnis.
