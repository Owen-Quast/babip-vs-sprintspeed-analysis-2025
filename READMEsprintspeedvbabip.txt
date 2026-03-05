Sprint Speed vs BABIP Analysis (2025)
Quantifying the relationship between sprint speed and BABIP at the individual player level. The central question: how much of a player's BABIP is predictable from their speed alone, and who is meaningfully beating or lagging behind that expectation?

Project Goals

Measure how strongly sprint speed predicts BABIP across qualified MLB hitters
Build a speed-adjusted BABIP baseline using linear regression to isolate the speed component
Identify players overperforming or underperforming their speed-adjusted expectation — a signal for batted ball skill, contact quality, or regression candidates


Key Findings

Sprint speed is a statistically significant predictor of BABIP (p < 0.001), but explains only ~5% of individual variance (R² = 0.047). Speed is a real but modest baseline component of BABIP skill — the remaining ~95% of variance comes from batted ball quality, contact type, opposing defense, and luck.
Each additional 1 ft/sec of sprint speed predicts roughly 5.6 points of BABIP. A player at 29 ft/sec is expected to carry a BABIP about 22 points higher than a comparable hitter at 25 ft/sec, purely on the basis of speed.
Jonathan Aranda and Roman Anthony are the largest overperformers relative to their speed-adjusted baseline. Aranda's residual is notable because he is not an elite runner — his overperformance points toward contact quality and batted ball placement as the driver. Anthony, a 20-year-old rookie, bears monitoring for sample-size regression.
Dylan Crews is the most analytically interesting underperformer. Fast enough that the model expects an elevated BABIP, his actual results lag behind — suggesting a batted ball profile issue (pull tendencies, weak contact, or poor launch angle) that is actively working against what his legs should be generating.
Joc Pederson and Bo Naylor headline the underperformers, which is consistent with expectations — pull-heavy, slower hitters whose batted ball profiles suppress BABIP regardless of speed.


Note: Findings reflect 2025 regular season data. Minimum 300 PA filter applied for BABIP stability.


Analysis Structure
PartDescription1Scatter plot of sprint speed vs BABIP with regression line and league average reference2Linear regression output — coefficient, R², p-value3Residual scatter plot — speed-adjusted BABIP over/underperformers, top/bottom 10 labeled4Bar chart — 20 biggest over/underperformers ranked by residual magnitude

Methodology
BABIP (Batting Average on Balls In Play) is defined as (H − HR) / (AB − K − HR + SF). Values pulled from FanGraphs via baseballr.
Sprint Speed is Baseball Savant's competitive sprint speed metric, measured in ft/sec from a player's fastest competitive runs (minimum 50 competitive runs for stability). Downloaded directly from baseballsavant.mlb.com.
Speed-adjusted BABIP expectation is derived from a simple linear regression:
Predicted BABIP = 0.142265 + (0.005564 × Sprint Speed)
Residual = Actual BABIP − Predicted BABIP. Positive residual = beating speed-adjusted expectation; negative = underperforming.
Player names were standardized from Savant's Last, First format to FanGraphs' First Last format prior to joining datasets.
Minimum filters: 300 PA (BABIP sample stability), 50 competitive runs (sprint speed stability).

Data Sources

FanGraphs batting leaderboard (2025 regular season) via baseballr — BABIP, PA, AVG, OBP, SLG, wOBA, xwOBA
Baseball Savant sprint speed leaderboard (2025) — sprint speed (ft/sec), home-to-first time


Tools Used

R
baseballr — FanGraphs data retrieval
tidyverse — data wrangling and joins
ggplot2 — visualization
ggrepel — non-overlapping player labels


Author
Owen Quast