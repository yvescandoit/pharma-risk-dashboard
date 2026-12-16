# US Pharma vs XLV: Performance and Risk Dashboard

A Power BI dashboard comparing eight large US pharma and biotech stocks with the health care sector ETF (XLV) from January 2021 to December 2026. The return and risk numbers are computed in R with my own package, [`pfoliokitr`](https://github.com/yvescandoit/pfoliokitr), and the reporting layer is built in Power BI.

> Educational analysis only. Not investment advice.

## Dashboard

| Performance | Risk | Key findings |
|---|---|---|
| ![Performance](images/performance.PNG) | ![Risk](images/risk.PNG) | ![Findings](images/findings.PNG) |

A PDF copy is in [`dashboard/pharma_dashboard.pdf`](dashboard/pharma_dashboard.pdf).

## Questions the dashboard answers

1. How did each stock grow compared with XLV?
2. Which stocks gave the best return for the risk taken?
3. How deep were the worst falls?
4. How bad were the worst days, and does a normal-curve model understate them?
5. How strongly does each stock move with the sector, and what is left over (beta and alpha)?

## Data

| Item | Value |
|---|---|
| Source | Yahoo Finance adjusted daily closing prices, fetched with `quantmod` (through `pfoliokitr`) |
| Stocks | LLY, PFE, MRK, JNJ, ABBV, AMGN, BMY, GILD |
| Benchmark | XLV |
| Period | 4 Jan 2021 to 11 Dec 2026 |
| Returns | Daily log returns |
| Risk-free rate | 5% a year (constant) |
| VaR / CVaR | 95% confidence, daily, historical and Gaussian |
| Benchmark for beta / alpha | XLV |

**Data as of 11 Dec 2026.** Adjusted prices are restated over time (dividends, splits), so re-running the code later gives different numbers.

## How it works

```
R (pfoliokitr)  ->  three CSV files  ->  Power BI model  ->  DAX measures  ->  report pages
```

**1. R** fetches prices, computes returns, and writes three tables:

| Table | Content |
|---|---|
| `Prices` | One row per date per ticker: `Date`, `Ticker`, `AdjClose`, `LogRet` |
| `Stocks` | One row per ticker: company, sub-sector, benchmark flag |
| `Metrics` | One row per ticker: return, volatility, Sharpe, Sortino, Calmar, max drawdown, skewness, kurtosis, VaR/CVaR (historical and Gaussian), beta, alpha |

**2. Power BI model (star schema)**

- `Stocks` (one) to `Prices` (many) on `Ticker`
- `Date` (one) to `Prices` (many) on `Date`
- `Stocks` (one) to `Metrics` (one) on `Ticker`

The `Date` table is a calculated table with one row per calendar day, marked as the date table.

**3. DAX measures** (time-window measures respond to the date slicer; the `Metrics` table covers the full period)

```
Date =
VAR MinD = MIN(Prices[Date])
VAR MaxD = MAX(Prices[Date])
RETURN CALENDAR(MinD, MaxD)

Latest Price =
VAR MaxDt = MAX(Prices[Date])
RETURN CALCULATE(MAX(Prices[AdjClose]), Prices[Date] = MaxDt)

Start Price =
VAR MinDt = CALCULATE(MIN(Prices[Date]), ALLSELECTED('Date'))
RETURN CALCULATE(MAX(Prices[AdjClose]), REMOVEFILTERS('Date'), Prices[Date] = MinDt)

Cumulative Return = DIVIDE([Latest Price], [Start Price]) - 1

Indexed Value = 100 * DIVIDE([Latest Price], [Start Price])

Ann Volatility = STDEV.S(Prices[LogRet]) * SQRT(252)

CAGR =
VAR StartDt = CALCULATE(MIN(Prices[Date]), ALLSELECTED('Date'))
VAR EndDt   = MAX(Prices[Date])
VAR YrSpan  = DIVIDE(DATEDIFF(StartDt, EndDt, DAY), 365.25)
RETURN IF(YrSpan > 0, POWER(1 + [Cumulative Return], 1 / YrSpan) - 1)
```


## Key findings

- **LLY** led on return, Sharpe and alpha: 44.4% a year, Sharpe 1.15, alpha +26% against XLV. It also had the highest volatility (32.4%) and the worst average loss on its worst 5% of days (-4.3%).
- **PFE and BMY** trailed: 0.5% and 3.5% a year, negative Sharpe ratios (-0.17 and -0.06), and deep drawdowns (59% and 48%). Both earned less than the 5% risk-free rate.
- **JNJ and XLV** were the defensive end: volatility of 17.7% and 15.0%, and max drawdowns of 18.4% and 17.1%.
- **Volatility alone hid risk.** Six stocks had similar volatility (23-25%), yet their max drawdowns ranged from 22% (ABBV) to 59% (PFE).
- **Tail losses were worse than a normal curve predicts.** On the worst 5% of days, the actual average loss exceeded the Gaussian estimate for 8 of 9 tickers (ABBV had the biggest gap: -3.5% vs -2.9%).
- **Seven of eight stocks had a beta below 1** against XLV. LLY (1.29) was the exception.

## Limitations

- The 5% risk-free rate is constant. Rates were near zero in 2021-22, so Sharpe and Sortino are understated for that stretch.
- The eight stocks are large companies I chose, not a random sample.
- XLV very likely holds most of these stocks, so beta and alpha against it are partly mechanical.
- One stock (LLY) has a large influence on the picture over this window.
- Adjusted closes include dividends, and there are no trading costs or taxes.
- Past performance does not predict future results.

## Reproduce

1. Install the package: `devtools::install_github("yvescandoit/pfoliokitr")` (v0.1.1 or later).
2. Run `data-raw/export_pharma.R`. It writes `Prices.csv`, `Stocks.csv` and `Metrics.csv`.
3. In Power BI Desktop, import the three CSVs, set the column types, create the relationships above, and add the DAX measures.

The `.pbix` file and `Prices.csv` are not included, because they contain downloaded price data. The script regenerates them.

## Repository contents

```
data-raw/export_pharma.R        R script that builds the three tables
data/Stocks.csv                 Ticker, company, sub-sector, benchmark flag
dashboard/pharma_dashboard.pdf  PDF export of the report
images/                         Screenshots used above
```

## Disclaimer

This project is for learning purposes and Nothing here is an investment advice.
