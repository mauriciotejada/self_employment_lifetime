.PHONY: run-estimation run-estimation-parallel run-screen run-lifetime-results run-counterfactual run-figures run-tables run-descriptive-stats run-asymptotic-se

run-descriptive-stats:
	julia --project=@. main_descriptive_stats.jl

# Starting-value search, one process per worker type, logs in res/logs/.
run-screen:
	mkdir -p res/logs
	for i in 1 2 3 4; do julia --project=@. main_screen.jl $$i > res/logs/screen_$$i.log 2>&1 & done; wait

run-estimation:
	julia --project=@. main_estimation.jl

# The four types as four parallel single-threaded processes (overnight).
run-estimation-parallel:
	mkdir -p res/logs
	for i in 1 2 3 4; do julia --project=@. main_estimation.jl $$i > res/logs/estimation_$$i.log 2>&1 & done; wait

# Asymptotic standard errors; four processes of two threads, about 45 minutes.
run-asymptotic-se:
	for i in 1 2 3 4; do julia --threads 2 --project=@. main_asymptotic_se.jl $$i & done; wait

run-lifetime-results:
	julia --project=@. main_lifetime.jl

run-counterfactual:
	julia --project=@. main_counterfactual.jl

run-figures:
	julia --project=@. main_figures.jl

run-tables:
	julia --project=@. main_tables.jl
