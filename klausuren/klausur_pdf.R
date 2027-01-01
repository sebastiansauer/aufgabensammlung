# Rendert eine Klausurliste (klausuren/*.txt) als PDF-Klausur mit
# exams2nops (Deckblatt, scannbarer Antwortbogen, automatische Auswertung
# mit nops_scan()/nops_eval()) und dazu passende Lösungs-PDFs.
#
# Aufruf aus einem beliebigen Ordner, z. B.:
#   Rscript klausuren/klausur_pdf.R klausur-start-bayes-2026-ws
#   Rscript klausuren/klausur_pdf.R klausur-start-bayes-2026-ws --n=4 --seed=20270205 \
#     --titel="Klausur Start:Bayes!" --datum=2027-02-05
# (die Liste wird relativ zum aktuellen Ordner, in klausuren/ und im privaten
# Ordner gesucht, siehe klausur_privat() in klausur_aufgaben.R; die Endung .txt
# ist optional)
#
# Optionen:
#   --n=<zahl>        Varianten (Klausurgruppen), Standard: 2. Jede Variante
#                     mischt die Antwortoptionen neu (exshuffle) bzw. zieht bei
#                     dynamischen Aufgaben neue Zahlen; die Reihenfolge der
#                     Aufgaben ist in allen Varianten gleich (wie in der Liste).
#                     Aufgaben mit festen Zahlensätzen: Variante 1 bekommt
#                     Satz 1, Variante 2 Satz 2 usw. (klausur_aufgaben.R).
#   --seed=<zahl>     Zufallsstart, Standard: 1. Gleiche Liste + gleiche
#                     Aufgabendateien + gleicher Seed (+ gleiche R/exams-
#                     Version) ergeben dieselben Varianten.
#   --titel=<text>    Titel auf dem Deckblatt, Standard: Name der Liste.
#   --kurs=<text>     Kursname auf dem Deckblatt (optional).
#   --institution=<text>  Institution auf dem Deckblatt (optional).
#   --datum=<JJJJ-MM-TT>  Klausurdatum auf dem Deckblatt, Standard: heute.
#   --reglength=<zahl>    Stellen der Matrikelnummer auf dem Antwortbogen,
#                     Standard: 8 (R/exams hätte 7).
#   --leerseiten=<zahl>   leere Seiten für Notizen am Ende, Standard: halb so
#                     viele wie Aufgaben (wie in R/exams).
#   --zusammenhalten  keine Aufgabe über zwei Seiten trennen; braucht meist
#                     mehr Seiten. Ohne die Option bleibt der Umbruch wie bisher.
#   --je-variante=<zahl>  Exemplare je Variante, jedes mit eigener Klausur-ID.
#                     Pflicht bei Freitextaufgaben (extype string, num): Auf deren
#                     Bogen steht nur die Klausur-ID, keine Matrikelnummer. Bei
#                     kopierten Varianten wäre er niemandem zuzuordnen.
#                     Auch sonst nützlich, um Bögen später eindeutig zuzuordnen.
#                     Die Variante steht immer auf dem Deckblatt über der Klausur-ID.
#
# Ergebnis in pdf/<liste>/ neben der Liste, also klausuren/pdf/<liste>/ (in
# .gitignore) oder im privaten Ordner:
#   <liste>1.pdf, <liste>2.pdf, ...        Klausurvarianten (exams2nops)
#   <liste>-variante1.pdf, ...             stattdessen mit --je-variante: alle
#                                          Exemplare einer Variante hintereinander
#   <liste>.rds                            Metadaten für nops_eval()
#   <liste>-loesung1.pdf, ...              Lösungen je Variante
#   <liste>-protokoll.txt                  Seed, Versionen, Git-Commit,
#                                          Prüfsummen der Aufgabendateien,
#                                          richtige Antworten je Variante
# Ein vorhandener Ordner wird vorher geleert.
#
# Reproduzierbarkeit: Aus --seed wird eine Seed-Matrix (eine Zahl pro
# Variante und Aufgabe) gezogen und an exams2nops() und exams2pdf()
# übergeben. Jede Aufgabe wird so mit festem Seed erzeugt, unabhängig von
# den anderen Aufgaben. Das Skript prüft am Ende, dass Klausur und Lösungen
# dieselben richtigen Antworten haben, und bricht sonst ab. Das Protokoll
# hält fest, mit welchem Stand der Aufgaben gerendert wurde.
#
# exams2nops verlangt: höchstens 45 Aufgaben, je höchstens 5 Antwort-
# optionen, schoice/mchoice; dazu höchstens 3 Freitextaufgaben (string, num), die
# hier am Ende der Liste stehen müssen. Das wird vorab geprüft.
# Punkte: jede Aufgabe zählt 1 Punkt, auch Freitext (expoints wird ignoriert).

