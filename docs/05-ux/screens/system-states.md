# Screens: offline, sync, conflict and system states

These screens belong to no single role. Every signed-in person can reach them, so the roles line lists all school roles. Rules come from [offline-first-and-sync.md](../../03-architecture/offline-first-and-sync.md) and [ADR-0009](../../decisions/0009-offline-sync.md). Offline drafts are release R2. In R1 the offline banner exists and tells the user that a network is needed.

Principles:

1. **Offline is normal, not an error.** Many teachers work offline all morning. The banner is calm (information colour, no red) and shows a count of unsent items.
2. **Nothing is lost.** A draft is never overwritten by the server. If it cannot be applied it is kept and shown as a conflict with a clear action (sync rule 2).
3. **The server state wins** for anything already Submitted or Approved. Nothing is merged silently (sync rule 1). The human decides.
4. **Say who, when, status.** Every conflict shows what exists on the server (who, when, status) and what the user can do (sync rule 3).
5. Client-side sync states are the seven in the table below. They are not the server states in [state-machines.md](../../02-requirements/state-machines.md).

| State | Shown as | Kiswahili | Badge |
|-------|----------|-----------|-------|
| LocalDraft | Draft on this phone | Rasimu kwenye simu hii | neutral, pencil symbol |
| Queued | Waiting for network | Inasubiri mtandao | info, clock symbol |
| Sending | Sending | Inatumwa | info, arrow symbol |
| RetryWait | Will retry | Itajaribu tena | info, clock with time |
| Conflict | Needs your decision | Inahitaji uamuzi wako | danger, "(!)" symbol and word |
| Rejected | Not accepted, see reason | Haikukubaliwa | danger, "x" symbol and word |
| Accepted | Sent | Imetumwa | success, check symbol and word |

## S-STA-01 Offline and sync banner and queue (Hali ya mtandao na foleni ya kutuma)

**Release:** R1 banner, R2 queue.  
**Roles:** ALLSCHOOL R  
**FR:** FR-SYN-001, FR-SYN-002, FR-SYN-004, NFR-OFF-001, NFR-OFF-002

Banner variants (top of every screen, under the header):

```text
Online, nothing waiting:            (no banner)

Offline, none waiting:
+----------------------------------------+
| [i] No network. You can keep working.  |
+----------------------------------------+

Offline, 2 waiting:
+----------------------------------------+
| [i] No network. 2 items will be sent   |
|     when it returns.       [ View ]    |
+----------------------------------------+

Online, sending:
+----------------------------------------+
| [>] Sending 2 items...                 |
+----------------------------------------+

Retry after error (attempt 6):
+----------------------------------------+
| [i] Will retry at 09:45 (attempt 6).   |
|     Check your network.  [ Send now ]  |
+----------------------------------------+
```

Kiswahili of the first two variants:

```text
+----------------------------------------+
| [i] Hakuna mtandao. Endelea kufanya    |
|     kazi.                              |
+----------------------------------------+
| [i] Hakuna mtandao. Vitu 2 vitatumwa   |
|     mtandao ukirudi.      [ Tazama ]   |
+----------------------------------------+
```

Queue sheet opened by View:

```text
+----------------------------------------+
| Waiting to send                  [x]   |
+----------------------------------------+
| Attendance Form II A  Fri 13-03        |
|   Waiting for network (clock)          |
| Lesson P2 Form IV B Physics            |
|   Will retry 09:45 (attempt 6)         |
| Document: Forces plan (file 42 %)      |
|   Sending                              |
+----------------------------------------+
| [ SEND NOW ]                           |
+----------------------------------------+
```

**Fields:** count, per item kind, key (stream and date, period, document title), sync state, attempt number, next retry time. **Validations:** none. **Actions:** send now, open an item, discard a draft (with confirmation). Retry back-off is 5 s, 15 s, 1 min, 5 min then every 15 min with jitter. The attempt counter appears after 5 attempts. A validation error never retries automatically (sync section 5). Triggers: app open, network-online event, Send now, and a background task in the Android shell where the OS allows.

## S-STA-02 Conflict: already submitted (Mgongano: tayari imetumwa)

