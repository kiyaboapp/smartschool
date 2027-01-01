# Environments, CI and deployment

Stack context: [ADR-0005](../decisions/0005-tech-stack.md) (React, TypeScript, Vite on Cloudflare Pages, Supabase, Capacitor in R2). Deployment view: [context-and-containers.md](../03-architecture/context-and-containers.md) section 4. Migration rules: [migration-strategy.md](../04-data/migration-strategy.md). This file fixes the environments, the pipeline and the secrets rules. The hosting stages (free pilot, real data on a paid plan, own server) and their limits are in [hosting-and-costs.md](../03-architecture/hosting-and-costs.md) and [ADR-0019](../decisions/0019-staged-hosting.md). Owner decision of 2027-01-01: start free with Cloudflare Pages and Supabase, Vercel Hobby only as a non-commercial fallback.

## 1. Environments

| Environment | Purpose | Data | Database | Front end | Region |
|-------------|---------|------|----------|-----------|--------|
| Local | Development and the full test suite | Synthetic, from `supabase/seed.sql` | Local Supabase stack, or plain PostgreSQL with the stub as used in [04-data](../04-data/README.md) | Vite dev server | None |
| Development | Shared integration by one developer, demos of unfinished work | Synthetic only | Supabase free project (pauses after a week of inactivity, see [cost-model.md](../08-operations/cost-model.md)) | Cloudflare Pages preview per pull request | Any. Europe or Asia Pacific is acceptable for synthetic data |
| Staging | Release candidate, migration rehearsal on a copy of the production shape, load test, penetration test target | Synthetic only. **Never a copy of production** | Supabase project. Free plan until the load test, then Pro for the test period (the free plan is too small for the NFR-SCL-001 volume) | Cloudflare Pages branch deployment | Same region as production, so latency and plan limits match |
| Production, Stage 0 | The free pilot and demo school | **Synthetic data only**, invented names, no real child, no real guardian | Supabase Free project (pauses after a week idle, no backups, 500 MB) | Cloudflare Pages Free, production branch | Any. Europe or Asia Pacific is acceptable for synthetic data |
| Production, Stage 1 | Real schools | Real data, only after Gate 1 and the Stage 0 to Stage 1 gate ([pilot-plan.md](pilot-plan.md) section 2.1) | **A new** Supabase Pro project (paid, daily backups) in the region approved under [ADR-0006](../decisions/0006-hosting-and-data-residency.md). The Stage 0 project is not upgraded in place, because a region cannot be changed | Cloudflare Pages Free, production branch, custom domain | Decision pending. No African region exists ([tanzania-context.md](../01-vision-and-scope/tanzania-context.md)) |
| Production, Stage 2 | Later | As Stage 1 | Self-hosted PostgreSQL in Tanzania or a closer region, the same migrations | Cloudflare Pages or the same server | By decision record, with a restore rehearsal first (NFR-AVA-006) |

Rules:

1. Production data never leaves production, including for bug reproduction. A reproduction uses a synthetic case built from the report.
2. The development and staging projects do not share keys or users with production.
3. A region is chosen **once**. Creating the Stage 1 project before ADR-0006 is settled is forbidden, because moving means a new project and a migration of users, files and data. Real student names and guardian contact never enter a Stage 0 project (NFR-PRI-009, BR-049). The first import of a real roll waits for the gate checklist (AT-142).
4. The front end holds only public files and the public anon key. It carries no student data, so it can move between Cloudflare Pages and another static host in about an hour. Vercel Hobby is not used once any school pays (its terms limit it to non-commercial use, [hosting-and-costs.md](../03-architecture/hosting-and-costs.md) section 3.3).
5. Real phone numbers and email addresses are never used in non-production environments. Test SMS and email go to sinks.

## 2. Pipeline

```mermaid
flowchart TD
    PR["Pull request"] --> LINT["Lint, type check, unit tests"]
    PR --> MIG["Apply all migrations to an empty PostgreSQL"]
    MIG --> RLS["Run the RLS and workflow suite under a non-owner role"]
    RLS --> LINTSQL["SQL checks: policy on every tenant table, definer search_path, no public execute"]
    PR --> SEC["Secret scan and dependency scan"]
    PR --> BUILD["Build and bundle size check"]
    LINT --> GATE{"All green?"}
    LINTSQL --> GATE
    SEC --> GATE
    BUILD --> GATE
    GATE -->|"yes"| PREV["Preview deployment"]
    GATE -->|"no"| FIX["Fix on the branch"]
    PREV --> MERGE["Merge to main"]
    MERGE --> STG["Deploy migrations and app to staging"]
    STG --> E2E["End to end tests and smoke tests on staging"]
    E2E --> TAG["Release tag and manual approval"]
    TAG --> PRD["Back up, push migrations, deploy app to production"]
    PRD --> SMOKE["Production smoke test"]
    SMOKE -->|"fail"| RB["Rollback (section 5)"]
```

