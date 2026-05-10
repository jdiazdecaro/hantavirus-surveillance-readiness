# 05_create_manuscript_outputs.R
# Input -> output: reads the state-level readiness table and NEON site layer from
# data/processed/ and writes manuscript Table 1, high-burden summary statistics,
# and the original 2016-2023 HPS / 2014-2019 NEON map outputs to output/.

library(here)
source(here::here("R", "utils.R"))

check_required_packages(c("readr", "dplyr", "ggplot2", "usmap", "scales", "gt", "sf"))

make_dirs(c(
  here::here("output", "tables"),
  here::here("output", "figures")
))

readiness <- readr::read_csv(
  here::here("data", "processed", "hantavirus_state_surveillance_readiness_manuscript_table.csv"),
  show_col_types = FALSE
)

table1 <- readiness |>
  # Analytic threshold: high-burden states are states with >=10 HPS cases in
  # CDC WONDER during 2016-2023.
  dplyr::filter(hps_cases_2016_2023 >= 10) |>
  dplyr::arrange(dplyr::desc(hps_cases_2016_2023)) |>
  dplyr::mutate(
    interpretation = dplyr::case_when(
      state %in% c("New Mexico", "Washington", "Nevada") ~
        "High human burden; lacks strong open NEON rodent serology support",
      state == "Arizona" ~
        "High human burden; limited NEON support with no positives detected",
      neon_support_category == "multiple_neon_serology_sites" ~
        "High human burden; multiple NEON serology sites",
      TRUE ~ neon_support_category
    )
  ) |>
  dplyr::select(
    state,
    hps_cases_2016_2023,
    non_hps_hantavirus_cases_2016_2023,
    n_neon_hantavirus_sites,
    n_neon_sites_primary_layer,
    n_valid_rodent_serology_tests,
    n_positive_rodent_serology_tests,
    interpretation
  )

readr::write_csv(
  table1,
  here::here("output", "tables", "table1_high_burden_state_readiness.csv")
)

table1_gt <- table1 |>
  gt::gt() |>
  gt::tab_header(
    title = "Recent HPS burden and open NEON rodent hantavirus serology support among high-burden U.S. states, 2016-2023"
  ) |>
  gt::cols_label(
    state = "State",
    hps_cases_2016_2023 = "HPS cases, 2016-2023",
    non_hps_hantavirus_cases_2016_2023 = "Non-HPS hantavirus cases, 2016-2023",
    n_neon_hantavirus_sites = "NEON hantavirus sites",
    n_neon_sites_primary_layer = "Primary-layer NEON sites",
    n_valid_rodent_serology_tests = "Valid rodent serology tests",
    n_positive_rodent_serology_tests = "Positive rodent serology tests",
    interpretation = "Interpretation"
  ) |>
  gt::tab_source_note(
    source_note = "High-burden states were defined as states with at least 10 HPS cases reported in CDC WONDER NNDSS data during 2016-2023. Primary-layer NEON sites were defined as sites with at least 50 valid rodent serology tests."
  )

gt::gtsave(
  table1_gt,
  here::here("output", "tables", "table1_high_burden_state_readiness.html")
)

high_burden_summary <- table1 |>
  dplyr::summarise(
    n_high_burden_states = dplyr::n(),
    total_hps_cases = sum(hps_cases_2016_2023, na.rm = TRUE),
    states_without_strong_neon_support = sum(state %in% c("New Mexico", "Washington", "Nevada")),
    hps_cases_without_strong_neon_support = sum(
      hps_cases_2016_2023[state %in% c("New Mexico", "Washington", "Nevada")],
      na.rm = TRUE
    ),
    proportion_hps_cases_without_strong_neon_support =
      hps_cases_without_strong_neon_support / total_hps_cases
  )

readr::write_csv(
  high_burden_summary,
  here::here("output", "tables", "high_burden_summary_statistics.csv")
)

print(high_burden_summary)

neon_sites <- readr::read_csv(
  here::here("data", "processed", "neon_hantavirus_site_seroprevalence_analysis_ready.csv"),
  show_col_types = FALSE
) |>
  normalize_names() |>
  dplyr::mutate(
    lon = mean_longitude,
    lat = mean_latitude,
    n_valid_tests = n_valid_serology,
    n_positive_tests = n_positive,
    primary_layer = as.logical(include_primary_site_layer)
  ) |>
  dplyr::filter(!is.na(lon), !is.na(lat))

neon_sites_map <- usmap::usmap_transform(
  neon_sites,
  input_names = c("lon", "lat")
)

coords <- sf::st_coordinates(neon_sites_map$geometry)
neon_sites_map <- neon_sites_map |>
  dplyr::mutate(
    map_x = coords[, 1],
    map_y = coords[, 2]
  )

state_burden <- readiness |>
  dplyr::filter(!state %in% c("Alaska", "Hawaii")) |>
  dplyr::transmute(state, hps_cases_2016_2023)

figure1 <- usmap::plot_usmap(
  data = state_burden,
  values = "hps_cases_2016_2023",
  regions = "states",
  color = "white"
) +
  ggplot2::geom_point(
    data = neon_sites_map,
    ggplot2::aes(
      x = map_x,
      y = map_y,
      size = n_valid_tests,
      color = apparent_seroprevalence,
      shape = primary_layer
    ),
    alpha = 0.85
  ) +
  ggplot2::scale_fill_continuous(
    name = "HPS cases\n2016-2023",
    low = "grey90",
    high = "grey20",
    na.value = "grey95"
  ) +
  ggplot2::scale_size_continuous(
    name = "Valid rodent\nserology tests",
    range = c(1.5, 7)
  ) +
  ggplot2::scale_color_continuous(
    name = "Apparent rodent\nseroprevalence",
    labels = scales::percent_format(accuracy = 0.1)
  ) +
  ggplot2::scale_shape_manual(
    name = "Primary-layer\neligible site",
    values = c(`FALSE` = 1, `TRUE` = 16),
    labels = c(`FALSE` = "No", `TRUE` = "Yes")
  ) +
  ggplot2::labs(
    title = "Recent human HPS burden and historical NEON rodent hantavirus serology coverage",
    subtitle = "State-level HPS cases, 2016-2023, with NEON hantavirus serology sites from 2014-2019",
    caption = "State-level human cases from CDC WONDER NNDSS annual summary data. Rodent serology from NEON DP1.10064.001. Apparent seroprevalence reflects hantavirus-reactive serology among tested rodent blood samples, not strain-confirmed SNV infection."
  ) +
  ggplot2::theme_void() +
  ggplot2::theme(
    plot.title = ggplot2::element_text(face = "bold", size = 14),
    plot.subtitle = ggplot2::element_text(size = 10),
    plot.caption = ggplot2::element_text(size = 8, hjust = 0),
    legend.position = "right"
  )

ggplot2::ggsave(
  filename = here::here("output", "figures", "figure1_hps_burden_neon_serology_map.png"),
  plot = figure1,
  width = 11,
  height = 7,
  dpi = 300
)

ggplot2::ggsave(
  filename = here::here("output", "figures", "figure1_hps_burden_neon_serology_map.pdf"),
  plot = figure1,
  width = 11,
  height = 7
)

figure1
