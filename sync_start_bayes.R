#!/usr/bin/env Rscript
# Synchronisiert die Aufgaben, die das Buch Start:Bayes einbindet, aus diesem
# Repo (Master) nach ../04_start-bayes/exr.
#
# Welche Aufgaben das Buch hat, bestimmt das Buch selbst: Jeder Ordner
# exr/<name>/ steht fuer eine Aufgabe, die Kapitel binden exr/<name>/<name>.Rmd
# per exams2forms() ein. Die Quelle in posts/ ergibt sich aus
#   1. import_start-bayes.tsv (Spalte ziel_oder_treffer, fuer importierte
#      Aufgaben und Dubletten mit anderem Namen), sonst
#   2. gleichem Namen: posts/<name>/<name>.rmd|qmd oder posts/<name>/index.qmd.
# Eine neue Aufgabe kommt ins Buch, indem man den leeren Ordner
# ../04_start-bayes/exr/<name>/ anlegt und dieses Skript mit --apply laufen laesst.
#
# Umformung: YAML-Kopf und fuehrende Leerzeilen entfallen; im Fliesstext (nicht in
# Code-Chunks, Inline-Code oder Meta-information) setzt buch_typografie() die
# Typografie des Buchs: schmales geschuetztes Leerzeichen (U+202F) in Abkuerzungen
# (z. B., d. h., ...) und zwischen Zahl und % bzw. Einheit. Sonst 1:1.
# Das Skript bricht ab, wenn eine Quelle noch ein Dezimalkomma {,} enthaelt
# (Konvention: Dezimalpunkt, siehe CLAUDE.md).
# exr-Ordner ohne Quelle werden gemeldet und nicht angefasst; es wird nichts
# geloescht. Nach --apply in ../04_start-bayes separat committen.
#
# Aufruf:  Rscript sync_start_bayes.R            # Trockenlauf (zeigt nur an)
#          Rscript sync_start_bayes.R --diff     # Trockenlauf mit Unterschieden
#          Rscript sync_start_bayes.R --apply    # schreibt die Dateien
#          --ziel=<ordner>  statt ../04_start-bayes/exr (z. B. eine Kopie zum Testen)

args  <- commandArgs(trailingOnly = TRUE)
apply <- "--apply" %in% args
zeige_diff <- "--diff" %in% args

skript_dir <- tryCatch(dirname(normalizePath(sub("^--file=", "",
  grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))), error = function(e) ".")
setwd(skript_dir)
ziel_arg <- sub("^--ziel=", "", grep("^--ziel=", args, value = TRUE))
ziel <- normalizePath(if (length(ziel_arg)) ziel_arg else "../04_start-bayes/exr", mustWork = TRUE)

imp <- read.delim("import_start-bayes.tsv", quote = "", stringsAsFactors = FALSE)
imp <- imp[imp$status %in% c("importiert", "dublette") & nzchar(imp$ziel_oder_treffer), ]
zuordnung <- setNames(imp$ziel_oder_treffer, sub("/.*$", "", imp$quelle))

tab <- read.delim("aufgaben_tabelle.tsv", quote = "", stringsAsFactors = FALSE)

quelle_fuer <- function(name) {
  if (name %in% names(zuordnung) && file.exists(zuordnung[[name]])) return(zuordnung[[name]])
  kand <- file.path("posts", name, c(paste0(name, c(".rmd", ".qmd")), "index.qmd"))
  kand <- kand[file.exists(kand)]
  if (length(kand)) kand[1] else NA_character_
}

ohne_yaml <- function(zeilen) {
  if (length(zeilen) && zeilen[1] == "---") {
    ende <- which(zeilen == "---")
    ende <- ende[ende > 1][1]
    if (!is.na(ende)) zeilen <- zeilen[-seq_len(ende)]
  }
  while (length(zeilen) && !nzchar(trimws(zeilen[1]))) zeilen <- zeilen[-1]
  zeilen
}

NNBSP <- "\u202f"
ABK <- c("z B", "d h", "u a", "u U", "o \u00c4", "z T", "s o", "s u", "v a", "m E", "i d R")
buch_typografie <- function(zeilen) {
  fliesstext <- function(x) {
    for (a in ABK) {
      t <- strsplit(a, " ")[[1]]
      muster <- paste0("(?<![\\p{L}.])", paste0(t, "\\.", collapse = "[ \u202f]?"))
      x <- gsub(muster, paste0(t, ".", collapse = NNBSP), x, perl = TRUE)
    }
    x <- gsub("(\\d)[ \u202f]?%(?!\\p{L})", paste0("\\1", NNBSP, "%"), x, perl = TRUE)
    gsub("(\\d)[ \u202f]?(cm|mm|km|kg|g|m)(?![\\p{L}\\d])", paste0("\\1", NNBSP, "\\2"), x, perl = TRUE)
  }
  code <- FALSE; meta <- FALSE
  for (i in seq_along(zeilen)) {
    z <- zeilen[i]
    if (grepl("^\\s*```", z)) { code <- !code; next }
    if (trimws(z) == "Meta-information") meta <- TRUE
    if (code || meta) next
    teile <- regmatches(z, gregexpr("`+[^`]*`+", z), invert = NA)[[1]]
    ungerade <- seq(1, length(teile), by = 2)
    teile[ungerade] <- fliesstext(teile[ungerade])
    zeilen[i] <- paste(teile, collapse = "")
  }
  zeilen
}

