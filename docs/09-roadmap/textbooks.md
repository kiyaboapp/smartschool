# Textbooks (R3 candidate 1)

**Requirements:** FR-BOK-001, FR-BOK-002, business rule BR-036. **Screens:** [S-BOK-01 to S-BOK-03](../05-ux/screens/textbooks.md) and the report layout [S-RPT-14](../05-ux/screens/reports.md#s-rpt-14-layout-textbook-ratio-uwiano-wa-vitabu), both already drawn in [05-ux](../05-ux/README.md). **Role:** `storekeeper` (Mtunza Stoo) enters stock, leadership and the academic office read it ([roles-and-permissions.md](../02-requirements/roles-and-permissions.md) matrix row "Textbook stock and ratios").

Source: the SRS v7.0 addendum asked for textbook stock and a ratio. Its formula "shortfall = ceil(students / target) minus books" left three things open: what the target means (books per student or students per book), which students count, and what happens when the result is negative ([SR-055 in the source review](../00-source-review.md)). This page fixes them.

## 1. Dependencies

| Needs | Status |
|-------|--------|
| Enrolments per form for the current year (ADR-0010) | Exists in the draft schema (`enrolments`, `streams`, `levels`) |
| Subjects per school (`subjects`) | Exists |
| `storekeeper` role | Exists in the role model ([ADR-0002](../decisions/0002-canonical-role-model.md)) and in the schema enum |
| Tables for titles, stock and stock history | **Do not exist.** Sketch in section 4 |
| `school_settings` column for the target | Not yet (OQ-032 adds it with the other settings) |
| Legal review | Not needed for the data itself. Textbook counts are not personal data. Normal audit and tenant rules apply |

No new personal data is collected, so this module is the recommended first R3 item ([README](README.md) section 2).

## 2. The shortfall formula

### 2.1 Inputs

| Symbol | Meaning | Where it comes from | Type |
|--------|---------|---------------------|------|
| `N` | Number of students that need a book of this subject in this form | Count of current enrolments in the form for the subject (section 2.3) | Whole number, 0 or more |
| `T` | **Target students per book.** 1 means one book for each student. 4 means one book for every four students. | School setting `textbook_students_per_book`, default 1 | Whole number, 1 to 10 |
| `G` | **Usable books.** Copies in good condition, summed over all titles of the subject and form (section 2.4) | `quantity_good` in the stock table | Whole number, 0 or more |

`T` is always "students per book". The ratio is never entered as "books per student", and a screen that shows "1:4" means `T = 4`. This removes the ambiguity in the source, where "1:4" could be read either way (BR-036).

### 2.2 Formulas

```text
required  = ceil(N / T)          (integer division rounded up)
shortfall = max(0, required - G)
surplus   = max(0, G - required)
ratio     = N / G                (students per usable book, one decimal place; "no data" when G = 0)
```

Rounding is **upward** for `required` because a book cannot be shared as a fraction, and a remainder of students still needs one more book. Integer arithmetic in the database is used (`(N + T - 1) / T` with integer division), so no floating-point rounding can occur. `shortfall` never goes below 0. A negative result is shown as a surplus, never as a negative shortfall.

### 2.3 Which students count

`N` is computed, never typed. It is the number of students with an **active enrolment on the report date** in a stream of the form, who take the subject.

- **Core subjects (Form I to IV).** All enrolled students of the form take them, so `N` is the enrolment count of the form.
- **Optional and combination subjects (Form III to VI, for example Advanced Level combinations).** Not all students take the subject. The draft schema has **no student-subject table**. Until one exists, the report counts the whole form and labels the row "all students of the form". The school can enter an override value for `N` per subject and form, stored with a reason and shown on the report. The permanent fix (a student-subject enrolment) is OQ-034. Whether the school's own curriculum places subjects as core or optional in the Tanzanian secondary curriculum is **not verified here** (no source read), so the flag is a school setting.
- **Streams.** Books are usually shared across the streams of a form, so `N` is summed over the streams. A per-stream view is a filter, not a different formula.
- **Withdrawn and transferred students** are not counted, because enrolment history marks them inactive (FR-STU-004).

### 2.4 What counts as usable

`G` is the quantity in **good condition** only. Damaged or lost copies are kept in a separate count and are **never** part of `G`. FR-BOK-001 stores the two numbers apart, so nothing is subtracted twice. (An earlier wording in BR-036, "quantity minus damaged or lost", was changed in the consistency pass to say the same thing.) Titles for the same subject and form are added together, even if they are different books, unless the school marks a title as "not for class use". That flag is not in the first version (OQ-034).

### 2.5 Worked examples

| Case | `N` | `T` | `G` | required | shortfall | surplus | ratio |
|------|----:|----:|----:|---------:|----------:|--------:|-------|
| One book per student, some missing | 42 | 1 | 24 | 42 | 18 | 0 | 1.8 |
| Enough books | 42 | 1 | 42 | 42 | 0 | 0 | 1.0 |
| More books than needed | 42 | 1 | 50 | 42 | 0 | 8 | 0.8 |
| One book per two students, odd count | 41 | 2 | 20 | 21 | 1 | 0 | 2.1 |
| One book per four students | 42 | 4 | 10 | 11 | 1 | 0 | 4.2 |
| No students yet | 0 | 1 | 5 | 0 | 0 | 5 | no data |
| No books yet | 38 | 1 | 0 | 38 | 38 | 0 | no data |

The fifth row shows the rounding rule: 42 divided by 4 is 10.5, rounded up to 11 required, so 10 usable books leave a shortfall of 1. The wireframe S-BOK-03 shows the first row as "Ratio 1.75" because it prints two decimals. The report layout and the table above use one decimal place. **Decision:** one decimal place everywhere, and the wireframes follow at the next UX update (recorded as a note, no requirement changes).

AT-081 ([acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md)) covers the first case (90 students, 70 usable, 5 damaged, target changed to 3). The R3 build adds one unit test for every row above.

## 3. Roles and rules

| Rule | Detail |
|------|--------|
| Who enters stock | `storekeeper` only (C, R, U). Nobody deletes. A quantity goes to 0 |
| Who reads | `head_teacher`, `deputy_head`, `school_admin`, `chief_academic`, `assistant_academic` read stock and ratios. `storekeeper` reads too |
| Who sets the target | `school_admin` (settings screen S-SET-05) |
| History | Every change to a quantity writes a history row with the old and new values, the person, the time and a reason (FR-AUD-001, ADR-0015) |
| Module switch | Off until a school enables it. The navigation entry is hidden when off |
| Tenant | Every table has `school_id`, a composite key and the standard four restrictive policies ([authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md)) |

## 4. ER sketch

A design input for the later migration. Names are proposals, not part of the validated draft schema.

```mermaid
erDiagram
  schools ||--o{ textbook_titles : owns
  subjects ||--o{ textbook_titles : "is taught with"
  levels ||--o{ textbook_titles : "is used in"
  textbook_titles ||--|| textbook_stock : "has current"
  textbook_titles ||--o{ textbook_stock_events : "has history"
  memberships ||--o{ textbook_stock_events : "recorded by"
  schools ||--o{ textbook_need_overrides : owns
  subjects ||--o{ textbook_need_overrides : "for subject"
  levels ||--o{ textbook_need_overrides : "for form"
  schools ||--|| school_settings : has

  textbook_titles {
    uuid id PK
    uuid school_id FK
    text title
    text author
    uuid subject_id FK
    uuid level_id FK
    boolean class_use
    timestamptz removed_at
  }
  textbook_stock {
    uuid title_id PK
    uuid school_id FK
    int quantity_good
    int quantity_damaged_or_lost
    timestamptz updated_at
  }
  textbook_stock_events {
    uuid id PK
    uuid school_id FK
    uuid title_id FK
    int good_before
    int good_after
    int lost_before
    int lost_after
    text reason_category
    text note
    uuid recorded_by FK
    timestamptz recorded_at
  }
  textbook_need_overrides {
    uuid id PK
    uuid school_id FK
    uuid subject_id FK
    uuid level_id FK
    int students_needing_book
    text reason
    uuid academic_year_id FK
  }
  school_settings {
    uuid school_id PK
    int textbook_students_per_book
    boolean textbook_module_enabled
  }
```

Constraints to write into the migration: quantities are whole numbers from 0 to 5000 (S-BOK-02); `textbook_students_per_book` between 1 and 10; unique (`school_id`, `title`, `subject_id`, `level_id`) among active titles; a quantity change and its event row are written in one function so that the history cannot be skipped.

**Computation.** A database view or function `textbook_shortfall(school, year, as_of_date)` returns one row per subject and form with `N`, `T`, `G`, `required`, `shortfall`, `surplus` and `ratio`, computed with the integer formula above. Enrolment counts come from `enrolments` for the date, so past reports can be reproduced ([ADR-0012](../decisions/0012-reports-and-pdf.md): figures are computed in the database). The view runs with `security_invoker` like the other views.

## 5. Screens

| Screen | Purpose | Reference |
|--------|---------|-----------|
| S-BOK-01 | Stock list with filters | [textbooks.md](../05-ux/screens/textbooks.md) |
| S-BOK-02 | Add or edit stock with a reason for any change | same |
| S-BOK-03 | Ratio and shortfall by subject and form | same |
| S-RPT-14 | Printable layout of the ratio report | [reports.md](../05-ux/screens/reports.md#s-rpt-14-layout-textbook-ratio-uwiano-wa-vitabu) |
| S-SET-05 | Target setting | [audit-and-settings.md](../05-ux/screens/audit-and-settings.md#s-set-05-school-settings-mipangilio-ya-shule) |

Two small changes to the screens follow from this page: S-BOK-03 shows a surplus line when `G` exceeds `required`, and it flags rows where `N` is an override or "all students of the form".

## 6. Tests and estimate

| Item | Detail |
|------|--------|
| Tests | AT-081 plus one unit test per row of the table in section 2.5 (including the zero cases and the rounding), tenant isolation on the new tables (standard suite), role tests: only `storekeeper` writes, a `subject_teacher` reads nothing |
| Estimate (planning, not measured) | Tables and functions 2 to 3 days, three screens and the report layout 4 to 6 days, tests 2 days. **About 8 to 11 build days**, expected 9. Effort for R3 is not part of [estimates.md](../06-delivery/estimates.md), so this figure is a judgment on the same basis |
| Risks | Students of optional subjects are overcounted (OQ-034). Stock counts are entered late, so the report is stale (show "last updated" per row) |

## 7. Open items and confidence

| Item | Status |
|------|--------|
| Student basis for optional subjects | OQ-034, recommended default: whole form plus override in the first version |
| Whether the Ministry or district education office prescribes a target ratio | **Not verified.** The default of 1 is the source's, and the school changes it. Confidence Low that any official ratio exists. Ask the district education office (OQ-016) |
| Book lending to individual students | Out of scope. The module counts stock, not loans |
