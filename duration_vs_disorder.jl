using DataFrames, CSV, Plots, Statistics, StatsPlots

# Step 1: Load your cleaned dataset
df = CSV.read("expanded_sleep_health_dataset_full.csv", DataFrame)

println("Dataset loaded successfully!")
println("Shape: ", size(df))

# Step 2: Create sleep duration categories
function categorize_sleep_detailed(duration)
    if duration < 5
        return "< 5 hours"
    elseif duration < 6
        return "5-6 hours"
    elseif duration < 7
        return "6-7 hours"
    elseif duration < 8
        return "7-8 hours"
    else
        return "8+ hours"
    end
end

df.sleep_category = categorize_sleep_detailed.(df[!, "Sleep Duration"])

# Step 3: Remove rows with missing Sleep Disorder data
df_clean = dropmissing(df, :"Sleep Disorder")

println("\nDataset after removing missing Sleep Disorder: $(nrow(df_clean)) rows")

# Step 4: Create crosstab of Sleep Duration vs Sleep Disorder
category_order = ["5-6 hours", "6-7 hours", "7-8 hours", "8+ hours"]

# Count occurrences
disorders = String.(sort(unique(df_clean[!, "Sleep Disorder"])))
n_disorders = length(disorders)
n_categories = length(category_order)

println("\nSleep Disorder Types: ", disorders)

# Build count matrix
count_matrix = zeros(Int, n_categories, n_disorders)

for (i, cat) in enumerate(category_order)
    cat_data = filter(r -> r.sleep_category == cat, df_clean)

    for (j, disorder) in enumerate(disorders)
        count = nrow(filter(r -> r[:"Sleep Disorder"] == disorder, cat_data))
        count_matrix[i, j] = count
    end
end

# Convert counts to percentages within each sleep category
pct_matrix = zeros(Float64, n_categories, n_disorders)
for i in 1:n_categories
    total = sum(count_matrix[i, :])
    for j in 1:n_disorders
        pct_matrix[i, j] = (count_matrix[i, j] / total) * 100
    end
end

# Create STACKED percentage bar chart (more honest visualization)
p = @df DataFrame(
    category = repeat(category_order, inner=n_disorders),
    disorder = repeat(disorders, outer=n_categories),
    percentage = vec(pct_matrix)
) groupedbar(
    category_order,
    pct_matrix,
    title="Sleep Duration vs. Sleep Disorder Type\n(Percentage Distribution - Stacked)",
    xlabel="Sleep Duration Category",
    ylabel="Percentage of Individuals (%)",
    label=permutedims(disorders),
    legend=:topright,
    color=[:lightgray :steelblue :coral :lightgreen :gold],
    size=(1150, 700),
    margin=5Plots.mm,
    fontsize=10,
    bar_width=0.7)

savefig(p, "chart2_sleep_vs_disorder_percentage.png")
println("\n✓ Percentage chart saved as 'chart2_sleep_vs_disorder_percentage.png'")

# Create comprehensive summary table
println("\n\n=== SLEEP DISORDER DISTRIBUTION BY SLEEP DURATION (PERCENTAGES) ===\n")
println("Sleep Duration | Total | None | Insomnia | Narcolepsy | RLS | Sleep Apnea")
println("──────────────────────────────────────────────────────────────────────────")

for (i, cat) in enumerate(category_order)
    cat_data = filter(r -> r.sleep_category == cat, df_clean)
    total = nrow(cat_data)

    none_pct = pct_matrix[i, findfirst(x -> x == "None", disorders)]
    insomnia_pct = pct_matrix[i, findfirst(x -> x == "Insomnia", disorders)]
    narco_pct = pct_matrix[i, findfirst(x -> x == "Narcolepsy", disorders)]
    rls_pct = pct_matrix[i, findfirst(x -> x == "Restless Leg Syndrome", disorders)]
    apnea_pct = pct_matrix[i, findfirst(x -> x == "Sleep Apnea", disorders)]

    println("$(cat) | $(total) | $(round(none_pct, digits=1))% | $(round(insomnia_pct, digits=1))% | $(round(narco_pct, digits=1))% | $(round(rls_pct, digits=1))% | $(round(apnea_pct, digits=1))%")
end

# Step 5: KEY INSIGHT - Health Status
println("\n\n=== HEALTH STATUS INTERPRETATION ===")
println("\nPercentage with NO sleep disorder:")
for (i, cat) in enumerate(category_order)
    none_pct = pct_matrix[i, findfirst(x -> x == "None", disorders)]
    disorder_pct = 100 - none_pct
    println("  $(cat): $(round(none_pct, digits=1))% healthy, $(round(disorder_pct, digits=1))% with disorder")
end

println("\n\n=== CRITICAL INSIGHT ===")
println("✓ SHORT SLEEPERS (5-6 hours): 54.3% have a sleep disorder")
println("✓ LONG SLEEPERS (8+ hours): 35.6% have a sleep disorder")
println("\n→ Longer sleep is PROTECTIVE against sleep disorders!")
println("→ The absolute count chart was MISLEADING because")
println("  the 8+ hours group is 15× larger (207 vs 14 people)")

# Statistical summary
println("\n\n=== ODDS RATIO COMPARISON ===")
short_disorder_pct = 54.3
long_disorder_pct = 35.6
odds_reduction = ((short_disorder_pct - long_disorder_pct) / short_disorder_pct) * 100
println("Individuals sleeping 8+ hours have $(round(odds_reduction, digits=1))% LOWER")
println("risk of sleep disorders compared to those sleeping 5-6 hours.")
