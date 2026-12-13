# Shared helpers. Functions only: no top-level code that does work (sourced by notebooks and tests).

# Reads one YAML file, or every *.yml in a directory (config/params/), merged into one list.
# Duplicate top-level keys across files are an error (each step owns its own key).
load_params <- function(path) {
  files <- if (dir.exists(path)) sort(list.files(path, pattern = "\\.ya?ml$", full.names = TRUE)) else path
  if (length(files) == 0) stop("No parameter files in ", path, call. = FALSE)
  out <- list()
  for (f in files) {
    p <- yaml::read_yaml(f)
    dup <- intersect(names(out), names(p))
    if (length(dup)) stop("Parameter key(s) defined twice: ", paste(dup, collapse = ", "), " (", basename(f), ")", call. = FALSE)
    out <- c(out, p)
  }
  out
}

# Outcome column as a factor. Stops on a value that is not a known level, instead of turning it into NA.
as_outcome <- function(x, levels) {
  bad <- setdiff(unique(x[!is.na(x)]), levels)
  if (length(bad)) stop("Unknown outcome value(s): ", paste(bad, collapse = ", "), call. = FALSE)
  factor(x, levels = levels)
}

msg <- function(...) message(format(Sys.time(), "%H:%M:%S"), " | ", ...)

write_tsv <- function(df, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  write.table(df, path, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
}

read_tsv <- function(path, ...) read.delim(path, check.names = FALSE, stringsAsFactors = FALSE, ...)

# Built-in checks: FAIL stops the notebook, WARN is recorded. One row per check in `file`.
# `file` defaults to options(record_check.file = ...), set once in the notebook setup chunk.
record_check <- function(id, description, ok, detail = "", on_fail = c("stop", "warn"),
                         file = getOption("record_check.file")) {
  if (is.null(file)) stop("record_check(): set options(record_check.file = <path>) or pass `file`", call. = FALSE)
  on_fail <- match.arg(on_fail)
  status <- if (isTRUE(ok)) "PASS" else if (on_fail == "warn") "WARN" else "FAIL"
  row <- data.frame(check_id = id, description = description, status = status, detail = detail)
  old <- if (file.exists(file)) read_tsv(file) else row[0, ]
  write_tsv(rbind(old[old$check_id != id, , drop = FALSE], row), file)
  msg(id, " ", status, if (nzchar(detail)) paste0(" — ", detail))
  if (status == "FAIL") stop(sprintf("Check %s failed: %s (%s)", id, description, detail), call. = FALSE)
  invisible(status)
}

# Shared ggplot theme.
theme_sepsis <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      panel.grid.minor = element_blank(),
      strip.text       = element_text(face = "bold", size = base_size),
      legend.position  = "bottom",
      plot.title       = element_text(face = "bold", hjust = 0)
    )
}
