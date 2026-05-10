# Gaps in Public Hantavirus Surveillance Data for Spillover Forecasting, United States

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.20114844.svg)](https://doi.org/10.5281/zenodo.20114844)

This repository contains R code for a public surveillance data-readiness assessment supporting a medRxiv preprint on hantavirus surveillance data in the United States. The analysis curates publicly available CDC WONDER NNDSS annual summary data for hantavirus pulmonary syndrome (HPS) and non-HPS hantavirus infection during 2016-2023, curates NEON rodent hantavirus serology data from 2014-2019, generates state-level readiness tables, and produces map figures comparing human HPS reports with open rodent serology coverage.

## Author

J. Diaz-Decaro  
Black Swan Causal Labs, LLC

## Citation

Please cite the archived Zenodo release once available:

```bibtex
@software{diaz_decaro_hantavirus_readiness_2026,
  author       = {Diaz-Decaro, J.},
  title        = {Gaps in Public Hantavirus Surveillance Data for Spillover Forecasting, United States: Analysis Code},
  year         = {2026},
  publisher    = {Zenodo},
  version      = {v0.1.0},
  doi          = {10.5281/zenodo.20114844},
  url          = {https://github.com/jdiazdecaro/hantavirus-surveillance-readiness}
}
```

## Preprint

medRxiv preprint: `TODO: add medRxiv URL after posting`

## Provenance and scope boundary

This assessment originated during an effort to evaluate whether publicly available human and ecological surveillance data were sufficiently current, granular, and aligned to support agentic AI-assisted hantavirus spillover-risk modeling. This repository releases only the data-readiness assessment code and supporting documentation. Agentic AI scaffolding, orchestration logic, prompts, and model-building infrastructure are outside the scope of this repository and are not released here.

## Data sources and access dates

### CDC WONDER NNDSS annual summary data

- Source: CDC WONDER, NNDSS Annual Summary Data, 2016-2023
- URL: <https://wonder.cdc.gov/nndss-annual-summary.html>
- Access date: 2026-05-08
- Raw snapshot path: `data/raw/cdc_wonder/NNDSS Annual Summary Data 2016-2023.xls`
- Export note: the WONDER `.xls` export is tab-delimited text and is read using `readr::read_tsv()`.

Exact query parameters used for the analysis:

- Database: NNDSS Annual Summary Data, 2016-2023
- Group Results By: `Disease`, `Year`, `Regions/States`
- Measure: `Case Counts`
- Year filter: `2016-2023`
- Disease filter:
  - `Hantavirus pulmonary syndrome`
  - `Hantavirus infection, non-hantavirus pulmonary syndrome`
- Geography filter: all available `Regions/States`
- Export format: WONDER tab-delimited `.xls` export

The curation script excludes aggregate MMWR regions from the state-level analytic file and combines `New York City` with `New York (excluding New York City)` into `New York`.

### NEON rodent pathogen status, hantavirus

- Source: National Ecological Observatory Network. Rodent pathogen status, hantavirus, DP1.10064.001, RELEASE-2026.
- DOI: <https://doi.org/10.48443/3wj1-m636>
- URL: <https://data.neonscience.org/data-products/DP1.10064.001/RELEASE-2026>
- Access date: 2026-05-10
- Raw snapshot path: `data/raw/neon_hantavirus/`
- Product ID: `DP1.10064.001`
- Release identifier: `RELEASE-2026`
- Download call: `neonUtilities::loadByProduct(dpID = "DP1.10064.001", site = "all", startdate = "2014-04", enddate = "2019-11", package = "expanded", release = "RELEASE-2026")`

## Frozen data snapshots

For reproducibility, this repository is structured to include frozen raw data snapshots under `data/raw/`. These snapshots should be archived with the Zenodo release whenever license and data-use terms allow. Re-download scripts are included, but re-downloading from upstream sources should be treated as a secondary option because public data portals, release identifiers, export formats, and documentation can change over time.

See `data/raw/README.md` for source-specific provenance notes.

## Repository structure

```text
hantavirus-surveillance-readiness/
├── R/
│   └── utils.R                                      # Shared helper functions
├── scripts/
│   ├── 00_download_neon_hantavirus.R                # Optional NEON hantavirus re-download script
│   ├── 01_curate_neon_hantavirus.R                  # Curate NEON raw serology tables
│   ├── 02_prepare_neon_analysis_ready.R             # Add primary-layer NEON threshold flag
│   ├── 03_curate_cdc_wonder_hantavirus.R            # Curate CDC WONDER export
│   ├── 04_create_surveillance_readiness_matrix.R    # Combine human and rodent layers by state
│   ├── 05_create_manuscript_outputs.R               # Create Table 1 and original manuscript map
│   ├── 06_create_overlap_period_figure.R            # Create updated overlap-period Figure 1
│   ├── 99_record_session_info.R                     # Record sessionInfo() and package versions
│   └── optional/
│       └── 02_download_neon_small_mammal_metadata.R # Optional NEON mammal metadata download
├── data/
│   ├── raw/
│   │   ├── cdc_wonder/                              # Frozen CDC WONDER export
│   │   ├── neon_hantavirus/                         # Frozen NEON raw tables
│   │   └── neon_small_mammals/                       # Optional NEON mammal metadata snapshots
│   └── processed/                                   # Curated intermediate datasets
├── output/
│   ├── tables/                                      # Regenerated CSV/HTML tables
│   └── figures/                                     # Regenerated PNG/PDF figures
├── docs/                                            # Methodological notes and provenance files
├── README.md
├── LICENSE
├── CITATION.cff
├── .gitignore
└── project.Rproj
```

## Installation

The analysis was prepared for:

```text
R version 4.6.0 (2026-04-24)
```

### Required CRAN packages

The scripts use the following CRAN packages:

```text
here
neonUtilities
readr
purrr
dplyr
lubridate
stringr
tibble
janitor
tidyr
maps
ggplot2
usmap
scales
gt
sf
renv
```

Exact package versions should be pinned with `renv.lock` before the first public GitHub release. The exact installed versions cannot be recovered from the R source files alone. To capture the analysis environment used for release, run:

```r
install.packages("renv")
renv::init()
renv::snapshot()
source("scripts/99_record_session_info.R")
```

Then commit `renv.lock` and, if desired, include `output/session_info.txt` in the Zenodo archive.

To restore a locked environment after `renv.lock` has been committed:

```r
renv::restore()
```

## Reproduction

The preferred reproduction path uses frozen source-data snapshots already stored under `data/raw/`.

1. Clone the repository and open `project.Rproj`.
2. Restore the R package environment, if `renv.lock` is available:

   ```r
   renv::restore()
   ```

3. Confirm the required raw files are present:

   ```text
   data/raw/cdc_wonder/NNDSS Annual Summary Data 2016-2023.xls
   data/raw/neon_hantavirus/rpt_bloodtesting.csv
   data/raw/neon_hantavirus/variables_10064.csv
   ```

   Optional future species or capture-metadata linkage can be supported by running `scripts/optional/02_download_neon_small_mammal_metadata.R`. This optional script downloads NEON small mammal box-trapping product `DP1.10072.001` for the NEON sites represented in the hantavirus blood-testing table. It is not required to reproduce the main manuscript tables or figures.

4. Run the curation and analysis pipeline:

   ```r
   source("scripts/01_curate_neon_hantavirus.R")
   source("scripts/02_prepare_neon_analysis_ready.R")
   source("scripts/03_curate_cdc_wonder_hantavirus.R")
   source("scripts/04_create_surveillance_readiness_matrix.R")
   source("scripts/05_create_manuscript_outputs.R")
   source("scripts/06_create_overlap_period_figure.R")
   source("scripts/99_record_session_info.R")
   ```

5. Expected outputs:

   ```text
   data/processed/neon_hantavirus_individual_level.csv
   data/processed/neon_hantavirus_site_year_seroprevalence.csv
   data/processed/neon_hantavirus_site_seroprevalence.csv
   data/processed/neon_hantavirus_site_seroprevalence_analysis_ready.csv
   data/processed/cdc_wonder_hantavirus_state_year_2016_2023.csv
   data/processed/cdc_wonder_hantavirus_state_summary_wide_2016_2023.csv
   data/processed/hantavirus_state_surveillance_readiness_matrix.csv
   data/processed/hantavirus_state_surveillance_readiness_manuscript_table.csv
   data/processed/cdc_wonder_hps_state_summary_2016_2019.csv
   data/processed/neon_hantavirus_site_seroprevalence_2016_2019.csv
   output/tables/table1_high_burden_state_readiness.csv
   output/tables/table1_high_burden_state_readiness.html
   output/tables/high_burden_summary_statistics.csv
   output/figures/figure1_hps_burden_neon_serology_map.png
   output/figures/figure1_hps_burden_neon_serology_map.pdf
   output/figures/figure1_overlap_hps_neon_2016_2019.png
   output/figures/figure1_overlap_hps_neon_2016_2019.pdf
   output/package_versions.csv
   output/session_info.txt
   ```

Rough runtime is expected to be a few minutes when using frozen raw CSV snapshots. Re-downloading NEON data can take longer and may be affected by API rate limits.

## Optional NEON re-download

To re-download NEON data instead of using the frozen raw snapshot:

```r
Sys.setenv(NEON_TOKEN = "your-neon-token")
Sys.setenv(NEON_RELEASE = "RELEASE-2026")

source("scripts/00_download_neon_hantavirus.R")
```

The re-download script uses `NEON_RELEASE` to call the NEON product release explicitly. The re-download path is included for transparency but is not the preferred reproducibility path for the archived release.

## License

This R analysis code is released under the MIT License. See `LICENSE`.

The raw public data sources remain subject to their respective source terms, policies, and citation requirements.

## Contact and issue reporting

For issues, corrections, or questions, please open a GitHub issue at:

<https://github.com/jdiazdecaro/hantavirus-surveillance-readiness/issues>

Repository: <https://github.com/jdiazdecaro/hantavirus-surveillance-readiness>
