# Raw data provenance

This directory is intended to hold frozen public data snapshots used for the manuscript analysis. These files should be archived with the Zenodo release when permitted by source data terms.

## CDC WONDER NNDSS annual summary data

- Source: CDC WONDER, NNDSS Annual Summary Data, 2016-2023
- URL: https://wonder.cdc.gov/nndss-annual-summary.html
- Access date: 2026-05-08
- Expected file: `data/raw/cdc_wonder/NNDSS Annual Summary Data 2016-2023.xls`
- Query setup:
  - Group Results By: Disease, Year, Regions/States
  - Measure: Case Counts
  - Years: 2016-2023
  - Diseases: Hantavirus pulmonary syndrome; Hantavirus infection, non-hantavirus pulmonary syndrome
  - Geography: all Regions/States

## NEON rodent pathogen status, hantavirus

- Source: National Ecological Observatory Network, Rodent pathogen status, hantavirus, DP1.10064.001
- URL: https://data.neonscience.org/data-products/DP1.10064.001
- Access date: 2026-05-08
- Expected directory: `data/raw/neon_hantavirus/`
- Expected key files:
  - `rpt_bloodtesting.csv`
  - `variables_10064.csv`
- Download parameters:
  - `dpID = "DP1.10064.001"`
  - `site = "all"`
  - `startdate = "2014-04"`
  - `enddate = "2019-11"`
  - `package = "expanded"`
- Release identifier: `TODO_CONFIRM`; the original script did not specify a release argument.

## Optional NEON small mammal box-trapping metadata

- Source: National Ecological Observatory Network, Small mammal box trapping, DP1.10072.001
- URL: https://data.neonscience.org/data-products/DP1.10072.001
- Access date: 2026-05-08, if downloaded with the optional script for this release
- Expected directory: `data/raw/neon_small_mammals/`
- Purpose: optional future linkage of hantavirus serology records to small mammal capture or species metadata where `bloodSampleID` is available
- Download parameters:
  - `dpID = "DP1.10072.001"`
  - `site = sites represented in data/raw/neon_hantavirus/rpt_bloodtesting.csv`
  - `startdate = "2014-04"`
  - `enddate = "2019-11"`
  - `package = "expanded"`
- Release identifier: `TODO_CONFIRM`; the optional uploaded script did not specify a release argument.
- Note: this optional data product is not required to reproduce the main manuscript tables or Figure 1.
