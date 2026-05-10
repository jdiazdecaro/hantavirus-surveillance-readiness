# 01_curate_neon_hantavirus.R
# Input -> output: reads the raw NEON rpt_bloodtesting.csv and variables_10064.csv
# files from data/raw/neon_hantavirus/ and writes curated sample-level,
# site-year, site-level, coordinate, QC, and data-dictionary CSV files to
# data/processed/.

library(here)
source(here::here("R", "utils.R"))

check_required_packages(c("readr", "dplyr", "lubridate", "stringr", "tibble"))

make_dirs(here::here("data", "processed"))

blood <- readr::read_csv(
  here::here("data", "raw", "neon_hantavirus", "rpt_bloodtesting.csv"),
  show_col_types = FALSE
)

variables <- readr::read_csv(
  here::here("data", "raw", "neon_hantavirus", "variables_10064.csv"),
  show_col_types = FALSE
)

message("Rows in raw blood testing table: ", nrow(blood))
message("Columns in raw blood testing table: ", ncol(blood))

required_cols <- c(
  "uid", "namedLocation", "domainID", "siteID", "decimalLatitude",
  "decimalLongitude", "plotID", "collectDate", "testedDate", "bloodSampleID",
  "sampleCondition", "testPathogenName", "testResult"
)

missing_cols <- setdiff(required_cols, names(blood))
if (length(missing_cols) > 0) {
  stop(
    "Missing expected columns from rpt_bloodtesting.csv: ",
    paste(missing_cols, collapse = ", "),
    call. = FALSE
  )
}

# Sample-level curation. Positive/negative testResult values define the clean
# serology denominator. Missing, insufficient, or ambiguous results are excluded
# from seroprevalence denominators but retained in the sample-level file.
individual_level <- blood |>
  dplyr::mutate(
    collect_year = lubridate::year(collectDate),
    collect_month = lubridate::month(collectDate),
    tested_year = lubridate::year(testedDate),
    sample_condition_clean = stringr::str_to_lower(sampleCondition),
    test_result_clean = stringr::str_to_lower(testResult),
    pathogen_clean = stringr::str_to_lower(testPathogenName),
    valid_serology_result = test_result_clean %in% c("positive", "negative"),
    seropositive = dplyr::case_when(
      test_result_clean == "positive" ~ 1L,
      test_result_clean == "negative" ~ 0L,
      TRUE ~ NA_integer_
    ),
    result_category = dplyr::case_when(
      test_result_clean == "positive" ~ "positive",
      test_result_clean == "negative" ~ "negative",
      is.na(testResult) ~ "missing_or_not_tested",
      TRUE ~ "other_or_ambiguous"
    )
  ) |>
  dplyr::select(
    uid, namedLocation, domainID, siteID, plotID, decimalLatitude,
    decimalLongitude, geodeticDatum, coordinateUncertainty, elevation,
    elevationUncertainty, collectDate, collect_year, collect_month, testedDate,
    tested_year, bloodSampleID, bloodSampleBarcode, sampleCondition,
    sample_condition_clean, testPathogenName, pathogen_clean, testResult,
    test_result_clean, valid_serology_result, seropositive, result_category,
    netOpticalDensity, agWellOpticalDensity, cAgWellOpticalDensity,
    laboratoryName, testProtocolVersion, dataQF, remarks, publicationDate,
    release
  )

readr::write_csv(
  individual_level,
  here::here("data", "processed", "neon_hantavirus_individual_level.csv")
)

qc_test_results <- individual_level |>
  dplyr::count(testPathogenName, sampleCondition, testResult, result_category, sort = TRUE)

readr::write_csv(
  qc_test_results,
  here::here("data", "processed", "neon_hantavirus_qc_test_result_counts.csv")
)

qc_by_site <- individual_level |>
  dplyr::group_by(domainID, siteID) |>
  dplyr::summarise(
    n_records = dplyr::n(),
    n_valid_serology = sum(valid_serology_result, na.rm = TRUE),
    n_positive = sum(seropositive == 1, na.rm = TRUE),
    n_negative = sum(seropositive == 0, na.rm = TRUE),
    n_missing_or_not_tested = sum(result_category == "missing_or_not_tested", na.rm = TRUE),
    apparent_seroprevalence = dplyr::if_else(
      n_valid_serology > 0,
      n_positive / n_valid_serology,
      NA_real_
    ),
    .groups = "drop"
  ) |>
  dplyr::arrange(dplyr::desc(apparent_seroprevalence), dplyr::desc(n_valid_serology))

