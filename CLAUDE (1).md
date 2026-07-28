# CLAUDE.md

Operating instructions for `kronos-killtest`. Read fully before the first action in any session.

---

## What this project is

A **bounded, preregistered kill test**. It answers one question and then terminates.

> Does zero-shot Kronos-small produce a daily-bar, five-day, long-or-cash crypto signal that adds net-of-cost value beyond simple baselines on a post-publication holdout?

**The deliverable is one of four labels**: `FAIL`, `INCONCLUSIVE_NO_SAMPLE`, `INCOMPLETE_TIME_BUDGET`, `PROMISING`.

This is **not** a trading bot. There are no exchange credentials, no order placement, and no live capital anywhere in this repo, under any outcome. `PROMISING` authorizes further research only.

`PREREGISTRATION.md` is the authoritative specification. This file is operational guidance. **Where they conflict, PREREGISTRATION.md wins and you must stop and flag the conflict.**

---

## Absolute prohibitions

Violating any of these voids the experiment. If a task appears to require one, **stop and ask. Do not work around it.**

1. **Never modify anything under `vendor/`.** It is a pinned upstream checkout. All changes go in `src/kronos_adapter.py`.
2. **Never compute returns, P&L, profit factor, or any performance metric on dates before 2025-08-03.** Pre-holdout data is for context, debugging, validation fixtures, and candidate counting only.
3. **Never change a seed, add a seed, or rerun a seed.** Registered seeds are `17`, `42`, `2026`. All three results are published including losing ones.
4. **Never change any parameter in `PREREGISTRATION.md` Sections 2 through 15** after the registration commit. Check `git log` for the registration commit before proposing any parameter change.
5. **Never silently fall back.** No default values for missing data, no try/except that swallows a validation failure, no interpolation of missing bars. Raise and halt.
6. **Never drop, filter, or exclude a trade, asset, or month** for any reason not written in the preregistration.
7. **Never present a partial or in-progress result as a pass decision.**

---

## Traps that have already cost time

**The lookback window.** Forecasts need 400 prior bars. The holdout starts 2025-08-03, so context reaches back to roughly 2024-06-29, and the probe reaches earlier still. **Download from 2023-01 onward.** Verify context sufficiency for the first holdout date before generating anything.

**Binance column mapping.** Kronos consumes OHLCVA. In Binance daily klines, `amount` maps to `quote_asset_volume`, not `volume`. Confirm the column order against the archive header. Do not parse by positional index without checking.

**The adapter inverse transform.** The upstream predictor normalizes per window and inverse-transforms on the way out. When you remove the sample-axis averaging, confirm the inverse transform is applied **per path**, not to an already-averaged array. Getting this wrong yields 20 near-identical paths that look plausible and are meaningless. Print shapes at `sample_count=3` and verify path dispersion is non-zero.

**Forecast caching.** Persist every raw path array to `data/forecasts/` immediately after generation. Controls B and C reuse them. Regenerating turns a 5-minute step into hours.

---

## Pinned parameters

Mirrored from `PREREGISTRATION.md` for convenience. That file is authoritative.

```yaml
model_id: NeoQuasar/Kronos-small
tokenizer_id: NeoQuasar/Kronos-Tokenizer-base
lookback_bars: 400
maximum_context: 512
forecast_horizon_bars: 5
temperature: 1.0
top_p: 0.9
top_k: 0
sample_count_per_seed: 20
seeds: [17, 42, 2026]
device: cpu

holdout_start_utc: 2025-08-03
holdout_end_utc: 2026-07-27
symbols: [BTCUSDT, ETHUSDT, SOLUSDT, BNBUSDT, XRPUSDT]
frequency: 1d

candidate_threshold: 0.0060
headline_round_trip_cost_bps: 30
stress_round_trip_cost_bps: 40

starting_equity: 1.0
position_notional_fraction: 0.20
maximum_open_positions: 2
maximum_gross_exposure: 0.40
hold_period_bars: 5

gbm_panels: 3
gbm_seeds: 1
circular_shift_repetitions: 500
block_permutation_repetitions: 500
random_baseline_seeds: 500
```

