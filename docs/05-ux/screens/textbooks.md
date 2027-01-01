# Screens: textbook module

Release R3 (v7 addendum, FR-BOK-001, FR-BOK-002). The draft schema in [04-data](../../04-data/README.md) has **no textbook tables yet**. The fields below are the design input for the later migration. The module is off until a school enables it, and the navigation entry is hidden when it is off.

Rules:

- `storekeeper` enters and edits stock. Leadership and the academic office read it (matrix: "Textbook stock and ratios").
- **Usable books** = quantity in good condition. Damaged or lost are counted apart and never silently deleted (a change creates a history row).
- **Required books** = ceil(enrolled students / target students per book). **Shortfall** = max(0, required minus usable) (BR-036). The target is a school setting, default 1. A configured "1:4" means 4 students per book. The source said "shortfall = ceil(students / target) minus books" with a floor of zero left unstated. Here negative shortfall is shown as surplus, not as a negative shortfall.
- Enrolled students come from enrolments for the form in the current year, not from a typed number (ADR-0010).

## S-BOK-01 Stock list (Vitabu vilivyopo)

**Release:** R3.  
**Roles:** `storekeeper` CRUD; `head_teacher` R; `deputy_head` R; `school_admin` R; `chief_academic` R; `assistant_academic` R  
**FR:** FR-BOK-001

```text
+-----------------------------------------------------------+
|  Textbook stock                           [+ Add stock]   |
+-----------------------------------------------------------+
|  Subject [All v]  Form [All v]  Search [ title or author ]|
+-----------------------------------------------------------+
|  Title                    Author     Subj.   Form Good Bad|
|  Physics for Secondary 2  A. Mwakyusa Physics  II   24   3|
|  Basic Mathematics 1      J. Komba   Maths     I    32   1|
|  Chemistry Form 3         R. Massawe Chemistry III  29   2|
|  Biology Form 2           H. Urassa  Biology   II   42   0|
+-----------------------------------------------------------+
|  Total titles 48   Good 1,204   Damaged or lost 37        |
+-----------------------------------------------------------+
```

The titles are invented examples. **Fields:** title, author, subject, form, quantity in good condition, quantity damaged or lost. **Actions:** open a row, add stock, filter. **Validations:** none (read).

## S-BOK-02 Add or edit stock (Ongeza au hariri vitabu)

**Release:** R3.  
**Roles:** `storekeeper` CRU  
**FR:** FR-BOK-001, FR-AUD-001

```text
+----------------------------------------+
| < Stock          Add stock             |
+----------------------------------------+
| Title *     [ Physics for Secondary 2 ]|
| Author      [ A. Mwakyusa             ]|
| Subject *   [ Physics              v ] |
| Form *      [ Form II              v ] |
| Good condition *   [ 24 ]              |
| Damaged or lost    [ 3  ]              |
| Reason for change (when editing)       |
|             [ 2 lost by students    ]  |
|                                        |
| [ CANCEL ]                  [ SAVE ]   |
+----------------------------------------+
```

**Fields:** title, author, subject (from S-ADM-08), form, good quantity, damaged or lost quantity, reason for a change. **Validations:** title, subject and form required, quantities are whole numbers from 0 to 5000, a change to a quantity needs a reason category or note, the same title, subject and form cannot be entered twice (the screen offers to edit the existing row). **Actions:** save, cancel. No delete (quantity goes to 0).

## S-BOK-03 Ratio and shortfall by subject and form (Uwiano na upungufu)

**Release:** R3.  
**Roles:** `storekeeper` R; `head_teacher` R; `deputy_head` R; `school_admin` R; `chief_academic` R; `assistant_academic` R  
**FR:** FR-BOK-002, FR-RPT-002

```text
+----------------------------------------+
| Ratio         Target 1 book : 1 student|
|               (change in settings)     |
+----------------------------------------+
| Physics, Form II                       |
|  Students 42   Usable 24   Required 42 |
|  SHORTFALL 18 books (!)                |
|  Ratio 1.75 students per book          |
+----------------------------------------+
| Biology, Form II                       |
|  Students 42   Usable 42   Required 42 |
|  Shortfall 0 [ok]                      |
+----------------------------------------+
| Chemistry, Form III                    |
|  Students 38   Usable 29   Required 38 |
|  SHORTFALL 9 books (!)                 |
+----------------------------------------+
| [ PRINT REPORT ]                       |
+----------------------------------------+
```

**Fields:** subject, form, enrolled students (derived), usable, required, shortfall, ratio (students divided by usable books). **Validations:** none. A form with no students or no titles shows "No data" rather than a ratio. **Actions:** open the report layout ([S-RPT-14](reports.md#s-rpt-14-layout-textbook-ratio-uwiano-wa-vitabu)), change the target in [S-SET-05](audit-and-settings.md#s-set-05-school-settings-mipangilio-ya-shule) (`school_admin` only).
