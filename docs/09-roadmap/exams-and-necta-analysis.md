# Exams and NECTA-style analysis (R3 candidate 3)

**Requirements today:** none. Exam marking, grades and NECTA analysis are a **non-goal** for R1 and R2 ([goals-and-non-goals.md](../01-vision-and-scope/goals-and-non-goals.md): "valuable, but a different domain, candidate for a later phase after the R3 decision"). The source SRS v7.0 addendum named "exams and NECTA analysis" without any detail.

This page turns that line into a design sketch so that a decision can be made with the pilot school. It does **not** add requirements.

## 1. What problem it would solve

Schools keep marks on paper or in spreadsheets and compute totals, positions and division counts by hand. The academic office then compares subjects and classes. A module could store marks, apply a grading scheme, rank students and show subject and class analysis, including a view that mimics how national results are summarised.

## 2. Facts about NECTA, with confidence

| Fact | Source | Confidence |
|------|--------|------------|
| NECTA is the national assessment body for school examinations in Tanzania. | [necta.go.tz](https://www.necta.go.tz/), retrieved 2027-01-01 | High |
| National exams include the Form Two National Assessment (FTNA), the Certificate of Secondary Education Examination (CSEE, Form 4) and the Advanced Certificate of Secondary Education Examination (ACSEE, Form 6). | [tanzania-context.md](../01-vision-and-scope/tanzania-context.md) section 1, from Wikipedia, retrieved 2027-01-01 | Medium |
| **Grade letters, points per grade, how a division is computed (how many subjects count, the point limits for each division), and the pass mark.** | Not read. The NECTA pages reachable by the fetch tool gave no grading rules, and the Wikipedia pages returned no content for this topic. | **Not verified. Low.** Do not hard-code any value. Obtain the current NECTA examination regulations and grading tables before build |
| Candidates for national exams are registered by the school with NECTA through NECTA's own process. | General knowledge, not verified | Low. SmartSchool does **not** replace it (non-goal) |

Because the grading rules are not verified and may change, the design treats them as **data** (a configurable scheme per school and exam type), never as code.

## 3. Dependencies

| Needs | Status |
|-------|--------|
| Students, enrolment, streams, subjects per form | Exists (draft schema) |
| Student-to-subject enrolment for optional and combination subjects | **Missing.** Same gap as in [textbooks.md](textbooks.md) section 2.3 (OQ-034). Marks analysis is wrong without it |
| Terms and academic years | Exists |
| Role model for marks entry and review | **New.** `subject_teacher` enters marks for own subject and stream. Review by `chief_academic`. Follows the no-self-review principle (BR-004) and the fallback chain (ADR-0003), so it reuses the review chain tables |
| Grading scheme and division rules, verified | **Not available.** OQ-037 |
| Privacy | Exam marks are personal data of children. Positions and rankings can harm. See section 6 |
| Offline entry | Marks entry is a bulk typing task, which suits the offline draft model of R2 ([ADR-0009](../decisions/0009-offline-sync.md)) |

## 4. Design sketch

### 4.1 Concepts

| Concept | Meaning |
|---------|---------|
| Exam | A named assessment event in a term for a form: "Mid-term 1, Form II, Term 1 2028". Has a type: class test, mid-term, terminal, annual, mock, national (imported) |
| Assessment | One subject in one exam for one stream. The unit of entry and review |
| Mark | A student's score for an assessment, a number from 0 to the maximum, or a status: absent, not done, exempt. **Absent is not zero** (same idea as "not entered is not not taught", [ADR-0004](../decisions/0004-not-entered-semantics.md)) |
| Grading scheme | A per-school table of ranges to grade letters and points, with a version and a source note, so that a change does not rewrite history |
| Division rule | A rule object: number of subjects counted, how to select them, point limits per division. Versioned, configurable, **empty by default** until verified (OQ-037) |

### 4.2 ER sketch

Names are proposals, not part of the validated draft schema.

```mermaid
erDiagram
  schools ||--o{ exams : owns
  terms ||--o{ exams : "held in"
  levels ||--o{ exams : "for form"
  exams ||--o{ assessments : contains
  subjects ||--o{ assessments : "is for"
  streams ||--o{ assessments : "is for"
  assessments ||--o{ exam_marks : has
  students ||--o{ exam_marks : "scores"
  grading_schemes ||--o{ grading_bands : has
  exams }o--|| grading_schemes : uses
  assessments ||--o{ review_chains : "is reviewed by"

  exams {
    uuid id PK
    uuid school_id FK
    uuid term_id FK
    uuid level_id FK
    text name
    text exam_type
    uuid grading_scheme_id FK
    text status
  }
  assessments {
    uuid id PK
    uuid school_id FK
    uuid exam_id FK
    uuid subject_id FK
    uuid stream_id FK
    numeric max_mark
    uuid teacher_membership_id FK
    text status
  }
  exam_marks {
    uuid id PK
    uuid school_id FK
    uuid assessment_id FK
    uuid student_id FK
    numeric score
    text mark_status
  }
  grading_schemes {
    uuid id PK
    uuid school_id FK
    text name
    int version
    text source_note
  }
  grading_bands {
    uuid id PK
    uuid scheme_id FK
    numeric min_score
    numeric max_score
    text grade
    int points
  }
  review_chains {
    uuid id PK
    text record_type
  }
```

Rules: a mark is unique per (assessment, student). A student must be enrolled in the stream on the exam date (same composite-key pattern as attendance marks). An assessment moves through **Draft, Submitted, Approved, Returned** like other records ([state-machines.md](../02-requirements/state-machines.md)), and only **Approved** assessments enter analysis. A correction to an approved assessment is a revision, not an edit (BR-005 principle).

### 4.3 Analysis outputs

| Output | Computation | Audience |
|--------|-------------|----------|
| Subject summary | Mean, median, highest, lowest, pass rate (share at or above the school's pass threshold), grade distribution | `chief_academic`, `head_teacher`, the subject teacher for own subjects |
| Class or stream summary | Mean per subject, number of students per division (when a verified division rule is loaded), top and bottom students | Same, and the class teacher for own stream |
| Student report | Marks, grade and points per subject, total, average, position in stream and form (tie rule: equal totals share a position and the next position is skipped) | Class teacher, academic office. Printed for the guardian by the school |
| Trend | Same subject across exams and terms for a form | `chief_academic`, `head_teacher` |
| NECTA-style view | Division counts and subject grade distribution in the layout of the national summary, only when a verified division rule is loaded | Leadership |
| Teacher comparison | Mean by subject and teacher | **Not built by default.** See section 6 |

Percentages are computed in the database as exact integers or `numeric` and rounded at display (one decimal), following the report principle of [ADR-0012](../decisions/0012-reports-and-pdf.md).

### 4.4 Screens

No wireframes exist yet. The screens to draw before build: exam setup, marks entry grid (student rows, one subject column, offline capable), review queue entry (reuses the existing queue), subject and class analysis, student report card layout (print), grading scheme setup. The reference sizes are the existing wireframes in [05-ux](../05-ux/README.md), which use the same 360 dp grid and 48 dp touch targets.

## 5. Estimate and gate

| Item | Detail |
|------|--------|
| Estimate (judgment, not measured) | Tables and RLS 6 to 8 days, entry grid and review 10 to 14, analysis functions 8 to 12, report card and analysis screens 8 to 12, tests 6 to 8. **About 38 to 54 build days**, expected 46. This is larger than any other R3 candidate and close to R1 work package WP-06 doubled |
| Gate to start | Gate 2 passed. Verified NECTA grading rules in writing (OQ-037). A student-subject enrolment table (OQ-034). Written request from at least three schools. Decision on teacher comparison (section 6) |
| Acceptance tests to add | Absent is not zero. Unapproved marks excluded. Tie positions. Division computed from the loaded rule only. Tenant isolation. A `subject_teacher` cannot read another teacher's marks |

## 6. Risks

| Risk | Control |
|------|---------|
| Grading rules are wrong or change | Scheme is data, versioned, with a source note. Nothing is hard-coded. A report prints the scheme version |
| Rankings harm children (public lists, comparison pressure) | Position is shown to the class teacher and academic office, not published in the app to students or guardians. Exports carry the watermark (FR-PRV-004) |
| Teacher comparison is used punitively | Off by default. If enabled, `chief_academic` and `head_teacher` only, with the mean and the number of students shown together, never a ranking of people. Decide with the pilot school (OQ-037) |
| Marks entry errors | Review step, visible maximum, warnings for outliers, a revision history |
| Duplicating work with government or NECTA systems | The module does not register candidates or submit results, so no duplicate entry is created for those. Confirm with the district education office (OQ-016) |
| Scope creep into a full school information system | Gate list in [README](README.md) section 3, one module per release |
