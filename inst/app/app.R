# precipEpiFit Shiny app

load_precip_epi_fit <- function() {
  if (requireNamespace("precipEpiFit", quietly = TRUE)) {
    library(precipEpiFit)
    return(invisible(TRUE))
  }

  wd <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
  candidate_roots <- unique(c(
    wd,
    dirname(wd),
    dirname(dirname(wd)),
    normalizePath(file.path(wd, "..", ".."), winslash = "/", mustWork = FALSE)
  ))
  r_dirs <- file.path(candidate_roots, "R")
  r_dir <- r_dirs[dir.exists(r_dirs)][1]

  if (is.na(r_dir)) {
    stop(
      "Could not load precipEpiFit. Install the package first, deploy from the package root, or run this app from inst/app in the source tree."
    )
  }

  for (file in list.files(r_dir, pattern = "[.]R$", full.names = TRUE)) {
    source(file, local = FALSE)
  }
  invisible(TRUE)
}

load_precip_epi_fit()

library(shiny)

population_default <- function(disease) {
  switch(
    disease,
    influenza = 7800000,
    lepto = 215000000,
    measles = 340000000,
    100000
  )
}

read_uploaded_csv <- function(file_input) {
  req(file_input)
  utils::read.csv(file_input$datapath, stringsAsFactors = FALSE, check.names = FALSE)
}

choose_default <- function(choices, preferred) {
  match <- preferred[preferred %in% choices]
  if (length(match) > 0) match[[1]] else choices[[1]]
}

