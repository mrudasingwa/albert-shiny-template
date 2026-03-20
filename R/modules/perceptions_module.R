# R/modules/perceptions_module.R
# Page 3 – Teacher & Student Perceptions

# ── UI ────────────────────────────────────────────────────────────────────────
perceptionsUI <- function(id) {
  ns <- NS(id)

  tagList(
    # Upload panel
    card(
      class = "mb-4",
      card_header(class = "fw-semibold",
                  icon("upload"), " Upload Survey / Perception Data"),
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
              tags$li(strong("Question"), " – survey question text"),
              tags$li(strong("Respondent"), " – 'Student' or 'Teacher'"),
              tags$li(strong("Strongly_Agree / Agree / Neutral / Disagree / Strongly_Disagree"),
                      " – count or % for each response"),
              tags$li(strong("Favorable_Pct"), " – % Agree or Strongly Agree (optional)")
            ),
            downloadLink(ns("sample_dl"), "⬇ Download sample template"),
            class = "pt-2"
          )
        )
      )
    ),

    # Respondent tab pills + metric cards
    uiOutput(ns("metric_cards")),

    br(),

    # Respondent filter
    div(
      class = "mb-3",
      uiOutput(ns("respondent_filter"))
    ),

    # Charts row
    layout_columns(
      col_widths = c(7, 5),
      plot_card("Favorable Response Rate by Question", ns("favorable_plot"),
                height = "400px"),
      plot_card("Overall Sentiment Distribution", ns("sentiment_plot"))
    ),

    br(),

    layout_columns(
      col_widths = c(6, 6),
      plot_card("Student vs Teacher Comparison", ns("compare_plot"),
                height = "320px"),
      table_card("Survey Detail", ns("data_table"))
    )
  )
}

