# Tanzania context

Purpose: record the local facts the design depends on, with their source and a confidence level. **Retrieved** dates use the sandbox clock (2027-01-01), which agrees with page timestamps seen in December 2026. Confidence: **High** means read from an official or primary page in this session. **Medium** means from a secondary source such as Wikipedia, or from general knowledge that matches a fetched page. **Low** means an assumption. Nothing here is legal advice. Items marked **verify with a lawyer** must be confirmed before production use.

## 1. Education structure

| Fact | Source | Confidence |
|------|--------|------------|
| Structure: pre-primary, primary, ordinary secondary (O-level), advanced secondary (A-level), then tertiary. | [Wikipedia, Education in Tanzania](https://en.wikipedia.org/wiki/Education_in_Tanzania), retrieved 2027-01-01 | Medium |
| O-level is Form 1 to Form 4 (Form I to IV). A-level is Form 5 and 6 (Form V and VI). Not all schools offer A-level. | same | Medium |
| Primary school ends with the Primary School Leaving Examination (PSLE), run by NECTA. Primary is seven years (Standard I to VII). | [Wikipedia, NECTA](https://en.wikipedia.org/wiki/National_Examinations_Council_of_Tanzania), retrieved 2027-01-01 (the page lists PSLE among its exams). The seven-year length is general knowledge. | Medium |
| National exams managed by NECTA include the Standard Four National Assessment (SFNA), PSLE, the Form Two National Assessment (FTNA), the Qualifying Test, and the certificate exams (CSEE at Form 4, ACSEE at Form 6). | same | Medium |
| Kiswahili is the language of instruction in public primary school. English is the language of instruction in secondary school. | Education in Tanzania page, retrieved 2027-01-01 | Medium |
| Core secondary subjects include Mathematics, English, Kiswahili, Biology, Chemistry, Physics, Civics, History, Geography, Religion. Optional subjects vary by school. | same | Medium |
| School year: two terms a year (approximately January to June and July to December, with a mid-year break), set each year by a circular of the Ministry of Education. Exact dates and any change to three terms must be read from the current circular. | General knowledge, **not verified in this session** | Low. Design rule: terms are data (FR-ORG-001), never hard-coded. See OQ-011. |

Design consequences: forms I to VI are the class list. Streams are school-specific (A, B, C or names). Subject lists vary by school and form, so subjects and topics are per school with CSV import (FR-ORG-003, FR-ORG-004). The UI has to work in Kiswahili for staff who learnt in Kiswahili and teach in English.

## 2. Languages

- Official UI languages: Kiswahili and English (NFR-USE-001). Teachers may switch per user.
- Domain words stay in Kiswahili next to English: Mtaaluma (academic master), Mwalimu wa Zamu (teacher on duty), Utoro (truancy). See [glossary.md](glossary.md).

## 3. Devices and bandwidth

| Fact | Source | Confidence |
|------|--------|------------|
| Many teachers use low-cost Android phones with 1 to 3 GB RAM and prepaid data bundles. Classroom blocks may have weak signal. | Not verified in this session. Planning assumption | Low |
| Mobile data is 3G to 4G in most towns and weaker in rural areas. | Not verified in this session | Low |

Action: measure real devices and connection speeds at the pilot school before fixing the performance targets (OQ-010, NFR-PER-001). Until then, targets use a throttled profile (400 kbit/s, 400 ms).

## 4. Mobile money and SMS

| Fact | Source | Confidence |
|------|--------|------------|
| Tigo Pesa now operates under the name **Mixx by Yas**, after the Yas rebrand of the operator (MIC Tanzania). | [Wikipedia, MIC Tanzania Limited](https://en.wikipedia.org/wiki/MIC_Tanzania_Limited), retrieved 2027-01-01 | Medium |
| Other major services: **M-Pesa** (Vodacom), **Airtel Money** (Airtel), **HaloPesa** (Halotel). Service names and market shares change, so confirm before any payment feature is designed. | General knowledge. Halotel exists as a Tanzanian operator per [Wikipedia, Halotel](https://en.wikipedia.org/wiki/Halotel), retrieved 2027-01-01. The other names were not separately confirmed. | Medium for names, Low for market details |
| Telecommunications regulator: the Tanzania Communications Regulatory Authority (TCRA). Rules on bulk SMS, sender names and registration must be read from TCRA before any SMS feature. | [Wikipedia, TCRA](https://en.wikipedia.org/wiki/Tanzania_Communications_Regulatory_Authority), retrieved 2027-01-01 (page exists). The specific rules were not read. | Medium for the regulator, **verify with a lawyer** for SMS rules |

Mobile money is **out of scope** for R1 to R3 (see [goals-and-non-goals.md](goals-and-non-goals.md)). SMS is a R2 option (FR-NTF-003) paid per school (OQ-013).

## 5. Data protection law

| Fact | Source | Confidence |
|------|--------|------------|
| The Personal Data Protection Act, 2022 (cited by the Commission as Chapter 44) sets up the Personal Data Protection Commission (PDPC) to regulate personal data processing. | [PDPC home](https://pdpc.go.tz), retrieved 2027-01-01 | High |
| A person shall not collect or process personal data without being registered with the Commission as a data controller or data processor. | [PDPC registration page](https://pdpc.go.tz/services/registration/), retrieved 2027-01-01 | High |
| Registration is online. Public institutions need the institution's TIN certificate. Private organisations need a BRELA certificate, a TIN certificate and an audited financial-year report. NGOs need an NGO registration certificate and TIN certificate. | same | High |
| The Commission issues permits for transferring personal data outside the country, and assesses whether the destination gives comparable protection. | [PDPC cross-border permit page](https://pdpc.go.tz/services/cross-border-data-transfer-permit/), retrieved 2027-01-01 | High |
| Exact obligations: lawful bases, rights of data subjects, rules for children's data, breach notification deadline, registration fees and renewal, penalties, pilot exceptions. | Not read from the Act text. Breach deadline searched again on 2027-01-01 without a result ([breach-notification-policy.md](../08-operations/breach-notification-policy.md) section 2) | **Verify with a lawyer** |
| Whether a **school** is the controller and the **operator** (SmartSchool) is a processor, and whether each needs separate registration. | Reasoning from the registration page, no legal text read ([ADR-0021](../decisions/0021-operator-and-processor-roles.md)) | **Verify with a lawyer** (OQ-004) |
| The PDPC home page reports 16,063 registered organisations, 617 complaints and 181 data transfer permits offered (November 2026 figures on the page). So registration and permits are in active use. | [PDPC home](https://pdpc.go.tz/), retrieved 2027-01-01 | High |

Consequences for the design: NFR-PRI-001 to NFR-PRI-008, BR-012, BR-018, FR-PRV-001 to FR-PRV-004.

## 6. Data residency and hosting

| Fact | Source | Confidence |
|------|--------|------------|
| The source plans Supabase (managed PostgreSQL) for production. Supabase lists project regions in North America (5), Europe (6: Ireland, London, Paris, Frankfurt, Zurich, Stockholm), Asia and Pacific (Mumbai, Singapore, Tokyo, Seoul, Sydney) and South America (Sao Paulo). **No region in Africa and none in Tanzania.** A project region cannot be changed after creation. Full list and analysis in [ADR-0006](../decisions/0006-hosting-and-data-residency.md). | [Supabase regions](https://supabase.com/docs/guides/platform/regions), full page read 2027-01-01 | High |
| If a hosting region is outside Tanzania, cross-border transfer rules in section 5 apply. | PDPC page above | High for the rule, **verify with a lawyer** for how it applies |

Hosting is staged ([ADR-0019](../decisions/0019-staged-hosting.md), [hosting-and-costs.md](../03-architecture/hosting-and-costs.md)): free pilot with synthetic data, paid database plan before real data, own server later. The region and a lawyer's note are still needed before real data (OQ-002, NFR-PRI-003). [ADR-0006](../decisions/0006-hosting-and-data-residency.md) is Proposed and records the gate.

## 7. Multi-country versus Tanzania only

The source says the system should also serve schools outside Tanzania, and at the same time relies on Tanzanian law and a Tanzanian registration. These do not fit together: other countries have other laws, curricula and calendars. Decision (owner, 2027-01-01, "TANZANIA ONLY"): R1 to R3 serve Tanzania only (OQ-003, Decided). The schema keeps the school as the tenant, so a second country is possible later with its own legal review.

## 8. Other points to confirm with the school and the authorities

- Which Ministry forms and registers must still be kept on paper (OQ-016).
- Whether any government school information system exists that teachers are already required to use (OQ-016).
- Boarding and day schedules and Saturday classes (OQ-018, OQ-019).
