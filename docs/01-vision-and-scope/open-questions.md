# Open questions

Every question has a recommended default, so work can continue. **Status** is `Open` until the owner answers. When answered, record the decision (an ADR if it is architectural) and change the status to `Decided`.

| ID | Question | Why it matters | Recommended default | Owner | Status |
|----|----------|----------------|---------------------|-------|--------|
| OQ-001 | May the pilot run before PDPC registration is complete, and on what legal basis? | Processing children's data without registration may be unlawful. | Register first. Get a lawyer's written view on any pilot exception. Do not start with real student names before that. | Lawyer and product owner | Open |
| OQ-002 | Where will production data be hosted, and is a cross-border transfer permit needed? | The PDPC issues permits for transfers out of Tanzania. Some providers have no Tanzanian region. | Decide after the lawyer's note. Until then, use synthetic data outside Tanzania and real data only in the approved region. Write an ADR. | Lawyer and product owner | Open |
| OQ-003 | Do we serve schools outside Tanzania? | The source says yes but cites only Tanzanian law. | No. Tanzania only for R1 to R3. | Product owner | Decided (default) |
| OQ-004 | Is the school the controller and the operator the processor? Do both register? | Contracts, registration and liability. | School is controller, operator is processor, both registered. Use a processing agreement per school. | Lawyer | Open |
| OQ-005 | Is M and F enough for sex? | Official returns use M and F. Other values may matter for dignity and accuracy. | M and F only in R1 to R3, matching the official forms. Revisit with the Ministry forms. | Product owner | Decided (default) |
| OQ-006 | What retention periods apply to attendance and teaching records? | The source keeps data until year end then archives, which may conflict with legal or school record duties. | Current plus two previous academic years for detail, aggregates kept. Lawyer to confirm. | Lawyer | Open |
| OQ-007 | Will the school supply a digital student roll, or must we key it? | Attendance marks need a student list. | School supplies a CSV or the operator keys it once. | School admin | Open |
| OQ-008 | At what time does the evening report go out? | Source left it open. | 16:30 local, configurable per school. | Deputy head | Decided (default) |
| OQ-009 | Should teachers enter their own lesson records, or the academic office? | Changes workload and adoption. | `lesson_entry_mode = both`. Use `academic_office` at the pilot if teachers do not have phones. | Chief academic | Open |
| OQ-010 | What are real device models and connection speeds at the pilot school? | The 3 s on 3G target is not testable without this. | Measure in week 1 of the pilot. Use a throttled profile until then. | Product owner | Open |
| OQ-011 | What are the academic calendar dates and the number of terms? | Reports and school-day rules depend on it. | Two terms. Dates entered by the school from the current circular. | School admin | Open |
| OQ-012 | Do we support primary or pre-primary schools? | Structure and subjects differ. | No. Secondary only, Form I to VI. | Product owner | Decided (default) |
| OQ-013 | Which SMS provider and sender ID, at what cost, and what does TCRA require? | SMS may be the only reliable alert channel. | SMS is optional and off by default in R2. Read TCRA rules first. | Product owner and lawyer | Open |
| OQ-014 | What is the price and who pays for hosting, SMS and support? | The source lists revenue ideas without numbers. Free tiers are for testing only. | Model costs in the operations docs. Quote prices only after checking provider pages. | Product owner | Open |
| OQ-015 | Will guardian phone numbers be stored for parent SMS? | Consent and minimisation. | Not in R1 or R2. Decide in R3 with legal review. | Lawyer | Open |
| OQ-016 | Which government forms, registers or systems must the school keep using? | Risk of duplicate entry or non-compliance. | Assume paper registers stay in the pilot. Provide export. Ask the district education office. | Head teacher | Open |
| OQ-017 | Can the Assistant Academic Master confirm a make-up alone? Must the teacher confirm in the system? (source questions) | Four-eyes control on compensation. | No alone. Teacher report first, then confirmation (BR-020). Chief may confirm without the report if the teacher has no account. | Chief academic | Decided (default) |
| OQ-018 | Are there Saturday classes, and is attendance taken more than once a day? | School-day calendar and attendance model. | Monday to Friday, once per day. | Deputy head | Open |
| OQ-019 | Do boarding schools need evening roll-call? | Extra attendance types. | Out of scope for R1 to R3. | Product owner | Decided (default) |
| OQ-020 | Which document file types and sizes are allowed for plans? | Storage cost and safety. | PDF, DOC, DOCX, JPG, PNG up to 10 MB. | Chief academic | Decided (default) |
| OQ-021 | Should head teacher be able to see unapproved attendance figures in an emergency? | Conflicts with "approved only". | No. Head can ask the reviewer or use the override approval (BR-030). | Head teacher | Decided (default) |
| OQ-022 | Is a 5-week or 20-week plan realistic for one developer including Android and offline? | The source plan does not include rework, legal work, training or testing on real devices. | See the roadmap: R1 web first, Android and offline in R2. | Product owner | Open |
