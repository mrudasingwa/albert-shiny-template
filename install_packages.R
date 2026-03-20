# install_packages.R
# Run this script once to install all required packages.

required_packages <- c(
  "shiny",
  "bslib",
  "DT",
  "ggplot2",
  "plotly",
  "dplyr",
  "readr",
  "readxl",
  "scales",
  "tidyr",
  "tools"   # base package, listed for completeness
)

new_packages <- required_packages[
  !required_packages %in% installed.packages()[, "Package"]
]

if (length(new_packages)) {
  install.packages(new_packages)
} else {
  message("All required packages are already installed.")
}
