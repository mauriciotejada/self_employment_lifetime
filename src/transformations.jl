function trans(x)

    y = similar(x)

    y[1:8] = exp.(x[1:8]) 
    y[9:10]  = x[9:10]
    y[11]  = x[11]
    y[12]  = exp(x[12])
    y[13]  = x[13]
    y[14] = exp(x[14])
    y[15] = x[15]
    y[16] = exp(x[16])
    y[17] = x[17]   # βs, unrestricted sign

    return y
    
end # function


function inv_trans(x)

    y = similar(x)

    y[1:8] = log.(x[1:8]) 
    y[9:10]  = x[9:10]
    y[11] = x[11]
    y[12] = log(x[12])
    y[13] = x[13]
    y[14] = log(x[14])
    y[15] = x[15]
    y[16] = log(x[16])
    y[17] = x[17]   # βs, unrestricted sign
    return y

end # function
