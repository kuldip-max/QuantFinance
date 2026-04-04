# QuantFinance <img src="man/figures/logo.png" align="right" height="100"/>

> **Turn raw market data into explainable regimes, trading signals, and risk metrics.**

QuantFinance is an R package for building a transparent quantitative finance workflow from the ground up. It is designed to help you move from price data to portfolio insights without stitching together a dozen disconnected scripts.

## Why this package matters

QuantFinance gives you a complete, reproducible pipeline for:

-   **Cleaning and transforming prices into returns** with a consistent interface
-   **Finding the dominant drivers of a portfolio** using PCA
-   **Detecting bull, bear, and sideways regimes** with k-means plus kNN smoothing
-   **Adding a probabilistic regime layer** with Gaussian Mixture Models
-   **Turning regimes into trading signals** with optional PCA and volatility filters
-   **Backtesting the strategy honestly** with lagged signals, transaction costs, and performance metrics
-   **Estimating future risk** with block-bootstrap simulation and bootstrap VaR / Expected Shortfall

The package is built to be understandable, inspectable, and easy to present. Every stage returns structured output, so you can explain not just the final answer, but how the answer was produced.

## Quickstart

The fastest way to see the package working is to run the full pipeline on a real multi-asset dataset.

``` r
library(QuantFinance)

tickers <- c("AAPL", "MSFT", "NVDA", "JPM", "JNJ")
prices <- get_yahoo_data(
  tickers = tickers,
  from    = "2021-01-01",
  to      = "2025-12-31",
  returns = FALSE
)

results <- run_full_pipeline(
  prices            = prices,
  n_components      = 4,
  regime_col        = "mean",
  vol_window        = 20,
  momentum_window   = 10,
  drawdown_window   = 20,
  use_knn_smoother  = TRUE,
  knn_k             = 5,
  allow_short       = TRUE,
  use_pca_filter    = TRUE,
  score_threshold   = 0,
  high_vol_quantile = 0.90,
  simulate          = TRUE,
  nsim              = 250,
  days              = 252,
  block_length      = 5,
  initial_value     = 100000,
  trading_cost_bps  = 5,
  var_nsim          = 1000,
  plot              = TRUE,
  verbose           = TRUE
)

results$summary_table
results$backtest$sharpe_ratio
results$risk
```

What you get back is not a single opaque number. You get the returns matrix, PCA output, regime labels, GMM probabilities, the signal, the backtest, the simulation output, the risk metrics, and a compact summary table.

## What the workflow looks like

The vignette walks through the same analysis in two ways:

1.  **Modular workflow**\
    Returns → PCA → regimes → GMM → signal → backtest → simulation → VaR / ES

2.  **One-call workflow**\
    `run_full_pipeline()` does the same job in a single, reproducible function call

That gives you both transparency and convenience.

## Example output

The vignette produces diagnostic plots that make the package easy to present:

-   PCA scree plot
-   regime clustering plot
-   GMM probability plot
-   signal overlay
-   equity curve
-   bootstrap fan chart
-   VaR distribution plots

A sample equity curve is shown below.

![Strategy equity curve with max-drawdown shading](man/figures/demo_output.png)

Read the full walkthrough in the vignette:

``` r
vignette("portfolio-risk-regime-analysis", package = "QuantFinance")
```

## Function reference

| Function | Purpose |
|------------------------------------|------------------------------------|
| `get_yahoo_data()` | Download adjusted close prices from Yahoo Finance |
| `calculate_returns()` | Convert prices to log or simple returns |
| `find_return_drivers()` | Run PCA on a returns matrix |
| `plot_pca_scree()` | Show PCA variance explained |
| `detect_market_regimes()` | Detect bull, bear, and sideways regimes |
| `plot_market_regimes()` | Plot regime clusters in feature space |
| `plot_regimes_over_time()` | Plot regime labels through time |
| `fit_gmm_regimes()` | Fit a Gaussian Mixture Model for soft regime probabilities |
| `plot_gmm_probabilities()` | Plot regime probability paths |
| `generate_regime_signal()` | Convert regimes into trading signals |
| `plot_signal_overlay()` | Visualise the signal on top of returns |
| `backtest_strategy()` | Backtest the strategy with costs and metrics |
| `plot_equity_curve()` | Plot equity curve and drawdown |
| `simulate_risk()` | Simulate future portfolio values with block bootstrap |
| `plot_simulation_fan()` | Plot the fan chart of simulated paths |
| `bootstrap_var()` | Estimate VaR and Expected Shortfall |
| `plot_bootstrap_var()` | Plot bootstrap VaR distributions |
| `run_full_pipeline()` | Run the complete analysis end to end |

## Installation

### From source

``` r
install.packages("QuantFinance_0.1.0.tar.gz", repos = NULL, type = "source")
```

### During development

``` r
devtools::install()
# or
pak::local_install()
```

### Load the package

``` r
library(QuantFinance)
```

## Build from source

``` r
roxygen2::roxygenise()
devtools::check()
devtools::build()
install.packages("../QuantFinance_0.1.0.tar.gz", repos = NULL, type = "source")
```

## Tests

``` r
devtools::test()
# or
testthat::test_package("QuantFinance")
```

## License

GPL-3. See `LICENSE` for details.

## Author

Kuldip Manvar — [kuldipmanvar2005\@gmail.com](mailto:kuldipmanvar2005@gmail.com)