args <- commandArgs(trailingOnly = TRUE)
opt_text <- function(name, standard = NULL) {
  treffer <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(treffer)) sub(paste0("^--", name, "="), "", treffer[1]) else standard
}
opt_zahl <- function(name, standard) {
  wert <- opt_text(name)
  if (is.null(wert)) standard else suppressWarnings(as.integer(wert))
}
n_var <- opt_zahl("n", 2L)
seed <- opt_zahl("seed", 1L)
reglength <- opt_zahl("reglength", 8L)
je_variante <- opt_zahl("je-variante", NULL)
leerseiten <- opt_zahl("leerseiten", NULL)  # NULL: Standard von exams2nops()
zusammenhalten <- "--zusammenhalten" %in% args
datum <- opt_text("datum", format(Sys.Date()))
args_pos <- args[!grepl("^--", args)]
aufruf <- paste("Aufruf: Rscript klausuren/klausur_pdf.R <klausurliste.txt>",
                "[--n=2] [--seed=1] [--titel=...] [--kurs=...] [--institution=...]",
                "[--datum=JJJJ-MM-TT] [--reglength=8] [--leerseiten=<zahl>] [--zusammenhalten] [--je-variante=<zahl>]")
if (length(args_pos) != 1 || is.na(n_var) || n_var < 1 || is.na(seed) ||
    is.na(reglength) || isTRUE(is.na(leerseiten)) || isTRUE(leerseiten < 0) ||
    isTRUE(is.na(je_variante)) || isTRUE(je_variante < 1) || is.na(as.Date(datum, optional = TRUE))) {
  stop(aufruf, call. = FALSE)
}

# Repo-Wurzel aus dem Ort dieses Skripts (klausuren/ liegt darin)
skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
repo <- if (length(skript) == 1) dirname(dirname(normalizePath(skript))) else getwd()
source(file.path(repo, "klausuren", "klausur_aufgaben.R"))

liste <- klausur_finden(args_pos[1], repo)
setwd(repo)  # Aufgabenpfade in der Liste sind relativ zur Repo-Wurzel
pfade <- klausur_aufgaben(liste)  # prüft fehlende/doppelte/buggy Aufgaben
klausur_bilder_sichern()  # sonst fehlen Abbildungen mit fig.alt/out.width
klausur_webhinweise_entfernen()  # Verweis auf die Datenwerk-Hinweise
name <- sub("\\.txt$", "", basename(liste))
# Texte für das Deckblatt landen in LaTeX: Sonderzeichen schützen
# (& % $ # _ { } ~ ^; Backslashes werden nicht verändert)
latex_text <- function(x) {
  x <- gsub("([&%$#_{}])", "\\\\\\1", x)
  x <- gsub("~", "\\textasciitilde{}", x, fixed = TRUE)
  gsub("^", "\\textasciicircum{}", x, fixed = TRUE)
}
titel_roh <- opt_text("titel", name)
kurs_roh <- opt_text("kurs", "")
institution_roh <- opt_text("institution", "")
titel <- latex_text(titel_roh)
kurs <- latex_text(kurs_roh)
institution <- latex_text(institution_roh)

if (length(pfade) > 45) {
  stop("exams2nops erlaubt höchstens 45 Aufgaben, die Liste hat ",
       length(pfade), ".", call. = FALSE)
}

# --- Vorab jede Aufgabe einzeln prüfen -------------------------------------

message("Prüfe ", length(pfade), " Aufgaben ...")
fehler <- character()
saetze <- setNames(rep(NA_integer_, length(pfade)), pfade)  # Zahlensätze je Aufgabe
freitext <- setNames(rep(FALSE, length(pfade)), pfade)
for (p in pfade) {
  e <- tryCatch({
    x <- suppressWarnings(exams::xexams(
      p, driver = list(sweave = list(quiet = TRUE), read = NULL)))
    m <- x[[1]][[1]]$metainfo
    if (!is.null(m$saetze)) saetze[p] <- as.integer(m$saetze)
    if (m$type %in% c("string", "num")) {
      freitext[p] <- TRUE
      NULL
    } else if (!m$type %in% c("schoice", "mchoice")) {
      sprintf("Typ %s (exams2nops braucht schoice, mchoice, string oder num)", m$type)
    } else if (length(m$solution) > 5) {
      sprintf("%d Antwortoptionen (exams2nops erlaubt höchstens 5)",
              length(m$solution))
    } else NULL
  }, error = function(e) conditionMessage(e))
  if (!is.null(e)) fehler <- c(fehler, sprintf("  %s: %s", p, e))
}
if (length(fehler)) {
  stop("Diese Aufgaben lassen sich nicht verarbeiten, keine PDFs:\n",
       paste(fehler, collapse = "\n"), call. = FALSE)
}

