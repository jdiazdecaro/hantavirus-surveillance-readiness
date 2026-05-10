# 02_prepare_neon_analysis_ready.R
# Input -> output: reads pooled NEON site-level seroprevalence from
# data/processed/neon_hantavirus_site_seroprevalence.csv and writes the
# analysis-ready site layer used by the readiness matrix and manuscript figures.

library(here)
source(here::here("R", "utils.R"))

check_required_packages(c("readr", "dplyr"))

make_dirs(here::here("data", "processed"))

site_seroprevalence <- readr::read_csv(
  here::here("data", "processed", "neon_hantavirus_site_seroprevalence.csv"),
  show_col_types = FALSE
)

analysis_ready <- site_seroprevalence |>
  dplyr::mutate(
    # Analytic threshold: primary-layer NEON sites are defined as sites with
    # >=50 valid rodent serology tests to support more stable site-level
    # seroprevalence estimation.
    include_primary_site_layer = n_valid_serology >= 50,
    denominator_category = dplyr::if_else(
      include_primary_site_layer,
      ">=50 valid tests",
      "<50 valid tests"
    )
  )

readr::write_csv(
  analysis_ready,
  here::here("data", "processed", "neon_hantavirus_site_seroprevalence_analysis_ready.csv")
)

message("Created data/processed/neon_hantavirus_site_seroprevalence_analysis_ready.csv")
