# QuantFinance <img src="man/figures/logo.png" align="right" height="100"/>

> **A walk-forward, cost-aware, leakage-tested regime strategy in R —
> with hand-implemented EM-GMM, PCA, and block-bootstrap risk.**

QuantFinance is an R package built to survive the question every backtest
should be asked: *"How do you know there's no look-ahead?"* Every function
that touches a trading decision is estimated on an expanding window and
frozen before it sees the day it's scoring; the claim is checked by an
automated regression test, not just asserted in a doc comment. The bar for
this project is methodological honesty, not a headline Sharpe ratio.

## What the package actually does

-   **Detects market regimes causally.** `detect_market_regimes_walk_forward()`
    refits k-means and a **hand-rolled EM-GMM** on an expanding window,
    classifies out-of-sample days with parameters *frozen* before those
    days, and smooths labels with a causal trailing-majority vote (not a
    k-NN smoother that votes with future neighbours).
-   **Wires the GMM into the P&L.** Position size is
    `P(Bull) − P(Bear)` — the mixture model's posterior probabilities, not
    a decorative side output.
-   **Compares itself to two honest yardsticks.** A one-line
    time-series-momentum baseline (Moskowitz–Ooi–Pedersen) and SPY
    buy-and-hold, on the identical window and identical transaction
    costs, with exposure (`time_in_market`, `avg_exposure`) disclosed so
    the risk-adjusted comparison is fair.
-   **Estimates risk with a block bootstrap**, not i.i.d. resampling —
    `simulate_risk()` and `bootstrap_var()` share a block-sampling core
    that preserves volatility clustering, which an i.i.d. bootstrap
    destroys.
-   **Charges costs when the position changes**, not when the raw signal
    changes a day early, and reports VaR/ES as `pmax(0, -quantile)` so a
    gain-quantile is never reported as a phantom loss.
-   **Keeps a full-sample (in-sample) path too** — `detect_market_regimes()`,
    `fit_gmm_regimes()`, full-sample PCA — explicitly labelled
    *descriptive/exploratory only*. The package reports both the
    in-sample and walk-forward Sharpe side by side; the gap between them
    is presented as a direct measurement of look-ahead bias, not hidden.

**How this is verified, not just claimed:** `tests/testthat/test-walk-forward.R`
mutates every return after day *t* into an unrelated process and asserts
every regime label, GMM probability, and signal at or before day *t* is
byte-identical between the mutated and unmutated runs. If any estimator
in the strategy path used full-sample information, this test fails
immediately. It currently passes, along with the rest of the 175-test
suite.

## Quickstart: sector ETFs vs SPY

The flagship analysis trades nine SPDR sector ETFs equal-weight and
benchmarks against SPY buy-and-hold, 2015–2025 (long enough to include
the 2018 vol spike, the 2020 crash, and the 2022 bear market).

``` r
library(QuantFinance)

sector_tickers <- c("XLK", "XLF", "XLE", "XLV", "XLP",
                    "XLY", "XLI", "XLU", "XLB")

prices <- get_yahoo_data(sector_tickers, from = "2015-01-01",
                         to = "2025-12-31", returns = FALSE)
spy    <- get_yahoo_data("SPY", from = "2015-01-01",
                         to = "2025-12-31", returns = FALSE)
spy_returns <- as.numeric(calculate_returns(spy, method = "log"))

set.seed(2026)
results <- run_full_pipeline(
  prices            = prices,
  benchmark_returns = spy_returns,
  walk_forward      = TRUE,     # the default — causal regimes + GMM sizing
  trading_cost_bps  = 5,
  nsim              = 250,
  var_nsim          = 1000
)

results$summary_table       # walk-forward headline metrics
results$backtest$sharpe_ratio
results$baseline$backtest$sharpe_ratio   # momentum baseline, same window
results$risk                # block-bootstrap VaR / ES
```

### Headline numbers (one seeded run, real data, `set.seed(2026)`)

|                     | Strategy | Momentum baseline | SPY (buy & hold) |
|---------------------|---------:|-------------------:|------------------:|
| Annualised return   |    2.13% |               5.88% |             13.14% |
| Annualised volatility |  6.24% |              11.19% |             18.05% |
| Sharpe ratio        |    0.368 |               0.567 |              0.775 |
| Max drawdown        |  -18.81% |             -24.98% |            -35.75% |
| Time in market      |   67.08% |              80.69% |             100.00% |

