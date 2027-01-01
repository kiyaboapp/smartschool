# Non-functional requirements

ID scheme: `NFR-<AREA>-NNN`. Each requirement has a measurable target and a way to check it. Priority and release use the same scale as [functional.md](functional.md). The source SRS gave targets without a measurement method (for example "under 3 s on 3G"). Here every target has a test.

| Area | Meaning |
|------|---------|
| SEC | Security |
| PRI | Privacy and legal |
| PER | Performance |
| AVA | Availability and recovery |
| USE | Usability, language, devices |
| OFF | Offline |
| OPS | Operations and observability |
| MNT | Maintainability |
| COS | Cost |
| SCL | Scale |

## SEC: Security

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-SEC-001 | All traffic uses HTTPS with TLS 1.2 or higher. HSTS on. | Automated scan of the public host gives grade A or better. | M | R1 |
| NFR-SEC-002 | Tenant isolation and role scope are enforced in the database (row level security), not only in the UI. Every table with a school column has a policy. | A test suite runs each acceptance test against the database with a non-privileged role. Zero cross-tenant reads in the suite. | M | R1 |
| NFR-SEC-003 | Functions that run with elevated rights (SECURITY DEFINER) set a fixed search path, take the caller from the session and never from an argument, and are listed in a register reviewed before each release. | Register exists. Lint check finds no definer function without a fixed search path. | M | R1 |
| NFR-SEC-004 | Secrets (service keys, signing keys) never reach the browser or the repository. | Secret scanner in CI finds none. Browser bundle contains only the public anon key. | M | R1 |
| NFR-SEC-005 | Password policy: at least 10 characters, a blocklist of common passwords, no forced periodic change. Passwords are stored by the identity provider with a memory-hard hash. | Policy tested at account creation and reset. | M | R1 |
| NFR-SEC-006 | Rate limits on sign-in, reset and code requests. | More than 5 failures per account per 15 minutes cause a delay. | M | R1 |
| NFR-SEC-007 | Uploaded files are private, type-checked, size-limited and served by signed links that expire within 10 minutes. | Attempt to fetch without a link returns 403. | M | R1 |
| NFR-SEC-008 | Dependencies are scanned. High severity findings are fixed or accepted in writing within 14 days. | CI report. | S | R2 |
| NFR-SEC-009 | A security review and a penetration test by a party who did not build the system happen before the first paying school. | Report on file. | M | R2 |
| NFR-SEC-010 | Session tokens expire after 12 hours idle on the web and 30 days on a registered Android device. Revocation takes effect within 5 minutes. | Tested. | S | R2 |

## PRI: Privacy and legal

Legal background and sources are in [tanzania-context.md](../01-vision-and-scope/tanzania-context.md). Nothing here is legal advice. Items marked "lawyer" need confirmation before the first school beyond the pilot.

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-PRI-001 | The operator is registered with the Personal Data Protection Commission as required by the Personal Data Protection Act before processing begins for any school beyond a written, lawyer-reviewed pilot exception. | Registration certificate on file. Lawyer confirms the pilot position. | M | R1 |
| NFR-PRI-002 | Data minimisation: no diagnosis, no guardian contact, no national ID, no photos of students in R1 and R2. Only fields with a listed purpose exist. | Field register reviewed at each schema change. | M | R1 |
| NFR-PRI-003 | Data location is decided and documented before production. If personal data is hosted outside Tanzania, the cross-border transfer requirements of the Act are met (permit from the Commission where applicable, lawyer). | ADR on hosting region plus lawyer note. | M | R1 |
| NFR-PRI-004 | Data processing agreement between the operator and each school (school is controller, operator is processor) before go-live. | Signed copy per school. | M | R1 |
| NFR-PRI-005 | Retention limits defined (BR-018) and enforced by a scheduled job. | Job log. Test with synthetic old data. | M | R1 |
| NFR-PRI-006 | Audit logs hold identifiers and event types only, so that the log is not a second copy of personal data. | Schema review and test that no free-text student name reaches the log. | M | R1 |
| NFR-PRI-007 | Breach response plan: detect, assess, notify the school and the Commission within the legal time limit (lawyer to confirm the limit). | Runbook exists and is rehearsed once a year. | M | R2 |
| NFR-PRI-008 | Children's data: the system holds records about minors. Access is role-scoped, notices are in plain Kiswahili and English, and the school as controller is responsible for the lawful basis and parental information. | Notice text reviewed by lawyer. | M | R1 |

## PER: Performance

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-PER-001 | First load of the sign-in page on a mid-range Android phone over a throttled connection of 400 kbit/s and 400 ms round trip completes in 8 s or less. Repeat visits load in 3 s or less. This holds because the sign-in route is small (NFR-PER-002): at 400 kbit/s, 250 KB takes 5.1 s plus about 1.6 s of round trips. | Measured with browser throttling and on a real phone, 5 runs, median. | M | R1 |
| NFR-PER-002 | The **sign-in route** is 250 KB or less in total and 150 KB or less of JavaScript, after compression. The **main route** has 200 KB or less of initial JavaScript and 500 KB or less of total data on the first visit, which is loaded after sign-in while the app shell is cached for later visits. | Bundle size check in CI for both routes. | M | R1 |
| NFR-PER-003 | Attendance form for a stream of 60 students opens in 2 s and submits in 3 s over the same throttled link. | Measured. | M | R1 |
| NFR-PER-004 | Term attendance report for a school of 1,500 students returns in 5 s or less on the online path. | Measured on seeded data. | S | R1 |
| NFR-PER-005 | Screens work on a phone of 2 GB RAM and a 360 px wide display. | Tested on one low-end device. | M | R1 |