**Release:** R2.  
**Roles:** `class_teacher` RUX; `subject_teacher` RUX; `assistant_academic` RUX; `senior_discipline` RUX; `assistant_discipline` RUX; `chief_academic` RUX  
**FR:** FR-SYN-003, FR-ATT-010, FR-LES-008, BR-009, BR-010

Case: a class teacher marked attendance offline. Meanwhile the deputy class teacher submitted the same day on another phone.

English:

```text
+----------------------------------------+
| Needs your decision (!)                |
| Form II A, Fri 13-03-2026              |
+----------------------------------------+
| On the server                          |
|  Submitted by Mr. Swai at 08:12        |
|  Status: Pending review                |
|  Present 40  Absent 2                  |
|                                        |
| Your draft on this phone               |
|  Saved 07:58                           |
|  Present 39  Absent 3                  |
|                                        |
| Your draft cannot replace a submitted  |
| record. Nothing is merged.             |
|                                        |
| [ DISCARD MY DRAFT ]                   |
| [ REQUEST CORRECTION ]                 |
| [ DECIDE LATER ] (draft is kept)       |
+----------------------------------------+
```

Kiswahili:

```text
+----------------------------------------+
| Inahitaji uamuzi wako (!)              |
| Kidato II A, Ijumaa 13-03-2026         |
+----------------------------------------+
| Kwenye seva                            |
|  Imetumwa na Mwl. Swai saa 08:12       |
|  Hali: Inasubiri                       |
|  Waliopo 40  Wasiopo 2                 |
|                                        |
| Rasimu yako kwenye simu hii            |
|  Imehifadhiwa 07:58                    |
|  Waliopo 39  Wasiopo 3                 |
|                                        |
| Rasimu haiwezi kuchukua nafasi ya      |
| rekodi iliyotumwa. Hakuna kuunganisha. |
|                                        |
| [ TUPA RASIMU YANGU ]                  |
| [ OMBA MAREKEBISHO ]                   |
| [ AMUA BAADAYE ] (rasimu inabaki)      |
+----------------------------------------+
```

**Fields:** server record (author, time, status, figures, stored as of the reply), local draft (saved time, figures). **Validations:** "Request correction" needs a reason (10 characters or more) and starts a revision of the Submitted or Approved record (FR-ATT-010). For a lesson record the same layout shows the server record and the draft side by side with "request revision" (FR-LES-008). **Actions:** discard, request correction, decide later. Variants of the conflict with other business keys use the same layout with a different title:

| Title | Server state | Offered actions |
|-------|--------------|-----------------|
| Newer draft on another device | Draft by the same author, `base_revision` differs | Keep this phone, keep the other one |
| Already submitted | Submitted or Approved, same author | Discard, request correction |
| Already submitted by X | Submitted or Approved, different author | Discard, request correction |
| Already recorded | Lesson record exists, for example keyed by the academic office | Discard, request revision |

## S-STA-03 Conflict: roll changed (Mgongano: orodha imebadilika)

**Release:** R2.  
**Roles:** `class_teacher` RU; `assistant_academic` R  
**FR:** FR-SYN-003, FR-SYN-004, FR-ATT-001, FR-STU-002

```text
+----------------------------------------+
| The class list changed (!)             |
| Form II A, Fri 13-03-2026              |
+----------------------------------------+
| Your marks for 41 students are kept.   |
| Please mark these students:            |
|                                        |
|  + Zuhura Salum   (joined 12-03)       |
|    (P)  T   R   S                      |
|                                        |
| Removed from the list:                 |
|  - Hamisi Said (transferred 11-03)     |
|    Your mark for him is dropped.       |
|                                        |
| Submit stays off until every new       |
| student is marked.                     |
| [ SAVE DRAFT ]             [ SUBMIT ]  |
+----------------------------------------+
```

**Fields:** unchanged marks (kept), new students to mark, removed students. **Validations:** every student on the current roll has one status, and the app never guesses a mark for a new student (sync table, "roll changed"). **Actions:** mark new students, save, submit. Reference data refresh is described in sync section 9.