# ── Server ────────────────────────────────────────────────────────────────────
perceptionsServer <- function(id) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    surv_data <- reactive({
      if (is.null(input$file)) {
        sample_perceptions()
      } else {
        tryCatch(read_upload(input$file$datapath),
                 error = function(e) {
                   showNotification(paste("Error reading file:", e$message),
                                    type = "error")
                   sample_perceptions()
                 })
      }
    })

    # Sample download
    output$sample_dl <- downloadHandler(
      filename = "perceptions_template.csv",
      content  = function(file) {
        write.csv(sample_perceptions()[1:6, ], file, row.names = FALSE)
      }
    )

    # Respondent selector
    output$respondent_filter <- renderUI({
      respondents <- if ("Respondent" %in% names(surv_data()))
        c("All", unique(surv_data()$Respondent))
      else "All"

      selectInput(
        ns("respondent"),
        label    = "Filter by Respondent:",
        choices  = respondents,
        selected = "All",
        width    = "300px"
      )
    })

    filtered_data <- reactive({
      df <- surv_data()
      if (!is.null(input$respondent) && input$respondent != "All" &&
          "Respondent" %in% names(df)) {
        df <- df |> filter(Respondent == input$respondent)
      }
      df
    })

    # Metric cards
    output$metric_cards <- renderUI({
      df <- surv_data()
      n_questions  <- length(unique(df$Question))
      n_respondents <- if ("Respondent" %in% names(df))
        length(unique(df$Respondent)) else NA
      avg_fav <- if ("Favorable_Pct" %in% names(df))
        round(mean(df$Favorable_Pct, na.rm = TRUE), 1) else NA
      tot_responses <- if (all(c("Strongly_Agree", "Agree", "Neutral",
                                  "Disagree", "Strongly_Disagree") %in% names(df)))
        sum(df[, c("Strongly_Agree", "Agree", "Neutral",
                   "Disagree", "Strongly_Disagree")], na.rm = TRUE)
      else NA

      layout_columns(
        col_widths = c(3, 3, 3, 3),
        metric_card("Survey Questions",
                    n_questions, "Unique questions", "question-circle", "primary"),
        metric_card("Respondent Groups",
                    if (is.na(n_respondents)) "N/A" else n_respondents,
                    "Types of respondents", "people", "info"),
        metric_card("Avg Favorable Rate",
                    if (is.na(avg_fav)) "N/A" else paste0(avg_fav, "%"),
                    "Agree + Strongly Agree", "hand-thumbs-up", "success"),
        metric_card("Total Responses",
                    if (is.na(tot_responses)) "N/A" else format(tot_responses, big.mark = ","),
                    "Across all questions", "chat-dots", "secondary")
      )
    })

    # Favorable rate horizontal bar chart
    output$favorable_plot <- renderPlotly({
      df <- filtered_data()
      req("Question" %in% names(df), "Favorable_Pct" %in% names(df))

      df_sum <- df |>
        group_by(Question) |>
        summarise(Favorable_Pct = mean(Favorable_Pct, na.rm = TRUE),
                  .groups = "drop") |>
        arrange(Favorable_Pct)

      p <- ggplot(df_sum, aes(x = Favorable_Pct,
                               y = reorder(Question, Favorable_Pct),
                               fill = Favorable_Pct)) +
        geom_col() +
        scale_fill_gradient(low = "#E63757", high = "#00D97E") +
        scale_x_continuous(labels = percent_format(scale = 1),
                           limits = c(0, 105)) +
        labs(x = "Favorable Rate (%)", y = NULL) +
        guides(fill = "none") +
        theme_minimal(base_size = 12)

      ggplotly(p) |> layout(margin = list(l = 220))
    })

    # Overall sentiment donut
    output$sentiment_plot <- renderPlotly({
      df <- filtered_data()
      band_cols <- intersect(c("Strongly_Agree", "Agree", "Neutral",
                                "Disagree", "Strongly_Disagree"), names(df))

      if (length(band_cols) == 0) {
        return(plotly_empty())
      }

      totals <- colSums(df[, band_cols], na.rm = TRUE)
      df_pie <- data.frame(
        Response = names(totals),
        Count    = as.numeric(totals)
      ) |>
        mutate(Response = factor(Response,
                                  levels = c("Strongly_Agree", "Agree", "Neutral",
                                             "Disagree", "Strongly_Disagree")))

      colors_pie <- c(Strongly_Agree    = "#00D97E",
                      Agree             = "#2C7BE5",
                      Neutral           = "#6E84A3",
                      Disagree          = "#F6C343",
                      Strongly_Disagree = "#E63757")

      plot_ly(df_pie, labels = ~Response, values = ~Count, type = "pie",
              hole = 0.45,
              marker = list(colors = colors_pie[levels(df_pie$Response)]),
              textinfo = "label+percent",
              hovertemplate = "%{label}: %{value} (%{percent})<extra></extra>") |>
        layout(showlegend = FALSE,
               margin = list(t = 10, b = 10, l = 10, r = 10))
    })

    # Student vs Teacher comparison
    output$compare_plot <- renderPlotly({
      df <- surv_data()
      req("Question" %in% names(df), "Respondent" %in% names(df),
          "Favorable_Pct" %in% names(df))

      respondents <- unique(df$Respondent)
      if (length(respondents) < 2) {
        p <- ggplot() +
          annotate("text", x = 0.5, y = 0.5,
                   label = "Upload data with multiple respondent types\n(e.g. Student, Teacher) to see this comparison.",
                   size = 4, hjust = 0.5, vjust = 0.5) +
          theme_void()
        return(ggplotly(p))
      }

      p <- ggplot(df, aes(x = Favorable_Pct,
                           y = reorder(Question, Favorable_Pct),
                           color = Respondent)) +
        geom_point(size = 3, alpha = 0.8) +
        scale_color_manual(values = setNames(PALETTE[1:length(respondents)],
                                             respondents)) +
        scale_x_continuous(labels = percent_format(scale = 1),
                           limits = c(0, 105)) +
        labs(x = "Favorable Rate (%)", y = NULL, color = "Respondent") +
        theme_minimal(base_size = 12)

      ggplotly(p) |> layout(margin = list(l = 220))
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
