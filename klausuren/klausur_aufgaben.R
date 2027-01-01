# Liest eine Klausurliste (klausuren/*.txt) ein und prüft sie.
#
# Rückgabe: Vektor der Aufgabenpfade in Klausurreihenfolge, direkt
# verwendbar für exams2moodle(), exams2pdf() usw. Aufgaben aus dem privaten
# Ordner (siehe klausur_privat()) haben dabei einen absoluten Pfad.
#
# Fehler, wenn eine Datei fehlt oder eine Aufgabe doppelt vorkommt.
# Warnung, wenn eine Aufgabe laut aufgaben_tabelle.tsv buggy ist.
#
# Aufruf aus dem Repo-Wurzelordner:
#   source("klausuren/klausur_aufgaben.R")
#   klausur_aufgaben("klausuren/probeklausur-2026-ws.txt")
#
# Übersicht, welche Aufgabe in welchen Klausuren steckt:
#   klausuren_uebersicht()

# Privater Ordner für echte Klausuren. Dieses Repo ist öffentlich; Klausurlisten,
# gerenderte Klausuren und noch geheime Aufgaben liegen deshalb im privaten Repo
# rexams-exams neben diesem Repo, auch mit Nummer davor wie 24_rexams-exams
# (anderer Ort: Umgebungsvariable KLAUSUR_PRIVAT).
# Geheime Aufgaben stehen dort wie hier in posts/<name>/<name>.rmd und in den
# Listen auch mit genau diesem Pfad: Zieht die Aufgabe nach der Klausur in dieses
# Repo um, bleibt die Liste gültig. Rückgabe: Pfad oder NULL.
klausur_privat <- function(repo = getwd()) {
  p <- Sys.getenv("KLAUSUR_PRIVAT")
  if (nzchar(p)) {
    if (!dir.exists(p)) stop("KLAUSUR_PRIVAT gibt es nicht: ", p, call. = FALSE)
    return(normalizePath(p))
  }
  p <- list.files(dirname(normalizePath(repo)), "^([0-9]+_)?rexams-exams$",
                  full.names = TRUE)
  p <- p[dir.exists(p)]
  if (length(p) > 1) {
    stop("Mehrere private Ordner, bitte KLAUSUR_PRIVAT setzen:\n  ",
         paste(p, collapse = "\n  "), call. = FALSE)
  }
  if (length(p)) normalizePath(p) else NULL
}

# Klausurlisten im privaten Ordner, ohne die Kopien in eingefrorenen Originalen.
# Klausurliste = .txt mit mindestens einer Zeile, die mit posts/ beginnt.
klausur_listen_privat <- function(privat) {
  if (is.null(privat)) return(character())
  d <- list.files(privat, "\\.txt$", recursive = TRUE)
  d <- file.path(privat, d[!grepl("_ORIGINAL[^/]*/|^__Archiv/", d)])
  d[vapply(d, function(f) {
    any(grepl("^\\s*posts/", readLines(f, warn = FALSE), useBytes = TRUE))
  }, logical(1))]
}

# Pfade aus der Liste (posts/...) -> Dateien: zuerst in repo, sonst im privaten
# Ordner (absoluter Pfad). NA, wenn es die Aufgabe nirgends gibt.
klausur_pfade_finden <- function(pfade, repo = getwd(), privat = klausur_privat(repo)) {
  hier <- file.exists(file.path(repo, pfade))
  if (is.null(privat)) return(ifelse(hier, pfade, NA_character_))
  p <- file.path(privat, pfade)
  dort <- file.exists(p)
  beide <- hier & dort
  verschieden <- pfade[beide][unname(tools::md5sum(file.path(repo, pfade[beide]))) !=
                                unname(tools::md5sum(p[beide]))]
  if (length(verschieden)) {
    stop("Diese Aufgaben gibt es hier und im privaten Ordner, aber mit ",
         "verschiedenem Inhalt:\n  ", paste(verschieden, collapse = "\n  "),
         call. = FALSE)
  }
  ifelse(hier, pfade, ifelse(dort, p, NA_character_))
}

# .../posts/<name>/<datei> -> posts/<name>/<datei> bzw. <name>
klausur_pfad_kurz <- function(pfad) sub("^.*/(posts/[^/]+/[^/]+)$", "\\1", pfad)
klausur_name <- function(pfad) sub("^posts/([^/]+)/.*$", "\\1", klausur_pfad_kurz(pfad))

