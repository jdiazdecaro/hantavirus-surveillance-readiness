# 06_create_overlap_period_figure.R
# Input -> output: reads curated CDC WONDER state-year data and NEON site-year
# seroprevalence from data/processed/ and writes overlap-period 2016-2019 data
# layers plus the updated Figure 1 PNG/PDF to data/processed/ and output/figures/.

library(here)
source(here::here("R", "utils.R"))

check_required_packages(c("readr", "dplyr", "tidyr", "stringr", "ggplot2", "usmap", "scales"))

make_dirs(c(
  here::here("data", "processed"),
  here::here("output", "figures"),
  here::here("output", "tables")
))

cdc_state_year <- readr::read_csv(
  here::here("data", "processed", "cdc_wonder_hantavirus_state_year_2016_2023.csv"),
  show_col_types = FALSE
)

state_col <- pick_col(cdc_state_year, c("state", "State"))
year_col <- pick_col(cdc_state_year, c("year", "Year"))
disease_col <- pick_col(cdc_state_year, c("disease", "Disease", "condition", "Condition"))
count_col <- pick_col(cdc_state_year, c("case_count", "cases", "count", "Count", "reported_cases"))

cdc_hps_overlap <- cdc_state_year |>
  dplyr::mutate(
    state = .data[[state_col]],
    year = as.integer(.data[[year_col]]),
    disease = stringr::str_squish(.data[[disease_col]]),
    disease_clean = stringr::str_to_lower(disease),
    cases = as_count(.data[[count_col]])
  ) |>
  dplyr::filter(
    year >= 2016,
    year <= 2019,
    disease_clean == "hantavirus pulmonary syndrome"
  ) |>
  dplyr::group_by(state) |>
  dplyr::summarise(
    hps_cases_2016_2019 = sum(cases, na.rm = TRUE),
    .groups = "drop"
  )

readr::write_csv(
  cdc_hps_overlap,
  here::here("data", "processed", "cdc_wonder_hps_state_summary_2016_2019.csv")
)

message("CDC HPS overlap-period state summary:")
cdc_hps_overlap |>
  dplyr::arrange(dplyr::desc(hps_cases_2016_2019)) |>
  print(n = Inf)

message("CDC HPS total, 2016-2019:")
cdc_hps_overlap |>
  dplyr::summarise(total_hps_cases_2016_2019 = sum(hps_cases_2016_2019, na.rm = TRUE)) |>
  print()

neon_site_year <- readr::read_csv(
  here::here("data", "processed", "neon_hantavirus_site_year_seroprevalence.csv"),
  show_col_types = FALSE
)

site_col <- pick_col(neon_site_year, c("siteid", "siteID", "site_id"))
year_col <- pick_col(neon_site_year, c("year", "sample_year", "collect_year"))
lat_col <- pick_col(neon_site_year, c("mean_latitude", "latitude", "lat", "decimalLatitude"))
lon_col <- pick_col(neon_site_year, c("mean_longitude", "longitude", "lon", "decimalLongitude"))
valid_col <- pick_col(neon_site_year, c("n_valid_serology", "n_valid_tests", "n_valid_rodent_serology_tests", "n_valid"))
positive_col <- pick_col(neon_site_year, c("n_positive", "n_positive_tests", "n_positive_rodent_serology_tests", "n_positive_serology"))

neon_overlap_sites <- neon_site_year |>
  dplyr::mutate(
    siteid = .data[[site_col]],
    year = as.integer(.data[[year_col]]),
    lat = as.numeric(.data[[lat_col]]),
    lon = as.numeric(.data[[lon_col]]),
    n_valid_tests = as.numeric(.data[[valid_col]]),
    n_positive_tests = as.numeric(.data[[positive_col]])
  ) |>
  dplyr::filter(
    year >= 2016,
    year <= 2019,
    !is.na(lat),
    !is.na(lon)
  ) |>
  dplyr::group_by(siteid) |>
  dplyr::summarise(
    lat = mean(lat, na.rm = TRUE),
    lon = mean(lon, na.rm = TRUE),
    n_valid_tests_2016_2019 = sum(n_valid_tests, na.rm = TRUE),
    n_positive_tests_2016_2019 = sum(n_positive_tests, na.rm = TRUE),
    .groups = "drop"
  ) |>
  dplyr::filter(n_valid_tests_2016_2019 > 0) |>
  dplyr::mutate(
    apparent_seroprevalence_2016_2019 =
      n_positive_tests_2016_2019 / n_valid_tests_2016_2019,
    # Analytic threshold: primary-layer NEON sites are defined as sites with
    # >=50 valid rodent serology tests.
    primary_layer_eligible_2016_2019 = n_valid_tests_2016_2019 >= 50,
    primary_layer_label = dplyr::if_else(
      primary_layer_eligible_2016_2019,
      ">=50 valid tests",
      "<50 valid tests"
    )
  )

readr::write_csv(
  neon_overlap_sites,
  here::here("data", "processed", "neon_hantavirus_site_seroprevalence_2016_2019.csv")
)

message("NEON overlap-period site summary:")
neon_overlap_sites |>
  dplyr::arrange(dplyr::desc(n_valid_tests_2016_2019)) |>
  print(n = Inf)