ui <- fluidPage(
  titlePanel("precipEpiFit: precipitation and disease model comparison"),
  sidebarLayout(
    sidebarPanel(
      radioButtons(
        "data_source",
        "Data source",
        choices = c("Example data" = "example", "Upload CSV files" = "upload"),
        selected = "example"
      ),
      selectInput("disease", "Disease", choices = list_supported_diseases(), selected = "lepto"),
      numericInput("population", "Population size", value = population_default("lepto"), min = 1, step = 1000),
      selectInput("interval", "Time interval", choices = c("month", "week", "year"), selected = "month"),
      conditionalPanel(
        condition = "input.data_source == 'upload'",
        tags$hr(),
        fileInput("case_file", "Case data CSV", accept = c(".csv", "text/csv")),
        uiOutput("case_columns_ui"),
        fileInput("precip_file", "Precipitation data CSV", accept = c(".csv", "text/csv")),
        uiOutput("precip_columns_ui")
      ),
      tags$hr(),
      actionButton("run_model", "Run model comparison", class = "btn-primary"),
      tags$br(), tags$br(),
      downloadButton("download_report", "Download report ZIP"),
      width = 3
    ),
    mainPanel(
      tabsetPanel(
        tabPanel(
          "Start",
          h3("Workflow"),
          tags$ol(
            tags$li("Choose one of the bundled example datasets or upload case and precipitation CSV files."),
            tags$li("Choose the disease, population size, and time interval."),
            tags$li("Run the model comparison."),
            tags$li("Review diagnostics, plots, fitted parameters, and download the report ZIP.")
          ),
          h4("Required upload columns"),
          tags$p("Case data need a date column and a numeric case-count column."),
          tags$p("Precipitation data need a date column and a numeric precipitation column."),
          tags$p("The app aligns both time series before fitting models with and without precipitation forcing.")
        ),
        tabPanel(
          "Inputs",
          h3("Case data preview"),
          tableOutput("case_preview"),
          h3("Precipitation data preview"),
          tableOutput("precip_preview"),
          h3("Aligned model inputs"),
          tableOutput("aligned_preview")
        ),
        tabPanel(
          "Diagnostics",
          h3("Overview"),
          tableOutput("diagnostics_overview"),
          h3("Input summary"),
          tableOutput("input_summary"),
          h3("Model comparison"),
          tableOutput("model_comparison"),
          h3("Fitted parameters"),
          tableOutput("fitted_parameters"),
          h3("Interpretation"),
          verbatimTextOutput("interpretation_text")
        ),
        tabPanel(
          "Plots",
          h3("Observed vs predicted cases"),
          plotOutput("plot_observed", height = "420px"),
          h3("Input precipitation"),
          plotOutput("plot_precip", height = "420px"),
          h3("Residuals"),
          plotOutput("plot_residuals", height = "420px"),
          h3("Precipitation effect"),
          plotOutput("plot_precip_effect", height = "420px"),
          h3("AIC comparison"),
          plotOutput("plot_comparison", height = "420px")
        ),
        tabPanel(
          "Report",
          h3("Downloadable report"),
          tags$p("Use the sidebar button to download a ZIP file containing the HTML report, report source, data artifacts, and plot files."),
          tags$p("The report is generated from the same diagnostics shown in this app.")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  observeEvent(input$disease, {
    updateNumericInput(session, "population", value = population_default(input$disease))
    if (identical(input$data_source, "example")) {
      example <- load_example_dataset(input$disease)
      if (!is.null(example$metadata) && "time_interval" %in% names(example$metadata)) {
        interval <- example$metadata$time_interval[[1]]
        if (!is.na(interval) && interval %in% c("month", "week", "year")) {
          updateSelectInput(session, "interval", selected = interval)
        }
      }
    }
  }, ignoreInit = FALSE)

  uploaded_cases <- reactive({
    req(input$data_source == "upload")
    read_uploaded_csv(input$case_file)
  })

  uploaded_precip <- reactive({
    req(input$data_source == "upload")
    read_uploaded_csv(input$precip_file)
  })

  output$case_columns_ui <- renderUI({
    req(input$data_source == "upload")
    dat <- uploaded_cases()
    choices <- names(dat)
    tagList(
      selectInput("case_date_col", "Case date column", choices = choices, selected = choose_default(choices, c("date", "Date", "period"))),
      selectInput("case_col", "Case count column", choices = choices, selected = choose_default(choices, c("cases", "Cases", "case_count", "count")))
    )
  })

  output$precip_columns_ui <- renderUI({
    req(input$data_source == "upload")
    dat <- uploaded_precip()
    choices <- names(dat)
    tagList(
      selectInput("precip_date_col", "Precipitation date column", choices = choices, selected = choose_default(choices, c("date", "Date", "period"))),
      selectInput("precip_col", "Precipitation column", choices = choices, selected = choose_default(choices, c("precipitation", "precip", "rainfall", "PRECTOTCORR")))
    )
  })

  selected_data <- reactive({
    if (identical(input$data_source, "example")) {
      example <- load_example_dataset(input$disease)
      list(
        cases = example$cases,
        precipitation = example$precipitation,
        case_date_col = "date",
        case_col = "cases",
        precip_date_col = "date",
        precip_col = "precipitation"
      )
    } else {
      req(input$case_date_col, input$case_col, input$precip_date_col, input$precip_col)
      list(
        cases = uploaded_cases(),
        precipitation = uploaded_precip(),
        case_date_col = input$case_date_col,
        case_col = input$case_col,
        precip_date_col = input$precip_date_col,
        precip_col = input$precip_col
      )
    }
  })

  output$case_preview <- renderTable({
    head(selected_data()$cases, 10)
  })

  output$precip_preview <- renderTable({
    head(selected_data()$precipitation, 10)
  })

  model_result <- eventReactive(input$run_model, {
    dat <- selected_data()
    withProgress(message = "Fitting models", value = 0.2, {
      run_precip_model_comparison(
        case_data = dat$cases,
        precip_data = dat$precipitation,
        disease = input$disease,
        population = input$population,
        interval = input$interval,
        case_date_col = dat$case_date_col,
        case_col = dat$case_col,
        precip_date_col = dat$precip_date_col,
        precip_col = dat$precip_col
      )
    })
  })

  diagnostics <- reactive({
    summarize_model_diagnostics(model_result())
  })

  output$aligned_preview <- renderTable({
    head(model_result()$aligned_data, 20)
  })

  output$diagnostics_overview <- renderTable({
    diagnostics()$overview
  })

  output$input_summary <- renderTable({
    diagnostics()$input_summary
  })

  output$model_comparison <- renderTable({
    diagnostics()$comparison
  })

  output$fitted_parameters <- renderTable({
    diagnostics()$parameters
  })

  output$interpretation_text <- renderText({
    paste(paste0("- ", diagnostics()$interpretation$message), collapse = "\n")
  })

  output$plot_observed <- renderPlot({
    plot_observed_vs_predicted(model_result())
  })

  output$plot_precip <- renderPlot({
    plot_precipitation_timeseries(model_result())
  })

  output$plot_residuals <- renderPlot({
    plot_residuals(model_result())
  })

  output$plot_precip_effect <- renderPlot({
    plot_precipitation_effect(model_result()$fit_with_precipitation)
  })

  output$plot_comparison <- renderPlot({
    plot_model_comparison(model_result()$comparison, metric = "AIC")
  })

  output$download_report <- downloadHandler(
    filename = function() {
      paste0("precipEpiFit_", input$disease, "_report.zip")
    },
    content = function(file) {
      result <- model_result()
      tmp_parent <- tempfile("precip-report-")
      dir.create(tmp_parent, recursive = TRUE)
      report_dir <- file.path(tmp_parent, "report")
      generate_model_report(
        result,
        output_file = paste0(input$disease, "_model_report.html"),
        output_dir = report_dir,
        title = paste("Precipitation model diagnostics:", input$disease),
        render = TRUE
      )

      old_wd <- setwd(tmp_parent)
      on.exit(setwd(old_wd), add = TRUE)
      utils::zip(zipfile = file, files = "report", flags = "-r9X")
    }
  )
}

shinyApp(ui, server)
