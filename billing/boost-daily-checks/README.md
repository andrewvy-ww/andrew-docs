# Boost daily reporting comparison

**Pending history and live coverage.** The December 16 production baseline covers November 16 through December 15, 2026. The new table was empty. A read-only rehearsal inlined the historical candidate and matched 10,451 grouped brand rows and 11,646 creator rows with no differences in either direction. Rerun on the populated table for final parity and latency.

| Lens | Median execution | Billed per run | Median slot-ms |
| --- | ---: | ---: | ---: |
| Advertiser product GMV | 676 ms | 456 MiB | 2,203 |
| Creator partnership | 498 ms | 577 MiB | 1,703 |

Each query covers a fixed three-account cohort. The brand cohort ranks advertisers by owned-product GMV on proven ads. Creator selection uses partnership GMV. See sample.json for the account IDs and selection job. The separate financial control matched all three creators with zero differing groups between eligible snapshot rows and the billing view (job_kLar0NuQ0TI_B9irliRSsywS4GgR). This checks the financial reader independently. Affiliate commission in the creator lens is a different measure.

Use `python3 compare.py --dry-run` to validate both report comparisons without running the benchmarks.

## Check the expanded writer

Run receipts.sql for a completed UTC ingest date, binding day as a DATE. It compares the full contents and duplicate counts of the eligible snapshot projection and billing view. Check that every expected source has a pull, pull counts equal distinct counts and incomplete and total_billing_differences are both zero. Verify positive landed, eligible and reporting-only totals across sources. A zero-row source must have an explicit zero receipt. The source list and projection were generated from the writer and billing view at 95aba8283. Recheck them against main before use.

## After the approved history load

From this directory, with gcloud authenticated and Python 3, run the read-only comparisons against production. Leave the reporting PRs unmerged. First compare the backfilled window. Then run the same cohort ending on a closed date after several days of dual writes so the window covers both sources.

```sh
python3 compare.py --compare --history 2026-12-15
python3 compare.py --compare YYYY-MM-DD
```

Before interpreting results, compare the saved SQL with the latest #7458 and #7459. The runner reads the deployed UTC ingest boundary to distinguish legacy from live rows. It never infers coverage from a rate or billing flag. Baseline source and creator policy are from main at 63f3b3915. The candidate reads boost_priced_by_day directly. The comparison checks complete grouped rows in both directions and duplicate counts. Run on stable pulls. Investigate changes during measurement before attributing any mismatch to the new model.

Each paired benchmark alternates three uncached runs per source, grouping a fingerprint of complete output rows by account. This measures BigQuery execution including the same checksum work on both sides, excluding queueing, network transfer and frontend latency. Per-query ceiling is 5 GiB. The runner flags median billed bytes or slot-ms above 1.5 times the control, or a median runtime increase above both 50% and one second. These are investigation thresholds. Require zero result differences and review any regression before switching. This sample complements whole-table reconciliation.

## December 16 verified history

The first load covers null ingest dates and everything ingested before December 15 UTC. Use the same cutoff on both inputs for this comparison.

```sh
python3 verify_reports.py
python3 compare.py --compare --history --ingest-until=2026-12-15 2026-12-14
python3 benchmark_remaining.py
```

All seven views matched across all accounts for November 15 through December 14. The three-brand and three-creator samples matched including the earnings control. Advertiser ad GMV used 49% more slot-ms on a five-pair repeat, with median execution rising from 271 to 322 ms. Recheck after catch-up with live data. See the [execution log](https://github.com/Hyphen-social/wayward/blob/codex/boost-ingest-windows/tasks/2026-12-15-boost-priced-by-day-history.md) for job IDs and all seven timings.

## December 16 reporting cutover

[#7458](https://github.com/Hyphen-social/wayward/pull/7458) and [#7459](https://github.com/Hyphen-social/wayward/pull/7459) switched reporting to `boost_priced_by_day`. The seven deployed views matched 12,136,281 rows across all accounts for November 17 through December 16, including duplicate counts. The ad-set and arrival checks matched 273 and 8 groups. Two indirect creator samples had data and the third was empty on both sides. See [query results and job IDs](cutover-2026-12-16.txt).

The comparison covers data available at cutover. Keep the old refresh running. Verify the first automatic writes from December 17 UTC, check billing exclusions, reconcile December 15–16 once receipts close, and repeat parity and performance checks before retirement.