---

## Layout

```
kronos-killtest/
├── CLAUDE.md
├── PREREGISTRATION.md          # authoritative spec, do not edit after registration commit
├── pyproject.toml
├── requirements.lock
├── vendor/kronos/              # gitignored, pinned checkout, NEVER EDIT
├── configs/killtest.yaml
├── src/
│   ├── data.py                 # download, parse, normalize schema
│   ├── validate.py             # Section 5 checks
│   ├── kronos_adapter.py       # path-preserving fork
│   ├── signal.py               # per-seed scores, consensus
│   ├── portfolio.py            # slot allocation, position ledger
│   ├── backtest.py             # execution, costs, P&L
│   ├── baselines.py
│   ├── controls.py             # A, B, C, D
│   ├── statistics.py           # block bootstrap
│   └── report.py
├── tests/
│   ├── test_adapter_regression.py   # sample_count=1 must match upstream
│   ├── test_no_lookahead.py
│   ├── test_portfolio.py
│   └── test_costs.py
├── data/{raw,validated,forecasts}/
└── reports/
```

---

## Commands

```bash
make setup        # venv, install, pin, record environment
make reproduce    # run upstream example unmodified, record commit + revisions
make validate     # download and run Section 5 data checks
make bench        # latency per forecast window -> reports/latency.csv
make probe        # STAGE D, candidate counts only, NO returns
make holdout      # full 3-seed generation + backtest, long-running
make controls     # D first, then B, C, then A
make report       # assemble reports/, assign classification
```

---

## Stage sequence

Work strictly in order. Each stage has a definition of done and an abort condition.

| Stage | Done when | Abort when |
|---|---|---|
| **A. Environment** | Upstream example runs unmodified, commit and revisions recorded | Cannot run without editing upstream source |
| **B. Data** | `reports/data_quality.md` clean for the holdout window | Any unexplained OHLC violation or gap. Fix the loader, never the data |
| **C. Adapter** | `test_adapter_regression.py` passes at `sample_count=1`, path dispersion non-zero | Regression test fails. The fork changed the model |
| **D. Probe** | Executable trade count projected to full holdout | See gate below |
| **E. Registration** | `PREREGISTRATION.md` committed with all fields filled | Any `REPLACE` remains |
| **F. Holdout** | All 5,385 forecasts cached, backtest and baselines complete | Time budget exceeded |
| **G. Controls** | D, then B and C, then A | **Control D fails. Everything else is void** |
| **H. Report** | Classification assigned mechanically | Never. Record whatever the gates produce |

### Stage D gate

Probe window is 2025-05-01 to 2025-07-31. **Output the executable trade count and nothing else.** Project by `× (359 / 92)`.

```
> 55       commit v2 unchanged, proceed
40 to 55   proceed, note INCONCLUSIVE risk in the registration
< 40       decide threshold BEFORE the registration commit, with written justification
< 15       close the project
```

---

## Conventions

**Determinism.** Set `torch.manual_seed()` and enable deterministic algorithms. Identical inputs must produce byte-identical outputs or Control D cannot pass.

**Fail loud.** Validation failures raise. No warnings-and-continue.

**Log while generating.** Invalid-path statistics are recorded during forecast generation, not reconstructed after.

**Every artifact is reproducible.** Any number in `reports/` traces to a config hash, a git commit, and a data hash.

**Small commits.** Commit at each stage boundary. Append to `reports/time_log.csv` every session with stage, focused minutes, and outcome.

---

## Stop and ask

Halt and surface the question rather than proceeding if you are about to:

- Edit anything in `vendor/`
- Change a preregistered parameter
- Add a seed, retry a seed, or select among seed results
- Compute any performance figure on pre-holdout data
- Handle a validation failure by relaxing the check
- Introduce a fallback, default, or interpolation for missing data
- Exceed 24 focused human hours or 24 unattended compute hours
- Add a feature, indicator, filter, or optimization not in the preregistration

The last one matters most. **This project has already been over-specified through three rounds of review. Additional sophistication is not an improvement, it is scope creep.** Build exactly what is registered.
