# Publisher rebase notes · December 16

Chris can rebase the publisher stack on main at `115a9d778` independently of the daily reporting cutover. All four branches merged cleanly in a local simulation. Neither #7458 nor #7459 edits files in those four branches. Keep the daily reads on legacy while later pulls can update December 15–16. Use the signed record-level billing view for publisher money.

## Suggested order

1. Rebase [#7462](https://github.com/Hyphen-social/wayward/pull/7462) (`5886d82c0`) onto main. Apply [7462.patch](7462.patch) to move the commission gap monitor and fixture to the filtered view. Recheck migration numbering if main advances beyond 0555.
2. Restack [#7440](https://github.com/Hyphen-social/wayward/pull/7440) (`9ace36537`). Apply [7440.patch](7440.patch) to use the existing billing view constant and test the reporting-only exclusion. Check the effective rate mirror and publisher override precedence before activation. Verify a return with changed ownership reverses the original financial payee or is held.
3. Restack [#7452](https://github.com/Hyphen-social/wayward/pull/7452) (`9502decd2`) on the updated accrual PR. Apply [7452.patch](7452.patch) for the settlement monitor, diagnostic text and fixtures. Deploy the monitor with accrual.
4. Restack [#7465](https://github.com/Hyphen-social/wayward/pull/7465) (`a0a0a146b`) separately on accrual. Hold editable defaults until the estimate and posting both resolve sale-date terms. On $100 network commission, an 80% creator override on a $10 charge must show and post $8. Sharing the multiplication alone still leaves a fixed 70% estimate at $7.

Each patch applies from the Wayward root with `git apply --check <patch>` followed by `git apply <patch>` on the corresponding rebased branch. No changes have been pushed to Chris’s branches.

## Evidence

The production comparison of billable publisher revenue share from November 1 through December 16 matched 12,988 rows on both sources, including duplicate counts. A synthetic reporting-only row carrying billable metadata entered pending accrual before the change and was excluded after it. The filtered view preserves legacy null flags. The check covers the source projection and does not certify settlement or payouts in production.

The combined rehearsal passed adservice typechecking, 214 tests across six suites (including local Postgres migrations, payout, sales, rate precedence and creator reporting) and 163 observability tests. It included the draft publisher estimate change. Production queries were read-only. No data was written or schedules changed.

After applying [#7499](https://github.com/Hyphen-social/wayward/pull/7499) and the candidate [#7459](https://github.com/Hyphen-social/wayward/pull/7459) reporting changes together, a further 132 tests passed across the creator, account health and ledger suites. These suites overlap the earlier run. This verifies compatibility of the proposed code. The remaining reporting dependency is data freshness.
