# Beim Einstufen gemeldete Fehler (22. Dezember 2026)

Beim Lesen aller Aufgaben für `schwierigkeit_einstufung.tsv` sind rund 130 Aufgaben mit Fehlern aufgefallen.
Sie sind am 22. Dezember 2026 geprüft und bis auf die unten genannten **behoben**; was geändert wurde, steht in der Git-Historie.
Ältere Funde stehen in `zu_einfache_aufgaben.md`.

## Noch offen

Alle acht sind in `aufgaben_tabelle.tsv` als `buggy` markiert. Im Blog bleiben nur `rethink3m5`, `logist-bayes-mtcars1` und `modellinterpret-beta`, weil sie lösbar sind.

| Aufgabe | Was fehlt |
|---|---|
| `tidymodels_workflowset01` | Aufgabe und Lösung fehlen. |
| `smartphone_addict` | Keine Frage, als Lösung nur Platzhaltertext. |
| `z-wert-nicht-norm-verteilt` | Platzhalter in der Frage; Optionen gehören zu einer anderen Aufgabe. |
| `chatgpt-curl` | Lösung fehlt. |
| `post-groesse` | Stichprobengröße fehlt in der Aufgabe, Modell in der Lösung ist leer. |
| `rethink3m5` | Der verlangte Vergleich mit gleichverteiltem Prior fehlt in der Lösung. |
| `logist-bayes-mtcars1` | Teil b rechnet einen Standardfehler mit `invlogit()` um; das ist nicht sinnvoll interpretierbar. |
| `modellinterpret-beta` | Die Toleranz richtet sich nach der SD der AV und kann viel größer sein als die Lösung (z. B. 0.07 ± 3.07). |

## Zur Kontrolle: Entscheidungen mit fachlichem Spielraum

- `def-signif`, `def-signif-schoice`: Als richtig gilt jetzt einheitlich „für Bayes-Statistik *und* Frequentismus“, passend zu `signifikanz-gelman-definition-schoice` und Kapitel `0250-inferenz.qmd` in start-bayes.
- `penguins-regr02b`: Nach der ROPE-Regel ist der Effekt vernachlässigbar; die Lösung weist auf die Einheit (1 mm) hin.
- `sophie-kann-fliegen`, `wertzuweisen_mc`, `tidymodels-penguins06`, `hyp-women-05`: Die Frage wurde umformuliert, damit die Lösung eindeutig ist.
- `kekse02`, `logist-bayes-mtcars4`, `tmdb05`: jetzt `string` (offene Aufgabe); `bin2dec`, `post3c`: jetzt `num`.

## Kein Fehler

- `papers-qualitaet-einschaetzen`: Die Dateien `newsanchor1.rds` und `papers_query_crossref.rds` liegen nur lokal im Hauptordner und im Blog; Git ignoriert sie. In einem frischen Klon oder Worktree fehlen sie daher.
