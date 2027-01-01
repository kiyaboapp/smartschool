# User flows

The main journeys, with the screen IDs of [screens/](screens/README.md). State names and reviewer levels are those of [state-machines.md](../02-requirements/state-machines.md) and [roles-and-permissions.md](../02-requirements/roles-and-permissions.md). Each flow says which requirements it serves. Diagrams are flowcharts, sequence diagrams or state views kept simple on purpose.

## 1. Sign in, first use and reset

Requirements: FR-AUT-001 to FR-AUT-006, FR-PRV-001.

```mermaid
flowchart TD
    A["Open app"] --> B["Sign in S-AUT-01"]
    B -->|"credentials ok"| C{"Temporary password or notice not accepted?"}
    B -->|"wrong or locked"| B2["Error with next step, delay after 5 failures"]
    B2 --> B
    B -->|"forgot"| R["Reset S-AUT-02"]
    R -->|"code by SMS or email"| R2["New password"]
    R -->|"no signal or no code"| R3["School office gives temporary password face to face"]
    R3 --> B
    R2 --> B
    C -->|"yes"| F["First sign-in S-AUT-03: choose password, accept privacy notice"]
    C -->|"no"| D{"Two-factor required for the role?"}
    F --> D
    D -->|"yes"| T["Two-factor S-AUT-04"]
    D -->|"no"| H["Role dashboard S-DSH"]
    T -->|"code ok"| H
    T -->|"lost device"| T2["Recovery code or school administrator help"]
    T2 --> T
```

## 2. Daily attendance: enter, submit, review

Requirements: FR-ATT-001 to FR-ATT-004, FR-ATT-008, FR-ATT-013, FR-SYN-001.

```mermaid
flowchart TD
    S["Class teacher opens Home S-DSH-10"] --> O["Opens S-ATT-01 for own stream"]
    O --> K{"School day and within backdate days?"}
    K -->|"no"| K2["Holiday or closed message"]
    K -->|"yes"| M["Marks only absentees. Live count shows derived totals"]
    M --> SB["Submit"]
    SB --> N{"Network?"}
    N -->|"no"| Q["Queued on phone, banner S-STA-01"]
    Q --> SY["Sent when network returns"]
    N -->|"yes"| SY
    SY --> C{"Server conflict?"}
    C -->|"yes"| CF["Conflict screen S-STA-02 or S-STA-03"]
    C -->|"no"| P["Status Pending review"]
    P --> RV["Reviewer opens S-REV-01 then S-REV-02"]
    RV -->|"approve"| AP["Approved: counts in reports and Head view"]
    RV -->|"return with reason"| RT["Returned: teacher edits and resubmits"]
    RT --> M
    AP -->|"correction needed"| RC["Request correction S-ATT-02, Revising, last approved figures stay"]
    RC --> RV
    P -.->|"no cut-off submission by 09:30"| D["Discipline sees Not entered on S-ATT-03"]
```

Sequence of a normal morning, with the eligible reviewer chosen by the system:

```mermaid
sequenceDiagram
    autonumber
    participant CT as Class teacher
    participant APP as App
    participant DB as Database
    participant SD as Senior Discipline
    CT->>APP: Mark 3 absentees and press Submit
    APP->>DB: submit attendance with request id
    DB-->>APP: Stored, status Pending review
    DB->>SD: Notification review needed (no names)
    SD->>APP: Open queue S-REV-01
    APP->>DB: Read submitted record
    SD->>APP: Approve
    APP->>DB: review attendance approve
    DB-->>APP: Approved, audit row written
    DB->>CT: Notification approved (badge only)
```

If the first reviewer does not act, the item becomes eligible for the next level by timeout, delegation, exclusion or vacancy (state-machines section 5). The screens show the reason ("Why you") and the decision is compare-and-set, so the second reviewer sees "Already reviewed" (BR-029).

## 3. Lesson record and review

Requirements: FR-LES-001 to FR-LES-008, FR-DOC-002, FR-RPT-001.

```mermaid
flowchart TD
    A["Period ends"] --> B{"Lesson record exists?"}
    B -->|"no"| NE["Status Not entered, shown on S-LES-01 and dashboards"]
    NE --> E["Evening report 16:30 S-RPT-03"]
    NE --> ENT["Teacher or academic office records S-LES-02"]
    E --> ENT
    B -->|"yes, draft or returned"| ENT
    ENT --> OUT{"Outcome"}
    OUT -->|"taught"| TP["Topic, subtopic, exercise block"]
    OUT -->|"not taught"| NR["Reason category and note"]
    TP --> SUB["Submit"]
    NR --> SUB
    SUB --> RV["Chief Academic reviews, fallback Deputy Head, S-REV-01"]
    RV -->|"approve, taught"| T["Taught"]
    RV -->|"approve, not taught"| FU["Not taught: follow-up case created (flow 4)"]
    RV -->|"return with reason"| RET["Returned to author"]
    RET --> ENT
```

