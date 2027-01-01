# Personal data breach notification policy

Requirement: NFR-PRI-007. Decision: [ADR-0020](../decisions/0020-breach-notification-policy.md). Roles: [ADR-0021](../decisions/0021-operator-and-processor-roles.md). General incident handling and severity levels: [monitoring-and-incidents.md](monitoring-and-incidents.md).

> **Label, read first.** The **72 hour standard in this document is an internal SmartSchool policy. It is not a Tanzanian legal requirement.** No legal deadline could be verified (section 2). **Verify with a lawyer** before the first real student data (legal-checklist item L-12). If the law sets a shorter limit, the law applies.

Operator: SmartSchool, registered company `[to be filled: registered company name]`, registration `[to be filled: BRELA number]`, TIN `[to be filled]`. These are placeholders and are not invented.

## 1. Policy in one table

| Item | Rule | Status |
|------|------|--------|
| Awareness | The moment the incident lead confirms that personal data was, or may have been, exposed, lost, altered or made unavailable | Internal |
| Tell the affected school (head teacher) | **Within 24 hours of awareness** | Internal |
| Decide whether notice to the PDPC is required, with the lawyer | Within 48 hours of awareness | Internal |
| Send the notice to the PDPC if required, and give the schools what they need to notify data subjects | **Within 72 hours of awareness** | Internal standard, legal deadline unverified |
| Schools notify guardians and data subjects | The school, as controller, under its own duty. SmartSchool supplies the facts and a draft | To confirm (ADR-0021) |
| Update after the first notice | As facts change, and a final report within 5 school days of closing | Internal |
| Children's data involved | Treated as severity 1 ([monitoring-and-incidents.md](monitoring-and-incidents.md) section 2) | Internal |

If part of the facts is missing at 72 hours, send what is known and say what is still being investigated. Missing facts do not delay the notice.

## 2. What the research found (2027-01-01)

