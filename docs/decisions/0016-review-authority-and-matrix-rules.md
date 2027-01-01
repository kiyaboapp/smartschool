# ADR-0016: Review authority follows the approval chains, and the matrix states every exception

- **Status:** Accepted
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [roles-and-permissions.md](../02-requirements/roles-and-permissions.md), [ADR-0002](0002-canonical-role-model.md), [ADR-0003](0003-fallback-approver-design.md), BR-004, BR-005, BR-030, FR-SCH-005, OQ-030

## Context

The permission matrix (section 4 of the roles file) and the approval chains (section 6) were written separately and disagreed in four places: discipline masters could not submit staff attendance, `deputy_head` had no approval right on documents, `head_teacher` had no override right, and `chief_academic` could not create or submit lesson records although the draft schema and the source allow the academic office to key records. A reader of the matrix alone would build something different from the validated schema, and the UX screens already followed the chains.

## Decision

1. **The chains in section 6 are the source of truth for who may approve.** The matrix shows the same rights, with the approval right named "fallback" for levels above level 1 and "override" (X) for the last level of the head.
2. **Every right in the schema must appear in the matrix.** The matrix was changed, the schema was not. Discipline masters get S on staff attendance, `deputy_head` gets A (fallback) on documents and staff attendance, `head_teacher` gets X (override) on attendance, lessons and documents and A (fallback) on staff attendance, and `chief_academic` may create and submit lesson records and documents on behalf of a teacher when the entry mode allows.
3. **An author never reviews an own entry (BR-004).** When `chief_academic` is the author, same-person exclusion routes the item to `deputy_head`. This is tested in the draft suite (group T7).
4. **Support access grants last at most 7 days** and a school deletion request needs a second confirmation by `head_teacher` (FR-SCH-004, FR-SCH-005, OQ-030). The 7 day limit already exists in the schema as a check on `support_grants`.

## Consequences

- The schema and the RLS tests need no change for items 1 to 3. The confirmation step in item 4 is a gap in the schema, noted in [04-data/README.md](../04-data/README.md) for the R2 migration.
- Future changes to a chain must change the matrix, the screens and the test in the same pull request.
- The academic office can work without teacher phones (OQ-009), at the cost of a deputy review of the chief's own entries.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Remove the chief's entry right and change the schema | Breaks the source behaviour the pilot may need (`academic_office` mode) and the validated suite |
| Keep the matrix narrow and describe exceptions only in section 6 | The matrix is the page people read for rights. An incomplete matrix causes wrong builds |
| Let the head approve routinely | Leaders would act on unreviewed figures. Override stays a last resort with a comment (BR-030) |
