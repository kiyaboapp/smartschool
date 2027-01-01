# Quality

How the product is shown to be correct, safe and fast enough, and how risks are tracked.

| File | Contents |
|------|----------|
| [test-strategy.md](test-strategy.md) | Test levels, tools, tenant and role tests, state machines, offline and sync, accessibility, PDF, data, exit criteria |
| [acceptance-test-catalogue.md](acceptance-test-catalogue.md) | 140 acceptance tests (AT-001 to AT-059 reused, AT-060 to AT-094, AT-101 to AT-120 and AT-121 to AT-146 for the student register added) with requirement links, steps, expected result and automation level. Coverage of every Must requirement |
| [performance-test-plan.md](performance-test-plan.md) | Reference device, network profile, budgets with arithmetic, client and server scenarios, load test |
| [security-review-checklist.md](security-review-checklist.md) | Pre-release checklist, definer register review, penetration test scope |
| [data-protection-checklist-and-dpia.md](data-protection-checklist-and-dpia.md) | Privacy duties checklist and a data protection impact assessment outline, with lawyer items |
| [risk-register.md](risk-register.md) | Risks with likelihood, impact, score, mitigation, owner and trigger |

## What is already proven, and what is not

| Evidence | Status |
|----------|--------|
| Draft schema and 581 database checks ([rls-tests.sql](../04-data/rls-tests.sql)) | Ran on PostgreSQL 19.0 with a Supabase stub. Deliberate mutations were caught (first four, then thirteen after the review of the first version, see [04-data README](../04-data/README.md) section 3) |
| Mermaid diagrams and relative links | Validated by scripts |
| Anything on a real Supabase project, real browsers, real phones, real networks | **Not done.** No code exists. Every item in the catalogue marked E2E, Measured, Drill or Manual is still to be built |
| Legal facts | Only those in [legal-checklist.md](../06-delivery/legal-checklist.md) section 1 |

## Quality gates

| Gate | Must be true |
|------|--------------|
| Pull request | Unit and SQL levels pass, no cross-tenant read, bundle budget, secret scan, dependency scan |
| Merge to main | E2E and Job levels pass on staging |
| Pilot start (Gate 1) | Security self-review done, restore drill done, legal items G1 done ([legal-checklist.md](../06-delivery/legal-checklist.md)) |
| End of pilot (Gate 2) | Exit criteria in [pilot-plan.md](../06-delivery/pilot-plan.md) |
| First paying school (Gate 3) | Independent penetration test with no open high finding (NFR-SEC-009), load test at twice the design target, DPIA done, risk register reviewed |

## Principles

1. **Test the rule where it is enforced.** Tenant isolation, review separation and state transitions are enforced in the database, so they are tested in the database under a non-owner role, not only in the browser.
2. **Every Must requirement has a test** (NFR-MNT-003). The catalogue proves it by script.
3. **A failed test is never "pre-existing" by assumption.** Compare with the base state before declaring it so.
4. **Mutation checks for security tests.** A test suite that cannot fail proves nothing. The validation of the draft schema removed a policy on purpose and saw the suite fail. Repeat this each release ([test-strategy.md](test-strategy.md) section 4).
5. **Measure on the real device class.** Numbers from a developer laptop do not count.
