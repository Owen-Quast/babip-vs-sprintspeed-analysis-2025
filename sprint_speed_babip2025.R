# ==========================================
# Sprint Speed vs BABIP Analysis
# MLB 2025 Season
# ==========================================

# Author: Owen Quast
# Data Sources: FanGraphs (via baseballr), Baseball Savant (CSV download)
# Season: 2025
# Goal: Quantify the relationship between sprint speed and BABIP at the
#       individual player level. Identify players over/underperforming
#       their speed-adjusted BABIP expectation.

# -------------------------
# 1) Packages
# -------------------------
install_if_missing <- function(pkgs) {
  missing <- pkgs[!pkgs %in% installed.packages()[,"Package"]]
  if (length(missing) > 0) install.packages(missing)
}

install_if_missing(c("baseballr", "tidyverse", "ggrepel", "readr"))

library(baseballr)
library(tidyverse)
library(ggrepel)  # for non-overlapping labels on scatter plots
library(readr)

# -------------------------
# 2) Pull Data
# -------------------------

# --- FanGraphs batting leaderboard (BABIP + context stats) ---
# qual = 300 sets minimum 300 PA for stable BABIP sample
fg_data_path <- "fg_batting_2025.rds"

if (!file.exists(fg_data_path)) {
  message("Pulling FanGraphs batting data...")
  fg_batting <- fg_batter_leaders(
    startseason = "2025",
    endseason   = "2025",
    qual        = 300,
    ind         = 0
  )
  saveRDS(fg_batting, fg_data_path)
} else {
  message("Loading saved FanGraphs data...")
  fg_batting <- readRDS(fg_data_path)
}

# --- Statcast sprint speed (manual CSV download from Baseball Savant) ---
# Download from:
# baseballsavant.mlb.com/leaderboard/sprint-speed
# Set year = 2025, min opportunities = 50, then export CSV
# Save as "sprint_speed_2025.csv" in your working directory
sprint_speed <- read_csv("sprint_speed_2025.csv")

# -------------------------
# 3) Inspect & Clean
# -------------------------

# Check column names — these may vary by baseballr version
glimpse(fg_batting)
glimpse(sprint_speed)

# FanGraphs key columns to keep:
# PlayerName, Team, PA, BABIP, AVG, OBP, SLG, wOBA, xwOBA, Sprint_Speed (if present)
# Sprint speed key columns:
# player_name, sprint_speed, hp_to_1b, competitive_runs

# Clean FanGraphs data
fg_clean <- fg_batting %>%
  select(
    player_name = PlayerName,
    team        = team_name,
    pa          = PA,
    babip       = BABIP,
    avg         = AVG,
    obp         = OBP,
    slg         = SLG,
    woba        = wOBA,
    xwoba       = xwOBA,
    playerid    = playerid
  ) %>%
  mutate(across(c(babip, avg, obp, slg, woba, xwoba), as.numeric)) %>%
  filter(!is.na(babip))
# Clean sprint speed data
# Note: sprint_speed column may be named "sprint_speed" or "r_sprint_speed"
# Check glimpse() output above and adjust if needed
speed_clean <- sprint_speed %>%
  select(
    player_name  = `last_name, first_name`,
    mlbam_id     = player_id,     # Statcast/MLBAM ID
    sprint_speed = sprint_speed,  # ft/sec — adjust column name if needed
    hp_to_1b     = hp_to_1b       # home to first time in seconds
  ) %>%
  filter(!is.na(sprint_speed))

# Reformat Savant "Last, First" → "First Last" to match FanGraphs
speed_clean <- speed_clean %>%
  mutate(player_name = str_trim(player_name)) %>%
  separate(player_name, into = c("last", "first"), sep = ",", extra = "drop") %>%
  mutate(
    first = str_trim(first),
    last  = str_trim(last),
    player_name = paste(first, last)
  ) %>%
  select(-first, -last)

# -------------------------
# 4) Join the Two Datasets
# -------------------------
# FanGraphs uses its own player IDs; Statcast uses MLBAM IDs.
# We join on player name as a first attempt — works for most players
# but will fail on duplicate names. Use playerid_lookup() to resolve issues.

combined <- fg_clean %>%
  inner_join(speed_clean, by = "player_name")

