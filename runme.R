# ==============================================================================
#
#   QuantFinance Package — Interactive Demonstration Script
#   Author : Kuldip Manvar
#   Course : Mth209
#
#   WHAT THIS SCRIPT DOES
#   ─────────────────────
#   This file walks you through the entire QuantFinance package from scratch.
#   It is split into two parts:
#
#     PART A  — The Quick Way    : one function call does everything
#     PART B  — Step by Step     : each stage explained individually
#
#   Run this code line by line.
#   Ctrl+Enter (Windows/Linux) / Cmd+Enter (Mac) to run just that part.
#
#   BEFORE YOU START
#   ────────────────
#   Make sure the file  QuantFinance_0.1.0.tar.gz  is in the same folder
#   as this script. That is the only requirement.
#
# ==============================================================================


# ==============================================================================
# SECTION 0 — INSTALL AND LOAD THE PACKAGE
# ==============================================================================
# Run this section first, every time you open a new R session.
# It installs everything you need automatically.

# ── Step 0a: Install packages that QuantFinance depends on ────────────────────
cat("Checking and installing dependencies...\n")

required <- c("quantmod", "class", "xts", "zoo", "TTR", "curl")
missing  <- required[!(required %in% installed.packages()[, "Package"])]

if (length(missing) > 0) {
  cat("Installing:", paste(missing, collapse = ", "), "\n")
  install.packages(missing, repos = "https://cloud.r-project.org")
} else {
  cat("All dependencies already installed.\n")
}

# ── Step 0b: Install QuantFinance itself ──────────────────────────────────────
# This looks for the .tar.gz file next to this script automatically.
# You do NOT need to change any file paths.

if (!requireNamespace("QuantFinance", quietly = TRUE)) {
  
  script_dir  <- tryCatch(dirname(rstudioapi::getSourceEditorContext()$path),
                          error = function(e) getwd())
  tarball     <- file.path(script_dir, "QuantFinance_0.1.0.tar.gz")
  
  if (!file.exists(tarball)) {
    cat("\n--- FILE NOT FOUND AUTOMATICALLY ---\n")
    cat("Please select QuantFinance_0.1.0.tar.gz using the file browser.\n")
    tarball <- file.choose()
  }
  
  cat("Installing QuantFinance from:", tarball, "\n")
  install.packages(c("knitr", "rmarkdown"), repos = "https://cloud.r-project.org")
  install.packages(tarball, repos = NULL, type = "source")
}

# ── Step 0c: Load the package ─────────────────────────────────────────────────
library(QuantFinance)
cat("\nQuantFinance loaded successfully!\n")
cat("Type  ?run_full_pipeline  or  ?detect_market_regimes  to see help pages.\n")
cat('\nTo read the full academic walkthrough of this package, run:\n')
cat('   vignette("portfolio-risk-regime-analysis", package = "QuantFinance")\n\n')

# Set a random seed so your results are reproducible
set.seed(42)


# ==============================================================================
# PART A — THE QUICK WAY
# ==============================================================================
# One function call runs all eight analysis steps automatically:
#   prices → returns → PCA → regimes → GMM → signal → backtest → risk
#
# This is the fastest way to get a full analysis. Use PART B when you want
# to understand or customise individual steps.
# ==============================================================================

cat("=============================================================\n")
cat("  PART A: FULL PIPELINE IN ONE CALL\n")
cat("=============================================================\n\n")

# ── Download five years of prices for five large-cap US stocks ────────────────
# get_yahoo_data() fetches adjusted closing prices from Yahoo Finance.
# 'returns = FALSE' means we get raw prices — the pipeline converts them itself.

cat("Downloading price data from Yahoo Finance...\n")
cat("(This requires an internet connection. Takes ~5 seconds.)\n\n")

prices_A <- get_yahoo_data(
  tickers = c("AAPL", "MSFT", "NVDA", "JPM", "JNJ"),
  from    = "2020-01-01",
  to      = "2024-12-31",
  returns = FALSE
)

