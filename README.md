# Self-Employment in Developing Economies: Lifetime Evidence from a Structural Search Model

All code in this replication package is written in [Julia](https://julialang.org/) (version 1.10.12). The scripts replicate the estimation, the bootstrap, the construction of lifetime outcomes, and the counterfactual simulations. The model was estimated and simulated on a machine with an Apple M2 processor with 16 GB of RAM.

To reproduce our computing environment, activate the project and run `instantiate` in Julia's package manager:

```julia
using Pkg
Pkg.activate(".")
Pkg.instantiate()
```

This will install the exact package versions recorded in `Manifest.toml`.