## S-STA-04 Empty states (Hakuna data bado)

**Release:** R1.  
**Roles:** ALLSCHOOL R  
**FR:** NFR-USE-006, FR-ATT-013, FR-LES-006

Rule: an empty state says why it is empty and what to do next. It never looks like an error and never shows a zero where the truth is "not entered".

```text
Empty approval queue:
+----------------------------------------+
|              ( tick )                  |
|   Nothing to review                    |
|   New items appear here when a teacher |
|   submits.                             |
+----------------------------------------+

No lessons today (holiday):
+------------------------------------------+
|   Holiday (Likizo)                       |
|   Workers' Day. No lessons today.        |
+------------------------------------------+

No roll yet for a stream:
+----------------------------------------+
|   No students in Form II A yet         |
|   Ask the school administrator to add  |
|   or import the class list.            |
|   [ Open student import ]  (admin only)|
+----------------------------------------+

Report with no approved data:
+----------------------------------------+
|   No approved records in this range    |
|   Pending 3, Returned 1 (not counted)  |
|   Change the range or wait for review. |
+----------------------------------------+
```

**Fields:** a title, one sentence of cause, one action. **Actions:** the action offered depends on the role (for example "Open student import" only for `school_admin`). **Validations:** none.

Kiswahili for the first: "Hakuna cha kukagua. Vipengee vipya vitaonekana hapa mwalimu akiwasilisha." The exact strings are in [i18n-and-copy.md](../i18n-and-copy.md) under keys `empty.queue.title` and `empty.queue.body`.

## S-STA-05 Loading states (Inapakia)

**Release:** R1.  
**Roles:** ALLSCHOOL R  
**FR:** FR-SYN-004, NFR-PER-001, NFR-PER-003, NFR-PER-005

```text
First load (skeleton, no spinner over blank page):
+----------------------------------------+
| [=====]                      [o]       |
+----------------------------------------+
| [==============]                       |
| [==========]                           |
| [=================]                    |
+----------------------------------------+

Slow network after 3 seconds:
+----------------------------------------+
| Still loading. The network is slow.    |
| Showing saved data from 08:02.         |
|                          [ Retry ]     |
+----------------------------------------+
```

**Fields:** skeleton blocks, the age of cached data. **Actions:** retry. **Validations:** none.

Rules: layout skeleton within 1 s from the app shell cache, cached data first with its age, the list pages 25 rows at a time, no full-screen spinner, and a visible text for screen readers ("Loading"). Targets: first load of sign-in in 8 s or less on 400 kbit/s, repeat visits 3 s or less (NFR-PER-001), the 60 student attendance form opens in 2 s and submits in 3 s (NFR-PER-003).

## S-STA-06 Error states (Hitilafu)

**Release:** R1.  
**Roles:** ALLSCHOOL R  
**FR:** NFR-USE-006, FR-SYN-003, NFR-OPS-001

```text
Network error on an online-only action:
+----------------------------------------+
| (x) Could not reach the server         |
| Your changes are not lost.             |
| Check your network and try again.      |
|                  [ RETRY ]             |
+----------------------------------------+

Validation error (form summary):
+----------------------------------------+
| (x) 2 things to fix                    |
|  - Reason needs at least 10 characters |
|  - Choose a topic                      |
+----------------------------------------+

Server error:
+----------------------------------------+
| (x) Something went wrong on our side   |
| Reference: 7F3K-92QA                   |
| Tell the school administrator. Do not  |
| share student names.                   |
|          [ RETRY ]  [ COPY REFERENCE ] |
+----------------------------------------+

Already reviewed (compare and set):
+----------------------------------------+
| (i) Already reviewed by Mr. Kimaro     |
|     at 08:52. Nothing was changed.     |
|                    [ BACK TO QUEUE ]   |
+----------------------------------------+
```

**Fields:** message, whether data is safe, next step, reference code. **Actions:** retry, copy reference, back. **Validations:** the form summary lists each failed rule with a link to its field.

Rules: every error says what happened in plain words, whether data is safe, and what to do next (NFR-USE-006). The reference code links to a monitoring event that holds no personal data (NFR-OPS-001). No stack traces, no SQL text, no table names reach the screen.

