# Security and threat model

Requirements: NFR-SEC-001 to NFR-SEC-010, NFR-PRI-002, NFR-PRI-007, NFR-PRI-009, NFR-AVA-005 to NFR-AVA-007, FR-SCH-003, FR-SCH-005, FR-STU-005 to FR-STU-013, BR-001, BR-004, BR-005, BR-040 to BR-049. This is a design-time model. A penetration test by an independent party is required before the first paying school (NFR-SEC-009).

## 1. What we protect

| Asset | Why it matters | Class (see [privacy-and-data-protection.md](privacy-and-data-protection.md)) |
|-------|----------------|-------------------------------------------------------------------------------|
| Student names (three parts), sex, admission numbers, date of birth if held, enrolment, status history | Children's personal data | High |
| Guardian names and phone numbers | Adults linked to children. Useful to someone who wants to contact or locate a child | High |
| Derived measures and at-risk flags | Can label a child wrongly, and show who is often absent | High |
| Attendance marks and absentee lists | Behaviour data about children (truant, sick) | High |
| Staff names, phone numbers, email, attendance, explanations for missed lessons | Employment data | High |
| Review decisions, return reasons, Head comments | Performance evidence about teachers | Medium |
| Lesson plans and schemes of work | Work product | Medium |
| Session tokens, refresh tokens, passwords, recovery codes, TOTP secrets | Gateway to everything above | Critical |
| Privileged keys (service key, database owner credentials, signing keys) | Bypass every control | Critical |
| Audit log | Evidence | High (integrity) |
| Backups | Copy of everything | High |
| Availability on school mornings | Attendance must be entered daily | Medium |

## 2. Actors and trust boundaries

```mermaid
flowchart LR
    subgraph Untrusted["Untrusted"]
        NET["Internet and mobile networks"]
        BROWSER["Any browser or hand-made HTTP client"]
        PHONE["Staff phone (lost, shared, rooted)"]
    end
    subgraph Semi["Authenticated but limited"]
        USER["Signed-in user with roles in one or more schools"]
    end
    subgraph Trusted["Trusted, reviewed code"]
        DBF["Policies and workflow functions"]
        EDGE["Server functions with privileged key"]
    end
    subgraph Operator["Operator trust"]
        OWNER["Database owner and service key holders"]
        CI["CI and deploy secrets"]
    end
    subgraph Third["Sub-processors"]
        FCM["FCM"]
        SMS["SMS gateway"]
        HOST["Hosting platform"]
        MON["Error monitoring"]
    end
    NET --> BROWSER --> USER
    PHONE --> USER
    USER -->|"TLS, JWT"| DBF
    USER -->|"TLS, JWT"| EDGE
    EDGE --> DBF
    OWNER --> DBF
    CI --> OWNER
    EDGE --> FCM
    EDGE --> SMS
    DBF --> HOST
    BROWSER -.->|"scrubbed reports"| MON
```

Boundaries that matter:
1. **Browser to API.** Everything from the browser is hostile input. The anon key is public by design (NFR-SEC-004).
2. **Tenant to tenant.** Users in one school are hostile to another school.
3. **Role to role inside a school.** A class teacher is hostile to another stream's data. A reviewer is hostile to their own records.
4. **Server function to privileged key.** A server function with the service key is a bypass of all policies, so it must re-check the caller.
5. **Operator to school data.** The operator can in principle read everything. This is managed by contract and process, not by technology alone.

## 3. STRIDE table

Each row: threat, where it applies, the control in this design, and residual risk. Control references point to the documents that specify them.

