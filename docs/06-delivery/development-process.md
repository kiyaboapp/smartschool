# Development process

Rules for how the code and the documents are changed once implementation starts. They are short on purpose: one developer with part-time help cannot run a heavy process, but the few rules below protect the things that matter most here: tenant isolation, review separation and children's data.

## 1. Team and roles

| Role | Who (assumption) | Responsible for |
|------|------------------|-----------------|
| Product owner | The person who commissions the product | Priorities, open questions, pilot agreement, budget, legal contact, Kiswahili copy ownership (OQ-031) |
| Lead developer | One full-time developer (AS-10) | Build, migrations, tests, deployments, on-call in pilot hours |
| Reviewer | A second developer, about 2 days per release (E5 in [estimates.md](estimates.md)) | Review of policies, definer functions and the definer register, release security review |
| Pilot liaison | A teacher or deputy at the pilot school | Feedback, training support, daily contact |
| Lawyer | External | Items in [legal-checklist.md](legal-checklist.md) |
| Native language reviewer | Two teachers at the pilot school | Kiswahili strings (OQ-031) |
| Operator support | The lead developer in R1, a named support person from R2 | [runbook](../08-operations/runbook.md) |

A one-person team cannot review its own work. Until a reviewer exists, the self-review checklist in section 5 is mandatory and the definer register is reviewed by the external reviewer before every release.

## 2. Repository and branches

| Rule | Detail |
|------|--------|
| Model | Trunk-based. `main` is always deployable to staging. Short-lived branches `feat/<epic>-<slug>`, `fix/<slug>`, `docs/<slug>` |
| Merge | Pull request with passing CI. Squash merge. No direct pushes to `main` |
| Commit messages | `feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:` prefix, a reason in the body for security-relevant changes |
| Releases | Tag `vMAJOR.MINOR.PATCH` on `main`. Release notes list changed migrations, screens and requirement IDs |
| Hotfix | Branch from the release tag, fix, tag a patch, merge back. Migrations in a hotfix follow the same rules as any migration |
| Protected files | `supabase/migrations/*` (append only), the definer register, the RLS test suite. Changes need the checklist in section 5 |

## 3. Migrations

The migration rules are in [migration-strategy.md](../04-data/migration-strategy.md). The ones that affect the daily process:

1. Migration files are append-only after they reach `main` (NFR-MNT-002). A mistake is fixed by a new migration.
2. Every migration is plain reviewed SQL. Generated diffs are not committed blindly.
3. A change that touches a table with data follows expand and contract (section 3 of that file).
4. Every new table with a `school_id` gets the four restrictive floor policies and a test in the RLS suite **in the same pull request**. CI fails if a table has no policy (test T1, structure self-checks).
5. A new SECURITY DEFINER function is added to the definer register with its reason and its denied-path test ([authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md)).

## 4. Reviews

| Change type | Review |
|-------------|--------|
| UI only | Self-review with checklist, CI green |
| Migration, policy, function, storage policy | Reviewer reads the SQL and the tests. If no reviewer is available, the merge waits, except for a production incident fix with a follow-up review within 2 days |
| Dependency update | CI scan plus release note check |
| Documentation | Link and Mermaid validation in CI |
| Copy (Kiswahili) | Language reviewer for the four key screens, then per slice |

## 5. Definition of done

A story is done when **all** of these are true.

| # | Check | Evidence |
|---|-------|----------|
| 1 | Acceptance tests of the story pass (the AT rows in [acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md)) | CI run |
| 2 | RLS suite passes. New policies have positive and negative tests for each role in [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) | CI run |
| 3 | No cross-tenant read in the suite (NFR-SEC-002) | Suite output |
| 4 | Screen matches the wireframe and the screen-role matrix, or the deviation is recorded | Review note |
| 5 | Both languages exist for every new string (NFR-USE-001) | String coverage check |
| 6 | Accessibility check for the screen (44 px targets, contrast 4.5 to 1, keyboard and screen reader basics, see [accessibility-and-low-end-devices.md](../05-ux/accessibility-and-low-end-devices.md)) | Checklist |
| 7 | Bundle budget holds: initial JavaScript at most 200 KB compressed, sign-in route at most 250 KB in total (NFR-PER-002) | CI size report |
| 8 | No personal data in logs, URLs, notifications, monitoring payloads (NFR-PRI-006, [audit-and-logging.md](../03-architecture/audit-and-logging.md) section 4) | Marker test |
| 9 | New field has a purpose and a class in the [data dictionary](../04-data/data-dictionary.md). New table has a retention rule. A field about a student or a guardian also appears in the role and field table of [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) section 7 | PR checklist |
| 10 | Audit event exists for every approval, return, override, role change and export in the story (FR-AUD-001) | Suite |
| 11 | Documentation updated: requirement status, open question closed or new one added, ADR if the decision is architectural | PR diff |
| 12 | Works on the low-end test device over the throttled profile (400 kbit/s, 400 ms) for any screen on the critical path | Performance check, see [performance-test-plan.md](../07-quality/performance-test-plan.md) |
| 13 | Deployed to staging and smoke-tested | Deployment log |

A release is done when, in addition, the [security review checklist](../07-quality/security-review-checklist.md) is complete, the restore drill of the term is recorded ([backup-and-restore.md](../08-operations/backup-and-restore.md)), and the risk register is reviewed.

## 6. Keeping the documents true

| Rule | Reason |
|------|--------|
| The requirement IDs, role codes and state names in code and tests are exactly those in [02-requirements](../02-requirements/README.md) | Traceability. A rename needs a requirement change first |
| A decision that changes architecture gets an ADR before merge ([decisions](../decisions/README.md)) | The source lost its reasons |
| The draft schema and RLS tests in `docs/04-data` become the seed of the first migrations. After the first migration exists, **the migrations are the source of truth**, and the draft is marked historic in its header | One canonical schema (NFR-MNT-002) |
| Every new open question goes into [open-questions.md](../01-vision-and-scope/open-questions.md) with a default | No silent assumptions |
| Estimates are re-issued after slice S1 ([estimates.md](estimates.md) section 9) and whenever a release changes scope, with the before and after numbers side by side (as in section 3.3 there) | The plan must learn, and a scope change must show its cost |
| Development, staging and the Stage 0 production project hold synthetic data only. Real names and guardian contact need the Stage 0 to Stage 1 gate ([pilot-plan.md](pilot-plan.md) section 2.1) | NFR-PRI-009, BR-049 |

## 7. Working agreements with the pilot school

| Topic | Rule |
|-------|------|
| Change requests | Collected weekly by the liaison. Triage by the product owner into the backlog. Nothing goes straight to the developer |
| Production changes during school hours | None between 06:00 and 18:00 East Africa Time on school days, except a fix for an incident ([NFR-AVA-004](../02-requirements/non-functional.md)) |
| Data fixes | Through normal screens or the documented runbook. No ad hoc SQL on production without a second person watching and an audit note |
| Support | Contact channel, hours and response targets in [training-and-onboarding.md](training-and-onboarding.md) |
