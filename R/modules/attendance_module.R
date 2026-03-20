# R/modules/attendance_module.R
# Page 1 – Attendance

# ── UI ────────────────────────────────────────────────────────────────────────
attendanceUI <- function(id) {
  ns <- NS(id)

  tagList(
    # Upload panel
    card(
      class = "mb-4",
      card_header(
        class = "fw-semibold",
        icon("upload"), " Upload Attendance Data"
      ),
      card_body(
        layout_columns(
          col_widths = c(6, 6),
          fileInput(
            ns("file"),
            label     = "Choose CSV or Excel file",
            accept    = ACCEPT_TYPES,
            buttonLabel = "Browse…",
            placeholder = "No file selected"
          ),
          div(
            p(class = "text-muted small mb-1", "Expected columns:"),
            tags$ul(
              class = "text-muted small",
              tags$li(strong("Grade"), " – grade level or class name"),
              tags$li(strong("Month"), " – reporting month"),
              tags$li(strong("Enrolled"), " – total students enrolled"),
              tags$li(strong("Present"), " – students present"),
              tags$li(strong("Absent"), " – students absent"),
              tags$li(strong("AttendanceRate"), " – % present"),
              tags$li(strong("ChronicAbsent"), " – chronically absent count (optional)")
            ),
            downloadLink(ns("sample_dl"), "⬇ Download sample template"),
            class = "pt-2"
          )
        )
      )
    ),

    # Summary metrics row
    uiOutput(ns("metric_cards")),

    # Charts row
    layout_columns(
      col_widths = c(7, 5),
      plot_card("Monthly Attendance Rate by Grade", ns("trend_plot")),
      plot_card("Attendance Distribution", ns("dist_plot"))
    ),

    br(),

    # Chronic absenteeism + table
    layout_columns(
      col_widths = c(6, 6),
      plot_card("Chronic Absenteeism by Grade", ns("chronic_plot"), height = "320px"),
      table_card("Attendance Detail", ns("data_table"))
    )
  )
}

# ── Server ────────────────────────────────────────────────────────────────────
attendanceServer <- function(id) {
  moduleServer(id, function(input, output, session) {

    # Reactive data source
    att_data <- reactive({
      if (is.null(input$file)) {
        sample_attendance()
      } else {
        tryCatch(read_upload(input$file$datapath),
                 error = function(e) {
                   showNotification(paste("Error reading file:", e$message),
                                    type = "error")
                   sample_attendance()
                 })
      }
    })

    # Sample download
    output$sample_dl <- downloadHandler(
      filename = "attendance_template.csv",
      content  = function(file) {
        write.csv(sample_attendance()[1:5, ], file, row.names = FALSE)
      }
    )

    # Summary metric cards
    output$metric_cards <- renderUI({
      df <- att_data()
      avg_rate   <- round(mean(df$AttendanceRate, na.rm = TRUE), 1)
      tot_enroll <- sum(df$Enrolled, na.rm = TRUE)
      tot_absent <- sum(df$Absent, na.rm = TRUE)
      chron <- if ("ChronicAbsent" %in% names(df))
                  sum(df$ChronicAbsent, na.rm = TRUE) else NA

      layout_columns(
        col_widths = c(3, 3, 3, 3),
        metric_card("Avg Attendance Rate", paste0(avg_rate, "%"),
                    "Across all grades & months", "calendar-check", "primary"),
        metric_card("Total Enrolled",
                    format(tot_enroll, big.mark = ","),
                    "Student-month records", "people", "info"),
        metric_card("Total Absences",
                    format(tot_absent, big.mark = ","),
                    "Cumulative absences", "calendar-x", "warning"),
        metric_card("Chronic Absentees",
                    if (is.na(chron)) "N/A" else format(chron, big.mark = ","),
                    "≥10% days absent", "exclamation-triangle", "danger")
      )
    })

    # Trend chart
    output$trend_plot <- renderPlotly({
      df <- att_data()
      req("Grade" %in% names(df), "Month" %in% names(df),
          "AttendanceRate" %in% names(df))

      p <- df |>
        group_by(Grade, Month) |>
        summarise(Rate = mean(AttendanceRate, na.rm = TRUE), .groups = "drop") |>
        ggplot(aes(x = Month, y = Rate, color = Grade, group = Grade)) +
        geom_line(linewidth = 0.9) +
        geom_point(size = 2) +
        scale_color_manual(values = PALETTE) +
        scale_y_continuous(labels = percent_format(scale = 1),
                           limits = c(0, 105)) +
        labs(x = NULL, y = "Attendance Rate (%)", color = "Grade") +
        theme_minimal(base_size = 13)

      ggplotly(p) |> layout(legend = list(orientation = "v"))
    })

    # Distribution chart
    output$dist_plot <- renderPlotly({
      df <- att_data()
      req("AttendanceRate" %in% names(df))

      p <- df |>
        ggplot(aes(x = AttendanceRate, fill = after_stat(x))) +
        geom_histogram(bins = 20, color = "white") +
        scale_fill_gradient(low = "#E63757", high = "#00D97E") +
        labs(x = "Attendance Rate (%)", y = "Count") +
        guides(fill = "none") +
        theme_minimal(base_size = 13)

      ggplotly(p)
    })

    # Chronic absenteeism chart
    output$chronic_plot <- renderPlotly({
      df <- att_data()
      req("Grade" %in% names(df))

      if ("ChronicAbsent" %in% names(df)) {
        df_sum <- df |>
          group_by(Grade) |>
          summarise(ChronicAbsent = sum(ChronicAbsent, na.rm = TRUE),
                    Enrolled = sum(Enrolled, na.rm = TRUE), .groups = "drop") |>
          mutate(Rate = round(ChronicAbsent / Enrolled * 100, 1))

        p <- ggplot(df_sum, aes(x = reorder(Grade, -Rate), y = Rate,
                                fill = Rate)) +
          geom_col() +
          scale_fill_gradient(low = "#F6C343", high = "#E63757") +
          labs(x = "Grade", y = "Chronic Absence Rate (%)") +
          guides(fill = "none") +
          theme_minimal(base_size = 13)
      } else {
        df_sum <- df |>
          group_by(Grade) |>
          summarise(Rate = mean(AttendanceRate, na.rm = TRUE), .groups = "drop")

        p <- ggplot(df_sum, aes(x = reorder(Grade, Rate), y = Rate, fill = Grade)) +
          geom_col(show.legend = FALSE) +
          scale_fill_manual(values = PALETTE) +
          coord_flip() +
          labs(x = "Grade", y = "Avg Attendance Rate (%)") +
          theme_minimal(base_size = 13)
      }

      ggplotly(p)
    })

    # Data table
    output$data_table <- renderDT({
      datatable(
        att_data(),
        options = list(pageLength = 10, scrollX = TRUE,
                       dom = "Bfrtip", buttons = c("csv", "excel")),
        extensions = "Buttons",
        rownames = FALSE,
        class = "table table-sm table-hover"
      )
    })
  })
}
