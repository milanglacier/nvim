RUNS ?= 7
FILE ?= init.lua
BRANCHES ?=

.PHONY: benchmark-startup

benchmark-startup:
	python3 scripts/benchmark_startup.py \
		--runs $(RUNS) \
		--file "$(FILE)" \
		$(if $(BRANCHES),--branches $(BRANCHES))
