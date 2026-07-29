# Kronos Kill Test
## PREREGISTRATION — Version 3

**Status:** Final. This is the version to commit.
**Supersedes:** v2 of 28 July 2026.

### Changes from v2

| Ref | Change |
|---|---|
| §4.2 | **New.** Pre-registration probe record. Must be completed before the registration commit. |
| §5.3 | All three seeds must survive path validation for an asset-date to be eligible. Removes the inconsistent stringency when only two seeds survived. |
| §6.3 | Candidate rule reduced to the 2-of-3 seed condition. The consensus-median condition was logically implied and is now marked derived. `consensus_score` is retained for ranking. |
| §10.1 | `gbm_seeds: 1` and `gbm_panels: 3` pinned. Previously unspecified, and the deciding parameter for whether the test fits its own compute limit. |
| §18.2 | Compute budget must be verified against measured per-window latency before the registration commit. |

No other section changed. No threshold, cost, asset, date, or horizon was altered.

---

> Complete every `REPLACE` field, commit this file, and record the Git commit hash in §16 before generating any holdout result.

---

## 1. Registration

```yaml
registration_timestamp_utc: REPLACE
repository_commit_before_results: REPLACE
registration_author: REPLACE
independent_reviewer: REPLACE

kronos_repository_commit: 67b630e67f6a18c9e9be918d9b4337c960db1e9a
model_id: NeoQuasar/Kronos-small
model_revision: REPLACE
tokenizer_id: NeoQuasar/Kronos-Tokenizer-base
tokenizer_revision: REPLACE
adapter_patch_commit: REPLACE

example_data_blob_sha: 37ed89da1dd39adce345694521ea93adc16266bb
example_data_sha256: aa5efe0121b7cc098db1a169ed38f9878681ef14a93c85d54a618fd073048899

python_version: REPLACE
dependency_lock_hash: REPLACE
operating_system: REPLACE
cpu_model: REPLACE
available_ram_gb: REPLACE
gpu_model: NONE_OR_REPLACE
```

`model_revision` and `tokenizer_revision` are commit SHAs from the model cache, not branch names.

`adapter_patch_commit` records the local path-preserving adapter. The upstream checkout under `vendor/` remains unmodified.

`example_data_*` identify the `examples/data/XSHG_5min_600977.csv` input used by the upstream example. That file was deleted at upstream HEAD in commit `cf9744a` while the example still reads it; the blob is recovered from upstream git history into a scratch directory outside the repository and the example is driven via `PYTHONPATH`, so `vendor/` is never written to.

---

## 2. Research Question

> Does zero-shot Kronos-small produce a daily-bar, five-day, long-or-cash crypto signal that adds net-of-cost value beyond simple baselines on a post-publication holdout?

No other research question may replace this question after results are viewed.

---

## 3. Holdout

```yaml
start_date_utc: 2025-08-03
last_valid_entry_date_utc: 2026-07-21
end_date_utc: 2026-07-27
holdout_days: 359
data_status: post-publication pseudo-out-of-sample
exchange: Binance spot public archive
frequency: 1d
symbols:
  - BTCUSDT
  - ETHUSDT
  - SOLUSDT
  - BNBUSDT
  - XRPUSDT
```

The exact Kronos training cutoff is undisclosed. This period is a post-publication proxy. It is **not** described as guaranteed unseen data.

`last_valid_entry_date_utc` exists so every entered trade can complete five bars inside the holdout. Signals after that date are discarded, not truncated.

Earlier data may be used **only** as model context, code-debugging input, validation fixtures, and the §4.2 probe. It may not determine the pass/fail result, and no performance metric may be computed on it.

---

## 4. Kronos Configuration

```yaml
lookback_bars: 400
maximum_context: 512
forecast_horizon_bars: 5
temperature: 1.0
top_p: 0.9
top_k: 0
preserve_raw_paths: true
device: cpu
```

Context for the first holdout date reaches back to approximately 2024-06-29. Source data must extend earlier than that. Verify context sufficiency before generation.

### 4.1 Registered Seed Policy

```yaml
seeds: [17, 42, 2026]
sample_count_per_seed: 20
total_paths_per_asset_date: 60
```

