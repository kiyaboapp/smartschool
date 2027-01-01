# UX

Mockups and flows for every screen of SmartSchool, in Markdown. The wireframes are ASCII in fenced `text` blocks, so they are reviewed in the same pull request as the requirements and need no design tool. They are design input for the build, not pixel designs.

Language: prose is English. Screen titles carry the Kiswahili name in brackets, and the key screens have full Kiswahili wireframes. Kiswahili copy is a proposal until teachers review it ([i18n-and-copy.md](i18n-and-copy.md), [OQ-031](../01-vision-and-scope/open-questions.md)).

## 1. Files

| File | Content |
|------|---------|
| [information-architecture.md](information-architecture.md) | Five areas, navigation rules, navigation per role, screen map, coverage of the source screen list and what the review added |
| [user-flows.md](user-flows.md) | Twelve Mermaid flows: sign-in and reset, attendance, lessons, follow-up, evening report, offline conflict, onboarding, import, rollover, reports, documents, delegation |
| [design-tokens-and-components.md](design-tokens-and-components.md) | Colour tokens with computed contrast ratios, status vocabulary, type scale, spacing, 48 dp touch targets, components |
| [accessibility-and-low-end-devices.md](accessibility-and-low-end-devices.md) | WCAG 2.2 AA mapping, screen reader behaviour, 2 GB RAM and 400 kbit/s budgets, data saver, sunlight and print |
| [i18n-and-copy.md](i18n-and-copy.md) | Copy rules, date and number formats, Kiswahili terms, role and reason labels, English and Kiswahili key table |
| [screen-role-matrix.md](screen-role-matrix.md) | Every screen against the 12 roles, generated from the wireframes |
| [screens/README.md](screens/README.md) | How to read a screen, Kiswahili variants, index of every screen |
| [screens/](screens/README.md) | 13 files with the wireframes |

## 2. Principles

Each principle is tied to a requirement so that it can be tested.

