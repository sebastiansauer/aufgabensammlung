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
#
# Ergebnis in pdf/<liste>/ neben der Liste, also klausuren/pdf/<liste>/ (in
# .gitignore) oder im privaten Ordner:
#   <liste>1.pdf, <liste>2.pdf, ...        Klausurvarianten (exams2nops)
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
# optionen, nur schoice/mchoice. Das wird vorab geprüft.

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
leerseiten <- opt_zahl("leerseiten", NULL)  # NULL: Standard von exams2nops()
datum <- opt_text("datum", format(Sys.Date()))
args_pos <- args[!grepl("^--", args)]
aufruf <- paste("Aufruf: Rscript klausuren/klausur_pdf.R <klausurliste.txt>",
                "[--n=2] [--seed=1] [--titel=...] [--kurs=...] [--institution=...]",
                "[--datum=JJJJ-MM-TT] [--reglength=8] [--leerseiten=<zahl>]")
if (length(args_pos) != 1 || is.na(n_var) || n_var < 1 || is.na(seed) ||
    is.na(reglength) || isTRUE(is.na(leerseiten)) || isTRUE(leerseiten < 0) || is.na(as.Date(datum, optional = TRUE))) {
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
for (p in pfade) {
  e <- tryCatch({
    x <- suppressWarnings(exams::xexams(
      p, driver = list(sweave = list(quiet = TRUE), read = NULL)))
    m <- x[[1]][[1]]$metainfo
    if (!is.null(m$saetze)) saetze[p] <- as.integer(m$saetze)
    if (!m$type %in% c("schoice", "mchoice")) {
      sprintf("Typ %s (exams2nops braucht schoice oder mchoice)", m$type)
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

message("Rendere ", n_var, " Klausurvariante(n) mit exams2nops ...")
set.seed(seed)
klausur <- exams::exams2nops(
  pfade,
  n = n_var,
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
  seed = seeds,
  usepackage = c("hyperref", "klausur-unicode"),
  header = klausur_latex_kopf,  # Anführungszeichen, Bildbreite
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

antworten <- function(x) {
  t(sapply(x, function(variante) {
    sapply(variante, function(a) paste(as.integer(a$metainfo$solution), collapse = ""))
  }))
}
a_klausur <- antworten(klausur)
a_loesung <- antworten(loesung)
if (!identical(unname(a_klausur), unname(a_loesung))) {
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
         if (!is.null(leerseiten)) sprintf(" --leerseiten=%d", leerseiten) else ""),
  "",
  "Aufgaben (Prüfsumme md5 der Datei zum Zeitpunkt des Renderns):",
  aufgaben_zeilen,
  "",
  "Richtige Antworten je Variante (0/1 je Option, in der gemischten Reihenfolge):",
  loesungs_zeilen,
  satz_zeilen
)
writeLines(protokoll, file.path(ziel_dir, paste0(name, "-protokoll.txt")),
           useBytes = TRUE)

message("\nGeschrieben nach ", normalizePath(ziel_dir), ":\n  ",
        paste(sort(list.files(ziel_dir)), collapse = "\n  "))
