# ADR-0007: Tenant isolation and multi-country stance

- **Status:** Accepted
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md), FR-SCH-003, FR-SCH-005, NFR-SEC-002, NFR-SEC-003, BR-001, OQ-003, AT-001, [ADR-0002](0002-canonical-role-model.md)

## Context

The source wants many schools, "inside and outside Tanzania", each seeing only its own data. Isolation is enforced by RLS with a school column and security definer helpers. Problems found in the source:

- A parent key `(stream_id, day)` and a child key `(school_id, stream_id, day)` do not match, so a child row can reference a parent whose key ignores the school.
- Policies use `for all` in places and have no written test rule.
- Helper functions are definers with no stated rule for search path or arguments.
- "Outside Tanzania" conflicts with reliance on Tanzanian law and registration (OQ-003).

Tenant isolation is the highest-impact requirement: one leak exposes children's data of another school.

## Decision

1. **One shared database per environment, a `school_id` on every school-owned row, and RLS on every table.** The tenant is the school.
2. **Composite foreign keys carry the tenant.** Each parent has `unique (school_id, id)`. Each child references `(school_id, parent_id)`. A child cannot point to another school's parent.
3. **Policy structure.** A restrictive tenant-floor policy on each table, permissive role policies for each command, `with check` always set, RLS forced, no `for all`, `anon` has no rights ([authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md)).
4. **Roles are read from tables at request time**, not from the token ([ADR-0008](0008-identity-and-two-factor.md)).
5. **Definer functions follow the ten rules and a register** (empty search path, no user id argument, revoke from public, and so on).
6. **Test rule (release gate).** Every table with `school_id` is listed in a tenant test matrix. A CI meta-test fails if a table has RLS off, lacks the tenant floor, or is missing from the matrix. Tests run under a non-owner role with two seeded schools. Every acceptance test about tenancy or roles runs against the database directly, not only through the UI.
7. **Platform administrator has no content access.** Support access is a time-boxed grant by the school (FR-SCH-005).
8. **Country.** The `schools` table has `country` fixed by a check constraint to `TZ` in R1 to R3, plus `timezone` (default `Africa/Dar_es_Salaam`) and `locale`. The column exists so that adding a country is a legal and product decision and a migration of the check, not a redesign. Schools outside Tanzania are out of scope until a separate ADR covers that country's law, curriculum, calendar and hosting.
9. **A dedicated project for one large customer stays possible.** The schema and migrations are identical, and the tenant column simply has a single value there.

## Consequences

- Every new table needs a tenant column, a floor policy, a matrix entry and tests. This is friction by design.
- Queries always filter by `school_id` first, which matches index design.
- Cross-school reports for the platform operator cannot exist without an explicit metadata view that contains no content.
- A flaw in a single policy or definer is the largest risk. The meta-test, the register and an independent security review before the first paying school (NFR-SEC-009) mitigate it.
- Multi-school people (FR-USR-005) rely on memberships, not on a session "current school" variable ([authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md)).
- The composite key rule adds wider keys and a second unique index on each parent. Storage and write cost are small.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| **Schema per school** in one database | Isolation by naming, not by policy. Migrations must run for each school (50 to hundreds of runs), tooling and gateway exposure per schema is awkward, and cross-school platform jobs get complicated |
| **Database (or platform project) per school** | Strongest isolation and simplest residency story per customer. Each project has its own compute cost (pricing page: additional projects pay their full compute, retrieved 2027-01-01), its own backups, migrations and monitoring. Not viable for many small schools paying little. Kept as an option for one large customer |
| **Application-layer filtering only** (API adds `where school_id = ...`) | One forgotten filter is a leak. The browser talks to the database gateway directly, so there is no single API layer to enforce it anyway |
| **RLS without composite keys** | A bug in a policy or a function can link rows across schools. Constraints make it impossible at the data level |
| **Roles in JWT claims** | Stale until expiry. See authorization file |
| **Multi-country now** | Different laws, calendars, curricula and data residency rules. No user and no lawyer review. Rejected by OQ-003 |
| **Hard-code Tanzania without a country column** | Saves one column but makes later expansion a redesign of the tenant table |

## Notes

- 2027-01-01: the owner confirmed **Tanzania only** ("TANZANIA ONLY"). OQ-003 is Decided. Point 8 stands. The student and operator consequences are in [ADR-0018](0018-student-as-central-entity.md) and [ADR-0021](0021-operator-and-processor-roles.md).
