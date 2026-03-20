# global.R
# Loaded before ui.R and server.R — shared objects and helpers.
# When running via app.R this is sourced explicitly;
# when running via the multi-file ui.R + server.R approach Shiny sources
# global.R automatically before ui.R.

library(shiny)
library(bslib)
library(DT)
library(ggplot2)
library(plotly)
library(dplyr)
library(readr)
library(readxl)
library(scales)
library(tidyr)

# ── Theme ────────────────────────────────────────────────────────────────────
app_theme <- bs_theme(
  version    = 5,
  bootswatch = "flatly",
  primary    = "#2C7BE5",
  secondary  = "#6E84A3",
  success    = "#00D97E",
  warning    = "#F6C343",
  danger     = "#E63757",
  base_font  = font_google("Inter"),
  heading_font = font_google("Inter")
)

# ── Palette used across charts ────────────────────────────────────────────────
PALETTE <- c("#2C7BE5", "#00D97E", "#F6C343", "#E63757", "#6E84A3",
             "#27BCFD", "#FF7043", "#AB47BC")

# ── Accepted upload MIME types ────────────────────────────────────────────────
ACCEPT_TYPES <- c("text/csv",
                  "text/comma-separated-values",
                  "application/vnd.ms-excel",
                  "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                  ".csv", ".xls", ".xlsx")

# ── Helper: read uploaded file (CSV or Excel) ─────────────────────────────────
read_upload <- function(path) {
  ext <- tolower(tools::file_ext(path))
  if (ext %in% c("xls", "xlsx")) {
    readxl::read_excel(path)
  } else {
    readr::read_csv(path, show_col_types = FALSE)
  }
}

# ── Helper: value-box card ────────────────────────────────────────────────────
metric_card <- function(title, value, subtitle = NULL,
                        icon = "bar-chart", color = "primary") {
  card(
    class = paste0("text-bg-", color, " border-0"),
    card_body(
      div(
        class = "d-flex justify-content-between align-items-start",
        div(
          div(class = "fs-6 fw-semibold text-uppercase opacity-75 mb-1", title),
          div(class = "display-6 fw-bold lh-1", value),
          if (!is.null(subtitle))
            div(class = "small opacity-75 mt-1", subtitle)
        ),
        div(
          class = "fs-1 opacity-50",
          icon(icon, class = "bi")
        )
      )
    )
  )
}

# ── Helper: wrap a plotly chart in a card ─────────────────────────────────────
plot_card <- function(title, output_id, height = "350px", full_screen = TRUE) {
  card(
    full_screen = full_screen,
    card_header(class = "fw-semibold", title),
    card_body(
      plotlyOutput(output_id, height = height)
    )
  )
}

# ── Helper: wrap a DT table in a card ────────────────────────────────────────
table_card <- function(title, output_id, full_screen = TRUE) {
  card(
    full_screen = full_screen,
    card_header(class = "fw-semibold", title),
    card_body(
      DTOutput(output_id)
    )
  )
}

# ── Sample data generators (used when no file is uploaded) ───────────────────

sample_attendance <- function() {
  set.seed(42)
  grades   <- paste("Grade", c("K", 1:8))
  months   <- month.abb[1:10]
  expand.grid(Grade = grades, Month = months, stringsAsFactors = FALSE) |>
    mutate(
      Enrolled     = sample(20:35, n(), replace = TRUE),
      Present      = round(Enrolled * runif(n(), 0.82, 0.98)),
      Absent       = Enrolled - Present,
      AttendanceRate = round(Present / Enrolled * 100, 1),
      ChronicAbsent = round(Enrolled * runif(n(), 0.04, 0.15))
    )
}

sample_performance <- function() {
  set.seed(99)
  subjects <- c("Math", "Reading", "Science", "Writing")
  grades   <- paste("Grade", c(1:8))
  tibble(
    Grade          = rep(grades, each = length(subjects)),
    Subject        = rep(subjects, times = length(grades)),
    Proficient_Pct = round(runif(length(grades) * length(subjects), 45, 95), 1),
    Avg_Score      = round(runif(length(grades) * length(subjects), 60, 95), 1),
    Below_Basic    = round(runif(length(grades) * length(subjects), 5, 25), 1),
    Basic          = round(runif(length(grades) * length(subjects), 10, 30), 1),
    Proficient     = round(runif(length(grades) * length(subjects), 30, 50), 1),
    Advanced       = round(runif(length(grades) * length(subjects), 5, 25), 1)
  )
}

sample_perceptions <- function() {
  set.seed(7)
  questions <- c(
    "I feel safe at school",
    "My teacher explains clearly",
    "I have enough learning materials",
    "School is relevant to my future",
    "I receive helpful feedback",
    "I enjoy coming to school"
  )
  respondent_types <- c("Student", "Teacher")
  expand.grid(Question = questions, Respondent = respondent_types,
              stringsAsFactors = FALSE) |>
    mutate(
      Strongly_Agree  = round(runif(n(), 15, 45), 0),
      Agree           = round(runif(n(), 25, 40), 0),
      Neutral         = round(runif(n(), 5, 20), 0),
      Disagree        = round(runif(n(), 3, 15), 0),
      Strongly_Disagree = round(runif(n(), 2, 10), 0)
    ) |>
    mutate(Total = Strongly_Agree + Agree + Neutral + Disagree + Strongly_Disagree,
           Favorable_Pct = round((Strongly_Agree + Agree) / Total * 100, 1))
}

# ── Source page modules ───────────────────────────────────────────────────────
for (.f in list.files(file.path("R", "modules"),
                      pattern = "\\.R$", full.names = TRUE)) {
  source(.f, local = FALSE)
}
rm(.f)