readr::write_csv(
  qc_by_site,
  here::here("data", "processed", "neon_hantavirus_qc_by_site.csv")
)

site_year_seroprevalence <- individual_level |>
  dplyr::group_by(domainID, siteID, collect_year) |>
  dplyr::summarise(
    n_records = dplyr::n(),
    n_valid_serology = sum(valid_serology_result, na.rm = TRUE),
    n_positive = sum(seropositive == 1, na.rm = TRUE),
    n_negative = sum(seropositive == 0, na.rm = TRUE),
    n_missing_or_not_tested = sum(result_category == "missing_or_not_tested", na.rm = TRUE),
    apparent_seroprevalence = dplyr::if_else(
      n_valid_serology > 0,
      n_positive / n_valid_serology,
      NA_real_
    ),
    mean_latitude = mean(decimalLatitude, na.rm = TRUE),
    mean_longitude = mean(decimalLongitude, na.rm = TRUE),
    mean_elevation = mean(elevation, na.rm = TRUE),
    .groups = "drop"
  ) |>
  dplyr::arrange(siteID, collect_year)

readr::write_csv(
  site_year_seroprevalence,
  here::here("data", "processed", "neon_hantavirus_site_year_seroprevalence.csv")
)

site_seroprevalence <- individual_level |>
  dplyr::group_by(domainID, siteID) |>
  dplyr::summarise(
    n_records = dplyr::n(),
    first_collect_date = min(collectDate, na.rm = TRUE),
    last_collect_date = max(collectDate, na.rm = TRUE),
    n_years_sampled = dplyr::n_distinct(collect_year),
    n_valid_serology = sum(valid_serology_result, na.rm = TRUE),
    n_positive = sum(seropositive == 1, na.rm = TRUE),
    n_negative = sum(seropositive == 0, na.rm = TRUE),
    n_missing_or_not_tested = sum(result_category == "missing_or_not_tested", na.rm = TRUE),
    apparent_seroprevalence = dplyr::if_else(
      n_valid_serology > 0,
      n_positive / n_valid_serology,
      NA_real_
    ),
    mean_latitude = mean(decimalLatitude, na.rm = TRUE),
    mean_longitude = mean(decimalLongitude, na.rm = TRUE),
    mean_elevation = mean(elevation, na.rm = TRUE),
    .groups = "drop"
  ) |>
  dplyr::arrange(dplyr::desc(apparent_seroprevalence), dplyr::desc(n_valid_serology))

readr::write_csv(
  site_seroprevalence,
  here::here("data", "processed", "neon_hantavirus_site_seroprevalence.csv")
)

site_coordinates <- individual_level |>
  dplyr::group_by(domainID, siteID) |>
  dplyr::summarise(
    mean_latitude = mean(decimalLatitude, na.rm = TRUE),
    mean_longitude = mean(decimalLongitude, na.rm = TRUE),
    min_latitude = min(decimalLatitude, na.rm = TRUE),
    max_latitude = max(decimalLatitude, na.rm = TRUE),
    min_longitude = min(decimalLongitude, na.rm = TRUE),
    max_longitude = max(decimalLongitude, na.rm = TRUE),
    mean_coordinate_uncertainty = mean(coordinateUncertainty, na.rm = TRUE),
    mean_elevation = mean(elevation, na.rm = TRUE),
    n_plots = dplyr::n_distinct(plotID),
    n_records = dplyr::n(),
    .groups = "drop"
  ) |>
  dplyr::arrange(domainID, siteID)

readr::write_csv(
  site_coordinates,
  here::here("data", "processed", "neon_hantavirus_site_coordinates.csv")
)

data_dictionary <- variables |>
  dplyr::filter(table == "rpt_bloodtesting") |>
  dplyr::select(
    table, fieldName, description, dataType, units, downloadPkg, pubFormat,
    primaryKey, categoricalCodeName
  )

readr::write_csv(
  data_dictionary,
  here::here("data", "processed", "neon_hantavirus_data_dictionary.csv")
)

species_note <- tibble::tibble(
  output = "neon_hantavirus_site_species_year_seroprevalence.csv",
  status = "not_created",
  reason = paste(
    "rpt_bloodtesting.csv does not include scientificName, taxonID,",
    "species, or individualID fields. Species-specific seroprevalence",
    "requires linkage to a NEON small mammal capture/sample metadata table."
  )
)

readr::write_csv(
  species_note,
  here::here("data", "processed", "neon_hantavirus_species_output_note.csv")
)

message("NEON curation complete. Outputs written to data/processed/.")
