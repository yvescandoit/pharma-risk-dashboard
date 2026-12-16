
# ---- 0. Load the package ----------------------------------------------------
library(pfoliokitr)

# ---- 1. Settings ------------------------------------------------------------
tickers   <- c("LLY", "PFE", "MRK", "JNJ", "ABBV", "AMGN", "BMY", "GILD", "XLV")
benchmark <- "XLV"
from      <- "2021-01-01"
conf      <- 0.95                    # VaR / CVaR confidence level
out_dir   <- "data-raw/output"

# ---- 2. Fetch prices and compute returns ------------------------------------
px  <- setNames(lapply(tickers, tckr_data, from = from), tickers)   # adjusted close


ret <- lapply(px, log_ret)                                          # daily log returns
rf  <- 0.05                                                        # annual risk-free rate

# ---- 3. Prices table (long format) ------------------------------------------
prices_list <- vector("list", length(tickers))
for (i in seq_along(tickers)) {
  tk <- tickers[i]
  x  <- px[[tk]]
  price <- as.numeric(zoo::coredata(x))
  prices_list[[i]] <- data.frame(
    Date     = as.Date(zoo::index(x)),
    Ticker   = tk,
    AdjClose = price,
    LogRet   = c(NA, diff(log(price))),     # first day has no previous day
    stringsAsFactors = FALSE
  )
}
prices <- do.call(rbind, prices_list)
prices <- prices[order(prices$Ticker, prices$Date), ]
rownames(prices) <- NULL

# ---- 4. Metrics table (one row per ticker) ----------------------------------
metrics_list <- vector("list", length(tickers))
for (i in seq_along(tickers)) {
  tk <- tickers[i]
  r  <- ret[[tk]]

  m  <- metrics(r, rf)                                       # return, vol, Sharpe, ...
  rh <- risk_metrics(r, p = conf, method = "historical")
  rg <- risk_metrics(r, p = conf, method = "gaussian")

  hist_df  <- as.data.frame(combine_metrics(m, rh))
  gauss_df <- as.data.frame(combine_metrics(m, rg))

  if (tk == benchmark) {                                     # no beta/alpha against itself
    rel_df <- data.frame(beta = NA_real_, alpha = NA_real_)
  } else {
    rel_df <- as.data.frame(combine_metrics(
      relative_metrics(r, ret[[benchmark]], rf = rf)))
  }

  d <- as.Date(zoo::index(r))

  # percent-valued outputs are divided by 100 so Power BI receives decimals
  metrics_list[[i]] <- data.frame(
    Ticker         = tk,
    AnnReturn      = hist_df$ann_return / 100,
    AnnVol         = hist_df$ann_volatility / 100,
    Sharpe         = hist_df$sharpe_ratio,
    Sortino        = hist_df$sortino_ratio,
    Calmar         = hist_df$calmar_ratio,
    MaxDrawdown    = hist_df$max_drawdown / 100,
    Skewness       = hist_df$skewness,
    ExcessKurtosis = hist_df$kurtosis,
    VaR95_Hist     = hist_df$var / 100,
    CVaR95_Hist    = hist_df$cvar / 100,
    VaR95_Gauss    = gauss_df$var / 100,
    CVaR95_Gauss   = gauss_df$cvar / 100,
    Beta           = rel_df$beta,
    Alpha          = rel_df$alpha / 100,
    RiskFreeRate   = rf,
    StartDate      = min(d),
    EndDate        = max(d),
    stringsAsFactors = FALSE
  )
}
metrics_tbl <- do.call(rbind, metrics_list)


# ---- 5. Stocks table --------------------------------------------------------
stocks <- data.frame(
  Ticker = c("LLY", "PFE", "MRK", "JNJ", "ABBV", "AMGN", "BMY", "GILD", "XLV"),
  Company = c("Eli Lilly", "Pfizer", "Merck", "Johnson & Johnson", "AbbVie",
              "Amgen", "Bristol Myers Squibb", "Gilead Sciences",
              "Health Care Select Sector SPDR Fund"),
  SubSector = c("Big Pharma", "Big Pharma", "Big Pharma", "Big Pharma",
                "Biotech", "Biotech", "Big Pharma", "Biotech",
                "Benchmark (ETF)"),
  IsBenchmark = c(rep(FALSE, 8), TRUE),
  stringsAsFactors = FALSE
)


# ---- 7. Write CSVs ----------------------------------------------------------
# na = "" writes blanks instead of the text "NA" (which Power BI reads as text)
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
write.csv(prices,      file.path(out_dir, "Prices.csv"),  row.names = FALSE, na = "")
write.csv(stocks,      file.path(out_dir, "Stocks.csv"),  row.names = FALSE, na = "")
write.csv(metrics_tbl, file.path(out_dir, "Metrics.csv"), row.names = FALSE, na = "")