if (sum(freitext) > 3 || is.unsorted(freitext)) {
  stop("Freitextaufgaben: höchstens 3, und sie müssen am Ende der Liste stehen.",
       call. = FALSE)
}
if (any(freitext) && is.null(je_variante)) {
  stop("Die Klausur hat Freitextaufgaben und braucht --je-variante=<Exemplare je Variante>, ",
       "damit jeder Freitextbogen eine eigene Klausur-ID hat.", call. = FALSE)
}

# --- Seeds -------------------------------------------------------------------

# Eine Seed-Zahl pro Variante (Zeile) und Aufgabe (Spalte), aus --seed
set.seed(seed)
seeds <- matrix(sample.int(.Machine$integer.max, n_var * length(pfade)),
                nrow = n_var, ncol = length(pfade))
seeds <- klausur_saetze_zuordnen(seeds, saetze)
if (any(saetze < n_var, na.rm = TRUE)) {
  message("Hinweis: weniger Zahlensätze als Varianten (Sätze wiederholen sich) bei:\n",
          paste0("  ", pfade[which(saetze < n_var)], collapse = "\n"))
}

# --- Ausgabeordner -----------------------------------------------------------

ziel_dir <- file.path(klausur_ausgabe(liste, "pdf"), name)
unlink(ziel_dir, recursive = TRUE)
dir.create(ziel_dir, recursive = TRUE)

# --- LaTeX-Umgebung ---------------------------------------------------------

# hyperref: manche Aufgaben enthalten Links (\href).
# klausur-unicode.sty (in klausuren/): Unicode-Zeichen wie H₀ oder schmale
# Leerzeichen, die pdflatex sonst nicht kennt. TEXINPUTS macht es auffindbar.
Sys.setenv(TEXINPUTS = paste0(file.path(repo, "klausuren"), .Platform$path.sep,
                              Sys.getenv("TEXINPUTS")))

# --- Klausur (exams2nops) ----------------------------------------------------

# Mit --je-variante: erst alle Exemplare von Variante 1, dann von Variante 2 usw.
# Gleiche Seeds je Variante, also gleicher Inhalt mit fortlaufender Klausur-ID.
variante_von <- rep(seq_len(n_var), each = if (is.null(je_variante)) 1L else je_variante)
n_ex <- length(variante_von)
message("Rendere ", n_var, " Klausurvariante(n)",
        if (!is.null(je_variante)) sprintf(" in zusammen %d Exemplaren", n_ex),
        " mit exams2nops ...")
set.seed(seed)
klausur <- exams::exams2nops(
  pfade,
  n = n_ex,
  dir = ziel_dir,
  name = name,
  language = "de",
  title = titel,
  course = kurs,
  institution = institution,
  logo = NULL,  # kein R-Logo auf dem Deckblatt
  date = datum,
  reglength = reglength,
  points = 1,
  showpoints = FALSE,
  samepage = TRUE,
  duplex = TRUE,
  blank = leerseiten,
  seed = seeds[variante_von, , drop = FALSE],
  usepackage = c("hyperref", "klausur-unicode"),
  # Anführungszeichen, Bildbreite; auf dem Deckblatt steht über der Klausur-ID die
  # Variante (Kursfeld von exams2nops, hier je Exemplar überschrieben)
  header = c(as.list(c(klausur_latex_kopf, if (zusammenhalten) klausur_latex_zusammenhalten)), list(nopscourse = function(i) {
    sprintf("(%sVariante %d)", if (nzchar(kurs)) paste0(kurs, ", ") else "", variante_von[i])
  })),
  encoding = "UTF-8"
)

# --- Lösungen (exams2pdf, gleiche Seeds) -------------------------------------