For each asset and forecast date:

```text
seed_score_s = median(valid terminal five-day gross returns for seed s)
consensus_score = median(seed_score_17, seed_score_42, seed_score_2026)
```

All three seed results are retained and published, including losing ones. No seed may be replaced, added, or rerun after any performance figure is viewed.

### 4.2 Pre-Registration Probe Record

**This section is completed before the registration commit and never after.**

The §6 candidate rule is a conjunction and is stricter than a median-only rule. Trade frequency is therefore unknown in advance, and the §11 sample gate could be unreachable by construction. The probe measures trigger frequency so that this is known before the holdout is touched.

```yaml
probe_window_start_utc: 2025-05-01
probe_window_end_utc: 2025-07-31
probe_window_days: 92
probe_seeds: [17, 42, 2026]
probe_rule: identical to §6 and §7
probe_output: executable trade count only
```

**No return, P&L, profit factor, win rate, or price-change statistic may be computed on the probe window.** The probe measures statistical power, not performance. Computing performance on it converts this experiment into threshold mining and voids the holdout.

Record:

```yaml
probe_executable_trades: REPLACE
probe_projected_holdout_trades: REPLACE    # probe_executable_trades × (359 / 92)
probe_run_commit: REPLACE
```

Registered decision rule:

| Projection | Registered action |
|---|---|
| Above 55 | Proceed with the §6 threshold unchanged |
| 40 to 55 | Proceed unchanged. Record that `INCONCLUSIVE_NO_SAMPLE` is a likely outcome |
| Below 40 | Adjust the threshold or drop the 2-of-3 conjunction **now**, with written justification below. One adjustment only |
| Below 15 | Close the project. Do not adjust and retry |

```yaml
threshold_adjusted: TRUE_OR_FALSE
adjustment_justification: REPLACE_OR_NA
final_registered_threshold: REPLACE      # 0.0060 unless adjusted above
```

After the registration commit, the threshold is frozen under §14.

---

## 5. Prediction Validation

### 5.1 Path-Level Rejection

Reject a sampled path when any occurs:

```text
NaN or infinite value
high < max(open, close)
low > min(open, close)
high < low
volume < 0
amount < 0
```

### 5.2 Recording

Record by asset, date, and seed, during generation rather than afterwards:

```text
total paths
valid paths
rejected paths
rejection reason
valid path fraction
```

### 5.3 Seed and Asset-Date Rejection

```text
Reject the seed-level forecast when valid paths < 16 of 20.
Reject the asset-date entirely when any of the three seed-level
forecasts is rejected.
```

All three seeds must survive for an asset-date to be eligible. This keeps the §6 rule meaning exactly two of three at every eligible date. Rejected asset-dates are logged with reason `SEED_VALIDATION_FAILURE` and are not counted as candidates, signals, or trades.

---

## 6. Signal

### 6.1 Per-Path Return

```text
terminal_gross_return_i =
    predicted_day_5_close_i / next_day_entry_price - 1
```

### 6.2 Per-Seed and Consensus Statistics

For each seed, calculate and report:

```text
median_terminal_return
mean_terminal_return
p25_terminal_return
p75_terminal_return
positive_path_fraction
forecast_dispersion
```

```text
seed_score = median_terminal_return
consensus_score = median(seed_score_17, seed_score_42, seed_score_2026)
```

### 6.3 Candidate Rule

```text
candidate exists when:
    count(seed_score_s > registered_threshold) >= 2
```

`consensus_score > registered_threshold` is **derived, not a separate condition**. For three sorted values the median is the middle value, so two of three exceeding the threshold implies the median exceeds it. The condition is stated here as a property, not a gate, so that two implementations cannot disagree about which clause binds.

`consensus_score` is retained and is the ranking key in §7.1.

### 6.4 Interpretation Limits

`positive_path_fraction` is a model sampling frequency, not a calibrated probability. It is reported as a diagnostic and may not be used as a gate.

`seed_score` and `consensus_score` are robust central estimates of a forecast path distribution. Neither is an expected return.

No optimized stop loss, take profit, or dynamic threshold is permitted.

---

## 7. Execution Rules

