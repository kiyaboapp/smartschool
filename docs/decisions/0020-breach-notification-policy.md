# ADR-0020: Breach notification policy, 72 hours internal standard

- **Status:** Accepted as an **internal policy**. It is not a statement of Tanzanian law. The legal deadline is not verified (OQ-042 stays open on the legal part).
- **Date:** 2027-01-01 (sandbox clock)
- **Deciders:** Product owner, planning agent. Lawyer to confirm (L-12)
- **Related:** OQ-042, NFR-PRI-007, [breach-notification-policy.md](../08-operations/breach-notification-policy.md), [monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md), [ADR-0021](0021-operator-and-processor-roles.md)

## Context

The owner said (2027-01-01): "DEADLINE FIND YOUR WON BAS ETO DO", meaning find a deadline basis ourselves and proceed.

Research on 2027-01-01 did not find a verifiable legal deadline. The PDPC home page and cross-border permit page were read (no breach rule on them). The Act text, the regulations and law-firm summaries could not be fetched or returned no readable content (details in [breach-notification-policy.md](../08-operations/breach-notification-policy.md) section 2). Confidence that a deadline exists and what it is: none.

## Decision

1. **Internal standard: 72 hours from awareness** to notify the affected schools and to send the notice to the PDPC if notice is judged required. Awareness means the moment the incident lead confirms that personal data was or may have been exposed, lost or altered.
2. **Faster step inside the 72 hours:** tell the affected school's head teacher within 24 hours of awareness. Children's data is involved, and the school decides how to inform guardians.
3. **Label:** this is an internal policy. If the lawyer finds a shorter legal limit, the shorter one applies and this ADR is updated.
4. **Roles:** SmartSchool (operator) informs schools and prepares the notice. The school (controller, to be confirmed in ADR-0021) informs data subjects under its own duty. A DPO contact is a placeholder.
5. **Verify with a lawyer** before the first real student data (Stage 1 of [ADR-0019](0019-staged-hosting.md)).

## Consequences

- Replaces the earlier internal target (24 hours school, 48 hours draft for the Commission) in monitoring-and-incidents. The 24-hour school step remains.
- The 72 hours is a common figure in data protection laws elsewhere. It is used here because it is a defensible default, not because Tanzanian law was shown to say it.
- Templates, severity levels and an evidence log are in the policy document.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Wait for the lawyer before defining anything | Leaves no plan at the pilot. The owner asked for a base to work from |
| 24 hours to PDPC | Unrealistic for one developer and not required by any source read |
| "Without undue delay" only | Not testable in a rehearsal |
