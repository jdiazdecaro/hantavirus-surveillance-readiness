# Utility functions used across the hantavirus surveillance-readiness pipeline.

check_required_packages <- function(packages) {
  missing_packages <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing_packages) > 0) {
    stop(
      "Missing required package(s): ", paste(missing_packages, collapse = ", "),
      "\nInstall dependencies with renv::restore() or install.packages().",
      call. = FALSE
    )
  }
  invisible(TRUE)
}

make_dirs <- function(paths) {
  for (path in paths) {
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
  }
  invisible(TRUE)
}

pick_col <- function(data, candidates) {
  hit <- intersect(candidates, names(data))[1]
  if (is.na(hit)) {
    stop(
      "Could not find any of these columns: ", paste(candidates, collapse = ", "),
      "\nAvailable columns are:\n", paste(names(data), collapse = ", "),
      call. = FALSE
    )
  }
  hit
}

as_count <- function(x) {
  x <- as.character(x)
  x <- stringr::str_replace_all(x, ",", "")
  x <- dplyr::na_if(x, "-")
  x <- dplyr::na_if(x, "Suppressed")
  x <- dplyr::na_if(x, "Unreliable")
  suppressWarnings(as.numeric(x))
}

normalize_names <- function(data) {
  data |>
    dplyr::rename_with(~ gsub("[^a-z0-9]+", "_", tolower(.x))) |>
    dplyr::rename_with(~ gsub("_$", "", .x))
}