```yaml
entry: next completed daily bar open
hold_period: 5 completed daily bars
exit: fifth completed daily bar close
position_mode: long_or_cash
shorting: false
leverage: false

starting_equity: 1.0
position_notional_fraction: 0.20
maximum_open_positions: 2
maximum_gross_exposure: 0.40
maximum_one_position_per_asset: true
new_signal_while_asset_open: ignore

incomplete_trade_at_holdout_end: exclude
reinvestment: portfolio_equity_only
```

No trade may use the signal-day close as an executable entry.

### 7.1 Slot Allocation

When eligible candidates exceed available position slots:

1. Rank candidates by `consensus_score` descending
2. Break an exact tie by symbol ascending alphabetically
3. Select until the maximum position count is reached
4. Discard all remaining candidates. Do not defer them to a later date
5. Log every discarded candidate with reason `NO_AVAILABLE_SLOT`

No discretionary selection is permitted.

### 7.2 Deployment as a Derived Output

```text
average_gross_deployment =
    sum(daily gross exposure fraction) / holdout_days
```

Also report median daily deployment, maximum daily deployment, share of days fully in cash, share with one position, share with two positions, and candidates rejected for slot constraints.

At exactly 40 completed trades the illustrative figure is `40 × 5 × 0.20 / 359 = 11.14%`. **This is an illustration, not an assumption.** The ledger-derived value controls and must be computed from `reports/daily_position_ledger.csv`.

---

## 8. Cost Models

Historical spot L1 quotes are not part of the Binance spot kline archive used here. Reconstructing per-decision spreads would require a separate data source and is out of scope. The test therefore uses fixed preregistered proxies.

### 8.1 Headline

```yaml
round_trip_cost_bps: 30
entry_cost_bps: 15
exit_cost_bps: 15
```

### 8.2 Stress

```yaml
round_trip_cost_bps: 40
entry_cost_bps: 20
exit_cost_bps: 20
```

Regular-tier taker fees contribute approximately 20 bps round trip. The remaining 10 bps in the headline model conservatively represents spread and slippage.

**The test must not claim 30 bps is the realized cost.** It is a preregistered conservative proxy.

No zero-cost result may be used for a pass decision. Costs are deducted from portfolio equity at both entry and exit.

---

## 9. Baselines

Run identical holding, capital, slot-allocation, and cost rules for:

```text
cash
buy and hold
five-day persistence
20/60-day EMA trend
20-day time-series momentum
random score matched to Kronos trade frequency
```

```yaml
random_baseline_seeds: 500
```

A baseline may not use more capital, information, or execution flexibility than Kronos.

---

## 10. Negative Controls

The four controls test different failures and are not substitutes for one another.

| Control | Primary failure tested |
|---|---|
| A. Correlated GBM | Structural portfolio bias and pathological behaviour on zero-drift synthetic inputs |
| B. Circular shift | False alignment between forecasts and later returns, with score autocorrelation preserved |
| C. Block permutation | Chance performance after destroying score-return correspondence |
| D. No-lookahead mutation | Direct implementation leakage |

### 10.1 Control A: Correlated GBM Smoke Test

```yaml
panels: 3
gbm_seeds: 1
assets_per_panel: 5
dates_per_panel: 359
drift: 0
volatility: match_observed
cross_asset_correlation: match_observed_approximately
purpose: smoke_test_only
```

Panel and seed counts are pinned because Control A is the only control requiring fresh Kronos inference and therefore governs whether the whole test fits the §18 compute limit. Three panels at one seed is 5,385 windows, matching the headline run. Three seeds would triple it.

**Three panels cannot estimate a false-pass rate.** Statistical null estimation is delegated to Controls B and C. Control A detects gross implementation faults only.

Required outputs per panel: net return, profit factor, trade count, invalid-path statistics.

Smoke-test failure occurs when:

```text
median GBM-panel net return > 0
OR more than one of three panels passes the full performance gate
OR an implementation invariant fails
```

A single positive panel is not automatically a software bug.

### 10.2 Control B: Circular Forecast Shift

```yaml
repetitions: 500
minimum_absolute_shift_days: 30
preserve_score_series_autocorrelation: true
```