cat("Downloaded", nrow(prices_A), "days of prices for",
    ncol(prices_A), "assets.\n\n")

# ── Run the full pipeline ─────────────────────────────────────────────────────
# Every parameter is explained below. Feel free to change them and re-run.
#
#   n_components      — how many PCA factors to extract (2 is usually enough)
#   regime_col        — "mean" uses the average return across all assets
#   allow_short       — TRUE means the strategy can go short in Bear regimes
#   use_pca_filter    — TRUE means a Bull signal also needs a positive PC1 score
#   high_vol_quantile — signals are cancelled on the most volatile days (top 10%)
#   nsim              — number of simulation paths for the risk fan chart
#   var_nsim          — bootstrap replications for VaR estimation
#   plot              — TRUE produces two pages of diagnostic plots
#   verbose           — TRUE prints the summary table to the console

cat("Running full pipeline (8 steps)...\n\n")

results_A <- run_full_pipeline(
  prices            = prices_A,
  n_components      = 2,
  regime_col        = "mean",
  allow_short       = TRUE,
  use_pca_filter    = TRUE,
  score_threshold   = 0,
  high_vol_quantile = 0.90,
  nsim              = 200,
  var_nsim          = 1000,
  plot              = TRUE,
  verbose           = TRUE
)
# NOTE: 6 plots are produced in total, displayed across 2 pages.
# To view all of them, look at the Plots pane (bottom-right of RStudio)
# and click the LEFT ARROW button at the top-left of that pane.
# Page 1: PCA scree | Market regimes | GMM probabilities | Signal overlay
# Page 2: Equity curve | Simulation fan chart 

# ── What came back? ───────────────────────────────────────────────────────────
# results_A is a list with nine elements. Here is how to access them:

cat("\n--- Accessing results programmatically ---\n")
cat("Sharpe ratio      :", round(results_A$backtest$sharpe_ratio, 3), "\n")
cat("Annualised return :", round(results_A$backtest$annualized_return * 100, 2), "%\n")
cat("Max drawdown      :", round(results_A$backtest$max_drawdown * 100, 2), "%\n")
cat("95% daily VaR     :", round(results_A$risk$VaR_95 * 100, 3), "%\n")

# Full summary table (all key metrics in one place):
cat("\nFull summary table:\n")
print(results_A$summary_table)


# ==============================================================================
# PART B — STEP BY STEP
# ==============================================================================
# This part runs exactly the same analysis as PART A, but one stage at a time.
# Each step is explained so you can see what is happening and why.
#
# The data here uses a different set of tickers from Part A deliberately,
# so you can compare how the package behaves on different portfolios.
# ==============================================================================

cat("\n\n")
cat("=============================================================\n")
cat("  PART B: STEP-BY-STEP WALKTHROUGH\n")
cat("=============================================================\n\n")

# Reset seed for Part B so results are independent of Part A
set.seed(123)


# ── STEP 1: Download prices and compute returns ───────────────────────────────
cat("STEP 1: Downloading prices and computing log returns\n")
cat("────────────────────────────────────────────────────\n")

# We use SPY (S&P 500 ETF) alongside individual stocks.
# SPY gives a clean market-wide benchmark later in Step 7.

prices_B <- get_yahoo_data(
  tickers = c("AAPL", "MSFT", "GOOG", "AMZN", "SPY"),
  from    = "2018-01-01",
  to      = "2024-12-31",
  returns = FALSE
)

# calculate_returns() converts prices to log returns.
# Log returns are time-additive, stationary, and comparable across assets.
# The output has one fewer row than the prices (first price has no prior day).

returns_B <- calculate_returns(prices_B, method = "log")

cat("Price matrix  :", nrow(prices_B),  "days x", ncol(prices_B),  "assets\n")
cat("Returns matrix:", nrow(returns_B), "days x", ncol(returns_B), "assets\n")

