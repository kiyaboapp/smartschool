# ADR-0006: Hosting location and data residency

- **Status:** Proposed (order of stages set by [ADR-0019](0019-staged-hosting.md)). Becomes Accepted when the lawyer's note on cross-border transfer is on file (OQ-002). No real student data is loaded before that.
- **Date:** 2027-01-01
- **Deciders:** Product owner and lawyer (pending), planning agent
- **Related:** OQ-002, OQ-004, NFR-PRI-001, NFR-PRI-003, NFR-PRI-004, [tanzania-context.md section 6](../01-vision-and-scope/tanzania-context.md), [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md), [ADR-0005](0005-tech-stack.md)

## Context

### What the provider offers (verified)

The Supabase regions page ([source](https://supabase.com/docs/guides/platform/regions), retrieved 2027-01-01 and fetched a second time in a separate pass with an identical list, confidence High for the content, the date is the sandbox clock) lists these project regions. Re-read the page before this ADR moves from Proposed (the status rule above already requires the lawyer's note):

| Area | Specific regions (AWS codes) |
|------|------------------------------|
| North America | us-west-1 (North California), us-west-2 (Oregon), us-east-1 (North Virginia), us-east-2 (Ohio), ca-central-1 (Canada) |
| Europe | eu-west-1 (Ireland), eu-west-2 (London), eu-west-3 (Paris), eu-central-1 (Frankfurt), eu-central-2 (Zurich), eu-north-1 (Stockholm) |
| Asia and Pacific | ap-south-1 (Mumbai), ap-southeast-1 (Singapore), ap-northeast-1 (Tokyo), ap-northeast-2 (Seoul), ap-southeast-2 (Sydney) |
| South America | sa-east-1 (Sao Paulo) |

**There is no region in Africa, and none in Tanzania.** The page also says: each project is in one primary region, the region determines where primary project data is stored, general region groupings (Americas, Europe, APAC) may choose any AWS region in the area (for example the general "Europe" option includes London and Zurich), so choose a specific region for data residency needs; region choice "is a data-location control, not proof of regulatory compliance"; and the region **cannot be changed** after creation, only by migrating to a new project.

This corrects the earlier extract in tanzania-context (partial text, Low to Medium confidence). The full list is now read and the absence of an African region is High confidence.

### What the law says (verified and unverified)

From the PDPC cross-border permit page ([source](https://pdpc.go.tz/services/cross-border-data-transfer-permit/), re-read 2027-01-01, High): the Commission regulates and oversees transfers of personal data outside the country, issues permits to entities intending to transfer, assesses the protection level of the destination country, and requires safeguards before transfer. An application states the type of data, purpose, destination country and recipient, duration and method, shows compliance with data protection laws, adequate security, and legally binding agreements. The Commission can approve, request more information, or reject, and monitors compliance.

Not read: the text of the Act itself, exceptions (for example consent), fees, processing times, whether a permit is needed per transfer or per processor, and whether hosting by a processor abroad counts as a transfer. **All of these are verify with a lawyer.**

### Practical facts

- Student attendance data is personal data of children. The design holds no photos or medical data, and guardian contact only as a name and one phone (ADR-0018) ([privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md)), which lowers but does not remove the concern.
- Network latency from Tanzanian mobile networks to any listed region is unmeasured. Geography alone suggests Mumbai (ap-south-1) is nearest on the list by distance and the European regions are next (general geography, Medium). Actual paths depend on submarine cable routes and operator peering. It must be **measured** from the pilot school (OQ-010).
- I have not verified whether any cloud provider operates a region in Tanzania, or which local data centres offer managed Postgres or virtual servers. That needs a market check.

## Decision

1. **Environments.**
   - Local and staging use synthetic data only, in any region. This is allowed by OQ-002's default.
   - Production holds real data only after the gate in point 3.
2. **Candidate production arrangements, in order of evaluation:**
   - **A. Managed platform in a non-African region with a PDPC cross-border permit.** Candidates: ap-south-1 Mumbai or eu-central-1 Frankfurt, chosen by measured latency and by the lawyer's view on the destination's protection level. Fastest to run. Depends on the permit.
   - **B. Self-hosted open-source stack (Postgres, auth, storage, gateway) in a data centre in Tanzania.** Avoids the permit question for the database. Costs operations work and a hosting contract. Requires a market check of providers (not done).
   - **C. Split.** Personal data (students, staff contacts) in Tanzania, non-personal configuration abroad. Rejected for now: splits every query and breaks foreign keys and transactions.
3. **Gate before loading real student or staff data:**
   1. Lawyer's written note answering: is a permit required for the chosen arrangement, for the pilot and for production; is a pilot exception available; who applies (school, operator or both).
   2. If a permit is required: application filed and permit issued, or arrangement B chosen.
   3. Processing agreement with the school (NFR-PRI-004) and the provider's data processing terms and sub-processor list on file.
   4. PDPC registration of the operator (NFR-PRI-001) and school registration position confirmed (OQ-004).
   5. Latency measured from the pilot school to the candidate regions (OQ-010), within the NFR-PER-001 budget.
4. **Default recommendation if the lawyer confirms a permit is obtainable:** A, region ap-south-1 or eu-central-1 by measurement. **If the permit looks impractical or slow:** B.
5. **Keep the schema portable** ([ADR-0005](0005-tech-stack.md) exit plan) so that A to B is a migration, not a rewrite. Because a platform region cannot be changed in place, moving from A to B means a new environment, a dump and restore, and a school-by-school cut-over.
6. **Static hosting** serves public files only and is not affected by this decision.
7. **Sub-processors** (push, SMS, email, monitoring) are listed with locations in the register and covered by the same note.

## Consequences

- The pilot cannot start with real names until the gate is passed. The roadmap includes time for this. Until then the pilot school can test with invented names.
- The platform region is a one-way decision per project, so the production project is created only after the gate.
- Latency to a distant region affects user experience on weak links. The offline design (R2) and small payloads help. The R1 pilot must measure it.
- Choosing B raises operational duties (patching, backups, uptime) and changes the cost model (NFR-COS-001).
- A later move to a Tanzanian or African region (if one appears) is possible by the same dump and restore path.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Choose Europe "general region" without naming a specific one | The page warns general groupings can place data in any member region of the area, including non-EU ones. Residency needs a specific region |
| Host in the United States because of the free tier and default | Farthest region, no advantage for Tanzania, a harder adequacy assessment |
| Ignore the permit because the pilot is small | The permit page applies to any entity transferring personal data. A small size does not change that, and children's data raises the stakes. Any exception is for the lawyer to state |
| Store only pseudonymised data abroad | Attendance needs names on screen. Pseudonymisation would need a key mapping held in Tanzania. Complex and still personal data |
| Decide now without a lawyer | The facts about the Act are unread. The ADR stays Proposed |

## Notes

- Update this ADR when the lawyer's note arrives. Record the date, the name of the firm and the conclusion, not the advice text.
- Re-read the regions page before creating the production project. The list changes.