Reuses cached forecasts. No fresh inference.

### 10.3 Control C: Return-Block Permutation

```yaml
repetitions: 500
block_length_days: 5
```

Reuses cached forecasts. No fresh inference.

### 10.4 Control D: Explicit No-Lookahead Test

Modify future prices after a chosen cutoff and regenerate.

```text
Requirement: all signals dated before the cutoff remain byte-for-byte unchanged.
```

**Control D runs before any performance figure is generated or viewed. A failure voids the entire backtest.**

### 10.5 Control Requirements

```text
actual consensus result > 95th percentile of circular-shift results
full-gate false-pass rate across circular shifts <= 5%
full-gate false-pass rate across block permutations <= 5%
no-lookahead test passes
GBM smoke test passes
```

---

## 11. Minimum Sample Gate

Applied **after** path validation, three-seed eligibility, the §6 candidate rule, one-position-per-asset, slot allocation, holdout-end exclusion, full five-day completion, and headline costs.

```text
consensus completed trades >= 40
active calendar months >= 8
assets with at least one completed trade >= 3
```

If completed trades are below 40:

```text
classification = INCONCLUSIVE_NO_SAMPLE
live_platform_action = DO_NOT_BUILD
research_action = WAIT_FOR_MORE_POST_PUBLICATION_DATA_OR_CLOSE
```

Do not lower the threshold, do not count rejected or overlapping candidates as trades, and do not re-run this holdout under a different rule. The §4.2 probe existed precisely so this decision was made in advance.

---

## 12. Pass-to-Extended-Research Gate

Every consensus-portfolio condition must pass:

```text
completed trades >= 40
active months >= 8
aggregate headline-cost net return > 0
headline-cost net profit factor >= 1.15
95% block-bootstrap lower bound on profit factor > 1.00
beats best active baseline in >= 60% of active months
no single asset > 50% of total net profit
no single month > 35% of total net profit
40-bps stress net return >= 0
actual performance > 95th percentile of shifted controls
circular-shift full-gate false-pass rate <= 5%
block-permutation full-gate false-pass rate <= 5%
GBM smoke test passes
no-lookahead test passes
```

### 12.1 Seed Agreement Gate

Construct three seed-only portfolios using identical execution and slot rules.

```text
at least 2 of 3 seed-only portfolios satisfy:
    aggregate headline-cost net return > 0
    headline-cost profit factor >= 1.00

and the consensus portfolio passes every condition in §12
```

All three seed-only results are published. The consensus result may not conceal a materially failing seed.

---

## 13. Classification

```text
FAIL
    any implementation, leakage, control, stress-cost, or performance gate fails

INCONCLUSIVE_NO_SAMPLE
    implementation and controls are valid but the §11 sample gate fails

INCOMPLETE_TIME_BUDGET
    registered time or compute budget expires before valid completion

PROMISING
    every preregistered gate passes

PRODUCTION_READY
    impossible from this test
```

`PROMISING` authorizes extended historical research only.

---

## 14. Prohibited Changes After Registration

- Changing assets
- Changing holdout dates
- Changing the five-day horizon
- Changing the registered threshold
- Changing the 30/40-bps cost models
- Adding indicators, features, filters, or optimizations
- Selecting favourable months
- Removing losing assets, trades, or seeds
- Changing inference parameters
- Changing, adding, or re-running seeds
- Changing slot allocation
- Changing pass thresholds
- Increasing position size
- Counting unfinished or rejected trades
- Reporting a single favourable seed as the headline

Any change requires a new experiment, a new preregistration, and a new untouched evaluation period.

---

## 15. Required Outputs

```text
reports/config.json
reports/environment.txt
reports/git_commits.txt
reports/latency.csv
reports/time_log.csv
reports/data_quality.md
reports/probe_result.md
reports/prediction_quality_by_seed.md
reports/consensus_trades.csv
reports/discarded_candidates.csv
reports/daily_position_ledger.csv
reports/deployment_metrics.json
reports/monthly_returns.csv
reports/asset_contributions.csv
reports/seed_comparison.md
reports/baseline_comparison.md
reports/bootstrap_distribution.csv
reports/gbm_smoke_test.csv
reports/circular_shift_controls.csv
reports/block_permutation_controls.csv
reports/final_report.md
```

