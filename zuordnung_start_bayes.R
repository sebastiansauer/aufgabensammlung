#!/usr/bin/env Rscript
# Traegt in aufgaben_tabelle.tsv (Spalte StartBayes) ein, in welchen Kapiteln
# des Buchs Start:Bayes eine Aufgabe aufgefuehrt ist.
#
# Quelle ist der Abschnitt "## Aufgaben" jedes Kapitels in ../04_start-bayes:
#   - Links auf datenwerk/posts/<name>/ (Papier-und-Bleistift-, Computer-Aufgaben)
#   - Links auf eine Datenwerk-Kategorie, wenn sie in einer dieser Listen stehen
#   - Quizaufgaben exr/<name>/ (Name in posts/ ueber import_start-bayes.tsv)
# Auskommentierte Eintraege zaehlen nicht. Mehrere Kapitel stehen in
# Buchreihenfolge, getrennt durch ", ". Leer heisst: in keinem Kapitel
# aufgefuehrt (nicht: passt zu keinem). Die Probeklausur ist kein Kapitel.
# Eine Kapiteldatei, die in _quarto.yml nicht eingebunden ist (0700-ppv.qmd),
# steht nur bei Aufgaben, die sonst kein Kapitel auffuehrt.
#
# Die Spalte wird komplett neu geschrieben, also nicht von Hand aendern.
#
# Aufruf:  Rscript zuordnung_start_bayes.R            # Trockenlauf
#          Rscript zuordnung_start_bayes.R --apply    # schreibt die Tabelle
#          --buch=<ordner>  statt ../04_start-bayes

args <- commandArgs(trailingOnly = TRUE)
skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
buch <- sub("^--buch=", "", grep("^--buch=", args, value = TRUE))
if (length(buch)) buch <- normalizePath(buch, mustWork = TRUE)
setwd(dirname(normalizePath(skript)))
if (!length(buch)) buch <- normalizePath("../04_start-bayes", mustWork = TRUE)

tab <- read.delim("aufgaben_tabelle.tsv", quote = "", colClasses = "character",
                  encoding = "UTF-8", check.names = FALSE)
ordner <- sub("^posts(_buggy)?/([^/]+)/.*$", "\\2", tab$pfad)
imp <- read.delim("import_start-bayes.tsv", quote = "", colClasses = "character")
imp <- imp[grepl("^posts/", imp$ziel_oder_treffer), ]
imp_ziel <- setNames(sub("^posts/([^/]+)/.*$", "\\1", imp$ziel_oder_treffer),
                     sub("/.*$", "", imp$quelle))

treffer <- function(muster, text) {
  m <- regmatches(text, gregexpr(muster, text, perl = TRUE))
  unlist(m)
}

# Vergleichsform eines Namens: klein, Umlaute ausgeschrieben (Links im Buch
# schreiben "unmöglich", der Ordner heisst "unmoeglich")
schluessel <- function(x) {
  x <- tolower(x)
  for (u in list(c("\u00e4", "ae"), c("\u00f6", "oe"), c("\u00fc", "ue"), c("\u00df", "ss"))) {
    x <- gsub(u[1], u[2], x, fixed = TRUE)
  }
  x
}

# Schluessel aller Aufgaben, die ein Kapitel auffuehrt
aufgaben_im_kapitel <- function(datei) {
  z <- readLines(datei, warn = FALSE, encoding = "UTF-8")
  von <- grep("^## Aufgaben\\s*(\\{.*)?$", z)
  if (!length(von)) return(character(0))
  # ein "# Kommentar" in einem Code-Chunk beendet den Abschnitt nicht
  code <- cumsum(grepl("^\\s*```", z)) %% 2 == 1
  ende <- grep("^##? ", z); ende <- ende[ende > von[1] & !code[ende]]
  bis <- c(ende, length(z) + 1)[1] - 1
  z <- z[von[1]:bis]
  z <- z[!grepl("^\\s*#[^#|]*exr/", z)]            # auskommentierte Quizaufgabe
  text <- gsub("(?s)<!--.*?-->", "", paste(z, collapse = "\n"), perl = TRUE)

  links <- treffer("(?<=datenwerk/posts/)[^/)\\s>]+", text)
  links <- vapply(links, utils::URLdecode, "")
  Encoding(links) <- "UTF-8"
  quiz <- treffer("(?<=exr/)[^/\"]+", text)
  umbenannt <- quiz %in% names(imp_ziel)
  quiz[umbenannt] <- imp_ziel[quiz[umbenannt]]

  # Kategorien nur aus den Listen unter ### (nicht die allgemeinen Hinweise davor)
  listen <- sub("(?s)^.*?\n### ", "", text, perl = TRUE)
  kat <- if (grepl("\n### ", text)) treffer("(?<=datenwerk/#category=)[^)\\s>]+", listen)
  per_kat <- vapply(strsplit(tab$categories, ",\\s*"), function(k) any(k %in% kat), NA)
  unique(schluessel(c(links, quiz, ordner[per_kat])))
}

kapitel <- list.files(buch, pattern = "^[0-9]{4}-.*\\.qmd$")
kapitel <- setdiff(kapitel, "1250-probeklausur.qmd")
yml <- grep("^\\s*- .*\\.qmd\\s*$", readLines(file.path(buch, "_quarto.yml"), warn = FALSE), value = TRUE)
im_buch <- intersect(trimws(sub("^\\s*- ", "", yml)), kapitel)
# Reihenfolge des Buchs; Kapiteldateien, die nicht eingebunden sind, zuletzt
kapitel <- c(im_buch, setdiff(kapitel, im_buch))
listen <- lapply(setNames(kapitel, kapitel), function(k) aufgaben_im_kapitel(file.path(buch, k)))

neu <- vapply(schluessel(ordner), function(o) {
  k <- kapitel[vapply(listen, function(l) o %in% l, NA)]
  if (any(k %in% im_buch)) k <- intersect(k, im_buch)
  paste(k, collapse = ", ")
}, "", USE.NAMES = FALSE)

for (k in kapitel) {
  message(sprintf("%-34s %3d Aufgaben", k, sum(listen[[k]] %in% schluessel(ordner))))
  fehlt <- setdiff(listen[[k]], schluessel(ordner))
  if (length(fehlt)) message("   ohne Tabellenzeile: ", paste(fehlt, collapse = ", "))
}
alt <- if ("StartBayes" %in% names(tab)) tab$StartBayes else rep("", nrow(tab))
message(sum(neu != ""), " von ", nrow(tab), " Aufgaben zugeordnet, ",
        sum(grepl(",", neu)), " davon mehreren Kapiteln; ",
        sum(alt != neu), " Zeilen geändert")

if ("--apply" %in% args) {
  tab$StartBayes <- neu
  spalten <- setdiff(names(tab), "StartBayes")
  tab <- tab[append(spalten, "StartBayes", after = match("Statistik1", spalten))]
  write.table(tab, "aufgaben_tabelle.tsv", sep = "\t", quote = FALSE,
              row.names = FALSE, na = "", fileEncoding = "UTF-8")
  message("aufgaben_tabelle.tsv geschrieben")
} else message("Trockenlauf, mit --apply schreiben")
