# Change log


## v0.1.1 release-preparation draft

### Added

- Added the user-provided optional NEON small mammal metadata download script as `scripts/optional/02_download_neon_small_mammal_metadata.R`.
- Converted the optional small mammal metadata script to use `here::here()`, shared dependency checks, `data/raw/neon_small_mammals/`, and optional `NEON_RELEASE` handling.
- Updated `README.md` and `data/raw/README.md` to document the optional NEON DP1.10072.001 data source and clarify that it is not required for the main manuscript tables or Figure 1.

## v0.1.0 release-preparation draft

### Modified

- Replaced hardcoded project-relative strings with `here::here()` paths.
- Added script-level header comments describing input and output for each pipeline step.
- Moved shared helper functions to `R/utils.R`.
- Removed automatic package installation from analysis scripts; dependencies should be managed with `renv`.
- Standardized output directories to `data/raw/`, `data/processed/`, and `output/`.
- Added inline comments at analytic thresholds:
  - `>=10` HPS cases during 2016-2023 for high-burden state selection.
  - `>=50` valid rodent serology tests for primary-layer NEON site eligibility.
- Removed debugging artifacts, including printed transformed map column names from the manuscript-output script.
- Added optional `NEON_RELEASE` environment-variable handling to the NEON download script without changing the original default behavior when the variable is unset.

### Added

- Added `scripts/02_prepare_neon_analysis_ready.R` because downstream scripts require `neon_hantavirus_site_seroprevalence_analysis_ready.csv` but the uploaded script set did not include the step that creates it.
- Added `scripts/99_record_session_info.R` to record `sessionInfo()` and installed package versions.
- Added `README.md` with project description, citation placeholder, medRxiv placeholder, agentic AI provenance boundary, data-source documentation, repository structure, installation instructions, and reproduction steps.
- Added `LICENSE` using the MIT License.
- Added `CITATION.cff` with Zenodo DOI, ORCiD, and repository placeholders.
- Added `.gitignore` for R/RStudio files, local credentials, generated outputs, and processed data.
- Added `data/raw/README.md` for raw data provenance.
- Added `project.Rproj` placeholder.

### Not resolved

- Exact installed CRAN package versions were not recoverable from the uploaded R scripts alone. Run `source("scripts/99_record_session_info.R")` and `renv::snapshot()` in the release R environment before tagging the GitHub/Zenodo release.
- The NEON release identifier was not specified in the original `loadByProduct()` call. Confirm the release tag associated with the archived raw snapshot and update README/CITATION metadata before release.
