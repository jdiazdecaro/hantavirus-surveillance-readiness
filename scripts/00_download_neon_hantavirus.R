# 00_download_neon_hantavirus.R
# Input -> output: downloads NEON rodent pathogen status, hantavirus data product
# DP1.10064.001 from the NEON API and writes raw CSV snapshots plus a download log
# to data/raw/neon_hantavirus/.

library(here)
source(here::here("R", "utils.R"))

check_required_packages(c("neonUtilities", "readr", "purrr", "dplyr", "tibble"))

make_dirs(c(
  here::here("data", "raw", "neon_hantavirus"),
  here::here("data", "processed")
))

neon_token <- Sys.getenv("NEON_TOKEN")
if (identical(neon_token, "")) {
  stop("NEON_TOKEN is not set. Add it to your .Renviron file and restart R.", call. = FALSE)
}

# Optional reproducibility guard. The original analysis did not specify a release
# argument in loadByProduct(); set NEON_RELEASE in .Renviron if a release tag is
# confirmed for the archived raw snapshot, e.g., NEON_RELEASE=RELEASE-2026.
neon_release <- Sys.getenv("NEON_RELEASE")

load_args <- list(
  dpID = "DP1.10064.001",
  site = "all",
  startdate = "2014-04",
  enddate = "2019-11",
  package = "expanded",
  token = neon_token,
  check.size = TRUE
)

if (!identical(neon_release, "")) {
  load_args$release <- neon_release
}

hantavirus_tables <- do.call(neonUtilities::loadByProduct, load_args)
table_names <- names(hantavirus_tables)

readr::write_lines(
  table_names,
  here::here("data", "raw", "neon_hantavirus", "table_names.txt")
)

purrr::walk(table_names, function(table_name) {
  if (is.data.frame(hantavirus_tables[[table_name]])) {
    readr::write_csv(
      hantavirus_tables[[table_name]],
      here::here("data", "raw", "neon_hantavirus", paste0(table_name, ".csv"))
    )
  }
})

download_log <- tibble::tibble(
  data_product = "DP1.10064.001",
  description = "NEON Rodent pathogen status, hantavirus",
  site = "all",
  startdate = "2014-04",
  enddate = "2019-11",
  package = "expanded",
  release_identifier = ifelse(neon_release == "", "not_specified_in_original_script", neon_release),
  access_date = "2026-05-08",
  download_date = as.character(Sys.Date()),
  n_tables = length(table_names)
)

readr::write_csv(
  download_log,
  here::here("data", "raw", "neon_hantavirus", "download_log.csv")
)

message("Download complete.")
message("Tables saved to data/raw/neon_hantavirus/.")
