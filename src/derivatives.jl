function gradient(fun,x)
    
    nv = length(x)
    h = (eps()^(1/3))*max.(abs.(x), 1.0)

    xh1 = x+h
    xh0 = x-h
    hh  = xh1 - xh0  # 2h
    
    fderiv = zeros(nv)

    if nv == 1
        f1 = fun(xh1)
        f0 = fun(xh0)
        fderiv = (f1-f0)/hh
    else
        for j=1:nv
            xx = copy(x)
            xx[j] = xh1[j]
            f1 = fun(xx)
            xx[j] = xh0[j]
            f0 = fun(xx)
            fderiv[j] = (f1-f0)/hh[j]
        end
    end
    
    return fderiv
end

function jacobian(fun, x::Vector{Float64})

    h = (eps()^(1/3))*max.(abs.(x), 1.0)
    n = length(x)
    m = length(fun(x))
    J = zeros(Float64, m, n)
    for i in 1:n
        xh1 = copy(x)
        xh2 = copy(x)
        xh1[i] += h[i]
        xh2[i] -= h[i]
        J[:, i] = (fun(xh1) .- fun(xh2)) / (2*h[i])
    end
    return J
end