| # | Category | Threat | Target | Controls | Residual risk |
|---|----------|--------|--------|----------|---------------|
| S1 | Spoofing | Guessing or stealing a teacher's password | Sign-in | Length 10 with blocklist, throttling, CAPTCHA on reset, device list ([identity-and-auth.md](identity-and-auth.md)) | Phished or shared passwords. Medium |
| S2 | Spoofing | Takeover of a leader's account | Head, deputy, chief, school admin | Mandatory two-factor (TOTP) enforced in the database, recovery codes hashed, admin-assisted reset needs `aal2` | A leader without a smartphone (OQ-024). Medium until resolved |
| S3 | Spoofing | Password reset abuse (SIM swap or reading a shared phone's SMS) | Reset | Generic responses, reset revokes sessions, privileged accounts still need second factor, admin-issued path needs a face-to-face check | SIM swap on a teacher's own number. Low to medium |
| S4 | Spoofing | Forged JWT or token replay | API | Provider-signed tokens, short lifetime, rotating refresh, revoke on suspend, TLS | Low |
| S5 | Spoofing | Caller passes another user id to a function | Definer functions | Identity only from `auth.uid()`. Lint forbids user id arguments ([authorization-and-tenancy.md](authorization-and-tenancy.md) section 6) | Low |
| T1 | Tampering | Editing figures at review | Attendance, lessons | Review functions have no edit path (BR-005). Approved records immutable, corrections are revisions (BR-009) | Low |
| T2 | Tampering | Self-approval by an author who also holds a review role | All workflows | No-self-review check inside the review function (BR-004), not in the UI | Collusion between two people is not prevented. Audit shows it. Low to medium |
| T3 | Tampering | Writing a record for a stream or subject one is not assigned to | Attendance, lessons | Assignment scope checked in the database (BR-007) | Low |
| T4 | Tampering | Cross-tenant write by setting `school_id` | Any table | Restrictive tenant policy with check, composite foreign keys | Low |
| T5 | Tampering | Replay or duplicate submit from an unstable connection | Submit functions | Idempotency receipts in the same transaction ([offline-first-and-sync.md](offline-first-and-sync.md)) | Low |
| T6 | Tampering | Editing the local draft or cache | Device | Server validates everything again. Cache is never trusted for roles or roll | Low |
| T7 | Tampering | Altering audit rows | Audit | Append-only, no update or delete rights, later hash chain | A database owner can alter. Residual, handled by operator process. Medium |
| T8 | Tampering | Malicious file upload | File storage | Type allow-list, size limit, attachment disposition, separate origin, magic-byte check in R2 | No malware scan in R1. Medium |
| R1 | Repudiation | "I did not approve that" | Reviews | `review_events` with level and basis, audit entry in the same transaction, server time | Shared accounts defeat attribution. Policy: no shared accounts. Medium |
| R2 | Repudiation | "The phone was wrong, I submitted on time" | Timing | Server time is authoritative for `submitted_at`. Device time advisory only | Low |
| R3 | Repudiation | Operator staff reading data without trace | Support access | Time-boxed grants, audit, break-glass record | Medium |
| I1 | Information disclosure | Cross-tenant read | Any table | RLS with restrictive floor, `security_invoker` views, CI meta-test for missing policies, tenant tests | Low, but the highest impact. Test rule is a release gate |
| I2 | Information disclosure | Role over-read (for example subject teacher reading absentee names) | Attendance detail | Names only via role-checked view. Counts separate from names | Low |
| I3 | Information disclosure | Head sees unapproved figures | Attendance | Policy includes `status = approved` for the role. Counts only for others (FR-ATT-009) | Low |
| I4 | Information disclosure | Leakage through definer functions or views | Functions and views | Rules 1 to 10 in the definer register, view invoker rule, register reviewed each release | Medium: a single mistake is enough. Test the denied path |
| I5 | Information disclosure | Personal data in logs, errors, URLs, notifications | Logs | Allow-listed logging, scrubbed monitoring, generic push text, no personal data in URLs ([audit-and-logging.md](audit-and-logging.md)) | Low to medium |
| I6 | Information disclosure | Lost or shared phone exposes cached roll | Offline store | Only own streams, 14-day purge, sign-out wipe, revoke then wipe, screen lock guidance | Medium, accepted and documented |
| I7 | Information disclosure | Signed URL shared onward | Files | 10 minute expiry, URL not logged | Low |
| I8 | Information disclosure | Support or operator reads school data | Hosting | Contract (processor agreement), support grants limited to platform staff, named structure tables and approved counts, confirmed by a second leader, two-factor session (T14), audit, least-privilege access, key custody | Medium |
| I9 | Information disclosure | Leak of privileged keys | Repository, build | Secret scanning in CI, keys only in the server function environment, no service key in the client bundle, rotation runbook | Low to medium |
| I10 | Information disclosure | Error messages reveal whether an account exists | Sign-in and reset | Generic responses | Low |
| I11 | Information disclosure | Data in transit to and from a non-Tanzanian region | Network and hosting | TLS 1.2 or higher, HSTS. Cross-border rules per [ADR-0006](../decisions/0006-hosting-and-data-residency.md) | Legal question, not technical |
| I12 | Information disclosure | Exfiltration of the student roll by an insider or a stolen account: one sign-in reads every name of the school | Students, guardians | Role list per field (roles-and-permissions.md section 7), two-factor for leadership and `school_admin` (FR-AUT-005, FR-AUT-006), list paged in blocks of 50, exports watermarked and audited (FR-PRV-004), no guardian phone in any export (FR-STU-007), rate limit on list calls, no student data in support grants (FR-SCH-005) | Medium. A leader with a valid session can read the whole school. Audit shows exports, not reads |
| I13 | Information disclosure | Misuse of guardian contact: a discipline master or class teacher uses a guardian phone for a private purpose, or a leaver keeps a copy | Guardians | Guardian rows readable only by the listed roles (T21.12 to T21.18). The class teacher loses access when the student leaves the own roll (T21.34). Only `school_admin` writes. Training rule and a line in the staff notice. The device cache holds no guardian rows ([offline-first-and-sync.md](offline-first-and-sync.md)) | Medium. Reading is not logged per row. A person can copy a number by hand |
| I14 | Information disclosure | Derived flags read by someone who should not, or used as a judgement of a child | At-risk list | The views run as the caller (`security_invoker`, T21.55 to T21.62). Subject teachers, academic masters and the storekeeper read none. Screens say "a prompt, not a finding" and allow dismissal with a reason | Low to medium. Labelling by staff is a school practice matter |
| I15 | Information disclosure | Cross-border transfer of children's names and guardian phones to a host outside Tanzania without the permit | Hosting | Gate in ADR-0006 and ADR-0019: lawyer's note, permit or in-country host, processing agreement, PDPC registration, before Stage 1. Only synthetic data before | Legal, open (OQ-002). Not a technical control |
| I16 | Information disclosure | Roll import file left on a server or in a chat | Import | The file is parsed in the browser and not stored. Only valid rows are sent. Training rule: delete the file after import | Low. The school keeps its own copy |
| D1 | Denial of service | Flooding sign-in, reset or code requests (also SMS cost abuse) | Auth | Rate limits, CAPTCHA, SMS caps | Medium |
| D2 | Denial of service | Expensive report queries | Database | Query timeout, row limits, summary tables, per-user rate limit on report functions | Low to medium |
| D3 | Denial of service | Free-tier project pausing, quota exhaustion, or loss of a free project with no backup | Platform | Real data only on the paid plan with daily backups (Stage 1, NFR-AVA-005, NFR-AVA-006). Daily encrypted dump to R2 from Stage 0 (NFR-AVA-007). Usage monitoring. The free plan holds synthetic data only (BR-049) | Low from Stage 1. **High if real names were loaded on the free plan**, which is why the gate exists |
| D4 | Denial of service | Morning peak when all class teachers submit | Database | Load test (NFR-SCL-002), connection pooling, small transactions | Low to medium |
| D5 | Denial of service | Loss of the hosting provider or region | Availability | Backups with restore drill each term, exit plan ([ADR-0005](../decisions/0005-tech-stack.md)), paper fallback in the runbook | Medium: single provider |
| D6 | Denial of service | Locking all admins out (lost two-factor, suspended last admin) | Access | BR-008 last admin protection, recovery codes, platform admin recovery path | Low |
| E1 | Elevation of privilege | Self-assigning a role, or a `school_admin` (often the office person) granting leadership roles | Roles | Only `school_admin` assigns roles. The insert policy refuses an assignment for the own membership (T12.13a). Granting a reviewer role alerts `head_teacher`, `deputy_head` and the other administrators and is audited. Two colluding administrators remain possible and are visible | Low to medium |
| E2 | Elevation of privilege | Role removed but token still works | Sessions | Roles read live, not from token. Revoke sessions on suspend | Low |
| E3 | Elevation of privilege | Definer function with mutable search path | Functions | Empty search path, schema-qualified names, lint | Low |
| E4 | Elevation of privilege | Server function with service key trusted blindly | Edge functions | Verify caller and role in the database before any privileged call. Server functions are few and listed | Medium: review each |
| E5 | Elevation of privilege | Fallback used to bypass review (a friend waits out the timeout) | Reviews | Eligibility from four objective inputs, recorded basis, reports list fallback use, level 4 override needs comment and is flagged | Social risk remains. Low to medium |
| E6 | Elevation of privilege | `platform_admin` reads school content | Platform | No policy grants it, support grants only | Low |
| E7 | Elevation of privilege | Using `user_metadata` for decisions | Auth | Forbidden by rule and lint for the string in policies | Low |

## 4. Abuse cases specific to schools

| Case | Design response |
|------|-----------------|
| A teacher secretly approves their own lessons through a second account | Accounts are created only by `school_admin`. One person, one account. A phone or email identifies one account (BR-037). Reviewer and author compared by profile, so a second account is a different person in the data and is a policy and HR matter. Audit shows approvals per reviewer |
| A student or parent gets a teacher's phone and tries to sign in | Passwords, throttling, no self-registration. A student has no account |
| A leaver keeps access | Deactivation closes roles and revokes sessions (BR-039). School calendar reminder for admins at term start (runbook) |
| A reviewer bulk-approves without reading | Not prevented technically. The UI shows time between open and approve only to the school's leadership as an aggregate, not to discipline individuals. Considered and deferred because it is a labour relations matter |
| Attendance manipulated to hide truancy | Reviewer sees names and status. Revisions keep history (BR-009). Trend reports show sudden changes |
| Exported attendance lists shared on messaging apps | Watermark with user and date (FR-PRV-004), export audited, guidance in training. Cannot be fully prevented |
| A guardian phones the school and asks for the attendance record of another family's child | Staff give records only to the guardian linked to the child. The system shows the guardian list of a student, not a search by phone number, so there is no lookup from a phone to a child |
| A wrong flag labels a child as a truant | A flag is a prompt. It can be dismissed with a reason. Only active students are listed. Nothing is sent to a guardian |

## 5. Security controls by layer (checklist source)

| Layer | Controls |
|-------|----------|
| Transport | TLS 1.2 or higher, HSTS, secure cookies where cookies are used (NFR-SEC-001) |
| Browser | Content security policy (no inline script, restricted origins), `X-Content-Type-Options`, `Referrer-Policy` no referrer, frame ancestors none, dependency scanning (NFR-SEC-008), no secrets in bundle (NFR-SEC-004) |
| Identity | Section S1 to S5 |
| API | Only `authenticated` role reaches tables. `anon` has no table rights. Functions: revoke from `public`. Request size limits. Rate limits |
| Database | RLS on and forced, definer register, composite keys, checks, triggers, append-only audit, no superuser use in the app |
| Storage | Private buckets, policy joined to rows, signed URLs |
| Secrets | Secret manager of the hosting and CI products. Rotation at least yearly and on staff change. Different keys per environment |
| Supply chain | Lockfile, pinned versions, review of new dependencies, CI with minimal permissions, two-person review for the release branch |
| Operations | Backups, restore drill, monitoring, incident runbook ([privacy-and-data-protection.md](privacy-and-data-protection.md) section 8) |

## 6. Gaps to close before production

| Gap | Owner | When |
|-----|-------|------|
| Confirm recovery code approach and password hooks on the chosen plan | Lead developer | R1 spike |
| Operator key custody and break-glass procedure written | Product owner | Before pilot |
| Decide malware scanning | Product owner | R2 |
| Penetration test scope and vendor | Product owner | Before first paying school (NFR-SEC-009) |
| Lawyer confirms breach notification deadline (NFR-PRI-007) | Lawyer | Before the first real student data (Stage 1) |
| Lawyer confirms controller and processor roles of the school and SmartSchool ([ADR-0021](../decisions/0021-operator-and-processor-roles.md)) | Lawyer | Before Stage 1 |
| Decide whether reads of guardian contact need an audit entry per read | Product owner | Before Stage 1 |
| Review of the definer register | Second developer or external reviewer | Each release |