## S-STA-07 Permission denied (Huna ruhusa)

**Release:** R1.  
**Roles:** ALLSCHOOL R  
**FR:** FR-SCH-003, NFR-SEC-002, BR-001, BR-002, BR-007

```text
+----------------------------------------+
|   (lock)  You do not have access       |
+----------------------------------------+
| This page is for the Class Teacher of  |
| Form II A.                             |
|                                        |
| You are signed in as:                  |
|   Subject Teacher (Form II B Biology)  |
|                                        |
| Think this is wrong? Ask the school    |
| administrator to check your roles.     |
| [ GO TO MY DASHBOARD ]                 |
+----------------------------------------+
```

Kiswahili: "Huna ruhusa ya kufungua ukurasa huu. Ukurasa huu ni wa Mwalimu wa Darasa wa Kidato II A." The screen is shown when the database denies the row or action (the UI also hides links, but the database is the control, NFR-SEC-002). The message never reveals whether another school's record exists: a record of another school looks the same as a record that does not exist, "Not found" (BR-001). **Fields:** the role needed, the roles of the person. **Validations:** none. **Actions:** go to dashboard, copy the page link for the administrator.

## S-STA-08 Session, network and school suspended (Kikao na hali ya shule)

**Release:** R1.  
**Roles:** ALLSCHOOL R; `platform_admin` R  
**FR:** FR-AUT-003, FR-SCH-006, NFR-SEC-010

```text
Session expired (12 hours idle on web):
+----------------------------------------+
| Please sign in again                   |
| Drafts on this phone are kept.         |
|                       [ SIGN IN ]      |
+----------------------------------------+

Account suspended:
+----------------------------------------+
| This account cannot sign in.           |
| Ask your school office.                |
+----------------------------------------+

School suspended:
+----------------------------------------+
| SmartSchool is paused for your school. |
| Ask the head teacher or administrator. |
+----------------------------------------+

Needs network (review, reset, follow-up):
+----------------------------------------+
| This action needs a network.           |
| Reviews work online only so that you   |
| see the current state.                 |
+----------------------------------------+
```

**Fields:** message only. **Validations:** none. **Actions:** sign in, back. After sign-out the local cache of personal data is cleared, except drafts that the user asked to keep until sent (NFR-OFF-003). Suspension takes effect within 5 minutes (FR-AUT-003).

## S-STA-09 Stale reference data (Data ya zamani)

**Release:** R2.  
**Roles:** `class_teacher` R; `subject_teacher` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R  
**FR:** FR-SYN-004, NFR-OFF-003

```text
+----------------------------------------+
| Class list saved 3 days ago (!)        |
| It may be out of date.  [ Refresh ]    |
+----------------------------------------+
```

The age of the cached roll, timetable and syllabus is shown as a line on forms that use them. It turns to a warning after 1 day and the submit button carries a note after 7 days. Refresh fetches only changed rows (sync section 9). **Fields:** age per dataset. **Actions:** refresh, continue.

## S-STA-10 Rejected draft (Haikukubaliwa)

**Release:** R2.  
**Roles:** `class_teacher` RU; `subject_teacher` RU; `assistant_academic` RU; `senior_discipline` RU; `assistant_discipline` RU  
**FR:** FR-SYN-003, FR-ATT-011, FR-ATT-012, BR-007, BR-011

```text
+----------------------------------------+
| Not accepted (x)                       |
| Lesson P3 Form II A, Mon 02-03         |
+----------------------------------------+
| Reason: this day is older than 2       |
| school days. A Deputy Head must        |
| approve late entries.                  |
|                                        |
| Your draft is kept as text.            |
| [ COPY DRAFT TEXT ]                    |
| [ ASK DEPUTY HEAD ]   [ DISCARD ]      |
+----------------------------------------+
```

**Fields:** entity, date, plain-language reason (older than `backdate_days`, holiday, not timetabled for this slot). **Actions:** copy text, ask for approval (sends a notification to `deputy_head`, OQ-025), discard. A rejected draft is never retried automatically.
