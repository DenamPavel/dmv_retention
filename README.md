# DMV Graduate Retention

Replicates state-level graduate retention rates from Conzelmann et al. (2023) "Grads on the Go"
and extends the analysis to a combined DC+MD+VA region.

## Data Setup (one-time)

1. Go to [ICPSR Study 38762](https://www.icpsr.umich.edu/web/ICPSR/studies/38762) and download
   the dataset (free, requires free ICPSR account).
2. Create a `data/` directory at the project root: `mkdir data`
3. Extract the downloaded archive into `data/`. You need three `.dta` files:
   - The institution × geography file (set `ICPSR_INST_GEO_PATH` in the CONFIG section)
   - The crosswalk file (set `ICPSR_CROSSWALK_PATH` in the CONFIG section)
   - The institution metadata file (set `ICPSR_INST_META_PATH` in the CONFIG section)
4. Update the three path constants in the `CONFIG` section of `dmv_retention.R` to point to
   your downloaded files.

The `data/` directory is excluded from git.

## Dependencies

Install required R packages (R 4.1+ required):

```r
install.packages(c("haven", "dplyr"))
```

## Running the Script

```bash
Rscript dmv_retention.R
```

Outputs are written to `output/`:
- `output/state_retention.csv` — state-level retention rates by institution type
- `output/dmv_retention_by_institution.csv` — institution-level DMV retention rates

A summary table is also printed to the console.

## Reference

Conzelmann, J. G., Hemelt, S. W., Hershbein, B. J., Martin, S., Simon, A. E., & Stange, K. M.
(2023). Grads on the go: Measuring college-specific labor markets for graduates.
*Journal of Labor Economics.*
