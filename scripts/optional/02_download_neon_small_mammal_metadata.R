# 02_download_neon_small_mammal_metadata.R
# Input -> output: reads NEON hantavirus raw blood-testing site identifiers from
# data/raw/neon_hantavirus/rpt_bloodtesting.csv, downloads matching NEON small
# mammal box-trapping metadata from DP1.10072.001, and writes raw metadata CSV
# snapshots plus a download log to data/raw/neon_small_mammals/.
#
# This script is optional for the main manuscript tables and Figure 1. It supports
# future linkage of NEON hantavirus serology records to small mammal capture or
# species metadata using bloodSampleID where available.
#
# Do not commit .Renviron or any file containing NEON_TOKEN to GitHub.

library(here)
source(here::here("R", "utils.R"))

check_required_packages(c("neonUtilities", "readr", "purrr", "dplyr", "tibble"))

make_dirs(here::here("data", "raw", "neon_small_mammals"))

neon_token <- Sys.getenv("NEON_TOKEN")
if (identical(neon_token, "")) {
  stop("NEON_TOKEN is not set. Add it to your .Renviron file and restart R.", call. = FALSE)
}

# Optional reproducibility guard. Set NEON_RELEASE in .Renviron if a release tag
# is confirmed for the archived raw snapshot, e.g., NEON_RELEASE=RELEASE-2026.
neon_release <- Sys.getenv("NEON_RELEASE")

# Identify NEON sites represented in the hantavirus serology product so the
# optional small mammal metadata download remains aligned with the primary NEON
# DP1.10064.001 analysis layer.
blood <- readr::read_csv(
  here::here("data", "raw", "neon_hantavirus", "rpt_bloodtesting.csv"),
  show_col_types = FALSE
)

if (!"siteID" %in% names(blood)) {
  stop(
    "Expected column siteID was not found in data/raw/neon_hantavirus/rpt_bloodtesting.csv",
    call. = FALSE
  )
}

sites <- sort(unique(blood$siteID))

message("Downloading small mammal metadata for ", length(sites), " NEON sites.")
message("Sites: ", paste(sites, collapse = ", "))

# DP1.10072.001 = Small mammal box trapping. The intended linkage key to the
# hantavirus blood-testing data is bloodSampleID.
load_args <- list(
  dpID = "DP1.10072.001",
  site = sites,
  startdate = "2014-04",
  enddate = "2019-11",
  package = "expanded",
  token = neon_token,
  check.size = FALSE,
  progress = TRUE
)

if (!identical(neon_release, "")) {
  load_args$release <- neon_release
}

small_mammal_tables <- do.call(neonUtilities::loadByProduct, load_args)
table_names <- names(small_mammal_tables)

readr::write_lines(
  table_names,
  here::here("data", "raw", "neon_small_mammals", "table_names.txt")
)

purrr::walk(table_names, function(table_name) {
  if (is.data.frame(small_mammal_tables[[table_name]])) {
    readr::write_csv(
      small_mammal_tables[[table_name]],
      here::here("data", "raw", "neon_small_mammals", paste0(table_name, ".csv"))
    )
  }
})

download_log <- tibble::tibble(
  data_product = "DP1.10072.001",
  description = "NEON Small mammal box trapping",
  site_count = length(sites),
  sites = paste(sites, collapse = ", "),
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
  here::here("data", "raw", "neon_small_mammals", "download_log.csv")
)

message("Download complete.")
message("Tables saved to data/raw/neon_small_mammals/.")
message("Returned tables:")
print(table_names)