states_map <- usmap::us_map(regions = "states") |>
  dplyr::left_join(cdc_hps_overlap, by = c("full" = "state")) |>
  dplyr::mutate(
    hps_cases_2016_2019 = tidyr::replace_na(hps_cases_2016_2019, 0),
    abbr = state.abb[match(full, state.name)]
  )

neon_points_map <- usmap::usmap_transform(
  neon_overlap_sites,
  input_names = c("lon", "lat")
)

message("NEON overlap sites before transform: ", nrow(neon_overlap_sites))
message("NEON overlap sites after transform: ", nrow(neon_points_map))
stopifnot(nrow(neon_overlap_sites) == nrow(neon_points_map))

state_labels <- states_map |>
  dplyr::filter(hps_cases_2016_2019 > 0, !is.na(abbr)) |>
  dplyr::mutate(hps_label = paste0(abbr, "\n", hps_cases_2016_2019))

caption_text <- stringr::str_wrap(
  paste(
    "State labels show state abbreviation and HPS case count when at least one case was reported.",
    "State-level human cases are from CDC WONDER NNDSS annual summary data.",
    "Rodent serology is from NEON DP1.10064.001.",
    "Seroprevalence reflects hantavirus-reactive serology among tested rodent blood samples,",
    "not strain-confirmed Sin Nombre virus infection."
  ),
  width = 120
)

figure1_overlap <- ggplot2::ggplot() +
  ggplot2::geom_sf(
    data = states_map,
    ggplot2::aes(fill = hps_cases_2016_2019),
    color = "white",
    linewidth = 0.25
  ) +
  ggplot2::geom_sf(
    data = neon_points_map,
    ggplot2::aes(
      size = n_valid_tests_2016_2019,
      color = apparent_seroprevalence_2016_2019,
      shape = primary_layer_label
    ),
    inherit.aes = FALSE,
    alpha = 0.90,
    stroke = 0.8
  ) +
  ggplot2::geom_sf_text(
    data = state_labels,
    ggplot2::aes(label = hps_label),
    inherit.aes = FALSE,
    size = 2.15,
    fontface = "bold",
    color = "black",
    lineheight = 0.85,
    check_overlap = TRUE
  ) +
  ggplot2::scale_fill_gradient(
    name = "State-level HPS cases\n2016-2019",
    low = "grey95",
    high = "grey20",
    breaks = scales::pretty_breaks(n = 4)
  ) +
  ggplot2::scale_size_area(
    name = "Number of valid\nrodent serology tests\n2016-2019",
    max_size = 7
  ) +
  ggplot2::scale_color_viridis_c(
    name = "Rodent seroprevalence\n2016-2019",
    labels = scales::percent_format(accuracy = 0.1),
    option = "C",
    end = 0.95,
    na.value = "grey70"
  ) +
  ggplot2::scale_shape_manual(
    name = "Site denominator",
    values = c("<50 valid tests" = 1, ">=50 valid tests" = 16)
  ) +
  ggplot2::guides(
    fill = ggplot2::guide_colorbar(
      position = "left",
      order = 1,
      barheight = grid::unit(38, "mm"),
      barwidth = grid::unit(4, "mm")
    ),
    color = ggplot2::guide_colorbar(
      position = "right",
      order = 1,
      barheight = grid::unit(35, "mm"),
      barwidth = grid::unit(4, "mm")
    ),
    size = ggplot2::guide_legend(
      position = "right",
      order = 2,
      title.theme = ggplot2::element_text(
        size = 8.2,
        margin = ggplot2::margin(t = 10, b = 4)
      ),
      override.aes = list(color = "grey20")
    ),
    shape = ggplot2::guide_legend(position = "right", order = 3)
  ) +
  ggplot2::labs(
    title = "Human HPS reports and NEON rodent hantavirus serology, 2016-2019",
    subtitle = "State-level HPS reports and NEON rodent serology are restricted to the overlapping surveillance period",
    caption = caption_text
  ) +
  ggplot2::coord_sf(datum = NA) +
  ggplot2::theme_void(base_size = 10) +
  ggplot2::theme(
    plot.title = ggplot2::element_text(face = "bold", size = 12, hjust = 0),
    plot.subtitle = ggplot2::element_text(size = 9, hjust = 0),
    plot.caption = ggplot2::element_text(size = 7, hjust = 0, lineheight = 1.05),
    legend.title = ggplot2::element_text(size = 8.2),
    legend.text = ggplot2::element_text(size = 7.5),
    legend.box = "vertical",
    legend.spacing.y = grid::unit(5, "mm"),
    plot.margin = ggplot2::margin(8, 16, 16, 16)
  )

ggplot2::ggsave(
  here::here("output", "figures", "figure1_overlap_hps_neon_2016_2019.png"),
  figure1_overlap,
  width = 9.8,
  height = 6.1,
  units = "in",
  dpi = 600
)

ggplot2::ggsave(
  filename = here::here("output", "figures", "figure1_overlap_hps_neon_2016_2019.pdf"),
  plot = figure1_overlap,
  width = 9.8,
  height = 6.1,
  units = "in",
  device = grDevices::cairo_pdf
)

message("Saved overlap-period Figure 1:")
message("output/figures/figure1_overlap_hps_neon_2016_2019.png")
message("output/figures/figure1_overlap_hps_neon_2016_2019.pdf")
