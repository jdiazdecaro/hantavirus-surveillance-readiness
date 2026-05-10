# 03_curate_cdc_wonder_hantavirus.R
# Input -> output: reads the tab-delimited CDC WONDER NNDSS Annual Summary export
# saved as data/raw/cdc_wonder/NNDSS Annual Summary Data 2016-2023.xls and writes
# curated state-year, state summary, national summary, QC, and notes CSV files to
# data/processed/.

library(here)
source(here::here("R", "utils.R"))

check_required_packages(c("readr", "dplyr", "stringr", "janitor", "tidyr", "tibble"))

make_dirs(c(
  here::here("data", "raw", "cdc_wonder"),
  here::here("data", "processed")
))

# Expected WONDER export setup:
# - Database: NNDSS Annual Summary Data, 2016-2023
# - Group results by: Disease, Year, Regions/States
# - Measure: Case Counts
# - Disease filters: Hantavirus pulmonary syndrome; Hantavirus infection,
#   non-hantavirus pulmonary syndrome
# - Year filters: 2016-2023
wonder_raw <- readr::read_tsv(
  here::here("data", "raw", "cdc_wonder", "NNDSS Annual Summary Data 2016-2023.xls"),
  col_types = readr::cols(.default = readr::col_character()),
  na = c("", "NA")
) |>
  janitor::clean_names()

wonder_data <- wonder_raw |>
  dplyr::filter(!is.na(disease))

wonder_notes <- wonder_raw |>
  dplyr::filter(is.na(disease), !is.na(notes)) |>
  dplyr::select(notes)

readr::write_csv(
  wonder_notes,
  here::here("data", "processed", "cdc_wonder_hantavirus_2016_2023_notes.csv")
)

message("Rows in raw file: ", nrow(wonder_raw))
message("Rows with disease data: ", nrow(wonder_data))
message("Diseases included:")
print(unique(wonder_data$disease))
message("Years included:")
print(sort(unique(wonder_data$year)))

aggregate_geographies <- c(
  "United States", "New England", "Middle Atlantic", "East North Central",
  "West North Central", "South Atlantic", "East South Central",
  "West South Central", "Mountain", "Pacific"
)

state_year_raw <- wonder_data |>
  dplyr::filter(!regions_states %in% aggregate_geographies) |>
  dplyr::mutate(
    year = as.integer(year),
    state_raw = regions_states,
    state = dplyr::case_when(
      state_raw %in% c("New York (excluding New York City)", "New York City") ~ "New York",
      TRUE ~ state_raw
    ),
    case_count_numeric = suppressWarnings(as.numeric(case_count)),
    reporting_status = dplyr::case_when(
      stringr::str_detect(case_count, "Not Reportable") ~ "not_reportable",
      stringr::str_detect(case_count, "Not Available") ~ "not_available",
      !is.na(case_count_numeric) ~ "reported_numeric",
      TRUE ~ "other"
    )
  )

state_year <- state_year_raw |>
  dplyr::group_by(disease, year, state) |>
  dplyr::summarise(
    case_count = dplyr::if_else(
      all(is.na(case_count_numeric)),
      NA_real_,
      sum(case_count_numeric, na.rm = TRUE)
    ),
    any_not_reportable = any(reporting_status == "not_reportable"),
    any_not_available = any(reporting_status == "not_available"),
    raw_geography_rows = paste(unique(state_raw), collapse = "; "),
    raw_case_values = paste(unique(case_count), collapse = "; "),
    .groups = "drop"
  ) |>
  dplyr::arrange(disease, year, state)

readr::write_csv(
  state_year,
  here::here("data", "processed", "cdc_wonder_hantavirus_state_year_2016_2023.csv")
)

state_summary_long <- state_year |>
  dplyr::group_by(state, disease) |>
  dplyr::summarise(
    cases_2016_2023 = dplyr::if_else(
      all(is.na(case_count)),
      NA_real_,
      sum(case_count, na.rm = TRUE)
    ),
    years_with_reported_numeric_data = sum(!is.na(case_count)),
    years_not_reportable_or_unavailable = sum(any_not_reportable | any_not_available),
    .groups = "drop"
  ) |>
  dplyr::arrange(disease, dplyr::desc(cases_2016_2023), state)

readr::write_csv(
  state_summary_long,
  here::here("data", "processed", "cdc_wonder_hantavirus_state_summary_long_2016_2023.csv")
)

state_summary_wide <- state_summary_long |>
  dplyr::mutate(
    disease_short = dplyr::case_when(
      disease == "Hantavirus pulmonary syndrome" ~ "hps",
      disease == "Hantavirus infection, non-hantavirus pulmonary syndrome" ~ "non_hps_hantavirus",
      TRUE ~ janitor::make_clean_names(disease)
    )
  ) |>
  dplyr::select(state, disease_short, cases_2016_2023) |>
  tidyr::pivot_wider(
    names_from = disease_short,
    values_from = cases_2016_2023,
    names_glue = "{disease_short}_cases_2016_2023",
    values_fill = 0
  ) |>
  dplyr::mutate(
    total_hantavirus_cases_2016_2023 =
      hps_cases_2016_2023 + non_hps_hantavirus_cases_2016_2023
  ) |>
  dplyr::arrange(
    dplyr::desc(hps_cases_2016_2023),
    dplyr::desc(total_hantavirus_cases_2016_2023),
    state
  )

readr::write_csv(
  state_summary_wide,
  here::here("data", "processed", "cdc_wonder_hantavirus_state_summary_wide_2016_2023.csv")
)

national_summary <- wonder_data |>
  dplyr::filter(regions_states == "United States") |>
  dplyr::transmute(
    disease,
    year = as.integer(year),
    case_count = as.numeric(case_count)
  ) |>
  dplyr::arrange(disease, year)

readr::write_csv(
  national_summary,
  here::here("data", "processed", "cdc_wonder_hantavirus_national_summary_2016_2023.csv")
)

state_sum_by_year <- state_year |>
  dplyr::group_by(disease, year) |>
  dplyr::summarise(
    case_count_sum_states = sum(case_count, na.rm = TRUE),
    .groups = "drop"
  )

qc_national_vs_state_sum <- national_summary |>
  dplyr::left_join(state_sum_by_year, by = c("disease", "year")) |>
  dplyr::mutate(difference = case_count - case_count_sum_states)

readr::write_csv(
  qc_national_vs_state_sum,
  here::here("data", "processed", "cdc_wonder_hantavirus_qc_national_vs_state_sum_2016_2023.csv")
)

message("CDC WONDER curation complete. Outputs written to data/processed/.")
