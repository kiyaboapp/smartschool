# Security review checklist

Used **before each release** (self-review by the lead developer, then the second reviewer for sections 2 and 3) and as the scope for the independent penetration test before the first paying school (NFR-SEC-009). Sources: [security-and-threat-model.md](../03-architecture/security-and-threat-model.md) (STRIDE table, controls by layer, gaps), [authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md), [audit-and-logging.md](../03-architecture/audit-and-logging.md), [identity-and-auth.md](../03-architecture/identity-and-auth.md), [file-storage.md](../03-architecture/file-storage.md).

How to use: each line is answered **Yes, No or N/A** with evidence (a test ID, a report, a screenshot, a link). A **No** on a line marked **Block** stops the release. Threat IDs such as I1 or E3 refer to the STRIDE table.

## 1. Before you start

| # | Check | Block |
|---|-------|-------|
| 1.1 | Release notes list every changed migration, policy, definer function, storage policy, server function and dependency | Yes |
| 1.2 | The tenant isolation suite passes on a database built only from the migrations, on **real Supabase** from R1 on (not only the stub) | Yes |
| 1.3 | The mutation checks of [test-strategy.md](test-strategy.md) section 4 were run and failed as expected | Yes |
| 1.4 | The threat model was re-read for changes. New assets, actors or trust boundaries are added | No |

## 2. Database and tenancy (threats I1, I2, I3, I4, E1, E2, E3)