| Stage | What it proves | Requirement |
|-------|----------------|-------------|
| Apply migrations to an empty database | The schema builds from nothing, in order | NFR-MNT-001 |
| RLS and workflow suite | Tenant isolation and every role and state rule that the SQL can prove (starting point: [rls-tests.sql](../04-data/rls-tests.sql), 581 checks) | NFR-SEC-002, NFR-MNT-003 |
| SQL checks | Policy on every table, definer functions with empty search path, none executable by `public` or `anon`, no definer function taking a user ID argument, no `private` function executable by `authenticated` outside the allow-list, and a deployment check that the API gateway exposes only `public` (never `private`) on staging and production (tests T1.x, section 22 of the schema) | NFR-SEC-003 |
| Secret scan | No key in the repository or the browser bundle. Only the public anon key is in the bundle | NFR-SEC-004 |
| Dependency scan | High-severity findings fixed or accepted in writing within 14 days | NFR-SEC-008 |
| Bundle size | Initial JavaScript at most 200 KB compressed, sign-in route at most 250 KB | NFR-PER-002 |
| Documentation checks | Relative links and Mermaid blocks parse | Repository rule |
| Scheduled dump job (not part of a pull request) | A nightly job runs `pg_dump` in custom format, encrypts it, uploads it to the private R2 bucket with a date in the name, removes dumps older than 35 days, and raises an alert when no dump succeeded in 30 hours. It runs from Stage 0 on (synthetic data) so that the restore path is proven before real data exists. The R2 credentials are an API token limited to that one bucket, kept in the CI secret store | NFR-AVA-007, AT-144 |
| Restore drill (each term, and once before Stage 1) | The latest dump from R2 is restored into a fresh project and row counts are compared with the source. The result is written down | NFR-AVA-003, NFR-AVA-006 |
| Staging end to end | Acceptance tests marked **E2E** in the [catalogue](../07-quality/acceptance-test-catalogue.md) | NFR-MNT-003 |

**Known adaptation.** The RLS suite was validated on PostgreSQL 19.0 with a Supabase stub. On the Supabase local stack two edits are expected: remove the block in T0 of the test file that grants privileges on `storage.objects`, and create `btree_gist` in the `extensions` schema ([04-data README](../04-data/README.md) section 3). The first CI job in the real stack is the first time these run against real Supabase, so **budget time in WP-02** for fixing them ([estimates.md](estimates.md)).

### CI tooling

GitHub Actions is the planned runner because the repository is on GitHub. Version numbers of actions and the free-minute allowance were **not** verified in this session (Low confidence). Pin every action to a full commit hash and check the current usage limits when the workflow is written. If limits become a problem, the same steps run from a shell script on any machine, which is also the local developer path.

## 3. Database changes in the pipeline

| Step | Rule |
|------|------|
| Author | `supabase migration new <name>`, plain SQL, tests in the same pull request |
| Staging | `supabase db push` from CI on merge. A failed push stops the pipeline |
| Rehearsal | Before a release that changes a table with data, restore the **latest synthetic backup of staging** and run the migration on it first |
| Production | A manual approval, then a fresh backup (or confirm the last daily backup is less than 6 hours old), then `supabase db push`. Dashboard edits are forbidden: the tool refuses to push after drift ([migration-strategy.md](../04-data/migration-strategy.md) section 1) |
| Timing | Outside 06:00 to 18:00 East Africa Time on school days (NFR-AVA-004). Announce 3 days ahead when downtime is expected |
| Expand and contract | Column removals and renames are split over two releases |

## 4. Secrets

| Secret | Where it lives | Never in |
|--------|----------------|----------|
| Supabase service role key | Server function environment only, and the operator's password manager for break-glass | Repository, browser bundle, CI logs, chat |
| Database password and connection strings | CI secret store (for the migration job) and the password manager | Repository, front-end env files that are bundled |
| Anon (public) key and project URL | Build-time variables. They are public by design | Not a secret, but not used to hold any privileged value |
| FCM server credentials (R2) | Server function environment | Mobile app package |
| SMS gateway API key (R2) | Server function environment | Mobile app package, front end |
| Android signing key (R2) | Offline backup plus the Play signing service if used | Repository |
| Error monitoring token | Front-end build variable is allowed for the client DSN only | Server tokens in the bundle |
| R2 dump credentials and the dump encryption key | CI secret store for the upload token. The encryption key is in the operator's password manager and, as a second copy, with the product owner. Losing the key makes every dump unreadable, so the restore drill uses the stored key, not the one in CI | Repository, the bucket itself, chat |
| Cloudflare account and API tokens | Password manager, two-factor on the account, tokens limited to Pages deploys and one R2 bucket | Repository |

Rules: one secret per environment, rotated on a staff change and after any suspected exposure. The break-glass procedure (who holds the service key, how it is used, how it is logged) is a gap in [security-and-threat-model.md](../03-architecture/security-and-threat-model.md) section 6 and must be written **before the pilot**. Committing a secret means: revoke it within 1 hour, rotate it, record an incident ([monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md)).

## 5. Rollback

| Layer | Method | Time target |
|-------|--------|-------------|
| Front end | Redeploy the previous tag. Cloudflare Pages keeps the current production and the 100 most recent deployments, so rollback to recent builds is possible ([limits page](https://developers.cloudflare.com/pages/platform/limits/), retrieved 2027-01-01, High) | 5 minutes |
| Database, additive migration | Leave it, and release a front end that does not use it | 15 minutes |
| Database, harmful migration | Restore from backup into a new project is the last resort and takes hours. **Prevent it** by the expand and contract rule and the staging rehearsal | Hours |
| Configuration | Settings are data with audit entries. Restore from the audit trail | Minutes |

Target: a deployment is reversible in 15 minutes (NFR-OPS-002). A rollback drill is part of the R2 exit criteria.

## 6. Mobile builds (R2)

| Item | Rule |
|------|------|
| Build | A separate CI job builds the Capacitor Android bundle from the same web build |
| Signing | Key held offline by the product owner, a copy with the lead developer in the password manager |
| Distribution | Google Play. A one-time US$25 developer registration fee (verified, retrieved 2027-01-01, [Play Console help](https://support.google.com/googleplay/android-developer/answer/6112435)). Personal accounts have testing requirements before release, organisation accounts differ. Decide the account type before R2 |
| Minimum Android | 8.0 (NFR-USE-002), matching the Capacitor major version ([ADR-0005](../decisions/0005-tech-stack.md)) |
| Versioning | App version equals web release tag. The API (database functions) stays compatible with the last two app versions, because schools update phones slowly (expand and contract) |
