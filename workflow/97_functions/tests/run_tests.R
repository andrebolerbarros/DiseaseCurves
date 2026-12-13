# Unit tests on tiny made-up inputs. Run from the project root: Rscript workflow/97_functions/tests/run_tests.R
suppressPackageStartupMessages(library(testthat))
options(project.root = normalizePath("."))   # test_dir() changes the working directory; tests use this
files <- list.files("workflow/97_functions/R", pattern = "\\.R$", full.names = TRUE)

# All files are sourced together, so a name defined twice would silently overwrite the first.
defined <- unlist(lapply(files, function(f) {
  e <- new.env()
  sys.source(f, envir = e)
  ls(e)
}))
if (anyDuplicated(defined)) stop("Defined in more than one file: ", paste(unique(defined[duplicated(defined)]), collapse = ", "))

invisible(lapply(files, source))
test_dir("workflow/97_functions/tests", reporter = "summary", stop_on_failure = TRUE)
