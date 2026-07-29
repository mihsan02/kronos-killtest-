.PHONY: setup reproduce validate bench probe holdout controls report check-vendor

setup:        ## venv, install, pin, record environment
	@echo "STUB: setup not implemented"

reproduce:    ## run upstream example unmodified, record commit + revisions
	@echo "STUB: reproduce not implemented"

validate:     ## download and run Section 5 data checks
	@echo "STUB: validate not implemented"

bench:        ## latency per forecast window -> reports/latency.csv
	@echo "STUB: bench not implemented"

probe:        ## STAGE D, candidate counts only, NO returns
	@echo "STUB: probe not implemented"

holdout:      ## full 3-seed generation + backtest, long-running
	@echo "STUB: holdout not implemented"

controls:     ## D first, then B, C, then A
	@echo "STUB: controls not implemented"

report:       ## assemble reports/, assign classification
	@echo "STUB: report not implemented"

check-vendor:
	@test -z "$$(git -C vendor/kronos status --porcelain)" || (echo "VENDOR DIRTY" && exit 1)