message("Rendere die Lösungen ...")
set.seed(seed)
loesung <- exams::exams2pdf(
  pfade,
  n = n_var,
  dir = ziel_dir,
  name = paste0(name, "-loesung"),
  template = file.path(repo, "klausuren", "vorlage-loesung.tex"),
  header = list(Date = datum, Titel = titel, ID = function(i) as.character(i),
                AtBeginDocument = "\\shorthandoff{\"}"),
  seed = seeds,
  usepackage = c("hyperref", "klausur-unicode"),
  encoding = "UTF-8",
  quiet = TRUE
)

# --- Kontrolle: gleiche richtigen Antworten in Klausur und Lösung ----------

# Exemplare einer Variante dürfen sich nur in der Klausur-ID unterscheiden
inhalt <- function(variante) lapply(unname(variante), function(a) {
  list(a$question, a$questionlist, a$metainfo$solution)
})
erste <- match(seq_len(n_var), variante_von)
for (i in seq_len(n_ex)) {
  if (!identical(inhalt(klausur[[i]]), inhalt(klausur[[erste[variante_von[i]]]]))) {
    stop("Exemplar ", i, " weicht von Variante ", variante_von[i], " ab. ",
         "Die PDFs in ", ziel_dir, " nicht verwenden.", call. = FALSE)
  }
}
ids <- names(klausur)
klausur <- klausur[erste]

# Freitext: "-" statt 0/1; der Lösungstext wird unten eigens verglichen
antworten <- function(x) {
  t(sapply(x, function(variante) {
    sapply(variante, function(a) {
      if (a$metainfo$type %in% c("string", "num")) "-" else
        paste(as.integer(a$metainfo$solution), collapse = "")
    })
  }))
}
a_klausur <- antworten(klausur)
a_loesung <- antworten(loesung)
freitext_loesung <- function(x) {
  lapply(unname(x), function(v) {
    vapply(unname(v)[freitext], function(a) as.character(a$metainfo$solution), "")
  })
}
if (!identical(unname(a_klausur), unname(a_loesung)) ||
    !identical(freitext_loesung(klausur), freitext_loesung(loesung))) {
  stop("Klausur und Lösung passen nicht zusammen (unterschiedliche richtige ",
       "Antworten). Bitte melden; die PDFs in ", ziel_dir, " nicht verwenden.",
       call. = FALSE)
}

# Hat jede Variante den vorgesehenen Zahlensatz, in Klausur und Lösung?
saetze_soll <- outer(seq_len(n_var), unname(saetze), klausur_satz_soll)
if (!identical(klausur_saetze_gezogen(klausur), saetze_soll) ||
    !identical(klausur_saetze_gezogen(loesung), saetze_soll)) {
  stop("Die Zahlensätze sind nicht wie vorgesehen auf die Varianten verteilt. ",
       "Zieht die Aufgabe ihren Satz als erste Zufallszahl? Die PDFs in ",
       ziel_dir, " nicht verwenden.", call. = FALSE)
}

# --- Exemplare je Variante zu einer Druckdatei zusammenfassen ---------------

if (!is.null(je_variante)) {
  for (v in seq_len(n_var)) {
    einzeln <- file.path(ziel_dir, sprintf("%s%0*d.pdf", name, nchar(n_ex), which(variante_von == v)))
    druck <- file.path(ziel_dir, sprintf("%s-variante%d.pdf", name, v))
    if (length(einzeln) == 1) {
      file.rename(einzeln, druck)
    } else if (system2("pdfunite", shQuote(c(einzeln, druck))) == 0) {
      unlink(einzeln)
    } else {
      stop("pdfunite (Paket poppler-utils) fehlgeschlagen: ", druck, call. = FALSE)
    }
  }
}

# --- Protokoll ---------------------------------------------------------------

# Commit eines Repos und Warnung, wenn die benutzten Dateien davon abweichen
git_stand <- function(ordner, dateien) {
  commit <- tryCatch(
    system2("git", c("-C", shQuote(ordner), "rev-parse", "--short", "HEAD"),
            stdout = TRUE, stderr = FALSE),
    error = function(e) NA_character_, warning = function(w) NA_character_)
  sauber <- tryCatch(
    length(system2("git", c("-C", shQuote(ordner), "status", "--porcelain", "--",
                            shQuote(dateien)), stdout = TRUE, stderr = FALSE)) == 0,
    error = function(e) NA, warning = function(w) NA)
  paste0(commit, if (isTRUE(sauber)) "" else
    "  (ACHTUNG: Aufgabendateien mit nicht committeten Änderungen)")
}
ist_privat <- startsWith(pfade, "/")