| # | Check | Evidence | Block |
|---|-------|----------|-------|
| 2.1 | Every table with a `school_id` has row level security enabled **and forced**, the four restrictive tenant floor policies and per-command permissive policies. No `for all` policy | Test T1 | Yes |
| 2.2 | Every parent table has `unique (school_id, id)` and every child uses a composite foreign key | Test T2 | Yes |
| 2.3 | No policy for `anon`. `anon` has no table grants | T1 | Yes |
| 2.4 | All views use `security_invoker` | T1 | Yes |
| 2.5 | **Definer register reviewed** (section 3 below) | Register diff | Yes |
| 2.6 | No function takes a user or profile ID argument and trusts it. The caller comes from `auth.uid()` | Lint | Yes |
| 2.7 | No function is executable by `public` or `anon` unless it is on the reviewed allow list | Lint | Yes |
| 2.8 | The migration role is not used by the application. The application uses the `authenticated` role and the public key | Config review | Yes |
| 2.9 | Head teacher sees approved attendance only. Absentee names only for listed roles (I2, I3) | AT-004, AT-022 | Yes |
| 2.10 | Role assignment cannot be done to oneself without `school_admin`. Last `school_admin` cannot be removed (E1, D6) | AT-009, T12 | Yes |
| 2.11 | Roles are read live, not from the token, so removal works immediately (E2) | Test | Yes |
| 2.12 | The review function excludes the author and uses only objective inputs (E5). Override needs a comment and is flagged | AT-024, AT-029 | Yes |
| 2.13 | Audit log is append-only even for the owner, partitions are not readable directly, detail keys are allow-listed | T13 | Yes |
| 2.14 | Retention functions are not callable by users (T16.1) | T16 | Yes |
| 2.15 | Support grants are time-boxed, read-only and audited (R3, I8) | T14 | Yes |
| 2.16 | Student data by role matches [roles-and-permissions.md section 7](../02-requirements/roles-and-permissions.md#7-student-data-by-role-and-field): guardians, status events and derived measures are unreadable to subject teachers, academic masters and the storekeeper (I12, I13, I14) | AT-124, AT-126, AT-130, AT-136, T21 | Yes |
| 2.17 | Derived views are `security_invoker`, no materialized view and no stored measure column exist (I14) | AT-134, T21.6 | Yes |
| 2.18 | The status of a student cannot be written by a user. Events are append-only (BR-040) | AT-129, T21.38 to T21.40 | Yes |
| 2.19 | Student and guardian tables and views show no row of another school to any persona (I1) | AT-146, T21.81, T21.82 | Yes |

## 3. Definer register review (each release)

For **each** SECURITY DEFINER function in the register, the reviewer confirms:

| # | Check |
|---|-------|
| 3.1 | The reason for definer rights is written and still true |
| 3.2 | `set search_path = ''` and all objects are schema-qualified |
| 3.3 | The caller is derived from the session. No identity argument |
| 3.4 | The first statements check school membership and role, using helpers in schema `private` |
| 3.5 | Inputs are validated (types, lengths, enumerations). Dynamic SQL, if any, uses quoting functions |
| 3.6 | It returns only what the caller may see. It does not return rows of other schools, even as an error message |
| 3.7 | `revoke ... from public` is present and only the needed role has `execute` |
| 3.8 | There is a test for the allowed path, a denied path, and a second-school path |
| 3.9 | It writes its audit event in the same transaction |
| 3.10 | It does not leak existence (same error for "not found" and "not yours") where required by AT-001 |

Open item: which role owns the definer functions on the hosted database (OQ-027). Until decided, the migration role `postgres` owns them and bypasses RLS, so 3.2 to 3.8 matter more.

## 4. Identity and sessions (S1 to S5, D1, D6, I10)

| # | Check | Evidence | Block |
|---|-------|----------|-------|
| 4.1 | Public sign-up disabled in the identity provider configuration | AT-015 | Yes |
| 4.2 | Password policy at least 10 characters, blocklist, no forced rotation (NFR-SEC-005) | AT-104 | Yes |
| 4.3 | Rate limits on sign-in, reset and code requests. Generic error messages (I10) | AT-104 | Yes |
| 4.4 | Two-factor mandatory for `platform_admin` and `school_admin`. Write functions check the authentication assurance level (T12.7) | AT-014 | Yes |
| 4.5 | Reset paths work and codes are single use and expire (AT-012). Temporary passwords expire | AT-011, AT-012 | Yes |
| 4.6 | Suspension revokes sessions within 5 minutes (AT-013) | AT-013 | Yes |
| 4.7 | Session lifetime: 12 hours idle web, 30 days registered Android device (NFR-SEC-010) | AT-106 | R2 |
| 4.8 | SMS second factor is off unless OQ-023 was decided, and its cost cap exists | Config | No |
| 4.9 | Recovery codes are stored hashed, shown once, inaccessible to users through the API (T11.12) | T11 | Yes |
| 4.10 | Break-glass procedure for the service key exists and was rehearsed | Procedure | Yes before pilot |

## 5. Application, browser and API (T and I threats, D2)

| # | Check | Evidence | Block |
|---|-------|----------|-------|
| 5.1 | TLS 1.2 or higher, HSTS (NFR-SEC-001) | AT-101 | Yes |
| 5.2 | Content security policy without inline script, `X-Content-Type-Options`, no referrer, frame ancestors none | Header scan | Yes |
| 5.3 | No secret in the repository or bundle (NFR-SEC-004) | AT-103 | Yes |
| 5.4 | Dependencies scanned. High findings fixed or accepted in writing within 14 days (NFR-SEC-008) | CI report | Yes |
| 5.5 | Output encoding and no `innerHTML` with user text (teacher notes, conduct report, announcement bodies) | Code review, XSS test | Yes |
| 5.6 | CSV import (roll, staff, syllabus) handles formula injection: cells starting with `=`, `+`, `-`, `@` are stored as text and exports escape them | Test | Yes |
| 5.7 | Report functions have timeouts and row limits (D2) | Test | No |
| 5.8 | Error responses hold no stack traces, SQL or personal data | Review | Yes |
| 5.9 | Exports carry watermark and create an audit event (FR-PRV-004) | AT-073 | R2 |
| 5.10 | Roll import: the file is parsed in the browser and not stored, at most 2,000 rows, server re-validates every row, no guardian phone in any export (I12, I16, NFR-PER-007, FR-STU-007) | AT-060, AT-131, AT-141 | Yes |
| 5.10 | Server functions (few) verify caller and role in the database before any privileged call (E4) | Review | Yes |

## 6. Files (T8, I7)

| # | Check | Evidence | Block |
|---|-------|----------|-------|
| 6.1 | Buckets are private. Paths are generated by the database, not by the client | T9 | Yes |
| 6.2 | Type allow-list, size limit 10 MB, attachment disposition, separate origin for downloads | AT-044 | Yes |
| 6.3 | Signed URLs expire within 10 minutes and are not logged | AT-105 | Yes |
| 6.4 | Magic-byte check (R2). Malware scanning decision recorded (gap in the threat model) | AT-074 | R2 |
| 6.5 | File backups exist because the provider backup does not include stored files ([scalability-and-cost.md](../03-architecture/scalability-and-cost.md) section 9) | Drill | Yes |

## 7. Logs, monitoring and privacy (I5)

| # | Check | Evidence | Block |
|---|-------|----------|-------|
| 7.1 | Marker test: no student name, guardian name or phone, reason text or event reason in logs, audit, notifications, push or monitoring payloads | AT-056, AT-118, T21.46 | Yes |
| 7.2 | No personal data in URLs | Review | Yes |
| 7.3 | Push and SMS text is generic | AT-076, AT-077 | R2 |
| 7.4 | Log retention matches the provider plan and the privacy plan | Config | No |
| 7.5 | Processor register is up to date ([privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 7) | Register | Yes |

## 8. Offline (R2) (I6)

| # | Check | Evidence | Block |
|---|-------|----------|-------|
| 8.1 | Local store holds only the user's streams and what the role needs | AT-080 | Yes |
| 8.2 | Sign-out wipes the store. Revocation wipes it at next contact. 14 day purge of stale reference data | AT-080 | Yes |
| 8.3 | A lost phone procedure exists: admin suspends the account, sessions revoked | Runbook | Yes |
| 8.4 | Local store encryption decision recorded (device screen lock is the baseline, NFR-OFF-003) | ADR-0009 | No |

## 9. Operations and supply chain (I9, D3, D5)

| # | Check | Evidence | Block |
|---|-------|----------|-------|
| 9.1 | Production is on a paid plan with daily backups and no pausing (NFR-AVA-005). No real student name or guardian contact exists on a free plan (NFR-PRI-009, BR-049) | Screenshot, AT-142 | Yes |
| 9.1a | The daily encrypted dump to R2 ran in the last 30 hours and the encryption key is held by the operator (NFR-AVA-007) | AT-144 | Yes |
| 9.2 | A restore drill was done this term with a written result (NFR-AVA-003) | Drill report | Yes |
| 9.3 | Secrets rotated this year and on staff change. Different keys per environment | Log | Yes |
| 9.4 | CI has minimal permissions. Actions are pinned. Lockfile present. Second person reviews release branch changes | Config | Yes |
| 9.5 | Rollback works within 15 minutes (NFR-OPS-002) | Drill | R2 |
| 9.6 | Incident contacts and the breach runbook are current. The 24, 48 and 72 hour steps are rehearsed ([ADR-0020](../decisions/0020-breach-notification-policy.md)), and the legal deadline is filled in from the lawyer ([legal-checklist.md](../06-delivery/legal-checklist.md) L-12) | Document, AT-143 | Yes before the first real student data |
| 9.7 | Alerts fire to a person on school days (see [monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md)) | Test alert | Yes |

## 10. Penetration test scope (before the first paying school, NFR-SEC-009)

| Item | Detail |
|------|--------|
| Who | A party that did not build the system. Vendor not chosen. Cost not estimated in these documents |
| Targets | The staging environment with seeded synthetic data for School A and School B. Production only for configuration review |
| In scope | Authentication and session handling, tenant isolation (every API and storage path, with users of two schools), role escalation (each role), review and fallback logic (self-approval, timeout abuse), file upload and download, CSV import, reports and PDF, rate limits, offline sync replay (R2), push and SMS abuse (R2), server functions, headers and TLS |
| Out of scope | Denial of service at volume, social engineering of staff, the provider's own infrastructure |
| Inputs given | Threat model, definer register, test accounts for every role in both schools, the RLS suite, this checklist |
| Outputs required | Report with findings by severity, proof of concept, retest after fixes |
| Acceptance | No open high finding. Medium findings have a plan. Results added to the risk register |
| Rules of engagement | Agreed in writing. No real data. Test and staging only. Contact person for the test window |

## 11. Sign-off

| Field | Value |
|-------|-------|
| Release | |
| Date | |
| Self-review by | |
| Second review by | |
| Open blocking items | none, or list |
| Accepted risks (with owner and date) | |
