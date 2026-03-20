# R/modules/performance_module.R
# Page 2 – Academic Performance

# ── UI ────────────────────────────────────────────────────────────────────────
performanceUI <- function(id) {
  ns <- NS(id)

  tagList(
    # Upload panel
    card(
      class = "mb-4",
      card_header(class = "fw-semibold",
                  icon("upload"), " Upload Performance Data"),
      card_body(
        layout_columns(
          col_widths = c(6, 6),
          fileInput(
            ns("file"),
            label       = "Choose CSV or Excel file",
            accept      = ACCEPT_TYPES,
            buttonLabel = "Browse…",
            placeholder = "No file selected"
          ),
          div(
            p(class = "text-muted small mb-1", "Expected columns:"),
            tags$ul(
              class = "text-muted small",
              tags$li(strong("Grade"), " – grade level"),
              tags$li(strong("Subject"), " – subject name"),
              tags$li(strong("Proficient_Pct"), " – % at/above proficiency"),
              tags$li(strong("Avg_Score"), " – average test score"),
              tags$li(strong("Below_Basic / Basic / Proficient / Advanced"),
                      " – % in each band (optional)")
            ),
            downloadLink(ns("sample_dl"), "⬇ Download sample template"),
            class = "pt-2"
          )
        )
      )
    ),

    # Summary cards
    uiOutput(ns("metric_cards")),

    # Subject filter
    div(
      class = "mb-3",
      uiOutput(ns("subject_filter"))
    ),

    # Charts
    layout_columns(
      col_widths = c(6, 6),
      plot_card("Proficiency Rate by Grade & Subject", ns("proficiency_plot")),
      plot_card("Average Score by Grade", ns("avg_score_plot"))
    ),

    br(),

    layout_columns(
      col_widths = c(6, 6),
      plot_card("Performance Band Distribution", ns("band_plot"), height = "320px"),
      table_card("Performance Detail", ns("data_table"))
    )
  )
}