Every number traces to a config hash, a git commit, and a data hash.

---

## 16. Final Registration Sign-Off

```yaml
probe_completed: TRUE_OR_FALSE
compute_budget_verified: TRUE_OR_FALSE
registration_completed_by: REPLACE
registration_reviewed_by: REPLACE
registration_git_commit: REPLACE
results_not_viewed_before_commit: true
```

---

## 17. Economic Authorization Gate

The backtest is capital-independent. Equity is normalized to 1.0 and every result is a fraction of equity. Committed capital affects nothing in §1 through §16. It governs only what may happen after the result.

### 17.1 Registered Economic Inputs

```yaml
committed_capital_usd: REPLACE
minimum_expected_annual_net_profit_usd_to_justify_live_build: REPLACE
maximum_additional_engineering_budget_usd: REPLACE
maximum_future_canary_loss_usd: REPLACE

kill_test_promising_authorizes:
  - extended_historical_research

kill_test_promising_does_not_authorize:
  - shadow_platform_build
  - exchange_api_integration
  - canary_funding
  - production_deployment
```

### 17.2 Scenario Calculation

Calculated before results:

```text
annual_profit_at_2_percent = committed_capital_usd × 0.02
annual_profit_at_5_percent = committed_capital_usd × 0.05
```

These are total-equity returns. **Do not multiply again by average deployment.** If a figure is quoted on deployed capital instead, convert first:

```text
total-equity return = deployed-capital return × average deployment
```

The return basis must always be labelled.

Optional IDR conversion must state source, reference date, and whether the rate is indicative.

```yaml
idr_rate_source: Bank Indonesia JISDOR
idr_rate_reference_date: REPLACE
idr_rate: REPLACE
```

JISDOR sat in the 17,900 to 18,100 range through July 2026. Retrieve the rate for the actual reference date rather than reusing a figure from this document.

### 17.3 Authorization Rule

Even when the result is `PROMISING`:

```text
live build authorization = FALSE
```

A separate post-test decision is required, and may authorize further engineering only when all hold:

```text
projected annual dollar benefit >= minimum_expected_annual_net_profit_usd_to_justify_live_build
approved engineering budget <= maximum_additional_engineering_budget_usd
the extended historical validation plan is separately approved
```

A strong kill-test result may not automatically increase registered committed capital.

---

## 18. Time and Compute Budget

```yaml
maximum_focused_human_hours: 24
maximum_calendar_days: 4
maximum_unattended_compute_hours: 24
```

Tracked in `reports/time_log.csv`. The §4.2 probe precedes registration and counts toward the human-hour total.

### 18.1 Abort Conditions

Stop and classify `INCOMPLETE_TIME_BUDGET` when any limit is exceeded before valid completion. At the limit:

- Preserve all code, logs, and partial outputs
- Do not remove controls
- Do not reduce repetitions
- Do not change seeds
- Do not relax validation
- Do not view or use partial performance as a pass decision

### 18.2 Compute Verification

Before the registration commit, measure per-window latency and verify the total fits.

```text
probe      1,380 windows
headline   5,385 windows
Control A  5,385 windows
total     12,150 windows
```

```yaml
measured_median_seconds_per_window: REPLACE
projected_total_compute_hours: REPLACE
fits_within_24_hours: TRUE_OR_FALSE
```

If the projection exceeds 24 hours, reduce `panels` in §10.1 to 2 **before** committing. Do not discover this during execution and improvise.

### 18.3 Extension Rule

An extension requires a new decision record specifying reason, additional hours, remaining tasks, and whether any performance result has been viewed. Once performance has been viewed, any methodological change requires a new preregistration and a new untouched evaluation period.

---

## 19. Final Rule

```text
FAIL
    close the Kronos profit track

INCONCLUSIVE_NO_SAMPLE
    do not build live infrastructure
    wait for more post-publication observations, or close

INCOMPLETE_TIME_BUDGET
    preserve work
    approve one bounded extension, or close

PROMISING
    extended historical research only
    no live authorization
```
