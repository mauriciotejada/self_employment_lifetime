## main_descriptive_stats.jl
##
## Computes descriptive statistics from the empirical data (cross-section and
## observed transitions) for the four worker types {m,w} × {sk,usk}. Produces
## two text files summarizing labor-market-state shares, income moments,
## durations, and 3×3 transition matrices.
##
## Inputs  : `data/ecu_cross_section.txt`, `data/ecu_transition_matrix.txt`
##           (loaded via `read_data()`).
## Outputs : two text files in `res/`:
##             descriptive_stats.txt     (16 × 4, per worker type)
##             transition_matrices.txt   (12 × 3, four 3×3 matrices stacked)
## See `notes/descriptive_stats.md` for the row/column layout of each file.

using OccupationalChoiceInequality
using DelimitedFiles, Statistics

# Reading data
data = read_data()

# ------------------------------------------------------------------ #
# Cross - sections
# Per-type cross sections. After `subset_data` the columns are:
#   1 = lms_full   (0 non-participant, 1 U, 2 E, 3 SE)
#   2 = hourly_income
#   3 = duration   (months)
#   4 = pct_income
#   5 = med_income (below-median = 1.0, above-median = 2.0)
# ------------------------------------------------------------------ #

m_usk = data[1].cs
m_sk  = data[2].cs
w_usk = data[3].cs
w_sk  = data[4].cs

tab_m_usk = zeros(Float64, 16, 1)
tab_m_sk  = zeros(Float64, 16, 1)
tab_w_usk = zeros(Float64, 16, 1)
tab_w_sk  = zeros(Float64, 16, 1)

# Labor market states
tab_m_usk[1:4] = tab_table(m_usk[:,1], [0.0, 1.0, 2.0, 3.0])
tab_m_sk[1:4]  = tab_table(m_sk[:,1], [0.0, 1.0, 2.0, 3.0])
tab_w_usk[1:4] = tab_table(w_usk[:,1], [0.0, 1.0, 2.0, 3.0])
tab_w_sk[1:4]  = tab_table(w_sk[:,1], [0.0, 1.0, 2.0, 3.0])

# Income employees and self-employed
tab_m_usk[5] = mean(m_usk[m_usk[:,1].==2.0, 2])
tab_m_usk[6] = std(m_usk[m_usk[:,1].==2.0, 2])
tab_m_usk[7] = mean(m_usk[m_usk[:,1].==3.0, 2])
tab_m_usk[8] = std(m_usk[m_usk[:,1].==3.0, 2])

tab_m_sk[5] = mean(m_sk[m_sk[:,1].==2.0, 2])
tab_m_sk[6] = std(m_sk[m_sk[:,1].==2.0, 2])
tab_m_sk[7] = mean(m_sk[m_sk[:,1].==3.0, 2])
tab_m_sk[8] = std(m_sk[m_sk[:,1].==3.0, 2])

tab_w_usk[5] = mean(w_usk[w_usk[:,1].==2.0, 2])
tab_w_usk[6] = std(w_usk[w_usk[:,1].==2.0, 2])
tab_w_usk[7] = mean(w_usk[w_usk[:,1].==3.0, 2])
tab_w_usk[8] = std(w_usk[w_usk[:,1].==3.0, 2])

tab_w_sk[5] = mean(w_sk[w_sk[:,1].==2.0, 2])
tab_w_sk[6] = std(w_sk[w_sk[:,1].==2.0, 2])
tab_w_sk[7] = mean(w_sk[w_sk[:,1].==3.0, 2])
tab_w_sk[8] = std(w_sk[w_sk[:,1].==3.0, 2])

# Duration unemployed, employed, self-employed
tab_m_usk[9]  = mean(m_usk[m_usk[:,1].==1.0, 3])

tab_m_usk[10] = mean(m_usk[m_usk[:,1].==2.0, 3])/12
tab_m_usk[11] = mean(m_usk[(m_usk[:,1].==2.0).&(m_usk[:,5].==1.0), 3])/12
tab_m_usk[12] = mean(m_usk[(m_usk[:,1].==2.0).&(m_usk[:,5].==2.0), 3])/12

tab_m_usk[13] = mean(m_usk[m_usk[:,1].==3.0, 3])/12
tab_m_usk[14] = mean(m_usk[(m_usk[:,1].==3.0).&(m_usk[:,5].==1.0), 3])/12
tab_m_usk[15] = mean(m_usk[(m_usk[:,1].==3.0).&(m_usk[:,5].==2.0), 3])/12