# Quick look at annualised return and volatility for each asset
ann_ret <- round(colMeans(returns_B) * 252 * 100, 2)
ann_vol <- round(apply(returns_B, 2, sd) * sqrt(252) * 100, 2)
cat("\nAnnualised statistics (%):\n")
print(rbind("Return (%)" = ann_ret, "Volatility (%)" = ann_vol))
cat("\n")


# ── STEP 2: Find return drivers with PCA ──────────────────────────────────────
cat("STEP 2: Finding return drivers via PCA\n")
cat("──────────────────────────────────────\n")

# PCA finds the hidden factors that drive most of the portfolio's variance.
# PC1 almost always represents the broad market factor (all stocks moving together).
# PC2 often separates sectors (e.g. tech vs financials).
# n_components = 2 extracts the top three factors.

pca_res <- find_return_drivers(returns_B, n_components = 2)

cat("Variance explained per component (%):\n")
print(round(pca_res$variance_explained * 100, 2))

cat("\nCumulative variance explained (%):\n")
print(round(pca_res$cumulative_variance_explained * 100, 2))

cat("\nPC1 loadings — which assets drive the first factor most?\n")
print(round(pca_res$loadings[, 1], 4))

# Scree plot: the "elbow" shows how many components are worth keeping.
# Components to the left of the elbow capture structure; to the right, noise.
cat("\nShowing PCA scree plot...\n")
plot_pca_scree(pca_res)

cat("\nPC1 loadings bar chart:\n")
barplot(pca_res$loadings[, 1],
        names.arg = colnames(returns_B),
        col       = "#457B9D",
        border    = NA,
        main      = "PC1 Loadings — Market Factor",
        ylab      = "Loading",
        las       = 2)
abline(h = 0, lty = 2, col = "grey50")
cat("\n")


# ── STEP 3: Detect market regimes ─────────────────────────────────────────────
cat("STEP 3: Detecting Bull, Bear, and Sideways regimes\n")
cat("───────────────────────────────────────────────────\n")

# We run regime detection on SPY returns — the market-wide ETF —
# because it gives the cleanest signal of the overall market state.
# detect_market_regimes() uses k-means on four rolling features:
#   - return          (is the market going up or down?)
#   - volatility      (how turbulent is it? computed over 20 days)
#   - momentum        (what has the trend been? computed over 10 days)
#   - drawdown        (how bad is the peak-to-trough loss recently?)
# After clustering, kNN smoothing removes spurious single-day label switches.

spy_returns <- as.numeric(returns_B[, "SPY"])

regime_res <- detect_market_regimes(
  returns         = spy_returns,
  centers         = 3,            # exactly 3 regimes: Bull, Bear, Sideways
  vol_window      = 20,           # 20-day rolling volatility (~1 trading month)
  momentum_window = 10,           # 10-day rolling momentum (~2 trading weeks)
  drawdown_window = 20,           # 20-day rolling drawdown window
  use_knn_smoother = TRUE,        # smooth noisy label switches
  knn_k            = 7            # 7-nearest-neighbours for smoothing
)

cat("Regime breakdown (number of trading days):\n")
print(table(regime_res$regime_labels))

cat("\nCluster feature averages (economic interpretation):\n")
print(round(regime_res$cluster_summary[, -1], 5))

# Scatter plot: returns vs volatility, coloured by regime.
# Bull = green (high return, low vol), Bear = red (low return, high vol).
cat("\nShowing regime scatter plot...\n")
plot_market_regimes(regime_res)
cat("\n")


# ── STEP 4: Gaussian Mixture Model — soft regime probabilities ────────────────
cat("STEP 4: Quantifying regime uncertainty with GMM (EM algorithm)\n")
cat("──────────────────────────────────────────────────────────────\n")

