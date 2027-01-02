# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A collection of statistics/data-science exercises (in German) for students. Each exercise lives in its own subfolder under `posts/`, with one `.qmd` or `.rmd` file per exercise.

This repo is the **master collection** of all exercises. The blog [datenwerk](https://sebastiansauer.github.io/datenwerk/) lives in the separate repo `../07_datenwerk` (github: sebastiansauer/datenwerk); its `posts/` folder is **generated** from this repo by `sync_datenwerk.R` and must not be edited by hand. Edit exercises only here. The folder `../02_statistik1-aufgabensammlung/exrs` is a git submodule pointing to this same repository.

### Syncing to the blog

```bash
Rscript sync_datenwerk.R           # dry run: shows what would change
Rscript sync_datenwerk.R --apply   # copies released exercises to ../07_datenwerk/posts
```

The script copies every `posts/<slug>/` folder 1:1 (no reformatting, without `*_cache` and `*_files`) unless `aufgaben_tabelle.tsv` marks it with `blog = nein`, and removes from `datenwerk/posts` every folder that is not released. Folders without a table row count as released (the script warns). After syncing, commit in `datenwerk` separately; nothing is pushed automatically.

In the blog every exams2forms post keeps the exercise as `_<name>.<ext>` next to a generated wrapper `<name>.qmd`. The sync leaves both alone in rsync and instead compares the exercise here with `_<name>.<ext>` there, copying it only when the content differs (output line `>f quiz-aufgabe ...`). So dry run and `--apply` list only real changes. With `--apply` the script then runs `../07_datenwerk/scripts/make-quiz-posts.R` (if present), which turns new posts into quiz posts and rewrites the wrapper (stand hash) of changed exercises.

### Syncing to the book start-bayes (`../04_start-bayes`)

```bash
Rscript sync_start_bayes.R          # dry run: lists changed exr files
Rscript sync_start_bayes.R --diff   # dry run with diff -u
Rscript sync_start_bayes.R --apply  # writes ../04_start-bayes/exr/<name>/<name>.Rmd
```

The quiz questions of the book (`../04_start-bayes/exr/`) are **generated** from this repo; edit them here, not in exr. For every existing exr folder the script looks up its source: first `import_start-bayes.tsv` (status `importiert`/`dublette`, exr folder → `ziel_oder_treffer`), else `posts/<name>/<name>.rmd|qmd`. It writes the source without its YAML header and, in prose only (not in code chunks, inline code or the Meta-information block), applies the book's typography: U+202F in abbreviations (`z. B.`, `d. h.`, `u. a.` …) and between a number and `%` or a unit (`95 %`, `5 mm`). posts/ keeps normal spaces. It also prefixes every R chunk label with `<name>-` (unlabelled chunks become `<name>-c1`, `<name>-c2`, …), because `exams2forms()` knits each question inside the chapter and duplicate labels would abort it. The script stops before writing anything if a source still contains a decimal comma `{,}`; it reports exr folders without a source and buggy sources, deletes nothing and creates no new exr folders. `--ziel=<dir>` writes into another folder (e.g. a copy, for testing). After `--apply`, commit in 04_start-bayes separately.

A question born in the book (written in exr, e.g. with the `schoice-aus-text` skill) must be imported here before the next sync: copy it to `posts/<name>/<name>.rmd`, add the YAML header and the `Aufgabenname` line, and add rows to `import_start-bayes.tsv` and `aufgaben_tabelle.tsv`. Otherwise the script lists the folder as "ohne Quelle" and leaves it alone. In start-bayes, `_common.R` adds a hash over all `exr/*/*.Rmd` to the cache key of every chunk that calls `exams2forms()`, and `render.R` discards `_freeze/` when that hash changes, so synced questions are not served stale.

## YAML header

Every exercise starts with a YAML header holding at least `title` and `categories`. `categories: null` marks an exercise whose categories still have to be added; if such an exercise also gets `paper`, the marker becomes the category `todo`. The category `paper` means the exercise can be solved with pen and paper only (no R, no calculator, no internet). Difficulty has four levels: the category `trivial` (a layperson with Abitur but no statistics or R course solves it reliably, e.g. by common sense or because text or options give the answer away), `leicht` (assigned by the teacher; recorded only in `aufgaben_tabelle.tsv` and `schwierigkeit_einstufung.tsv`, not in the YAML; scores 0 like `trivial`), no mark (normal), and the category `schwer` (several dependent steps, more advanced maths such as logarithms, complex R code that must be understood or written, or several concepts combined). `schwierigkeit_kriterien.md` defines the criteria; when in doubt, leave the exercise unmarked. When the level changes, update the YAML header, the `Categories:` footer, the `schwierigkeit` column of `aufgaben_tabelle.tsv` and `schwierigkeit_einstufung.tsv` together.

## Number format

Decimals use the **decimal point** everywhere, in prose and in math (`0.5`, `$0.5$`, `99.5 %`), never the decimal comma (`0,5`, `0{,}5`); this matches the book `../04_start-bayes`, R output and what exams2forms accepts in `num` fields. Input hints say so explicitly ("Verwenden Sie den Dezimalpunkt (nicht das Komma), z. B. `0.42`."). Thousands get a narrow no-break space (U+202F, `10 000`; in math `10\,000`), never a dot. Commas between digits remain only where they are not decimals: sets `\{2,4\}`, parameter lists `\mathcal{N}(0,1)`, intervals `[0,1]`, enumerations `0,1,\dots,n`. All exercises were converted in December 2026.

## Showing or hiding R code (echo)

Show code only where it is the content of the exercise (R/syntax questions, solutions that are a worked R analysis). Hide generator code (random parameters, data setup, tables, plots, DAG definitions, diagram engines like `nomnoml`), also in `paper` exercises whose solution uses a helper call such as `adjustmentSets()`. Code in the question that reveals the answer must always be hidden.

`echo_einstufung.tsv` records the decision (`aus`/`zeigen`) and a short reason for every exercise that showed code in November 2026; the chunk line numbers in `sichtbar_lassen`/`verstecken` refer to the files before that change. The 542 exercises not listed showed no code at that time.

`knitr::opts_chunk$set(echo = FALSE)` alone is not enough: R/exams respects it, but Quarto (blog, `exrs/posts/...` pages of `02_statistik1-aufgabensammlung`) overrides it with the project default `execute: echo: true`. To hide code, set both `execute: echo: false` in the YAML header and `echo = FALSE` in `opts_chunk`. A chunk that should stay visible gets its own `echo = TRUE`; chunk options win over both defaults.

## schoice exercises: R/exams format

All `schoice` exercises in `posts/` are meant to be readable by the `exams` package (`exams2moodle()` etc.). They use:

- an optional YAML header for title, date, slug and categories, but **without** `ex*` fields
- `Question` / `Solution` headings underlined with `========` (exams does not recognise `## Aufgabe`, `## Lösung`, `## Exercise` or ATX headings)
- `Answerlist` blocks underlined with `----------`
- no `</br>` spacer lines between the question's Answerlist and `Solution` (exams would append them to the last option)
- a `Meta-information` block (underlined with `================`) holding `exname`, `extype`, `expoints`, `exsolution`, `exshuffle` — the only place for these fields; it sits before the `---` / `Categories:` footer

Every exercise names itself at the end of its solution with a line ``Aufgabenname: `<name>` ``. In R/exams files it must sit *before* the solution's `Answerlist`/`Solutionlist` (or the chunk calling `answerlist()`), since exams appends any text after the list to the last item; otherwise it goes right before `Meta-information`. In `## Lösung` files it goes before the `---` / `Categories:` footer.

`exsolution` must be a 0/1 string with as many digits as options, or inline R such as `` `r mchoice2string(x, single = TRUE)` ``. Normally it holds exactly one `1`. Exception: a pool exercise may mark several options `1` if `exshuffle` is a number (how many options to show); R/exams then draws exactly one correct option and `exshuffle − 1` incorrect ones per variant (examples: `ttest-aussagen`, `falsifik1`, `falsifik2`). Several `1`s with `exshuffle: TRUE`/`FALSE` are a bug. Every option not marked `1` must really be false, since any of them may be shown next to the drawn correct one. Beware: a YAML round trip turned values like `0100` into `64` (octal) or `00001` into `1`; that is why `ex*` fields no longer live in the YAML header.

Options never just point to labelled content in the question ("Bild A", "Tabelle B", "Code C"): with `exshuffle: TRUE` that gives lists like "C, A, D, B". Put the image, plot, table, equation or code **into the option itself**, and put explanations into the solution's `Answerlist` (one per option) instead of referring to letters or positions in the solution text. R/exams reads each option as one line, so:

- plots: draw them in a chunk with `fig.show = "hide"` labelled `<name>-optionen` (with the exercise name, since `sync_start_bayes.R` prefixes all other labels), then pass `![](<file>){width=3in}` to `answerlist()`, with the file from `knitr::fig_chunk(label, endung, i)` (example: `schiefe-erkennen`)
- multi-line code: one backtick span per line, joined with `<br>` or, in PDF, `\newline` (example: `groupby1`)
- tables: a one-line LaTeX `array` (example: `tidy1`); several equations: a one-line `aligned` (example: `modelldef`)
- fixed data: use `withr::with_seed()`, not `set.seed()`, otherwise R/exams shuffles the options the same way every time

Check an exercise with `exams::xexams(file, driver = list(sweave = list(quiet = TRUE), read = NULL))`.

## Exercise file structure (other types)

Non-schoice exercises still follow the older pattern:

**YAML front matter** (R/exams-compatible fields):
- `extype`: `num` (numeric answer), `string` (free text), `schoice` (single choice), `mchoice` (multiple choice), `cloze`
- `exsolution`: the correct answer — a number for `num`, a binary string like `10000` or `00100` for `schoice`/`mchoice` (one `1` per correct option)
- `exshuffle`: whether to shuffle answer options (number = how many to show)
- `extol`: numeric tolerance for `num` answers
- `expoints`: always `1` — every exercise is worth exactly one point (schoice: in the `Meta-information` block, right after `extype`)
- `categories`: topic tags (also repeated at the bottom of the file body)
- `exname`, `slug`, `title`, `date`

**Body sections:**
1. Optional `knitr` options chunk
2. `## Aufgabe` (or `## Exercise`) — the question, optionally with embedded R code
3. Spacer `</br>` lines (visual separation between question and solution when rendered)
4. `## Lösung` (or `## Solution`) — worked solution with R code
5. For `schoice`/`mchoice`: an `Answerlist` block with bullet-point options in the question section, and a second `Answerlist` in the solution section labeling each option `Richtig`/`Falsch` (or `Wahr`/`*Falsch*` etc.)
6. `---` separator followed by `Categories:` list (duplicates front matter categories)

**Example of schoice/mchoice Answerlist structure:**

```
Answerlist
----------

* Option A text
* Option B text
* Option C text

## Lösung

Answerlist
----------
* Falsch
* Richtig
* Falsch
```

The `exsolution` binary string corresponds 1:1 to the order of options in the Answerlist (e.g. `010` means option B is correct).

## Folder layout

- `posts/` — one subfolder per exercise, named by exercise slug; contains the `.qmd` or `.rmd` file (sometimes also an `index.qmd`)
- `posts_buggy/` — 12 exercises with known issues, kept separate
- `sync_datenwerk.R` — syncs the released exercises into `../07_datenwerk/posts` (see above)
- `liste_aufgaben_datenwerk.txt` — flat list of exercise file paths
- `liste_schoice_aufgaben.txt`, `liste_mchoice_aufgaben.txt` — exercises by `extype`
- `pruefung_schoice.tsv` — R/exams check report for the schoice exercises
- `import_rexams-entwicklung.tsv` — which exercises from `../11_rexams-entwicklung/exercises/sebastiansauer/de` were imported (and under which name) and which were skipped as duplicates
- `import_statistik1.tsv` — the same for `../01_statistik1/exs`
- `import_start-bayes.tsv` — the same for `../04_start-bayes/exr`; also the mapping exr folder → source used by `sync_start_bayes.R`
- `sync_start_bayes.R` — writes the book's quiz questions `../04_start-bayes/exr` from this repo (see above)
- `zuordnung_start_bayes.R` — fills the column `StartBayes` of `aufgaben_tabelle.tsv` from the book's chapters (dry run by default, `--apply` writes); rerun after the exercise lists in the book change
- `aufgaben_tabelle.tsv` — one row per exercise: name, path, extype, dynamic, buggy (+ reason), categories, `Statistik1` (best-fitting chapter of `../01_statistik1` as its qmd file name, or `keines`; taken from `../01_statistik1/quiz-aufgaben.csv` where available, otherwise assigned by content), `StartBayes` (chapters of `../04_start-bayes` whose "Aufgaben" section lists the exercise, as qmd file names separated by `, `; empty = listed in no chapter; **generated** by `zuordnung_start_bayes.R`, do not edit by hand), `blog` (`ja`/`nein`: whether the exercise goes into the blog; `nein` for buggy exercises, except solvable ones with only a minor flaw, and for those that failed a test render in the blog project), `blog_grund` (reason for `nein`), `schwierigkeit` (`trivial`, `leicht`, `schwer` or empty for normal)
- `schwierigkeit_kriterien.md` — criteria for `trivial`, `leicht` and `schwer`; `schwierigkeit_einstufung.tsv` — level, criteria codes and a short reason for every exercise (December 2026)
- `zu_einfache_aufgaben.md` — older review (before the option lengths were evened out) of which exercises are trivial, borderline cases, and bugs found along the way; `schwierigkeit_einstufung.tsv` is authoritative for the level
- `gemeldete_fehler.md` — content errors reported while grading the difficulty (December 2026): most are fixed; lists what is still open and which fixes involved a judgement call
- **Real exams do not live in this public repo** but in the private repo `rexams-exams` next to it (a number prefix such as `24_rexams-exams` is fine; other location: env var `KLAUSUR_PRIVAT`): lists and output in `<semester>/<course>/`, still secret exercises in its `posts/<name>/` with rows in its own `aufgaben_tabelle.tsv`. The scripts in `klausuren/` look up lists and `posts/...` paths in both repos and always write their output next to the list (`pdf/`, `html/`, `moodle/`); an exercise that exists in both with different content is an error. After the exam, move the exercise folder from there to `posts/` here; the list stays valid
- `klausuren/` — one `.txt` file per mock exam (e.g. `probeklausur-2026-ws.txt`), listing its exercises as paths relative to the repo root, one per line, in exam order; everything from `#` on is a comment (also after a path), blank lines are ignored; `vorlage.txt` is the template. `klausuren/klausur_aufgaben.R` provides `klausur_aufgaben(datei)` (reads a list, fails on missing or duplicate files, warns on buggy ones, returns paths for `exams2moodle()` etc.) and `klausuren_uebersicht()` (which exercise is in which exam). `Rscript klausuren/klausur_html.R klausuren/<liste>.txt [--open]` renders a list into one self-contained review page `klausuren/html/<liste>.html` (git-ignored): per exercise path, chapter, question, options in original order with the correct one marked, and the solution; exercises that fail to render show up as red error boxes. `Rscript klausuren/klausur_forms.R <liste> [--open]` renders the same list as an interactive exams2forms quiz (`klausuren/html/<liste>-forms.html`, options shuffled as in the exam, images embedded). `Rscript klausuren/klausur_moodle.R <liste> [--n=10] [--seed=1]` exports it as Moodle XML (`klausuren/moodle/<liste>.xml`, git-ignored): one subcategory per exercise (`<liste>/<Nr> <name>`) holding n variants; shuffling is done by R/exams, not Moodle, so `exshuffle: false` is respected; every exercise is checked first and nothing is written if one fails. `Rscript klausuren/klausur_pdf.R <liste> [--n=2] [--seed=1] [--titel=...] [--datum=JJJJ-MM-TT] [--leerseiten=<n>]` renders it (dropping the bullet that links to the Datenwerk "Hinweise" page) as a printed exam with `exams2nops` (German cover page, scannable answer sheet, `.rds` for `nops_eval()`) plus matching solution PDFs (`exams2pdf` with the German template `klausuren/vorlage-loesung.tex`) into `klausuren/pdf/<liste>/` (git-ignored); a seed matrix derived from `--seed` is passed to both calls, the script checks that exam and solutions have the same correct answers, and writes a `-protokoll.txt` with seed, versions, git commit, md5 of every exercise and the correct answers per variant. Up to 3 short free-text exercises (`extype: string` or `num`, 1 point each like all others, model answer in `exsolution`) are allowed at the end of the list; they need `--je-variante=<k>`, which prints k copies per variant with unique exam IDs into `<liste>-variante<v>.pdf`, because the free-text sheet carries only the exam ID. exams2nops allows at most 45 exercises with at most 5 options each; `klausuren/klausur-unicode.sty` maps Unicode characters (H₀, narrow spaces, emojis) for pdflatex. All four scripts run from any folder; the list may be given by name only (looked up in `klausuren/`, then in the private repo; `.txt` optional). The exam assignment lives **only** here — not in the exercises' YAML and not in `aufgaben_tabelle.tsv` — so it never reaches the blog

## File format notes

- Both `.qmd` (Quarto) and `.rmd` (R Markdown) formats are used; treat them identically. Extensions are always lower case: name new R Markdown exercises `.rmd`, never `.Rmd` (191 `.Rmd` files were renamed in December 2026)
- R code chunks use either `` ```{r} `` style or Quarto `#| option:` style for chunk options
- Some exercises use inline R (`` `r expr` ``) to embed computed values in text
- The `prada` package (github: sebastiansauer/prada) provides helpers like `bayesbox()`