Rationale for NFR-PER-001 and NFR-PER-002 together (OQ-033): a 500 KB route takes 10.2 s at 400 kbit/s, more than the 8 s sign-in budget, so the budget applies to the small sign-in route and the larger main route is a one-time cost after sign-in. The source target "pages under 3 s on 3G" was untested and depends on what 3G means in practice. The numbers above are starting points to be adjusted after the pilot measurements (OQ-010).

## AVA: Availability and recovery

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-AVA-001 | Availability on school days between 06:00 and 18:00 East Africa Time is 99.5 percent per month in production. | Monitor with external probe. | S | R2 |
| NFR-AVA-002 | Recovery point objective is 24 hours or less. Recovery time objective is 1 school day. | Backup settings and a restore drill. | M | R1 |
| NFR-AVA-003 | Database and file backups run daily. A restore to a fresh project is tested at least once per term with a written result. | Drill report per term. | M | R1 |
| NFR-AVA-004 | Planned maintenance is announced 3 days ahead and happens outside 06:00 to 18:00 on school days. | Runbook rule. | S | R2 |
| NFR-AVA-005 | The free tier of the hosting provider is for development and test only. The provider plan for production includes daily backups and no automatic pausing of inactive projects. | Plan documented in the cost model. | M | R1 |

## USE: Usability, language, devices

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-USE-001 | Swahili and English UI for every screen. Language is per user. All enumerated values have both labels. | String coverage check. | M | R1 |
| NFR-USE-002 | Android app works on Android 8.0 or later. The web app works on Chrome and Firefox of the last 3 years and on Samsung Internet. | Device matrix. | M | R2 |
| NFR-USE-003 | A trained class teacher submits a stream's attendance in 2 minutes or less. A teacher records a lesson in 1 minute or less. | Timed usability test, 5 teachers. | M | R1 |
| NFR-USE-004 | Touch targets at least 44 px. Contrast ratio at least 4.5 to 1. Works in direct sunlight modes (high contrast). | Accessibility checklist. | S | R1 |
| NFR-USE-005 | Dates show day-month-year. Times use 24-hour clock or AM and PM by user setting. Week starts on Monday. | Format tests. | S | R1 |
| NFR-USE-006 | Error messages say what to do next in plain words, in the user's language. | Copy review. | S | R1 |

## OFF: Offline

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-OFF-001 | Drafts survive app restart and device reboot. | Manual test. | S | R2 |
| NFR-OFF-002 | Sync retries with back-off and never sends the same draft twice with different results. | Idempotency test, FR-SYN-002. | S | R2 |
| NFR-OFF-003 | Local cache holds no more personal data than the user's role needs. Device is protected by the user's screen lock. | Privacy review. Logout clears the cache. | S | R2 |

## OPS: Operations and observability

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-OPS-001 | Errors and slow queries are reported to a monitoring service without personal data in the payload. | Sample report reviewed. | S | R1 |
| NFR-OPS-002 | Every deployment is reproducible from the repository and reversible within 15 minutes. | Rollback drill. | S | R2 |
| NFR-OPS-003 | A support runbook exists for the top 10 user problems (reset, wrong class, missing period, and so on). | Runbook exists. | S | R1 |

## MNT: Maintainability

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-MNT-001 | The database schema is built by ordered, idempotent migrations that run on an empty project without error. | CI applies all migrations to an empty database. | M | R1 |
| NFR-MNT-002 | One canonical schema source. No patch files that redefine earlier objects. | Repository rule. | M | R1 |
| NFR-MNT-003 | Every FR marked Must has at least one acceptance test ([acceptance-criteria.md](acceptance-criteria.md)). | Traceability check. | S | R1 |

## COS: Cost

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-COS-001 | Monthly infrastructure cost per school is modelled and stays under a target agreed with the product owner. Prices are verified when the model is written, not copied from memory. | Cost model in the operations docs. | S | R1 |
| NFR-COS-002 | SMS and push costs are measured and can be capped per school per month. | Cap setting. | C | R2 |

## SCL: Scale

| ID | Requirement | Target and check | Pri | Rel |
|----|-------------|------------------|-----|-----|
| NFR-SCL-001 | Design target: 50 schools, 1,500 students and 80 staff each, 250 school days. Roughly 100,000 students, 100 MB per school per year of row data, excluding files. | Load test at 2x. | S | R2 |
| NFR-SCL-002 | Morning peak: all class teachers of a school submit attendance within 30 minutes. | Load test, 80 concurrent users per school, 20 schools. | S | R2 |