95% VaR 0.64% (CI 0.57–0.71%), 99% VaR 1.34% (CI 1.22–1.47%) on the
strategy's own net-of-cost returns, from a 5-day block bootstrap.

**Read this honestly, not as an alpha claim:** on this ten-year sample,
SPY buy-and-hold has the highest Sharpe of the three rows. The regime
strategy does not beat a one-line momentum rule here either. That is
disclosed on purpose — the walk-forward Sharpe is the only number in
this project offered as a performance claim, and the full-sample
(in-sample) version of the same strategy scores a misleading 0.143→0.368
higher once look-ahead is removed... — see the vignette for the exact
in-sample-vs-walk-forward comparison and why it matters more than the
absolute level. Reproduce these numbers with the exact call above.

## The two estimation paths

| | Full-sample (`walk_forward = FALSE`) | Walk-forward (`walk_forward = TRUE`, default) |
|---|---|---|
| Regimes | `detect_market_regimes()` — one k-means fit on the whole series | `detect_market_regimes_walk_forward()` — expanding-window refits |
| GMM | `fit_gmm_regimes()` — fit once on all data | Frozen params scored causally each refit window |
| Vol gate | Full-sample quantile | Expanding (causal) quantile |
| PCA filter | Full-sample `prcomp` loadings | `walk_forward_pc1()` — loadings frozen per refit |
| Use it for | Description, plots, teaching | Anything that reports a Sharpe ratio |

Both paths call the *same* estimator code
(`.label_clusters()`, `.fit_gmm_em()`, `.gmm_responsibilities()`) so the
only difference is what data each is allowed to see when.

## Function reference

| Function | Purpose |
|------------------------------------|------------------------------------|
| `get_yahoo_data()` | Download adjusted close prices from Yahoo Finance |
| `calculate_returns()` | Convert prices to log or simple returns |
| `find_return_drivers()` | Full-sample PCA on a returns matrix (exploratory) |
| `plot_pca_scree()` | Show PCA variance explained |
| `detect_market_regimes()` | Full-sample k-means regimes (exploratory) |
| `detect_market_regimes_walk_forward()` | Causal, expanding-window k-means + GMM regimes (strategy path) |
| `walk_forward_pc1()` | Causal PC1 scores with per-refit frozen loadings |
| `plot_market_regimes()` | Plot regime clusters in feature space |
| `plot_regimes_over_time()` | Plot regime labels through time |
| `fit_gmm_regimes()` | Full-sample EM-GMM soft regime probabilities (exploratory) |
| `plot_gmm_probabilities()` | Plot regime probability paths |
| `generate_regime_signal()` | Regimes → position, with binary or probability-weighted sizing, causal vol gate, PCA filter |
| `generate_momentum_signal()` | Naive time-series momentum baseline (honesty check) |
| `plot_signal_overlay()` | Visualise the signal on top of returns |
| `backtest_strategy()` | Lagged, cost-aware backtest with exposure and benchmark metrics |
| `plot_equity_curve()` | Plot equity curve and drawdown |
| `simulate_risk()` | Block-bootstrap simulation of future portfolio values |
| `plot_simulation_fan()` | Plot the fan chart of simulated paths |
| `bootstrap_var()` | Block-bootstrap VaR and Expected Shortfall |
| `plot_bootstrap_var()` | Plot bootstrap VaR distributions |
| `run_full_pipeline()` | Full walk-forward pipeline: regimes → GMM sizing → three-way backtest → risk, in one call |

## Installation

### From source

``` r
install.packages("QuantFinance_0.2.0.tar.gz", repos = NULL, type = "source")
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
install.packages("../QuantFinance_0.2.0.tar.gz", repos = NULL, type = "source")
```

## Tests

``` r
devtools::test()
# or
testthat::test_package("QuantFinance")
```

The suite includes a leakage regression test
(`tests/testthat/test-walk-forward.R`) that is the single most important
test in the package — it is what backs the "no look-ahead" claim above.

## Read more

-   `vignette("portfolio-risk-regime-analysis", package = "QuantFinance")`
    — the full walk-forward analysis, including the in-sample-vs-honest
    Sharpe comparison and the risk engine.
-   [`PROJECT_NOTES.md`](PROJECT_NOTES.md) — the project narrative,
    resume bullets, and an "attack question" Q&A for interview prep.

## License

GPL-3. See `LICENSE` for details.

## Author

Kuldip Manvar — [kuldipmanvar2005\@gmail.com](mailto:kuldipmanvar2005@gmail.com)