# k-means assigns each day to exactly one regime (hard assignment).
# The GMM uses the EM algorithm to compute a *probability* for each regime.
# For example: {Bull: 0.72, Sideways: 0.25, Bear: 0.03} means the model
# is fairly confident it is a Bull day but not certain.
# Days where no regime probability exceeds ~0.7 are genuinely ambiguous.

gmm_res <- fit_gmm_regimes(regime_res)

cat("EM algorithm converged in", gmm_res$iterations, "iterations.\n")
cat("Final log-likelihood:", round(gmm_res$log_likelihood, 2), "\n")

cat("\nMixing weights (% of time in each regime according to GMM):\n")
print(round(gmm_res$mixing_weights * 100, 1))

ambiguous_days <- sum(apply(gmm_res$probabilities, 1, max) < 0.70)
cat("\nDays where GMM is uncertain (max probability < 70%):",
    ambiguous_days, "\n")

# Stacked area chart: green = Bull probability, gold = Sideways, red = Bear.
# Wide red sections = market turbulence. Narrow stripes = rapid transitions.
cat("\nShowing GMM probability chart...\n")
plot_gmm_probabilities(gmm_res)
cat("\n")


# ── STEP 5: Generate a trading signal ─────────────────────────────────────────
cat("STEP 5: Generating the trading signal\n")
cat("─────────────────────────────────────\n")

# The signal has three possible values:
#   +1 = Long  (buy / hold the asset)
#    0 = Flat  (sit in cash, do nothing)
#   -1 = Short (bet on a price fall)
#
# The base rule: go long in Bull regimes, flat in Sideways, short in Bear.
#
# Optional filters (both active here):
#   use_pca_filter    — also require the PC1 score to be positive.
#                       This means BOTH the regime AND the factor model agree.
#   high_vol_quantile — cancel the signal on days with extreme volatility
#                       (top 5% most volatile days; quantile = 0.95).

# First, align the PCA scores to the same time window as the regime data.
# (regime detection drops the first ~20 warm-up rows; PCA does not.)
n_regime   <- nrow(regime_res$regime_data)
n_total    <- nrow(returns_B)
offset     <- n_total - n_regime
pca_scores <- as.numeric(pca_res$scores[(offset + 1):n_total, 1])

signal_res <- generate_regime_signal(
  regime_res        = regime_res,
  use_pca_filter    = TRUE,       # require positive PC1 score to go long
  pca_scores        = pca_scores,
  score_threshold   = 0,          # PC1 must be > 0 (any positive level)
  allow_short       = TRUE,       # short in Bear regimes
  high_vol_quantile = 0.95        # flat on the top 5% most volatile days
)

cat("Signal distribution (number of days):\n")
print(signal_res$summary)

pct_long  <- round(mean(signal_res$signal ==  1) * 100, 1)
pct_flat  <- round(mean(signal_res$signal ==  0) * 100, 1)
pct_short <- round(mean(signal_res$signal == -1) * 100, 1)

cat(sprintf("\nLong: %s%%  |  Flat: %s%%  |  Short: %s%%\n",
            pct_long, pct_flat, pct_short))

# Signal overlay: green shading = long, red = short, white = flat.
# Lets you immediately see whether the strategy was positioned correctly
# during each period of positive or negative returns.
cat("\nShowing signal overlay chart...\n")
plot_signal_overlay(signal_res)
cat("\n")


# ── STEP 6: Backtest the strategy ─────────────────────────────────────────────
cat("STEP 6: Backtesting the strategy\n")
cat("─────────────────────────────────\n")

# backtest_strategy() evaluates the historical performance of the signal.
#
# Key design features:
#   - The signal is LAGGED by one day before multiplying by returns.
#     This prevents lookahead bias: today's position was decided yesterday.
#   - Transaction costs of 5 basis points (0.05%) are charged every time
#     the position changes (e.g. going from flat to long costs 5 bps).
#   - initial_value = 100000 means we start with £100,000.
#
# The aligned_returns vector must match the signal vector in length.
# signal_res$signal_data$returns is already correctly trimmed.