| Source tried | Result | Confidence |
|--------------|--------|------------|
| [PDPC home page](https://pdpc.go.tz/) | Read. No breach rule on the page. It shows 16,063 registered organisations, 617 complaints and 181 data transfer permits (November 2026 figures). It states that no one may collect or process personal data without registration as controller or processor | High for what it says |
| [PDPC cross-border permit page](https://pdpc.go.tz/services/cross-border-data-transfer-permit/) | Read. Its checklist says entities should have "data breach response mechanisms" in place. **No time limit given** | High for what it says |
| PDPC legislation and publications pages (`pdpc.go.tz/legislation`, `/publications`) | Fetch returned an empty result | None |
| Text of the Personal Data Protection Act, 2022 (Parliament site PDF guess) | HTTP 404 | None |
| Law-firm and guide summaries (DLA Piper data protection guide, DataGuidance, Bowmans, a web search engine) | Timeout, redirect to another address, 404, 429 or a bot challenge. No readable content | None |
| Earlier passes of this project (legal-checklist section 2) | Same outcome | None |

**Conclusion.** Whether the Act or its regulations set a breach notification deadline, and what it is, **was not found**. No number is stated here as Tanzanian law. The research does confirm that the PDPC expects breach response mechanisms (permit page checklist). **Verify with a lawyer.** Re-try the PDPC site and the Act text when the lawyer starts, and record the answer in legal-checklist L-12 and in ADR-0020.

Why 72 hours: it is a common limit in data protection laws in other countries (general knowledge, Medium confidence, not a Tanzanian fact), it is long enough for a small team to triage, and short enough to be defensible.

## 3. Roles

| Role | Who | Duty |
|------|-----|------|
| Operator | SmartSchool. Incident lead is the lead developer, or the product owner if the developer is the cause or unreachable | Detect, contain, assess, notify schools, prepare PDPC notice, keep the evidence log |
| Controller contact | The head teacher of each affected school (`head_teacher`) | Receive notice, decide with the operator, notify guardians and data subjects. Name a deputy |
| Data protection officer | `[to be filled: DPO name or "none required, confirmed by lawyer"]` | Advise. Placeholder until the lawyer says whether one is required |
| Lawyer | `[to be filled: firm and contact]` | Decides whether the PDPC and individuals must be told and by when |
| PDPC | Personal Data Protection Commission | Receives notice. Contact details from the registration certificate `[to be filled]` |

Roles of school as controller and SmartSchool as processor are a working assumption to confirm ([ADR-0021](../decisions/0021-operator-and-processor-roles.md)).

## 4. Severity levels for breaches

| Level | Definition | Examples | Clock |
|-------|------------|----------|-------|
| B1 High | Children's names, guardian contacts or derived student data seen by someone not allowed, more than one school involved, or data sent outside Tanzania by mistake | Policy bug shows school B students to school A. Service key in a public repository with student tables reachable. A backup dump in a public bucket | 24 h school, 72 h notice |
| B2 Medium | One school, limited data, not children's contact details, cause fixed at once | A teacher sends an attendance export to a wrong chat group. A lost phone with a cached roll | 24 h school, 72 h decision on notice |
| B3 Low | No personal data, or data already public, or encrypted and the key is safe | Lost encrypted backup with the key safe. Error message without personal data | Log and review. School told if it asks |

If unsure, use the higher level. A privacy event is level B1 until shown otherwise.

## 5. Procedure

```mermaid
flowchart TD
    A["Detect or report"] --> B["Triage: is personal data possibly involved? Start the evidence log"]
    B -->|"no"| C["Normal incident: fix and log"]
    B -->|"yes: awareness time T0"| D["Contain: revoke keys and sessions, disable accounts, stop exports, set school read-only if needed"]
    D --> E["Assess: schools, data classes, number of people, children, cause, still ongoing"]
    E --> F["T0 + 24 h at the latest: tell the head teacher of each affected school"]
    F --> G["T0 + 48 h at the latest: with the lawyer decide whether the PDPC and individuals must be notified"]
    G -->|"yes"| H["T0 + 72 h at the latest: send the notice to the PDPC. Give schools the guardian notice draft"]
    G -->|"no"| I["Record the reasoning and the lawyer's view"]
    H --> J["Fix root cause, test, restore service"]
    I --> J
    J --> K["Post-incident report within 5 school days, risk register and tests updated"]
```

| Step | Who | Output |
|------|-----|--------|
| 1 Detect, start the log, write T0 when awareness is confirmed | Incident lead | Evidence log entry |
| 2 Contain | Incident lead, with a second person watching production actions | Actions listed in the log |
| 3 Preserve evidence | Incident lead | Copies of logs and audit rows, hashes, timestamps. Nothing edited |
| 4 Assess | Incident lead, product owner | Facts list (the list in [monitoring-and-incidents.md](monitoring-and-incidents.md) section 4: nature, time, schools, data classes, number of people, children, consequences, measures, contact) |
| 5 Notify schools | Product owner | Notice to school (template A) within 24 h |
| 6 Decide on PDPC and individuals | Product owner and lawyer | Decision note within 48 h |
| 7 Notify the PDPC if required | Product owner, lawyer | Template B within 72 h |
| 8 Support the school's notice to guardians | Product owner | Template C, sent by the school |
| 9 Close | Incident lead | Post-incident report (template D) within 5 school days |

## 6. Templates

Write in plain language, in Kiswahili and English. Facts only, no blame, no personal data of children in the notice itself (counts and classes, not names).

### Template A: notice to the school (head teacher)

```text
To: [head teacher], [school]
From: SmartSchool (operator), [to be filled: registered company name]
Date and time: [date, time EAT]
Subject: Personal data incident at [school]

What happened: [one or two sentences]
When we found it: [T0]. When it may have started: [estimate]
What data: [classes, for example student names and attendance], about [number] people, children involved: [yes or no]
What we have done: [containment steps]
What we ask the school to do: [for example change passwords, tell staff, do not share exports]
What happens next: we will update you by [time]. Our contact: [name, phone]
We are assessing whether the Personal Data Protection Commission must be told and will tell you the result by [T0 + 48 h].
```

### Template B: notice to the PDPC

```text
To: Personal Data Protection Commission
From: SmartSchool (operator), registration [to be filled], contact [name, phone, email]
Date: [date]
Reference: [incident number]
1. Nature of the breach: [unauthorised access, loss, exposure, alteration]
2. Date and time found, and estimate of start
3. Controllers affected (schools) and processors involved
4. Categories and approximate number of data subjects, and whether children are involved
5. Categories of data (from the data inventory, classes P1 to P6)
6. Likely consequences
7. Measures taken and planned, including to reduce harm
8. Contact person and DPO: [to be filled]
9. Information still being collected and the date of the next update
Form and channel: [to be filled by the lawyer, the required form was not verified]
```

### Template C: notice to guardians (sent by the school)

```text
Dear parent or guardian,
On [date] [school] learned that some information about students may have been seen by people who should not have seen it. The information was [classes in plain words, for example the student's name and attendance]. It did not include [for example bank details or health information, if true].
What we have done: [measures]. What you can do: [advice]. Who to ask: [school contact, phone].
```

### Template D: post-incident report

```text
Incident number, severity (B1 to B3), dates: found (T0), contained, closed
Summary, cause (technical and process), schools and people affected
Timeline with times of each notice (school, lawyer, PDPC, guardians)
Was each time limit met? If not, why
Actions with owners and dates. Tests added. Risk register entries updated
Lessons for the next rehearsal
```

## 7. Evidence log

One private document per incident, with access for the two named people. Each line: time (EAT), who, what was seen or done, source. Rules: facts only, no names of children (use counts and record IDs), no edits to earlier lines (append corrections), keep copies of the logs used. The log is kept for the same time as the incident record and reviewed at the yearly rehearsal.

## 8. Rehearsal and review

- A tabletop exercise each year and before the pilot (NFR-PRI-007). Measure: time to T0 decision, time to draft template A, whether the lawyer answers within 24 hours.
- Review this policy when the lawyer answers L-12, when the PDPC publishes guidance, and each term with the contact list.
- Section 4 of [monitoring-and-incidents.md](monitoring-and-incidents.md) points here. If the two differ, this document wins.

**Verify with a lawyer:** the legal deadline, the form of notice, who must notify (controller, processor or both), notice to individuals, penalties, and whether a DPO is required.