The author is the subject teacher or the assistant academic master depending on `lesson_entry_mode` (FR-LES-007). The reviewer is never the author or the teacher concerned (BR-004), so a lesson that the Chief entered or taught goes to the Deputy Head.

## 4. Missed-lesson follow-up and compensation

Requirements: FR-FUP-001 to FR-FUP-010.

```mermaid
flowchart TD
    A["Lesson approved as Not taught"] --> R["Case Recorded by the system"]
    R --> EX["Explanation recorded: verbal or letter S-REV-04"]
    EX --> PR["Make-up promised: date and time in the future"]
    PR --> TA["Teacher acknowledges S-REV-05"]
    TA --> DUE{"Promised time passed with no report?"}
    DUE -->|"yes"| OV["Overdue: red alert on dashboards"]
    OV --> RS["Reschedule, history kept, Deputy Head approves after 2"]
    RS --> PR
    DUE -->|"no"| RP["Teacher reports make-up lesson S-REV-05"]
    RP --> CF{"Confirmer other than the teacher, report matches a record?"}
    CF -->|"yes"| CO["Compensated S-REV-06, badge on the original period"]
    CF -->|"no"| RJ["Report rejected, back to Promised"]
    RJ --> PR
    R --> WV["Waive: Chief with Deputy acknowledgement"]
    EX --> WV
    WV --> CL
    CO --> CL["Head comment and close S-REV-07"]
```

Nobody edits the original period: it stays Not taught (BR-023). A teacher without a working account is handled by the academic office with a reason, and the case is flagged (FR-FUP-004).

## 5. Evening report

Requirements: FR-RPT-001, FR-FUP-007, FR-NTF-001.

```mermaid
sequenceDiagram
    autonumber
    participant J as Scheduled job
    participant DB as Database
    participant N as Notifications
    participant DH as Deputy Head
    participant T as Teacher
    J->>DB: At the school time (default 16:30) build report with cut-off
    DB-->>J: Groups not entered, draft, returned, long pending, open not taught, overdue
    J->>N: Create notifications, no names in push text
    N->>DH: Evening report is ready
    N->>T: Own items only
    DH->>DB: Open S-RPT-03
    T->>DB: Open own lines, record missing lessons
```

## 6. Offline work and conflict

Requirements: FR-SYN-001 to FR-SYN-004. Offline is release R2.

```mermaid
flowchart TD
    A["Teacher works without network"] --> D["Local draft"]
    D --> SU["Submit: Queued"]
    SU --> NET{"Network back?"}
    NET -->|"no"| SU
    NET -->|"yes"| SEND["Sending with request id"]
    SEND --> RES{"Server result"}
    RES -->|"accepted or stored receipt"| OK["Accepted, Sent"]
    RES -->|"network error"| RW["Retry wait with back-off"]
    RW --> SEND
    RES -->|"validation or permission error"| RJ["Rejected S-STA-10, draft kept, no automatic retry"]
    RES -->|"conflict"| CF["Conflict S-STA-02 or S-STA-03"]
    CF -->|"discard"| DIS["Draft discarded"]
    CF -->|"request correction"| REV["Revision started on the server record"]
    CF -->|"roll changed: mark new students"| D
```

## 7. School creation and onboarding

Requirements: FR-SCH-001, FR-SCH-002, FR-USR-001, FR-ORG-001 to FR-ORG-007.

```mermaid
flowchart TD
    P["Platform administrator S-PLT-02: school and first administrator"] --> T["Temporary password handed over in person or by phone check"]
    T --> A["School administrator signs in, two-factor setup S-AUT-04"]
    A --> C["Setup checklist S-DSH-02"]
    C --> Y["Year and terms S-ADM-06"]
    Y --> L["Forms and streams S-ADM-07"]
    L --> S["Subjects and topics S-ADM-08, S-ADM-09"]
    S --> ST["Staff S-ADM-01 to S-ADM-03 and roles S-ADM-04"]
    ST --> HO["Holidays S-ADM-13, duty roster S-ADM-12"]
    HO --> TT["Timetable S-ADM-10"]
    TT --> SR["Student roll and import S-STU-01, S-STU-05"]
    SR --> GO["Go live: class teachers take attendance"]
```

