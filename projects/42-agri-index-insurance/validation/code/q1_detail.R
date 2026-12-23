# Q1 detail table (exploratory; added after Q1 was seen, see DEVIATIONS.md 21:10 entry).
# For every season and variable, the comparison against the previous season (chain):
# median and maximum absolute share deviation, and the area-weight share beyond theta.
# Reads results/q1_comparisons_main.csv and results/q1_by_season_main.csv; writes
# results/q1_detail_chain.csv. Run from the project root with Rscript --vanilla.
cmp <- read.csv("validation/results/q1_comparisons_main.csv", stringsAsFactors = FALSE)
lab <- read.csv("validation/results/q1_by_season_main.csv", stringsAsFactors = FALSE)
ch <- cmp[cmp$ref_type == "chain", c("variable", "season", "reference", "n_dep",
                                     "median_abs_dev", "max_abs_dev", "share_beyond_theta", "label")]
ch$yield_label <- lab$yield[match(ch$season, lab$season)]
ch <- ch[order(ch$season, ch$variable), ]
write.csv(ch, "validation/results/q1_detail_chain.csv", row.names = FALSE)
print(ch[ch$yield_label == "INDETERMINATE", ], digits = 3, row.names = FALSE)
