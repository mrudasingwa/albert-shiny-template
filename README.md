# Albert MEL Dashboard Template

A **Monitoring, Evaluation & Learning (MEL)** dashboard template built with
[R Shiny](https://shiny.posit.co/) and [bslib](https://rstudio.github.io/bslib/).
Upload administrative program data (attendance sheets, test-score exports,
survey results) and instantly get interactive charts and summary cards —
no coding required.

---

## Features

| Page | Content |
|------|---------|
| **📅 Attendance** | Upload attendance records → monthly trend lines, distribution histogram, chronic-absenteeism bar chart, and a filterable data table |
| **🏆 Performance** | Upload test-score data → proficiency bar charts, average-score trend, performance-band stacked bars, and a filterable data table |
| **🗣 Perceptions** | Upload survey/perception data → favorable-rate bars, sentiment donut, teacher-vs-student comparison, and a filterable data table |

- **Card-based layout** powered by `bslib` Bootstrap 5 cards with hover shadows  
- **Summary metric cards** at the top of every page  
- **Interactive charts** via `plotly` (zoom, hover, download)  
- **Export** raw data as CSV or Excel from every table  
- **Sample data** loads automatically so you can explore the dashboard before uploading your own files  
- **Download templates** from each upload panel so you know exactly which columns to provide

---

## Quick Start

### 1 · Install R (≥ 4.2)

Download from <https://cloud.r-project.org/>.

### 2 · Install required packages

```r
source("install_packages.R")
```

Or install manually:

```r
install.packages(c("shiny", "bslib", "DT", "ggplot2", "plotly",
                   "dplyr", "readr", "readxl", "scales", "tidyr"))
```

### 3 · Run the app

```r
shiny::runApp()
```

Or open `app.R` in RStudio and click **Run App**.

---

## Project Structure

```
albert-shiny-template/
├── app.R                     # Entry point
├── global.R                  # Shared libraries, theme, helper functions
├── ui.R                      # Top-level navbar UI
├── server.R                  # Top-level server (delegates to modules)
├── install_packages.R        # One-time package installer
├── R/
│   └── modules/
│       ├── attendance_module.R    # Page 1: Attendance UI + server
│       ├── performance_module.R   # Page 2: Performance UI + server
│       └── perceptions_module.R   # Page 3: Perceptions UI + server
├── www/
│   └── styles.css            # Custom CSS
└── data/
    ├── sample_attendance.csv  # Sample data for Page 1
    ├── sample_performance.csv # Sample data for Page 2
    └── sample_perceptions.csv # Sample data for Page 3
```

---

## Data Format

### Page 1 – Attendance (`sample_attendance.csv`)

| Column | Type | Description |
|--------|------|-------------|
| `Grade` | character | Grade level or class name |
| `Month` | character | Reporting month (e.g. `Jan`) |
| `Enrolled` | integer | Total students enrolled |
| `Present` | integer | Students present |
| `Absent` | integer | Students absent |
| `AttendanceRate` | numeric | Percentage present |
| `ChronicAbsent` | integer | Students absent ≥ 10% of days *(optional)* |

### Page 2 – Performance (`sample_performance.csv`)

| Column | Type | Description |
|--------|------|-------------|
| `Grade` | character | Grade level |
| `Subject` | character | Subject name |
| `Proficient_Pct` | numeric | % at/above proficiency |
| `Avg_Score` | numeric | Average test score |
| `Below_Basic` / `Basic` / `Proficient` / `Advanced` | numeric | % in each performance band *(optional)* |

### Page 3 – Perceptions (`sample_perceptions.csv`)

| Column | Type | Description |
|--------|------|-------------|
| `Question` | character | Survey question text |
| `Respondent` | character | `Student` or `Teacher` |
| `Strongly_Agree` / `Agree` / `Neutral` / `Disagree` / `Strongly_Disagree` | numeric | Count or % for each response |
| `Favorable_Pct` | numeric | % Agree + Strongly Agree *(optional — computed if absent)* |

---

## Deployment

### shinyapps.io

```r
rsconnect::deployApp()
```

### Posit Connect / Shiny Server

Copy the project folder to your server and run:

```bash
R -e "shiny::runApp(port=3838, host='0.0.0.0')"
```

---

## License

MIT