klausur_aufgaben <- function(datei, tabelle = "aufgaben_tabelle.tsv") {
  zeilen <- readLines(datei, warn = FALSE, encoding = "UTF-8")
  zeilen <- trimws(sub("#.*$", "", zeilen))  # Kommentare entfernen
  pfade <- zeilen[zeilen != ""]

  gefunden <- klausur_pfade_finden(pfade)
  fehlend <- pfade[is.na(gefunden)]
  if (length(fehlend) > 0) {
    stop("Diese Aufgaben gibt es nicht:\n  ",
         paste(fehlend, collapse = "\n  "), call. = FALSE)
  }

  doppelt <- unique(pfade[duplicated(pfade)])
  if (length(doppelt) > 0) {
    stop("Diese Aufgaben stehen mehrfach in der Liste:\n  ",
         paste(doppelt, collapse = "\n  "), call. = FALSE)
  }

  if (file.exists(tabelle)) {
    tab <- utils::read.delim(tabelle, colClasses = "character",
                             encoding = "UTF-8")
    buggy <- pfade[pfade %in% tab$pfad[tab$buggy == "ja"]]
    if (length(buggy) > 0) {
      warning("Diese Aufgaben sind als buggy markiert:\n  ",
              paste(buggy, collapse = "\n  "), call. = FALSE)
    }
  }

  gefunden
}

klausuren_uebersicht <- function(ordner = "klausuren") {
  dateien <- c(list.files(ordner, pattern = "\\.txt$", full.names = TRUE),
               klausur_listen_privat(klausur_privat()))
  dateien <- dateien[basename(dateien) != "vorlage.txt"]
  teile <- lapply(dateien, function(d) {
    data.frame(pfad = klausur_pfad_kurz(klausur_aufgaben(d)),
               klausur = sub("\\.txt$", "", basename(d)))
  })
  do.call(rbind, c(list(data.frame(pfad = character(),
                                   klausur = character())), teile))
}

# --- Hilfen für die Render-Skripte (klausur_html.R, klausur_forms.R) -------

# Klausurliste suchen: relativ zum aktuellen Ordner, sonst in klausuren/, sonst
# (nur mit Namen) irgendwo im privaten Ordner; die Endung .txt ist optional.
# Gibt den absoluten Pfad zurück.
klausur_finden <- function(name, repo) {
  kandidaten <- c(name, paste0(name, ".txt"),
                  file.path(repo, "klausuren", name),
                  file.path(repo, "klausuren", paste0(name, ".txt")))
  gefunden <- kandidaten[file.exists(kandidaten) & !dir.exists(kandidaten)]
  if (length(gefunden) == 0) {
    gefunden <- klausur_listen_privat(klausur_privat(repo))
    gefunden <- gefunden[basename(gefunden) %in% c(name, paste0(name, ".txt"))]
    if (length(gefunden) > 1) {
      stop("Mehrere Klausurlisten heißen ", name, ", bitte den Pfad angeben:\n  ",
           paste(gefunden, collapse = "\n  "), call. = FALSE)
    }
  }
  if (length(gefunden) == 0) {
    stop("Klausurliste nicht gefunden: ", name, call. = FALSE)
  }
  normalizePath(gefunden[1])
}

# Ausgabeordner: immer neben der Liste. So landet eine private Klausur nie in
# diesem öffentlichen Repo. art: "pdf", "html" oder "moodle"
klausur_ausgabe <- function(liste, art) file.path(dirname(liste), art)

