# Backup and restore

Requirements: NFR-AVA-002 (recovery point 24 hours or less, recovery time 1 school day), NFR-AVA-003 (daily backups, restore drill each term with a written result), NFR-AVA-005 (no free plan in production), FR-SCH-004 (backups age out within 35 days). Design background: [scalability-and-cost.md](../03-architecture/scalability-and-cost.md) section 9 and [retention-and-archive.md](../04-data/retention-and-archive.md).

## 1. What is backed up

| Data | Copy 1 | Copy 2 (operator controlled) | Retention |
|------|--------|------------------------------|-----------|
| Database (all schools) | Provider daily backup on the Pro plan, **kept 7 days** ([pricing](https://supabase.com/pricing) and [backups page](https://supabase.com/docs/guides/platform/backups), retrieved 2027-01-01, High). The free plan has no automatic backups | **Daily** logical dump (custom format) of the database from Stage 0 on (NFR-AVA-007), encrypted, stored outside the provider in a private R2 bucket | Dumps kept **35 days** so that they age out within the 35 days of FR-SCH-004 (daily dumps of the last 7 days, then one per week is a saving to decide in Stage 1 if R2 space is short) (FR-SCH-004). The product owner decides if longer retention is needed after the lawyer's view (OQ-006) |
| Stored files (plans, schemes, exports) | **Not included** in the provider's database backup | **Daily** incremental copy of the buckets to the operator-controlled location, encrypted (only new and changed objects move, so the daily cost is small). A weekly full listing check compares object counts and hashes | Copies of the last 35 days (deleted or overwritten objects stay recoverable for that time). Same ageing rule as dumps |
| Identity data (users, password hashes) | In the database backup (the `auth` schema). Confirm at the first drill that a restore brings the users back | In the logical dump if the dump role can read it. Confirm | Same |
| Configuration and secrets | Repository (configuration) and the password manager (secrets) | Offline copy of the break-glass secrets with the product owner | Current |
| Migrations and front end | Repository and CI artefacts | Repository mirror | Permanent |

**Read on the provider's backups page (second read):** restoring a daily backup restores the project in place and the project is inaccessible while it runs (downtime grows with database size). Daily backups do not store the passwords of custom database roles, so those must be reset after a restore. Backups do not include objects stored through the Storage API (the reason for the daily file copy above). If point-in-time recovery is enabled, the provider stops taking daily backups. **Not verified:** the time a restore takes for a database of the expected size, whether the dump role can read `auth` tables on the hosted service, and restore into a new project. The first restore drill answers these and the answers are written here.

**Recovery point, stated plainly.** Database: 24 hours while the provider's daily backup runs. If one day's backup fails the point is up to 48 hours until the operator takes an on-demand dump, which the 36-hour alert triggers (section 3). Files: 24 hours because of the daily copy. The weekly dump is the second copy of the database outside the provider and does not improve the 24-hour figure.

Point-in-time recovery is an add-on (USD 100 per month per 7 days, see [cost-model.md](cost-model.md)). It is **not** needed for an RPO of 24 hours and is not bought in R1. Reconsider if a school demands an RPO under 24 hours.

**Free plan warning.** The Supabase Free plan has no automatic backups and pauses after a week of inactivity ([hosting-and-costs.md](../03-architecture/hosting-and-costs.md) section 3.2). Real student records are never held on it. In Stage 0 (synthetic data) the scheduled dump below is still run so that the restore path is proven before Stage 1.

**Own scheduled dump to Cloudflare R2.** A scheduled `pg_dump` (custom format), encrypted before upload, goes to a private R2 bucket. The R2 free tier (10 GB-month, no egress fee, [pricing](https://developers.cloudflare.com/r2/pricing/), retrieved 2027-01-01, High) covers dumps at pilot size. Verify the limits again before Stage 1. The rules in section 2 apply to the bucket too.

## 2. Where backup copies live

| Rule | Reason |
|------|--------|
| Copies are encrypted before they leave the operator's machine or job | They contain children's data |
| The location is in the region approved under [ADR-0006](../decisions/0006-hosting-and-data-residency.md). Copies of real data outside Tanzania are a transfer too (ask the lawyer) | PDPC cross-border rules |
| Access is limited to two named people and logged | Least privilege, risk I8 in the threat model |
| The key to decrypt is kept separately from the copies, in the password manager and one offline copy | A lost key makes backups useless |
| Deleting a school deletes its live rows at once. Its data in backups ages out within 35 days | FR-SCH-004, stated in the service agreement |

## 3. Schedule

| Job | When | Who or what | Alert if |
|-----|------|-------------|----------|
| Provider daily backup | Daily (provider) | Provider | Backup list shows no backup for 36 hours |
| Logical dump | **Daily** from Stage 0 (NFR-AVA-007), after the provider backup window | Scheduled job in CI or on a small server | No successful dump for 30 hours, or the file is smaller than 50 percent of the last one |
| Bucket copy | **Daily**, after the provider backup window | Scheduled job (incremental) | Job fails, or the count of objects differs from the bucket by more than 1 percent, or no successful copy for 30 hours |
| On-demand dump | Within 4 hours of the alert "no provider backup for 36 hours" | Lead developer | Dump not started within 4 hours |
| Retention sweep of copies | Weekly | Same job | Any dump or file copy older than 35 days remains |
| Restore drill | **Once per term**, in the first two weeks of term | Lead developer, observed by the product owner | Drill not done by week 3 |
| Restore test of a single school export | With each school exit | Operator | |

## 4. Restore drill (each term)

Goal: prove the restore works, measure the time, and learn what is missing. Result is written in the drill report (section 6).

1. **Choose the scenario** for the term. Rotate: (a) the latest daily dump into a fresh project, (b) the provider daily backup into a fresh project (if the feature allows), (c) loss of the files bucket, (d) deletion of one school's data by mistake.
2. **Prepare a target**: a new project on the same plan and region as production, or a local PostgreSQL with the identity and storage stubs for a dump drill. **Never restore over production in a drill.**
3. **Start the clock.**
4. **Restore the database** from the chosen copy.
5. **Restore the files** from the bucket copy and check the path scheme.
6. **Apply migrations** that are newer than the backup, if any, using the normal pipeline.
7. **Run the checks:**
   - The tenant isolation and role suite passes on the restored database ([test-strategy.md](../07-quality/test-strategy.md)).
   - Row counts per table match the source at the backup time within the expected delta.
   - Five known users can sign in (on a restored identity layer), or the reset path works if not.
   - Five known files open through signed links.
   - The latest approved attendance summary of each school equals the source.
8. **Stop the clock.** Compare with RTO of 1 school day and RPO of 24 hours.
9. **Tear down** the restore target and delete the restored data.
10. **Write the report.**

## 5. Real restore after an incident

| Step | Action |
|------|--------|
| 1 | Declare an incident ([monitoring-and-incidents.md](monitoring-and-incidents.md)). Stop writes if corruption may spread: set all schools to a read-only maintenance page |
| 2 | Decide scope: one table, one school, or the whole project. Prefer restoring **into a new project** and copying back only what is needed |
| 3 | Restore, run the checks of step 7 above |
| 4 | Switch the front end to the restored project only if the whole project is lost. Otherwise copy rows back in a reviewed migration or script, with a second person watching |
| 5 | Tell the schools what time range of data was lost. Attendance entered after the backup must be re-entered from paper or from phone drafts (R2 offline drafts help) |
| 6 | Record the incident, the lost range, and the fix |

Paper fallback for the school during an outage longer than half a school day: the class teacher marks the paper register as before. The system is updated afterwards, with late entry ([runbook.md](runbook.md) problem 10).

## 6. Drill report template

| Field | Content |
|-------|---------|
| Term and date | |
| Scenario | (a) to (d) |
| Copy used, its age | |
| Target | Project or local |
| Time to restore database, files, total | |
| Meets RTO of 1 school day | Yes or no |
| Data age at restore | Hours. Meets RPO of 24 hours | Yes or no |
| Check results | Isolation suite, row counts, sign-in, files, summaries |
| Problems found | |
| Fixes and owner | |
| Signed by | Lead developer and product owner |

A drill that is not done, or that fails, is a defect S2 and appears in the risk register (R-11).

## 7. Exit copy for a school

A school that leaves receives its data through the export function, not through backups ([school-lifecycle.md](school-lifecycle.md) section 5). Backups are not a way to hand over data.
