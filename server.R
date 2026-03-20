# server.R

server <- function(input, output, session) {
  attendanceServer("att")
  performanceServer("perf")
  perceptionsServer("percep")
}