# Liest Kopfkommentar, Abschnitte und Zeilenkommentare einer Klausurliste.
# Rückgabe: list(kopf = Zeilen des Kopfkommentars,
#                info = data.frame(pfad, abschnitt, kommentar))
# Kopfkommentar: Kommentare bis zur letzten Leerzeile vor der ersten Aufgabe.
# Abschnitt: Kommentarzeile mit Leerzeile davor und Aufgabenpfad danach
# (auskommentierte Aufgaben dazwischen werden übersprungen).
klausur_struktur <- function(datei) {
  zeilen <- readLines(datei, warn = FALSE, encoding = "UTF-8")
  ist_pfad <- trimws(sub("#.*$", "", zeilen)) != ""
  ist_komm <- grepl("^\\s*#", zeilen)
  erste_aufgabe <- which(ist_pfad)[1]

  leer_davor <- which(trimws(zeilen[seq_len(erste_aufgabe - 1)]) == "")
  kopf_ende <- if (length(leer_davor)) max(leer_davor) - 1 else 0
  kopf <- zeilen[seq_len(kopf_ende)]
  kopf <- sub("^\\s*# ?", "", kopf[ist_komm[seq_len(kopf_ende)]])

  # Auskommentierte Aufgaben ("# posts/...") zählen dabei nicht: Sie dürfen
  # zwischen Abschnittskommentar und erster Aufgabe stehen.
  ist_aus <- grepl("^\\s*#\\s*posts/", zeilen)
  abschnitt <- character(length(zeilen))
  aktuell <- ""
  for (i in seq_along(zeilen)) {
    if (ist_komm[i] && !ist_aus[i] && (i == 1 || trimws(zeilen[i - 1]) == "")) {
      j <- i + 1
      while (j <= length(zeilen) && ist_aus[j]) j <- j + 1
      if (j <= length(zeilen) && ist_pfad[j]) {
        aktuell <- sub("^\\s*#\\s*", "", zeilen[i])
      }
    }
    abschnitt[i] <- aktuell
  }
  info <- data.frame(
    pfad = trimws(sub("#.*$", "", zeilen))[ist_pfad],
    abschnitt = abschnitt[ist_pfad],
    kommentar = ifelse(grepl("#", zeilen[ist_pfad]),
                       trimws(sub("^[^#]*#", "", zeilen[ist_pfad])), "")
  )
  list(kopf = kopf, info = info)
}

# Mit fig.alt, out.width oder fig.align schreibt knitr Abbildungen als HTML
# (<div class="figure">, <embed>, <img>) statt als Markdown. Im PDF fehlen sie
# dann ohne Fehlermeldung. Diese Optionen gelten deshalb beim Rendern für die
# Klausur nicht; in den Aufgaben bleiben sie stehen (Blog, Buch).
# Einmal vor dem ersten exams2*()- bzw. xexams()-Aufruf ausführen.
klausur_bilder_sichern <- function() {
  knitr::opts_hooks$set(fig.width = function(options) {  # läuft bei jedem Chunk
    options$fig.alt <- NULL
    options$out.width <- NULL
    options$out.height <- NULL
    options$fig.align <- "default"
    # Ohne Unterschrift setzt knitr "plot of chunk ..." ein; LaTeX macht daraus
    # eine Gleitabbildung, die von ihrer Aufgabe wegrutscht.
    if (is.null(options$fig.cap)) options$fig.cap <- ""
    # Mit Cache überspringt knitr in der zweiten Variante das Zeichnen: Das
    # Bild fehlt, und LaTeX bricht ab
    options$cache <- 0
    # include_graphics() leitet aus dpi eine Breite ab, also wieder <img>
    if (any(grepl("include_graphics", options$code))) options$dpi <- NA
    options
  })
}

# Viele Aufgaben verweisen auf die Hinweise-Seite des Datenwerks. Auf Papier ist
# das nutzlos, im Blog soll es bleiben: Der Listenpunkt fällt nur beim Rendern
# für den Druck weg, ebenso ein danach leeres "Hinweise:".
klausur_ohne_webhinweis <- function(text) {
  z <- strsplit(paste(text, collapse = "\n"), "\n", fixed = TRUE)[[1]]
  weg <- grepl("^\\s*[-*]\\s.*[Hh]inweise.*(datenwerk/Hinweise|des Datenwerk)", z)
  if (!any(weg)) return(text)
  z <- z[!weg]
  for (i in rev(grep("^\\s*\\**Hinweise?:?\\**:?\\s*$", z))) {
    rest <- z[-seq_len(i)]
    rest <- rest[nzchar(trimws(rest))]
    if (!length(rest) || grepl("^(Answerlist|Solution)\\s*$", rest[1])) z <- z[-i]
  }
  paste(z, collapse = "\n")
}
# Einmal vor dem ersten exams2*()- bzw. xexams()-Aufruf ausführen.
klausur_webhinweise_entfernen <- function() {
  # Mit einem eigenen Hook stellt knitr die Markdown-Ausgabe nicht mehr selbst
  # ein; ohne render_markdown() erscheinen R-Chunks als Fließtext statt als Code
  knitr::render_markdown()
  knitr::knit_hooks$set(document = klausur_ohne_webhinweis)
}

