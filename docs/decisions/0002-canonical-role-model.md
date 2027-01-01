# ADR-0002: Canonical role model

- **Status:** Accepted
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [roles-and-permissions.md](../02-requirements/roles-and-permissions.md), FR-USR-001 to FR-USR-009, BR-002, BR-003, BR-004

## Context

The source mixes job titles and permissions, and contradicts itself:

- The Head is "Admin Mkuu" (administration) and "approves nothing" while being the last step of each flow.
- Chief Academic "enters all teaching info" and also "confirms what the Assistant enters", and the Chief's own entries are auto-approved.
- The role `academic` has full power over the timetable and teacher profiles.
- Every teacher must have the role "teacher" to count in staff attendance.
- One person may hold several roles on one account, and the product is meant to serve many schools.
- The subject teacher "enters nothing" but still needs a page of their own information.

Small Tanzanian schools often give one person several duties, and the same person may teach at more than one school.

## Decision

1. A **person** has one account. A **staff membership** links a person to one school. Roles are **assignments on a membership**, with a scope (school, stream, subject in stream, date range) and validity dates. Assignment is per school, so a person in two schools has separate roles in each.
2. **Job title** is free text and grants nothing.
3. Twelve canonical roles, listed once in [roles-and-permissions.md](../02-requirements/roles-and-permissions.md). `platform_admin` is platform-level with no access to school content. Head administration is split: `school_admin` manages the system, `head_teacher` provides oversight.
4. **Baseline capabilities** belong to every active membership (own information, announcements, staff attendance population). There is no "teacher" role.
5. **Assistant Academic prepares, Chief Academic reviews.** Chief may also enter but never reviews what they entered or taught. The rule "Chief's entries are auto-approved" is removed and replaced by the no-self-review rule (BR-004).
6. **Head is not in the normal approval chain.** Head sees approved data, comments and closes missed-lesson cases, and is the last-resort override approver with a mandatory comment.
7. **Lesson entry mode** is a school setting (`teacher_self`, `academic_office`, `both`, default `both`), so schools that want the source behaviour (academic office keys everything) can have it.
8. Timetable editing belongs to `school_admin` and `chief_academic` only. Profile and role edits belong to `school_admin` only.

## Consequences

- Permission checks read role assignments, never titles, and must be enforced in the database.
- Screens and reports need the scope model (stream, subject) from day one.
- Combining roles is allowed but must not bypass review, so the review function needs the no-self-review guard.
- Onboarding needs a step "assign roles" that is separate from "create account". The admin UI should offer common bundles (for example "Class teacher + Subject teacher") as shortcuts, not as roles.
- Separating `school_admin` from leadership only helps if the administrator cannot promote themselves. The database refuses a role grant to the own membership, and a grant of any reviewer role alerts the leadership and is audited. Two colluding administrators remain a residual risk that is made visible, not prevented ([authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md) section 8).
- The role count (12) is larger than the source's ten-ish list. The added roles (`school_admin`, `storekeeper`) and the split of head duties are the cost of removing the contradictions.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Keep source roles tied to titles | Cannot express one person in several duties or several schools, and keeps the contradictions. |
| Fixed role per account (single role) | Breaks in small schools where one person is class teacher and discipline master. |
| Free-form permissions per user | Too heavy to administer and hard to audit for a school office. |
| A "teacher" role for all teaching staff | Creates silent omissions in staff attendance when someone forgets to assign it. |
