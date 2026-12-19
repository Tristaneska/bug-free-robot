# Luma PC-Doctor

Ein lokaler PC-Check für Windows 11 mit einem deutschsprachigen Bericht im Standardbrowser. Das Programm braucht Windows PowerShell 5.1 und keine weiteren Installationen. Es ändert keine Systemeinstellungen, löscht keine Dateien und sendet keine Messdaten.

## Start

Das fertige ZIP über „Alle extrahieren“ entpacken und **Luma-PC-Doctor.cmd** doppelt anklicken. Die Messung läuft in einem Konsolenfenster. Danach öffnet sich die Auswertung automatisch. Jede neue Messung beginnt mit einem erneuten Doppelklick. Bei einer Sperre durch Windows die Schutzfunktionen eingeschaltet lassen.

Das ZIP mit dem Quellcode von GitHub enthält die Quelldateien. Um daraus das startfertige Paket zu erstellen, siehe „Entwicklung“.

## Messwerte

| Bereich | Messung und Grenzen |
| --- | --- |
| Prozessor | Bis zu fünf Stichproben im Abstand von etwa einer Sekunde. Ab durchschnittlich 85 % empfiehlt sich eine längere Beobachtung. |
| Arbeitsspeicher | Belegung aus sichtbarem und freiem Arbeitsspeicher. Hinweise ab 80 und 90 %. Die fünf größten Einzelprozesse werden nach Working Set angezeigt. |
| Speicherplatz | Freier Platz auf dem Windows-Laufwerk. Hinweise bei weniger als 15 GB oder höchstens 10 % freiem Platz. Unter 5 GB gilt als kritisch. |
| Laufwerke | Allgemeine Zustandsmeldung von [MSFT_PhysicalDisk](https://learn.microsoft.com/windows-hardware/drivers/storage/msft-physicaldisk) für physische Laufwerke. Eine fehlende Meldung bleibt offen. Der Check führt keinen ausführlichen Hardwaretest durch. |
| Autostart | Namen aus den Run-Schlüsseln des Benutzers und des Systems sowie aus zwei Autostartordnern. Enthält eventuell deaktivierte Einträge. Dienste und geplante Aufgaben sind nicht erfasst. Ab acht Einträgen gibt es einen Hinweis. |
| Temporäre Dateien | Anzahl und Größe von Dateien mit letzter Änderung vor über sieben Tagen, direkt im persönlichen Temp-Ordner auf einem lokalen Festlaufwerk. Keine Unterordner, keine Dateiinhalte, keine verlinkten Dateien. Abbruch nach 10.000 Einträgen oder etwa vier Sekunden mit Kennzeichnung. |

Die Schwellen sind Orientierungshilfen. Ein kurzer hoher Wert belegt keinen dauerhaften Engpass. Bei Problemen lohnt eine zweite Messung während der langsamen Tätigkeit.

## Daten auf dem PC

Der vollständige Bericht enthält auch Prozess- und Autostartnamen. Er liegt unter **%LOCALAPPDATA%\Luma-PC-Doctor**. Ältere Berichte bleiben dort, bis sie manuell gelöscht werden. „Kurzbericht speichern“ erzeugt auf Wunsch eine Textdatei ohne diese Namen. Keine Berichte in das öffentliche Repository einchecken.

## Entwicklung

Für die Paketierung genügt Python 3.9 oder neuer. Die Auswertungstests brauchen Node.js 18 oder neuer.

~~~sh
python build.py
node tests/check.js
~~~

Das Paket steht in **dist/Luma-PC-Doctor.zip**. Der Build verbindet den lesbaren Messcode mit der HTML-Vorlage. Die Windows-Befehlszeile übergibt die festen Befehle direkt an Windows PowerShell. Messwerte werden erst danach als JSON eingefügt und als Text dargestellt.

Im Windows-Test wird das fertige Paket entpackt und der Bericht ohne Browserstart ausgewertet. Dazu in Windows PowerShell im Projektordner **.\tests\windows.ps1** aufrufen. Der Test erzeugt wie ein regulärer Start einen lokalen HTML-Bericht.