# LaTeX-Kopf für exams2nops(): " ist kein babel-Kurzbefehl (sonst wird aus
# `"NA"` im PDF NNA"), und zu breite Bilder werden auf Zeilenbreite verkleinert
# (\klausurbreite steht in klausur-unicode.sty). Kein \makeatother hier: Die
# nops-Vorlage braucht @ danach noch, sonst fehlen Titel und Klausur-ID.
klausur_latex_kopf <- c(
  "\\AtBeginDocument{\\shorthandoff{\"}}",
  "\\setkeys{Gin}{width=\\klausurbreite}"
)

# Zusätzlicher Kopf für klausur_pdf.R --zusammenhalten: Jede Aufgabe steht in einer
# minipage und wird nie über zwei Seiten getrennt. longtable (Tabellen aus pandoc)
# geht dort nicht und wird zu einer zentrierten tabular. pandoc schreibt die
# Fußlinie vor die Datenzeilen; sie wird dort unterdrückt und am Ende gesetzt.
# Eine Aufgabe, die höher als eine Seite ist, läuft unten hinaus (LaTeX-Meldung
# "Overfull \\vbox"): PDFs ansehen.
klausur_latex_zusammenhalten <- c(
  "\\let\\klausurfusslinie\\bottomrule",
  paste0(
    "\\renewenvironment{longtable}[2][]{\\par\\smallskip\\begingroup\\centering",
    "\\def\\bottomrule{}\\def\\endhead{}\\def\\endfirsthead{}\\def\\endfoot{}\\def\\endlastfoot{}",
    "\\begin{tabular}{#2}}{\\klausurfusslinie\\end{tabular}\\par\\endgroup\\smallskip}"),
  paste0(
    "\\renewenvironment{question}{\\item\\begin{minipage}[t]{\\linewidth}",
    # minipage setzt die Listentiefe zurück; ohne sie wären die Optionen zu weit gesetzt
    "\\csname @listdepth\\endcsname=1\\relax",
    "\\setlength{\\parskip}{0.7ex plus0.1ex minus0.1ex}}{\\end{minipage}\\par\\medskip}")
)

# Aufgaben mit mehreren festen Zahlensätzen --------------------------------
#
# Eine Aufgabe kann mehrere geprüfte Zahlensätze enthalten. Sie zieht ihren
# Satz mit satz <- sample(<Anzahl>, 1) als ERSTER Zufallsziehung und meldet
# Anzahl und gezogenen Satz in der Meta-information:
#   exextra[saetze,numeric]: 4
#   exextra[satz,numeric]: `r satz`
# (saetze ist ein data.frame mit einer Zeile je Satz). Allein gerendert ist der
# Satz zufällig. Für eine Klausur sucht klausur_saetze_zuordnen() Seeds, mit
# denen Variante 1 Satz 1 bekommt, Variante 2 Satz 2 usw.; gibt es mehr
# Varianten als Sätze, geht es wieder bei Satz 1 los.

# Satz, den Variante v (1, 2, ...) bei k Sätzen bekommen soll
klausur_satz_soll <- function(v, k) (v - 1L) %% k + 1L

# seeds: Matrix Variante x Aufgabe; saetze: Anzahl Sätze je Aufgabe (NA = keine).
# Seeds von Aufgaben ohne Sätze bleiben unverändert.
klausur_saetze_zuordnen <- function(seeds, saetze) {
  for (j in which(!is.na(saetze))) {
    for (v in seq_len(nrow(seeds))) {
      s <- seeds[v, j]
      repeat {
        set.seed(s)
        if (sample(saetze[j], 1) == klausur_satz_soll(v, saetze[j])) break
        s <- if (s >= .Machine$integer.max) 1L else s + 1L
      }
      seeds[v, j] <- s
    }
  }
  seeds
}

# Gezogene Sätze aus dem Ergebnis von exams2nops()/exams2pdf():
# Matrix Variante x Aufgabe, NA bei Aufgaben ohne Sätze
klausur_saetze_gezogen <- function(x) {
  do.call(rbind, lapply(unname(x), function(variante) {
    vapply(unname(variante), function(a) {
      if (is.null(a$metainfo$satz)) NA_integer_ else as.integer(a$metainfo$satz)
    }, integer(1))
  }))
}