aligned_returns <- signal_res$signal_data$returns

bt_res <- backtest_strategy(
  returns          = aligned_returns,
  signal           = signal_res$signal,
  initial_value    = 100000,
  trading_cost_bps = 5
)

cat("══════════════════════════════════════\n")
cat("       BACKTEST PERFORMANCE\n")
cat("══════════════════════════════════════\n")
cat(sprintf("Cumulative return  : %+.2f%%\n",  bt_res$cumulative_return  * 100))
cat(sprintf("Annualised return  : %+.2f%%\n",  bt_res$annualized_return  * 100))
cat(sprintf("Sharpe ratio       :  %.3f\n",    bt_res$sharpe_ratio))
cat(sprintf("Max drawdown       : %+.2f%%\n",  bt_res$max_drawdown       * 100))
cat(sprintf("Win rate           :  %.1f%%\n",  bt_res$win_rate           * 100))
cat(sprintf("Number of trades   :  %d\n",      bt_res$number_trades))
cat(sprintf("Total costs paid   :  %.4f%%\n",  bt_res$transaction_cost_impact * 100))
cat("══════════════════════════════════════\n")

# Equity curve: green line = portfolio value over time.
# Red shaded region = the maximum drawdown period (worst peak-to-trough loss).
# The steeper and faster the recovery from the red region, the better.
cat("\nShowing equity curve...\n")
plot_equity_curve(bt_res)
cat("\n")


# ── STEP 7: Simulate future portfolio risk ────────────────────────────────────
cat("STEP 7: Forward-simulating portfolio risk (Block Bootstrap)\n")
cat("───────────────────────────────────────────────────────────\n")

# simulate_risk() projects the range of possible portfolio values over the
# next 252 trading days (1 year) by resampling historical strategy returns.
#
# It uses BLOCK bootstrap rather than simple i.i.d. resampling.
# Instead of picking individual random days, it samples consecutive BLOCKS
# of 5 days at a time. This preserves volatility clustering — the fact that
# turbulent days tend to be followed by more turbulent days.
#
# We start from the final value of the backtest equity curve (not £100,000),
# so the simulation projects forward from where the strategy currently stands.

cat("Running 500 simulation paths (takes ~10 seconds)...\n")

sim_res <- simulate_risk(
  initial_value    = tail(bt_res$equity_curve, 1),  # start from end of backtest
  returns          = bt_res$strategy_returns,        # use actual strategy returns
  days             = 252,                            # simulate 1 year forward
  nsim             = 500,                            # 500 independent paths
  trading_cost_bps = 0,                             # costs already in strategy returns
  block_length     = 5                               # 5-day blocks (one trading week)
)

cat("\nOne-year forward simulation:\n")
cat(sprintf("  Expected final value  : £%s\n",
            formatC(sim_res$expected_final, format = "f", digits = 0, big.mark = ",")))
cat(sprintf("  Median (50th pct)     : £%s\n",
            formatC(sim_res$median_band[252], format = "f", digits = 0, big.mark = ",")))
cat(sprintf("  Downside (5th pct)    : £%s\n",
            formatC(sim_res$lower_band[252], format = "f", digits = 0, big.mark = ",")))
cat(sprintf("  Upside (95th pct)     : £%s\n",
            formatC(sim_res$upper_band[252], format = "f", digits = 0, big.mark = ",")))

starting_val <- tail(bt_res$equity_curve, 1)
implied_var  <- starting_val - sim_res$lower_band[252]
cat(sprintf("  Implied 1-year 5%% VaR : £%s\n",
            formatC(implied_var, format = "f", digits = 0, big.mark = ",")))

# Fan chart: faint grey lines = individual simulation paths.
# Red = 5th percentile (worst-case band).
# Blue = 50th percentile (median expected outcome).
# Green = 95th percentile (best-case band).
# Dashed horizontal line = starting value.
cat("\nShowing simulation fan chart...\n")
plot_simulation_fan(sim_res,
                    n_paths_shown = 60,
                    initial_value = tail(bt_res$equity_curve, 1))
