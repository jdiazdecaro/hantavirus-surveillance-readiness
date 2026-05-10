# 04_create_surveillance_readiness_matrix.R
# Input -> output: combines curated CDC WONDER state summaries and NEON site-level
# serology support to produce state-level surveillance-readiness matrices in
# data/processed/.

library(here)
source(here::here("R", "utils.R"))

check_required_packages(c("readr", "dplyr", "stringr", "maps", "tidyr"))

make_dirs(here::here("data", "processed"))

cdc_state <- readr::read_csv(
  here::here("data", "processed", "cdc_wonder_hantavirus_state_summary_wide_2016_2023.csv"),
  show_col_types = FALSE
)

# Main matrix is restricted to U.S. states plus DC.
main_geographies <- c(state.name, "District of Columbia")

cdc_state_clean <- cdc_state |>
  dplyr::filter(state %in% main_geographies) |>
  dplyr::mutate(
    hps_cases_2016_2023_numeric = tidyr::replace_na(hps_cases_2016_2023, 0),
    non_hps_hantavirus_cases_2016_2023_numeric =
      tidyr::replace_na(non_hps_hantavirus_cases_2016_2023, 0),
    total_reported_numeric_hantavirus_cases_2016_2023 =
      hps_cases_2016_2023_numeric + non_hps_hantavirus_cases_2016_2023_numeric,
    hps_missing = is.na(hps_cases_2016_2023),
    non_hps_hantavirus_missing = is.na(non_hps_hantavirus_cases_2016_2023)
  )

neon_site <- readr::read_csv(
  here::here("data", "processed", "neon_hantavirus_site_seroprevalence_analysis_ready.csv"),
  show_col_types = FALSE
)

neon_site_state <- neon_site |>
  dplyr::mutate(
    state = maps::map.where(
      database = "state",
      x = mean_longitude,
      y = mean_latitude
    ),
    state = stringr::str_to_title(state),
    state = dplyr::case_when(
      state == "District Of Columbia" ~ "District of Columbia",
      TRUE ~ state
    )
  )

neon_state_support <- neon_site_state |>
  dplyr::filter(!is.na(state)) |>
  dplyr::group_by(state) |>
  dplyr::summarise(
    n_neon_hantavirus_sites = dplyr::n_distinct(siteID),
    n_neon_sites_primary_layer = sum(include_primary_site_layer, na.rm = TRUE),
    n_valid_rodent_serology_tests = sum(n_valid_serology, na.rm = TRUE),
    n_positive_rodent_serology_tests = sum(n_positive, na.rm = TRUE),
    max_site_apparent_seroprevalence = dplyr::if_else(
      all(is.na(apparent_seroprevalence)),
      NA_real_,
      max(apparent_seroprevalence, na.rm = TRUE)
    ),
    max_site_apparent_seroprevalence_primary_layer = {
      primary_values <- apparent_seroprevalence[
        include_primary_site_layer & !is.na(apparent_seroprevalence)
      ]
      if (length(primary_values) > 0) max(primary_values) else NA_real_
    },
    neon_site_ids = paste(sort(unique(siteID)), collapse = "; "),
    .groups = "drop"
  )

readiness_matrix <- cdc_state_clean |>
  dplyr::left_join(neon_state_support, by = "state") |>
  dplyr::mutate(
    dplyr::across(
      c(
        n_neon_hantavirus_sites,
        n_neon_sites_primary_layer,
        n_valid_rodent_serology_tests,
        n_positive_rodent_serology_tests
      ),
      ~ tidyr::replace_na(.x, 0)
    ),
    has_any_neon_hantavirus_site = n_neon_hantavirus_sites > 0,
    has_primary_layer_neon_site = n_neon_sites_primary_layer > 0,
    neon_support_category = dplyr::case_when(
      n_neon_hantavirus_sites == 0 ~ "no_neon_rodent_serology_site",
      n_neon_sites_primary_layer == 0 ~ "neon_site_low_denominator_only",
      n_neon_sites_primary_layer == 1 ~ "limited_neon_serology_support",
      n_neon_sites_primary_layer >= 2 ~ "multiple_neon_serology_sites",
      TRUE ~ "unknown"
    ),
    hps_burden_category_2016_2023 = dplyr::case_when(
      hps_cases_2016_2023_numeric >= 20 ~ "high_hps_burden",
      # Analytic/manuscript threshold: >=10 HPS cases during 2016-2023 defines
      # states considered high-burden for the Table 1 readiness assessment.
      hps_cases_2016_2023_numeric >= 10 ~ "moderate_hps_burden",
      hps_cases_2016_2023_numeric > 0 ~ "low_hps_burden",
      hps_cases_2016_2023_numeric == 0 ~ "no_reported_hps",
      TRUE ~ "unknown"
    ),
    surveillance_alignment_category = dplyr::case_when(
      hps_burden_category_2016_2023 %in% c("high_hps_burden", "moderate_hps_burden") &
        !has_primary_layer_neon_site ~ "human_burden_without_strong_open_rodent_serology_support",
      hps_burden_category_2016_2023 %in% c("high_hps_burden", "moderate_hps_burden") &
        has_primary_layer_neon_site ~ "human_burden_with_some_open_rodent_serology_support",
      hps_burden_category_2016_2023 %in% c("low_hps_burden", "no_reported_hps") &
        has_primary_layer_neon_site ~ "rodent_serology_support_with_low_human_burden",
      TRUE ~ "low_human_burden_and_limited_or_no_open_rodent_serology_support"
    )
  ) |>
  dplyr::arrange(
    dplyr::desc(hps_cases_2016_2023_numeric),
    dplyr::desc(n_valid_rodent_serology_tests),
    state
  )

readr::write_csv(
  readiness_matrix,
  here::here("data", "processed", "hantavirus_state_surveillance_readiness_matrix.csv")
)

manuscript_table <- readiness_matrix |>
  dplyr::select(
    state,
    hps_cases_2016_2023 = hps_cases_2016_2023_numeric,
    non_hps_hantavirus_cases_2016_2023 = non_hps_hantavirus_cases_2016_2023_numeric,
    total_reported_numeric_hantavirus_cases_2016_2023,
    n_neon_hantavirus_sites,
    n_neon_sites_primary_layer,
    n_valid_rodent_serology_tests,
    n_positive_rodent_serology_tests,
    max_site_apparent_seroprevalence_primary_layer,
    hps_burden_category_2016_2023,
    neon_support_category,
    surveillance_alignment_category
  )

readr::write_csv(
  manuscript_table,
  here::here("data", "processed", "hantavirus_state_surveillance_readiness_manuscript_table.csv")
)

message("Created surveillance-readiness matrices in data/processed/.")
