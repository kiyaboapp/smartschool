# ADR-0021: Operator and processor roles, SmartSchool as operator

- **Status:** Proposed. Roles are a working assumption to confirm with a lawyer (OQ-004, L-04).
- **Date:** 2027-01-01 (sandbox clock)
- **Deciders:** Product owner, planning agent. Lawyer pending
- **Related:** OQ-004, OQ-043, NFR-PRI-001, NFR-PRI-004, [ADR-0018](0018-student-as-central-entity.md), [ADR-0020](0020-breach-notification-policy.md), [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md), [legal-checklist.md](../06-delivery/legal-checklist.md)

## Context

The owner said the system is "OPERTATED BY SMARTSCHOOL". The Personal Data Protection Act requires registration as a data controller or data processor before processing (PDPC registration page, High confidence). Which role applies to which party was not read from the Act.

## Decision (working assumption)

| Party | Role | Basis |
|-------|------|-------|
| The school (head teacher as contact) | Data controller for its students, guardians and staff | It decides the purposes: running the school |
| SmartSchool | **Operator** of the system, data processor for school data | It processes on the school's instructions under a processing agreement (NFR-PRI-004) |
| SmartSchool | Controller for its own account and billing data (for example operator staff, school contacts) | Its own purposes |
| Platform providers (database, static host, email, push) | Sub-processors of SmartSchool | Listed in the processor register |

1. **Registered legal entity:** placeholder. The company name and registration number are **not decided and not invented**: `[to be filled: registered company name]`, `[to be filled: BRELA number]`, `[to be filled: TIN]`. Tracked as OQ-043 and L-02.
2. **Joint controller** is possible if SmartSchool decides purposes of derived measures itself. The design avoids this: thresholds and use of derived measures are set by each school (ADR-0018).
3. **Each role registers** with the PDPC as the lawyer advises (L-03, L-04).
4. **DPO:** a named contact or a placeholder until the lawyer says one is required.

## Consequences

- Contracts and notices name SmartSchool as operator and the school as controller, marked "to be confirmed".
- Breach duties follow [ADR-0020](0020-breach-notification-policy.md): operator tells school, school tells data subjects unless the lawyer rules otherwise.
- If the lawyer finds SmartSchool is a controller or joint controller, the processing agreement, privacy notice and registration change. The data model does not.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| SmartSchool as sole controller | Schools decide purposes for their own pupils. Unusual and heavier for SmartSchool |
| Schools each register and SmartSchool unregistered | The registration page requires processors to register too |
