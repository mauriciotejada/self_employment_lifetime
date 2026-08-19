using CairoMakie

function plot_lines_versus_time(x, y, labels, xlabel, ylabel, name; limits=nothing)

        if typeof(y) == Vector{Float64}
                cols = 1
        else
                _, cols = size(y)
        end

        plot_colors = [:red, :blue, :green, :orange, :brown, :pink, :gray]

        fig = Figure(size=(1000, 1000), fontsize=25)
        ax1 = Axis(fig[1, 1])

        for i in 1:cols
                if cols > 1
                    lines!(ax1, x, y[:, i]; color=plot_colors[i], label=labels[i], linewidth=3)
                else
                    lines!(ax1, x, y[:, i]; color=plot_colors[i], linewidth=3)
                end
        end

        ax1.xlabel = xlabel
        ax1.ylabel = ylabel

        if !isnothing(labels)
                axislegend(ax1, position=:rb, orientation=:vertical)
        end

        if !isnothing(limits)
           ylims!(ax1, limits[1], limits[2])
        end

        save(name, fig, px_per_unit=2)

end