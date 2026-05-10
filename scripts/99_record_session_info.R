# 99_record_session_info.R
# Input -> output: records R session information and installed package versions for
# reproducibility documentation in output/session_info.txt and output/package_versions.csv.

library(here)
source(here::here("R", "utils.R"))

make_dirs(here::here("output"))

dependencies <- c(
  "here", "neonUtilities", "readr", "purrr", "dplyr", "lubridate",
  "stringr", "tibble", "janitor", "tidyr", "maps", "ggplot2", "usmap",
  "scales", "gt", "sf", "renv"
)

package_versions <- data.frame(
  package = dependencies,
  installed_version = vapply(
    dependencies,
    function(pkg) {
      if (requireNamespace(pkg, quietly = TRUE)) {
        as.character(utils::packageVersion(pkg))
      } else {
        NA_character_
      }
    },
    character(1)
  ),
  stringsAsFactors = FALSE
)

utils::write.csv(
  package_versions,
  here::here("output", "package_versions.csv"),
  row.names = FALSE
)

sink(here::here("output", "session_info.txt"))
print(sessionInfo())
sink()

message("Recorded output/package_versions.csv and output/session_info.txt")
