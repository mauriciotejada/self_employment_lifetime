.PHONY: run-estimation run-bootstrap run-lifetime-results run-counterfactual run-figures run-tables run-descriptive-stats

run-descriptive-stats:
	julia --project=@. main_descriptive_stats.jl

run-estimation:
	julia --project=@. main_estimation.jl 

run-bootstrap:
	julia --threads 8 --project=@. main_bootstrap.jl 4
	#for i in 1 2 3 4; do
    #	julia --threads 8 --project=@. main_bootstrap.jl $i
	#done

run-lifetime-results:
	julia --project=@. main_lifetime.jl

run-counterfactual:
	julia --project=@. main_counterfactual.jl

run-figures:
	julia --project=@. main_figures.jl

run-tables:
	julia --project=@. main_tables.jl