## 8. Student import

Requirements: FR-STU-001 to FR-STU-003, FR-STU-006, FR-STU-014.

```mermaid
flowchart TD
    A["Choose CSV or spreadsheet file S-STU-05"] --> B["Map columns if needed"]
    B --> C["Preview: new, duplicate, possible duplicate, error rows"]
    C --> D{"Errors or duplicates?"}
    D -->|"yes"| E["Download error report, choose skip or stop, fix file"]
    E --> A
    D -->|"no, or accepted to skip bad rows"| F["Load valid rows: student, admission event, enrolment, guardian"]
    F --> G["Roll shows on S-STU-01"]
```

## 8a. Student status events and the at-risk list

Requirements: FR-STU-004, FR-STU-008, FR-STU-011, FR-STU-012, BR-040 to BR-046.

```mermaid
flowchart TD
    A["school_admin opens the profile S-STU-02"] --> B["Record an event S-STU-04: legal kinds only"]
    B --> C{"Leaving event?"}
    C -->|"yes"| D["Status changes, open enrolment ends on the event date, student leaves the at-risk list"]
    C -->|"promoted or repeated"| E["Add the enrolment for the next year"]
    C -->|"readmitted"| F["Status active, add an enrolment with reason readmission"]
    G["Class teacher marks attendance S-STU-06"] --> H["Reviewer approves"]
    H --> I["At-risk list S-STU-08 shows flags from approved marks"]
    I --> J["Teacher or master dismisses a flag with a reason S-STU-10"]
    J --> K["Flag returns when a later absence is approved"]
```

## 9. Term and year rollover

Requirements: FR-ORG-008, FR-STU-004 (events per student in S-STU-04, bulk wizard in S-ADM-16).

```mermaid
flowchart TD
    A["Year or term ends S-ADM-16"] --> B["Create new year and terms"]
    B --> C["Create streams for the new year"]
    C --> D["Set outcome per student: promote, repeat, transfer out, graduate"]
    D --> E["Review summary and copy of timetable as draft"]
    E --> F{"Apply?"}
    F -->|"no"| G["Draft kept"]
    F -->|"yes"| H["Close old enrolments, open new ones, history kept"]
    H --> I["Chief Academic checks the draft timetable S-ADM-10"]
```

## 10. Report: choose, preview, PDF, merge

Requirements: FR-RPT-002 to FR-RPT-008.

```mermaid
sequenceDiagram
    autonumber
    participant U as User
    participant APP as App
    participant DB as Database
    U->>APP: Choose report, range and filters S-RPT-01
    APP->>DB: Report function with filters
    DB-->>APP: Rows and header with cut-off and status counts
    APP-->>U: Preview S-RPT-02
    U->>APP: Press PDF
    APP->>APP: Load PDF library and font on demand
    APP-->>U: PDF with header, footer and watermark if names are listed
    U->>APP: Add to merge list
    APP->>DB: Merge request with up to 20 PDFs (release R2)
    DB-->>APP: One merged PDF
```

## 11. Document upload and review

Requirements: FR-DOC-001 to FR-DOC-004.

```mermaid
flowchart TD
    A["Teacher or academic office opens S-LES-05"] --> B["Metadata and file, or paper only by Chief"]
    B --> C{"Network?"}
    C -->|"no"| D["Metadata saved, file waits"]
    D --> C
    C -->|"yes"| E["Upload with type and size check"]
    E --> F["Submit"]
    F --> G["Chief Academic reviews, fallback Deputy Head"]
    G -->|"approve"| H["Approved, compliance view updates S-LES-06"]
    G -->|"return with reason"| I["Returned, author fixes"]
    I --> F
    H -->|"new version"| J["Old version Superseded, kept"]
```

## 12. Delegation: reviewer away

Requirements: FR-USR-006, FR-ATT-004, BR-028, BR-031.

```mermaid
flowchart TD
    A["Reviewer knows of absence"] --> B["Records unavailability S-ADM-05"]
    U["Deputy or Head learns of absence"] --> V["Declares reviewer unavailable for a date S-ADM-05"]
    B --> C["Items go to the delegate or next level at once"]
    V --> C
    C --> D["Queue of the next level shows Why you: delegation"]
    E["No notice given"] --> F["Timeout: next level after the time limit"]
    F --> D
    D --> G["Decision with level and basis stored, listed in the audit log"]
```

Staff attendance is never read to decide who reviews (BR-028, FR-STF-005).