| # | Principle | Requirement |
|---|-----------|-------------|
| 1 | **Fewest taps for the daily task.** The default status is present, so attendance for a stream with three absentees takes three taps and Submit. A timed test targets 2 minutes for attendance and 1 minute for a lesson record | FR-ATT-001, NFR-USE-003 |
| 2 | **Totals are derived, never typed.** The screen shows the live count so that names and counts cannot disagree | FR-ATT-002, BR-006 |
| 3 | **Gaps are not facts.** Not entered, Not taught, Pending and Compensated have different words, symbols and columns and are never merged | BR-014, ADR-0004 |
| 4 | **A reviewer decides, nothing more.** Review screens have no edit control for figures. A return needs a reason | BR-005 |
| 5 | **Say why you see it.** The approval queue shows why an item is yours (normal, delegation, timeout, exclusion, vacant). Nobody is left to guess after a fallback | ADR-0003 |
| 6 | **Offline is normal.** A calm banner, a visible count of unsent items, nothing lost, the server wins on conflict and the human decides | FR-SYN-001, FR-SYN-003 |
| 7 | **Need to know.** Student names appear only for the roles that need them. Guardian name and phone appear only to the roles in [roles-and-permissions.md section 7](../02-requirements/roles-and-permissions.md#7-student-data-by-role-and-field). No screen has a field for illness | BR-012, FR-PRV-002, FR-STU-005, FR-STU-007 |
| 8 | **One phone, one hand, bright sun.** 360 dp width, 48 dp targets, contrast of 4.5 or more measured, high contrast mode, no hover-only controls | NFR-PER-005, NFR-USE-004 |
| 9 | **Light on data.** No web fonts, no images, no polling, a data saver switch, lazy PDF library | NFR-PER-001, NFR-PER-002 |
| 10 | **Both languages everywhere.** Every string and every enumerated value has English and Kiswahili | NFR-USE-001 |
| 11 | **Errors say what to do next.** No codes or stack traces on screen, a reference number instead | NFR-USE-006 |
| 12 | **The database is the control.** The UI hides what a role cannot do, and the permission-denied screen exists because the UI can be bypassed | NFR-SEC-002 |

## 3. Counts

| Item | Count |
|------|-------|
| Screens (each with a wireframe) | 108 |
| Screen files | 13 |
| Dashboards (one per canonical role) | 12 |
| Report screens | 14: the picker, the preview and 12 layouts, one for each report of the catalogue in [reports-and-pdf.md](../03-architecture/reports-and-pdf.md) |
| Screens with English and Kiswahili wireframes | 23 (four required: sign in, attendance form, approval queue, missed-lesson follow-up, plus seven further and the eleven student screens S-STU-01 to S-STU-11) |
| Mermaid diagrams | 13 in user-flows.md (12 flows) and 1 screen map in information-architecture.md |

The counts are checked by script when the documents are built (see section 6).

## 4. Decisions made in the mockups

These decisions are not in the requirements yet, or fill a gap. They are marked on the screens.

| Decision | Screen | Status |
|----------|--------|--------|
| Touch target 48 dp, stricter than NFR-USE-004 (44 px) | All | Proposed. Compatible with the requirement |
| Attendance status uses a 4-cell segmented control in one row at 360 dp (width arithmetic in design tokens section 3) | S-ATT-01 | Decided |
| The attendance submit confirms once when nobody is absent ("All 42 present?") | S-ATT-01 | Proposed, a guard against a mis-tap |
| The approval queue shows only items eligible now, with the reason | S-REV-01 | Decided by ADR-0003 |
| The Head sees counts of pending and returned items and figures of approved items only | S-DSH-03, S-ATT-03 | Decided (FR-ATT-009) |
| Class teacher may edit enrolments of the stream and cannot add students or record status events | S-ADM-14, S-STU-04 | Draft default, OQ-029 |
| Second confirmation by the Head for school deletion. Support access: 7 day maximum, named tables only, confirmed by the Head or the Deputy | S-SET-07, S-SET-08 | Decided (default), OQ-030 |
| Per-school times and limits (cut-off 09:30, evening report 16:30, SMS cap, textbook target) | S-SET-05 | Open, OQ-032, not columns of the draft schema yet |
| Sign-in route budget of 250 KB | Accessibility doc | Open, OQ-033 |
| Dark theme not included | Tokens | Decided for R1 to R3 |
| Textbook module hidden until a school enables it | S-BOK-* | Decided (R3) |

## 5. Gaps found while writing the screens

| Gap | Effect | Where recorded |
|-----|--------|----------------|
| No textbook tables in the draft schema | S-BOK-01 to S-BOK-03 fields are design input for a later migration | [screens/textbooks.md](screens/textbooks.md) |
| `school_settings` lacks four operating settings | S-SET-05 shows them as planned | OQ-032 |
| NFR-PER-001 and NFR-PER-002 do not agree at 400 kbit/s | A 500 KB route takes 10.2 s, the sign-in budget is 8 s. Fixed by splitting the budget per route | OQ-033 (Decided), NFR-PER-002 |
| The schema lets `class_teacher` read the stream roll and create or change its enrolments, and leaves creating students and recording status events to `school_admin` | S-ADM-14 and S-STU-03 follow the schema. The roles matrix now says the same | OQ-029 |
| No reason for the Head to see unapproved figures in an emergency | Screens follow FR-ATT-009 | OQ-021 |
| The structured in-app lesson plan is release R3 | S-LES-05 is upload only | FR-DOC-006 |
| The permission matrix in [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) section 4 is narrower than the text of the same file in four places: staff attendance has no S for the discipline masters, teaching documents have no A for `deputy_head`, lesson records and documents have no override (X) for `head_teacher`, and `chief_academic` has no C or S on lesson records although the decisions table says the Chief may enter | The screens follow section 6 and the decisions table (S-ATT-05, S-ATT-06, S-LES-02, S-LES-04, S-REV-01) | To be fixed in the matrix by the requirements owner |

## 6. How the documents were checked

| Check | Result |
|-------|--------|
| Every `FR-`, `NFR-`, `BR-`, `AT-` and `OQ-` ID cited in the screens exists in its source file | A script compared each ID with [functional.md](../02-requirements/functional.md), [non-functional.md](../02-requirements/non-functional.md), [business-rules.md](../02-requirements/business-rules.md), [acceptance-criteria.md](../02-requirements/acceptance-criteria.md) and [open-questions.md](../01-vision-and-scope/open-questions.md). All found |
| Every screen has a Release, Roles and FR line, a wireframe, Fields and Actions | Script, 108 of 108 |
| Role codes in every wireframe are the 12 codes of [roles-and-permissions.md](../02-requirements/roles-and-permissions.md), and only the five review roles hold the letter A | Script |
| Rights on each screen compared with the permission matrix (section 4) for the screens that map to one matrix row | Script, 303 role entries checked, 14 deviations. 4 were removed (an update right on follow-up reports and the review letter A on confirm screens), 10 remain. Two are reads implied by other rights, eight follow section 6 or the decisions table, see section 5 |
| The matrix is generated from the wireframes | [screen-role-matrix.md](screen-role-matrix.md) |
| Boxes in wireframes have equal line widths | Script |
| Contrast ratios | Computed with the WCAG formula, table in the tokens file |
| Mermaid blocks parse | Mermaid parser in Node, 0 failures |
| Relative links and anchors | Link checker, 0 broken |
| Em dashes | None in the new files |

The scripts live outside the repository and are not committed. They are small (regular expressions over the Markdown), and the development process section can adopt equivalent checks in CI.

## 7. What is not covered

- Visual design beyond tokens (logo, illustration). None is needed for the pilot.
- Usability testing. The timed test (NFR-USE-003) and the TalkBack walk-through are planned for the pilot.
- Parent or student screens. No such role exists in R1 to R3 (FR-STU-005, OQ-015).
- Exams, fees and school property screens of the source's "later work". They belong to the roadmap.