# ── Server ────────────────────────────────────────────────────────────────────
performanceServer <- function(id) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    perf_data <- reactive({
      if (is.null(input$file)) {
        sample_performance()
      } else {
        tryCatch(read_upload(input$file$datapath),
                 error = function(e) {
                   showNotification(paste("Error reading file:", e$message),
                                    type = "error")
                   sample_performance()
                 })
      }
    })

    # Sample download
    output$sample_dl <- downloadHandler(
      filename = "performance_template.csv",
      content  = function(file) {
        write.csv(sample_performance()[1:10, ], file, row.names = FALSE)
      }
    )

    # Subject selector
    output$subject_filter <- renderUI({
      subjects <- unique(perf_data()$Subject)
      selectInput(
        ns("subject"),
        label    = "Filter by Subject:",
        choices  = c("All Subjects", subjects),
        selected = "All Subjects",
        width    = "300px"
      )
    })

    filtered_data <- reactive({
      df <- perf_data()
      if (!is.null(input$subject) && input$subject != "All Subjects") {
        df <- df |> filter(Subject == input$subject)
      }
      df
    })

    # Metric cards
    output$metric_cards <- renderUI({
      df <- perf_data()
      avg_prof <- round(mean(df$Proficient_Pct, na.rm = TRUE), 1)
      avg_score <- round(mean(df$Avg_Score, na.rm = TRUE), 1)
      n_grades   <- length(unique(df$Grade))
      n_subjects <- length(unique(df$Subject))

      layout_columns(
        col_widths = c(3, 3, 3, 3),
        metric_card("Avg Proficiency",  paste0(avg_prof, "%"),
                    "Across all grades & subjects", "award", "success"),
        metric_card("Avg Test Score",   avg_score,
                    "Out of 100", "file-earmark-text", "primary"),
        metric_card("Grades Assessed",  n_grades,
                    "Grade levels", "layers", "info"),
        metric_card("Subjects Assessed", n_subjects,
                    "Subject areas", "book", "secondary")
      )
    })

    # Proficiency heat-map / bar chart
    output$proficiency_plot <- renderPlotly({
      df <- filtered_data()
      req("Grade" %in% names(df), "Proficient_Pct" %in% names(df))

      if ("Subject" %in% names(df) && length(unique(df$Subject)) > 1) {
        p <- ggplot(df, aes(x = Grade, y = Proficient_Pct, fill = Subject)) +
          geom_col(position = "dodge") +
          scale_fill_manual(values = PALETTE) +
          scale_y_continuous(labels = percent_format(scale = 1),
                             limits = c(0, 105)) +
          labs(x = NULL, y = "Proficiency Rate (%)", fill = "Subject") +
          theme_minimal(base_size = 13) +
          theme(axis.text.x = element_text(angle = 30, hjust = 1))
      } else {
        p <- ggplot(df, aes(x = Grade, y = Proficient_Pct,
                             fill = Proficient_Pct)) +
          geom_col() +
          scale_fill_gradient(low = "#E63757", high = "#00D97E") +
          scale_y_continuous(labels = percent_format(scale = 1),
                             limits = c(0, 105)) +
          labs(x = NULL, y = "Proficiency Rate (%)") +
          guides(fill = "none") +
          theme_minimal(base_size = 13) +
          theme(axis.text.x = element_text(angle = 30, hjust = 1))
      }

      ggplotly(p)
    })

    # Average score line/bar
    output$avg_score_plot <- renderPlotly({
      df <- filtered_data()
      req("Grade" %in% names(df), "Avg_Score" %in% names(df))

      df_sum <- df |>
        group_by(Grade) |>
        summarise(Avg_Score = mean(Avg_Score, na.rm = TRUE), .groups = "drop")

      p <- ggplot(df_sum, aes(x = Grade, y = Avg_Score, group = 1)) +
        geom_line(color = PALETTE[1], linewidth = 1) +
        geom_point(aes(color = Avg_Score), size = 3) +
        scale_color_gradient(low = "#E63757", high = "#00D97E") +
        labs(x = NULL, y = "Average Score") +
        guides(color = "none") +
        theme_minimal(base_size = 13) +
        theme(axis.text.x = element_text(angle = 30, hjust = 1))

      ggplotly(p)
    })

    # Performance band stacked bar
    output$band_plot <- renderPlotly({
      df <- filtered_data()
      band_cols <- intersect(c("Below_Basic", "Basic", "Proficient", "Advanced"),
                             names(df))

      if (length(band_cols) < 2) {
        p <- ggplot() +
          annotate("text", x = 0.5, y = 0.5,
                   label = "No performance band columns found.\nAdd Below_Basic, Basic, Proficient, Advanced columns.",
                   size = 4, hjust = 0.5, vjust = 0.5) +
          theme_void()
        return(ggplotly(p))
      }

      df_long <- df |>
        group_by(Grade) |>
        summarise(across(all_of(band_cols), \(x) mean(x, na.rm = TRUE)),
                  .groups = "drop") |>
        pivot_longer(all_of(band_cols), names_to = "Band", values_to = "Pct") |>
        mutate(Band = factor(Band, levels = c("Below_Basic", "Basic",
                                              "Proficient", "Advanced")))

      band_colors <- c(Below_Basic = "#E63757", Basic = "#F6C343",
                       Proficient  = "#2C7BE5", Advanced = "#00D97E")

      p <- ggplot(df_long, aes(x = Grade, y = Pct, fill = Band)) +
        geom_col(position = "fill") +
        scale_fill_manual(values = band_colors) +
        scale_y_continuous(labels = percent_format()) +
        labs(x = NULL, y = "Proportion", fill = "Band") +
        theme_minimal(base_size = 13) +
        theme(axis.text.x = element_text(angle = 30, hjust = 1))

      ggplotly(p)
    })

    # Data table
    output$data_table <- renderDT({
      datatable(
        filtered_data(),
        options   = list(pageLength = 10, scrollX = TRUE,
                         dom = "Bfrtip", buttons = c("csv", "excel")),
        extensions = "Buttons",
        rownames   = FALSE,
        class      = "table table-sm table-hover"
      )
    })
  })
}