# exams2forms() knittet die Aufgabe innerhalb des Kapitels; Chunk-Labels der
# Aufgabe duerfen daher weder mit Labels des Kapitels noch mit denen anderer
# Aufgaben kollidieren (sonst "Duplicate chunk label"). Jeder R-Chunk bekommt
# deshalb das Praefix <name>-, unbenannte Chunks <name>-c1, <name>-c2, ...
eindeutige_labels <- function(zeilen, name) {
  k <- 0
  for (i in grep("^\\s*```\\{r[ ,}]", zeilen)) {
    m <- regmatches(zeilen[i], regexec("^(\\s*```\\{r)[ ,]*([^}]*)\\}(.*)$", zeilen[i]))[[1]]
    teile <- if (nzchar(m[3])) strsplit(m[3], ",")[[1]] else character(0)
    erstes <- trimws(teile[1])
    if (length(teile) && !grepl("=", erstes) && nzchar(erstes)) {
      label <- gsub("\\s+", "-", erstes); rest <- teile[-1]
      if (!startsWith(label, paste0(name, "-"))) label <- paste0(name, "-", label)
    } else {
      k <- k + 1; label <- paste0(name, "-c", k); rest <- teile
    }
    rest <- trimws(rest); rest <- rest[nzchar(rest)]
    zeilen[i] <- paste0(m[2], " ", paste(c(label, rest), collapse = ", "), "}", m[4])
  }
  zeilen
}

namen <- sort(list.dirs(ziel, full.names = FALSE, recursive = FALSE))
schreiben <- list(); status <- character(0); fehlt <- character(0); komma <- character(0); warn <- character(0)
for (n in namen) {
  q <- quelle_fuer(n)
  if (is.na(q)) { fehlt <- c(fehlt, n); next }
  neu <- eindeutige_labels(buch_typografie(ohne_yaml(readLines(q, encoding = "UTF-8", warn = FALSE))), n)
  if (any(grepl("[0-9]\\{,\\}[0-9]", neu))) komma <- c(komma, q)
  zrow <- tab[tab$pfad == q, ]
  if (nrow(zrow) && zrow$buggy[1] == "ja") warn <- c(warn, paste0(n, " (", q, " ist buggy)"))
  z <- file.path(ziel, n, paste0(n, ".Rmd"))
  alt <- if (file.exists(z)) readLines(z, encoding = "UTF-8", warn = FALSE) else NULL
  if (identical(alt, neu)) { status[n] <- "gleich"; next }
  status[n] <- if (is.null(alt)) "neu" else "geaendert"
  message(sprintf("%-10s %s  <-  %s", status[n], n, q))
  if (zeige_diff && !is.null(alt)) {
    tmp <- tempfile(fileext = ".Rmd"); writeLines(neu, tmp, useBytes = TRUE)
    system2("diff", c("-u", shQuote(z), shQuote(tmp)))
  }
  schreiben[[z]] <- neu
}

if (length(komma)) stop("Dezimalkomma {,} in: ", paste(komma, collapse = ", "),
                        "\nBitte zuerst in posts/ auf Dezimalpunkt umstellen. Nichts geschrieben.",
                        call. = FALSE)
if (apply) for (z in names(schreiben)) {
  dir.create(dirname(z), showWarnings = FALSE)
  con <- file(z, open = "w", encoding = "UTF-8"); writeLines(schreiben[[z]], con); close(con)
}
if (length(fehlt)) message("Ohne Quelle in posts/ (unveraendert): ", paste(fehlt, collapse = ", "))
if (length(warn)) message("Warnung: ", paste(warn, collapse = "; "))
tab_status <- table(factor(status, levels = c("gleich", "geaendert", "neu")))
message(sprintf("exr-Ordner: %d | gleich: %d | geaendert: %d | neu: %d | ohne Quelle: %d%s",
                length(namen), tab_status[["gleich"]], tab_status[["geaendert"]],
                tab_status[["neu"]], length(fehlt),
                if (apply) "" else "  (Trockenlauf, nichts geschrieben)"))
