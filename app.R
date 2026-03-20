# app.R
# Entry point — sources global.R (which in turn sources all page modules),
# then ui.R and server.R.

source("global.R")
source("ui.R",     local = TRUE)
source("server.R", local = TRUE)

shinyApp(ui = ui, server = server)
