# ui.R

ui <- page_navbar(
  title = tags$span(
    tags$img(src = "logo.png", height = "28px", class = "me-2",
             onerror = "this.style.display='none'"),
    "Albert MEL Dashboard"
  ),
  id     = "main_nav",
  theme  = app_theme,
  bg     = "#2C7BE5",
  inverse = TRUE,
  collapsible = TRUE,

  # ── Header / footer ─────────────────────────────────────────────────────────
  header = tags$head(
    tags$link(rel = "stylesheet", href = "styles.css")
  ),
  footer = div(
    class = "text-center text-muted small py-2 border-top",
    "Albert MEL Dashboard Template  •  ",
    tags$a("GitHub", href = "https://github.com/mrudasingwa/albert-shiny-template",
           target = "_blank"),
    " •  Built with R Shiny & bslib"
  ),

  # ── Page 1: Attendance ───────────────────────────────────────────────────────
  nav_panel(
    title = tagList(icon("calendar-check"), " Attendance"),
    value = "attendance",
    div(
      class = "container-fluid py-3",
      h4(class = "mb-3 text-secondary",
         icon("calendar-check"), " Attendance Overview"),
      attendanceUI("att")
    )
  ),

  # ── Page 2: Performance ──────────────────────────────────────────────────────
  nav_panel(
    title = tagList(icon("award"), " Performance"),
    value = "performance",
    div(
      class = "container-fluid py-3",
      h4(class = "mb-3 text-secondary",
         icon("award"), " Academic Performance Overview"),
      performanceUI("perf")
    )
  ),

  # ── Page 3: Perceptions ──────────────────────────────────────────────────────
  nav_panel(
    title = tagList(icon("people"), " Perceptions"),
    value = "perceptions",
    div(
      class = "container-fluid py-3",
      h4(class = "mb-3 text-secondary",
         icon("people"), " Teacher & Student Perceptions"),
      perceptionsUI("percep")
    )
  ),

  # ── About nav link ───────────────────────────────────────────────────────────
  nav_spacer(),
  nav_item(
    tags$a(
      icon("info-circle"), " About",
      href = "#",
      `data-bs-toggle` = "modal",
      `data-bs-target` = "#aboutModal"
    )
  )
)
