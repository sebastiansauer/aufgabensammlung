# Schwierigkeit der Aufgaben: Kriterien

Vier Stufen: `trivial`, `leicht`, normal (ohne Kennzeichnung) und `schwer`.
Punkte für den Mittelwert einer Klausur: `trivial` 0, `leicht` 0, normal 1, `schwer` 2.
Gekennzeichnet wird im YAML-Header (Kategorie `trivial` bzw. `schwer`) und in der Spalte `schwierigkeit` von `aufgaben_tabelle.tsv`.
`leicht` steht nur in den Tabellen (`aufgaben_tabelle.tsv`, `schwierigkeit_einstufung.tsv`), nicht im YAML-Header.
Die Einstufung jeder Aufgabe mit kurzer Begründung steht in `schwierigkeit_einstufung.tsv`.

## Maßstab

- **trivial**: Jemand mit Abitur, aber ohne Statistik- oder R-Kurs, löst die Aufgabe *sicher* (nicht nur mit gutem Raten).
- **leicht**, **normal** und **schwer**: gemessen an Studierenden, die das passende Kapitel gelesen haben.

## Trivial (ein Kriterium genügt)

| Nr. | Kriterium |
|---|---|
| T1 | Mit Alltagslogik oder Allgemeinwissen lösbar. |
| T2 | Die Antwort steht im Aufgabentext oder in einem Hinweis. |
| T3 | Der Fachbegriff verrät die Antwort („minimale“ Menge → „kleinstmögliche“). |
| T4 | Die falschen Optionen sind so absurd, dass auch für Laien nur eine übrig bleibt. |
| T5 | Die richtige Option fällt klar durch Länge oder Formulierung auf (deutlich die längste *und* als einzige abwägend, die übrigen absolut). |
| T6 | Man muss nur eine Zahl ablesen oder in eine angegebene Formel einsetzen. |

Nicht trivial ist reines Fakten- oder Begriffswissen, das man gelernt haben muss: Das ist `leicht` oder normal.

## Leicht

Nicht trivial, weil man etwas gelernt haben muss, aber mit dem gelesenen Kapitel ohne Weiteres lösbar.
`leicht` vergibt die Lehrperson nach eigener Einschätzung. Die Stufe gibt es seit dem 31.12.2026; ältere Aufgaben sind daraufhin nicht durchgesehen.

## Schwer (ein starkes oder zwei schwächere Kriterien)

| Nr. | Stark |
|---|---|
| S1 | Mindestens drei aufeinander aufbauende Denk- oder Rechenschritte, deren Weg nicht vorgegeben ist. |
| S2 | Anspruchsvollere Mathe, die man selbst anwenden muss: Logarithmus/Exponentialfunktion, Umstellen von Formeln, Ableitung, Beweis, Bayes-Formel ohne vorgegebenen Ansatz. |
| S3 | Komplexer R-Code, den man *verstehen oder schreiben* muss: mehrstufige, nicht offensichtliche Pipes, eigene Funktionen, Simulationen, verschachtelte Aufrufe, Modellierung mit Tuning. |
| S4 | Mehrere Konzepte sind zu verknüpfen (z. B. DAG lesen, Adjustierungsmenge bestimmen, Koeffizienten deuten). |

| Nr. | Schwächer |
|---|---|
| W1 | Das Ergebnis widerspricht der Intuition (Simpson-Paradox, Kollisionsbias, p-Wert). |
| W2 | Das passende Verfahren muss man selbst wählen. |
| W3 | Transfer auf eine neue Situation. |
| W4 | Die falschen Optionen entsprechen typischen Denkfehlern. |
| W5 | Eine Interaktion, transformierte Variablen oder Log-Odds sind zu deuten. |

## Was nicht zählt

- R-Code, der nur Daten erzeugt, versteckt ist oder nur in der Lösung als Zusatz steht. Es zählt der Code, den die Studierenden lesen oder schreiben müssen. Genügt ein Standardaufruf (`lm()`, `mean()`, `pnorm()`, eine kurze Pipe), ist das normal.
- Gleichartige Rechenschritte: Ein Mittelwert aus fünf Zahlen ist nicht schwer.
- Ein Logarithmus, der nur in fertigem Code oder im Text vorkommt.
- Langer Text, viel Rechenarbeit, seltenes Thema, unklare Formulierung.

## Vorrang

Verraten Text oder Optionen die Antwort, ist die Aufgabe `trivial`, auch wenn das Thema schwer ist.
Zufallsaufgaben (dynamisch) werden nach dem typischen Fall eingestuft.
Im Zweifel: normal.