aufgaben <- klausur_name(pfade)
breite <- max(nchar(aufgaben))
aufgaben_zeilen <- sprintf("%2d  %-*s  %s  %s", seq_along(pfade), breite,
                           aufgaben, unname(tools::md5sum(pfade)),
                           klausur_pfad_kurz(pfade))
loesungs_zeilen <- c(
  sprintf("%2s  %-*s  %s", "Nr", breite, "Aufgabe",
          paste(sprintf("%-8s", paste0("Var. ", seq_len(n_var))), collapse = " ")),
  sprintf("%2d  %-*s  %s", seq_along(pfade), breite, aufgaben,
          apply(a_klausur, 2, function(sp) paste(sprintf("%-8s", sp), collapse = " ")))
)
freitext_zeilen <- if (any(freitext)) c(
  "",
  "Freitextaufgaben (Antwort je Variante, Bewertung siehe Lösungen):",
  unlist(lapply(seq_len(sum(freitext)), function(i) {
    j <- which(freitext)[i]
    c(sprintf("%2d  %s", j, aufgaben[j]),
      sprintf("      Var. %d: %s", seq_len(n_var),
              vapply(freitext_loesung(klausur), `[`, "", i)))
  }))
)
mit_saetzen <- which(!is.na(saetze))
satz_zeilen <- if (length(mit_saetzen)) c(
  "",
  "Zahlensatz je Variante (Aufgaben mit mehreren Zahlensätzen):",
  sprintf("%2d  %-*s  %s", mit_saetzen, breite, aufgaben[mit_saetzen],
          apply(saetze_soll[, mit_saetzen, drop = FALSE], 2,
                function(sp) paste(sprintf("%-8d", sp), collapse = " ")))
)
optional <- function(name, wert) {
  if (nzchar(wert)) sprintf(" --%s=%s", name, shQuote(wert)) else ""
}

protokoll <- c(
  sprintf("Klausur:        %s", titel),
  sprintf("Liste:          %s", sub(paste0("^", repo, "/"), "", liste)),
  sprintf("Datum (Deckbl.): %s", datum),
  sprintf("Varianten:      %d", n_var),
  if (!is.null(je_variante)) c(
    sprintf("Exemplare:      %d je Variante, jedes mit eigener Klausur-ID", je_variante),
    sprintf("  Variante %d:   %s bis %s", seq_len(n_var), ids[erste],
            ids[erste + je_variante - 1L])),
  sprintf("Punkte:         %g", length(pfade)),
  sprintf("Seed:           %d", seed),
  sprintf("Gerendert am:   %s", format(Sys.time(), "%Y-%m-%d %H:%M")),
  sprintf("R:              %s", R.version.string),
  sprintf("R/exams:        %s", as.character(utils::packageVersion("exams"))),
  sprintf("Git-Commit:     %s", git_stand(repo, pfade[!ist_privat])),
  if (any(ist_privat)) {
    sprintf("Privates Repo:  %s", git_stand(klausur_privat(repo), pfade[ist_privat]))
  },
  "",
  "Neu erzeugen mit:",
  paste0(sprintf("  Rscript klausuren/klausur_pdf.R %s --n=%d --seed=%d --datum=%s",
                 name, n_var, seed, datum),
         optional("titel", if (identical(titel_roh, name)) "" else titel_roh),
         optional("kurs", kurs_roh), optional("institution", institution_roh),
         sprintf(" --reglength=%d", reglength),
         if (!is.null(leerseiten)) sprintf(" --leerseiten=%d", leerseiten) else "",
         if (zusammenhalten) " --zusammenhalten" else "",
         if (!is.null(je_variante)) sprintf(" --je-variante=%d", je_variante) else ""),
  "",
  "Aufgaben (Prüfsumme md5 der Datei zum Zeitpunkt des Renderns):",
  aufgaben_zeilen,
  "",
  "Richtige Antworten je Variante (0/1 je Option, in der gemischten Reihenfolge):",
  loesungs_zeilen,
  freitext_zeilen,
  satz_zeilen
)
writeLines(protokoll, file.path(ziel_dir, paste0(name, "-protokoll.txt")),
           useBytes = TRUE)

message("\nGeschrieben nach ", normalizePath(ziel_dir), ":\n  ",
        paste(sort(list.files(ziel_dir)), collapse = "\n  "))