tab_m_sk[9]  = mean(m_sk[m_sk[:,1].==1.0, 3])

tab_m_sk[10] = mean(m_sk[m_sk[:,1].==2.0, 3])/12
tab_m_sk[11] = mean(m_sk[(m_sk[:,1].==2.0).&(m_sk[:,5].==1.0), 3])/12
tab_m_sk[12] = mean(m_sk[(m_sk[:,1].==2.0).&(m_sk[:,5].==2.0), 3])/12

tab_m_sk[13] = mean(m_sk[m_sk[:,1].==3.0, 3])/12
tab_m_sk[14] = mean(m_sk[(m_sk[:,1].==3.0).&(m_sk[:,5].==1.0), 3])/12
tab_m_sk[15] = mean(m_sk[(m_sk[:,1].==3.0).&(m_sk[:,5].==2.0), 3])/12

tab_w_usk[9]  = mean(w_usk[w_usk[:,1].==1.0, 3])

tab_w_usk[10] = mean(w_usk[w_usk[:,1].==2.0, 3])/12
tab_w_usk[11] = mean(w_usk[(w_usk[:,1].==2.0).&(w_usk[:,5].==1.0), 3])/12
tab_w_usk[12] = mean(w_usk[(w_usk[:,1].==2.0).&(w_usk[:,5].==2.0), 3])/12

tab_w_usk[13] = mean(w_usk[w_usk[:,1].==3.0, 3])/12
tab_w_usk[14] = mean(w_usk[(w_usk[:,1].==3.0).&(w_usk[:,5].==1.0), 3])/12
tab_w_usk[15] = mean(w_usk[(w_usk[:,1].==3.0).&(w_usk[:,5].==2.0), 3])/12

tab_w_sk[9]  = mean(w_sk[w_sk[:,1].==1.0, 3])

tab_w_sk[10] = mean(w_sk[w_sk[:,1].==2.0, 3])/12
tab_w_sk[11] = mean(w_sk[(w_sk[:,1].==2.0).&(w_sk[:,5].==1.0), 3])/12
tab_w_sk[12] = mean(w_sk[(w_sk[:,1].==2.0).&(w_sk[:,5].==2.0), 3])/12

tab_w_sk[13] = mean(w_sk[w_sk[:,1].==3.0, 3])/12
tab_w_sk[14] = mean(w_sk[(w_sk[:,1].==3.0).&(w_sk[:,5].==1.0), 3])/12
tab_w_sk[15] = mean(w_sk[(w_sk[:,1].==3.0).&(w_sk[:,5].==2.0), 3])/12

# Observation
tab_m_usk[16] = data[1].num_per
tab_m_sk[16]  = data[2].num_per
tab_w_usk[16] = data[3].num_per
tab_w_sk[16]  = data[4].num_per

writedlm("res/descriptive_stats.txt", [tab_m_usk tab_m_sk tab_w_usk tab_w_sk])

# ------------------------------------------------------------------ #
# Transitions
# ------------------------------------------------------------------ #

m_usk_t = data[1].tm[:,1:2]
m_sk_t  = data[2].tm[:,1:2]
w_usk_t = data[3].tm[:,1:2]
w_sk_t  = data[4].tm[:,1:2]

tm_m_usk = tab_cross_table(m_usk_t[:,1], m_usk_t[:,2], 
                [1.0, 2.0, 3.0], 
                [1.0, 2.0, 3.0], 
                prop="rows")

tm_m_sk  = tab_cross_table(m_sk_t[:,1], m_sk_t[:,2], 
                [1.0, 2.0, 3.0], 
                [1.0, 2.0, 3.0], 
                prop="rows")

tm_w_usk = tab_cross_table(w_usk_t[:,1], w_usk_t[:,2], 
                [1.0, 2.0, 3.0], 
                [1.0, 2.0, 3.0], 
                prop="rows")

tm_w_sk  = tab_cross_table(w_sk_t[:,1], w_sk_t[:,2], 
                [1.0, 2.0, 3.0], 
                [1.0, 2.0, 3.0], 
                prop="rows")      
                
writedlm("res/transition_matrices.txt", 
    vcat(tm_m_usk, tm_m_sk, tm_w_usk, tm_w_sk)
    )