cat("\n")


# ── STEP 8: Estimate Value at Risk and Expected Shortfall ─────────────────────
cat("STEP 8: Estimating daily tail risk (VaR and ES)\n")
cat("─────────────────────────────────────────────────\n")

# Value at Risk (VaR) at 95% confidence means:
#   "There is only a 5% chance of losing more than this amount in one day."
#
# Expected Shortfall (ES, also called CVaR) answers:
#   "On the days when we DO exceed the VaR, how bad is it on average?"
# ES is always larger than VaR and is the regulatory standard under Basel IV.
#
# bootstrap_var() estimates both by resampling the return series 2000 times.
# This gives us a confidence interval for each estimate, not just a point value.

cat("Running bootstrap VaR estimation (2000 replications)...\n")

risk_res <- bootstrap_var(
  returns           = bt_res$strategy_returns,
  confidence_levels = c(0.95, 0.99),
  nsim              = 2000
)

cat("\nDaily tail risk estimates:\n")
cat("══════════════════════════════════════════════════════\n")
cat(sprintf("95%% VaR  : %.3f%%    CI: [%.3f%% – %.3f%%]\n",
            risk_res$VaR_95 * 100,
            risk_res$VaR_95_CI["2.5%"]  * 100,
            risk_res$VaR_95_CI["97.5%"] * 100))
cat(sprintf("95%% ES   : %.3f%%\n",
            risk_res$ES_95 * 100))
cat(sprintf("99%% VaR  : %.3f%%    CI: [%.3f%% – %.3f%%]\n",
            risk_res$VaR_99 * 100,
            risk_res$VaR_99_CI["2.5%"]  * 100,
            risk_res$VaR_99_CI["97.5%"] * 100))
cat(sprintf("99%% ES   : %.3f%%\n",
            risk_res$ES_99 * 100))
cat("══════════════════════════════════════════════════════\n")

cat(sprintf("\nIn plain English: on a typical bad day (5%% worst days),\n"))
cat(sprintf("this strategy loses more than %.2f%% of portfolio value.\n",
            risk_res$VaR_95 * 100))
cat(sprintf("On those bad days, the average loss is %.2f%%.\n",
            risk_res$ES_95 * 100))

# Bootstrap VaR histogram: shows the distribution of VaR estimates
# across all 2000 bootstrap replications. A tight, narrow histogram
# means the estimate is reliable. A wide histogram means more uncertainty.
cat("\nShowing 95% VaR bootstrap distribution...\n")
plot_bootstrap_var(risk_res, level = 95)


# ==============================================================================
# WHAT TO TRY NEXT
# ==============================================================================
cat("\n\n")
cat("=============================================================\n")
cat("  DEMONSTRATION COMPLETE\n")
cat("=============================================================\n\n")

cat("THINGS TO TRY:\n\n")

cat("1. Change the tickers and re-run Part B:\n")
cat('   Change c("AAPL","MSFT","GOOG","AMZN","SPY") to any Yahoo Finance\n')
cat("   symbols you like and re-run from Step 1.\n\n")

cat("2. Toggle allow_short:\n")
cat("   Change allow_short = TRUE to allow_short = FALSE in Step 5\n")
cat("   and compare the equity curves. Shorting adds return in bear\n")
cat("   markets but also adds risk.\n\n")

cat("3. Turn off the PCA filter:\n")
cat("   Change use_pca_filter = TRUE to FALSE in Step 5.\n")
cat("   The strategy becomes more active (more long days) but potentially\n")
cat("   less precise.\n\n")

cat("4. Read the help page for any function:\n")
cat("   ?run_full_pipeline\n")
cat("   ?detect_market_regimes\n")
cat("   ?bootstrap_var\n\n")

cat("Happy quant modelling!\n")