# Check join results
message("Players after join: ", nrow(combined))

# If the join count looks low, try a fuzzy name match or use playerid_lookup():
# lookup <- playerid_lookup(last_name = "Judge", first_name = "Aaron")
# This returns fangraphs_id and mlbam_id — use to build a proper crosswalk

# -------------------------
# PART 1
# Sprint Speed vs BABIP — Scatter with Regression Line
# -------------------------

ggplot(combined, aes(x = sprint_speed, y = babip)) +
  geom_point(alpha = 0.6, color = "gray30", size = 2) +
  geom_smooth(method = "lm", color = "steelblue", se = TRUE) +
  geom_hline(
    yintercept = mean(combined$babip, na.rm = TRUE),
    linetype = "dashed", color = "red", linewidth = 0.7
  ) +
  labs(
    title    = "Sprint Speed vs BABIP — 2025 MLB (min. 300 PA)",
    subtitle = "Red dashed line = league average BABIP",
    x        = "Sprint Speed (ft/sec)",
    y        = "BABIP",
    caption  = "Data: FanGraphs (baseballr) + Baseball Savant (baseballsavant.mlb.com)"
  ) +
  theme_minimal()

# -------------------------
# PART 2
# Linear Regression — Quantify the Relationship
# -------------------------

model <- lm(babip ~ sprint_speed, data = combined)
summary(model)

# Key outputs to note:
# - Coefficient on sprint_speed: how much BABIP increases per 1 ft/sec of speed
# - R-squared: how much of BABIP variance is explained by speed alone
# - p-value: is the relationship statistically significant?

# Add predicted BABIP and residuals to the dataset
combined <- combined %>%
  mutate(
    predicted_babip = predict(model, newdata = .),
    residual        = babip - predicted_babip  # positive = beating expectation
  )

# -------------------------
# PART 3
# Residuals — Who's Over/Underperforming Their Speed-Adjusted BABIP?
# -------------------------

# Threshold for labeling (top/bottom N by residual)
label_n <- 10

top_over  <- combined %>% slice_max(residual, n = label_n)
top_under <- combined %>% slice_min(residual, n = label_n)
to_label  <- bind_rows(top_over, top_under)

# Residual scatter plot
ggplot(combined, aes(x = sprint_speed, y = residual)) +
  geom_point(
    aes(color = residual),
    alpha = 0.7, size = 2
  ) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
  geom_text_repel(
    data    = to_label,
    aes(label = player_name),
    size    = 2.8,
    max.overlaps = 15
  ) +
  scale_color_gradient2(
    low      = "red",
    mid      = "white",
    high     = "blue",
    midpoint = 0,
    name     = "Residual"
  ) +
  labs(
    title    = "Speed-Adjusted BABIP Residuals — 2025 MLB",
    subtitle = paste0(
      "Above zero = beating speed-adjusted expectation | ",
      "Below zero = underperforming | Top/bottom ", label_n, " labeled"
    ),
    x       = "Sprint Speed (ft/sec)",
    y       = "BABIP Residual (Actual − Predicted)",
    caption = "Data: FanGraphs (baseballr) + Baseball Savant (baseballsavant.mlb.com)"
  ) +
  theme_minimal()

# -------------------------
# PART 4 (Optional Extension)
# Bar Chart — Biggest Over/Underperformers
# -------------------------

combined %>%
  slice_max(abs(residual), n = 20) %>%
  mutate(
    player_name = reorder(player_name, residual),
    direction   = ifelse(residual > 0, "Above Expectation", "Below Expectation")
  ) %>%
  ggplot(aes(x = player_name, y = residual, fill = direction)) +
  geom_col() +
  coord_flip() +
  scale_fill_manual(values = c("Above Expectation" = "steelblue",
                               "Below Expectation" = "tomato")) +
  labs(
    title    = "Biggest BABIP Over/Underperformers vs Speed Expectation — 2025",
    subtitle = "Residual from linear model: BABIP ~ sprint speed (min. 300 PA)",
    x        = NULL,
    y        = "BABIP Residual",
    fill     = NULL,
    caption  = "Data: FanGraphs (baseballr) + Baseball Savant (baseballsavant.mlb.com)"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom")