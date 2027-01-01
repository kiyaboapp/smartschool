# Screens: audit log, profile, security and school settings

Audit design: [audit-and-logging.md](../../03-architecture/audit-and-logging.md). The log holds identifiers and event types only, never student names or free-text notes (FR-AUD-001, NFR-PRI-006). The viewer therefore shows event, actor and entity type with a short identifier, and links to the entity only when the viewer may open it.

## S-AUD-01 Audit log viewer (Kumbukumbu za ukaguzi)

**Release:** R1.  
**Roles:** `school_admin` R; `head_teacher` R  
**FR:** FR-AUD-001, FR-AUD-002, FR-PRV-004, BR-019, BR-030, NFR-PRI-006

```text
+------------------------------------------------------------------+
|  Audit log                                                       |
+------------------------------------------------------------------+
|  From [ 01-03-2026 ] To [ 13-03-2026 ]                           |
|  Actor [ anyone v ]  Event [ review.override v ]  [SEARCH]       |
+------------------------------------------------------------------+
|  Time         Actor          Event               Entity          |
|  13-03 08:52  Mr. Kimaro     attendance.approved attendance 7F3K |
|  13-03 07:41  Mr. Temu       review.override     lesson 2B9Q (!) |
|  12-03 16:02  J. Kileo (adm) role.assigned       role 5D1A       |
|  12-03 15:58  J. Kileo (adm) account.password_changed person 0C8E|
|  11-03 09:10  Mrs. Lema      support.granted     grant 33AB      |
+------------------------------------------------------------------+
|  Open a row: event details (ids, level, basis), no names         |
|  Showing 1-25 of 312   [ Export CSV ] (logged)                   |
+------------------------------------------------------------------+
```

The event names are examples of the allow-listed values in the draft schema (for example `role.assigned`, `membership.deactivated`, `attendance.approved`, `review.override`, `support.granted`). The full list is in [audit-and-logging.md](../../03-architecture/audit-and-logging.md).

**Fields:** time, actor (name resolved for staff, `system` for jobs), event, entity type and short id, detail keys on open (level used, basis: normal, delegation, timeout, exclusion, vacant, override). **Validations:** range at most 1 year per search, paging of 25 rows. **Actions:** search by date, actor and event type (FR-AUD-002), open detail, export as CSV (the export itself is logged). Read only: no edit or delete exists for anybody. Overrides by the Head (BR-030) are flagged with "(!)". `head_teacher` and `school_admin` only, because the log is sensitive and not part of the review chain (matrix: "Audit log").

## S-SET-01 Profile and language (Wasifu na lugha)

**Release:** R1.  
**Roles:** ALLSCHOOL RU; `platform_admin` RU  
**FR:** NFR-USE-001, NFR-USE-005, FR-USR-002, FR-AUT-001

English:

```text
+-----------------------------------------+
| Profile and language                    |
+-----------------------------------------+
| Name       Juma Kileo     (office edits)|
| Job title  Teacher                      |
| Phone      +255 712 345 678             |
| Email      (none)         [ Add ]       |
|                                         |
| Language   (o) Kiswahili ( ) English    |
| Time       (o) 24 hour  ( ) AM / PM     |
| Data saver [x] On (fewer images,        |
|            no auto refresh)             |
| Text size  [ Normal  v ]                |
| High contrast (sunlight) [ ] Off        |
|                                         |
| [ SAVE ]                                |
| Privacy notice | Sign out               |
+-----------------------------------------+
```

Kiswahili:

```text
+----------------------------------------+
| Wasifu na lugha                        |
+----------------------------------------+
| Jina       Juma Kileo (ofisi tu)       |
| Cheo       Mwalimu                     |
| Simu       +255 712 345 678            |
| Barua pepe (hakuna)      [ Ongeza ]    |
|                                        |
| Lugha      (o) Kiswahili ( ) English   |
| Muda       (o) Saa 24  ( ) AM / PM     |
| Kuokoa data [x] Imewashwa              |
| Ukubwa wa maandishi [ Kawaida v ]      |
| Rangi kali (jua) [ ] Imezimwa          |
|                                        |
| [ HIFADHI ]                            |
| Taarifa ya faragha | Toka              |
+----------------------------------------+
```

**Fields:** language (stored as `sw-TZ` or `en-TZ`, default from the school), time format, data saver, text size, high contrast, contacts. **Validations:** adding a phone or email needs a one-time code to that address (so that resets reach the right person), the phone is normalised (BR-037), at least one of phone or email always stays. The name and job title are changed by `school_admin` only (S-ADM-02). **Actions:** save, sign out, open privacy notice. The language change applies at once without reload.

## S-SET-02 Security: password, two-factor and devices (Usalama)

**Release:** R1 password and two-factor setup, R2 device list.  
**Roles:** ALLSCHOOL RU; `platform_admin` RU  
**FR:** FR-AUT-004, FR-AUT-005, FR-AUT-006, FR-AUT-007, NFR-SEC-005, NFR-SEC-010

```text
+----------------------------------------+
| Security                               |
+----------------------------------------+
| Password                [ Change ]     |
|   Changed 02-02-2026                   |
|                                        |
| Two-factor              REQUIRED       |
|   Authenticator app     [ok] set up    |
|   Recovery codes        5 of 8 left    |
|                         [ New codes ]  |
|                                        |
| Signed-in devices                      |
|   This phone (Android)  now            |
|   Chrome, Windows    12-03 [Sign out]  |
|   [ SIGN OUT ALL OTHER DEVICES ]       |
+----------------------------------------+
```

**Fields:** password change (current, new, repeat), two-factor status and method, recovery codes left, device list with last use. **Validations:** new password rules as in S-AUT-02, two-factor cannot be turned off where the role requires it (FR-AUT-005, FR-AUT-006), new recovery codes replace all old ones and are shown once. **Actions:** change password (other sessions end), set up or reset two-factor, sign out a device (effective within 5 minutes, NFR-SEC-010). Two-factor is optional for roles that are not required to use it.

## S-SET-03 Notification preferences (Mapendeleo ya arifa)

**Release:** R2.  
**Roles:** ALLSCHOOL RU; `platform_admin` RU  
**FR:** FR-NTF-002, FR-NTF-003

```text
+----------------------------------------+
| Notifications                          |
+----------------------------------------+
| Push on this phone           [ On  ]   |
| SMS for urgent items         [ Off ]   |
|   (the school must enable SMS)         |
| Daily summary at 16:30       [ On  ]   |
|                                        |
| Quiet hours  21:00 to 06:00            |
|   (no push or SMS, in-app only)        |
|   The school sets the limits.          |
|                                        |
| Push and SMS never show student names. |
| [ SAVE ]                               |
+----------------------------------------+
```

**Fields:** push, SMS, daily summary, quiet hours inside the school's limits. **Validations:** SMS is offered only where the school enabled it and only for critical events (returned, overdue). Quiet hours can be narrowed or widened only within the school's limits. **Actions:** save. The in-app list always works whatever is chosen (notifications.md principle 1).

## S-SET-04 School profile (Wasifu wa shule)

**Release:** R1.  
**Roles:** `school_admin` RU; `head_teacher` R; `deputy_head` R; `chief_academic` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `duty_teacher` R; `class_teacher` R; `subject_teacher` R; `storekeeper` R  
**FR:** FR-SCH-002, FR-SCH-006

```text
+----------------------------------------+
| School profile                         |
+----------------------------------------+
| Name *          [ Nundu Secondary    ] |
| Registration no [ S.0000             ] |
| Ownership       [ Government       v ] |
| Levels          [x] O-level [ ] A-level|
| Region          [ Tanga          v ]   |
| District        [ Tanga City     v ]   |
| Time zone       Africa/Dar_es_Salaam   |
| Default language [ Kiswahili       v ] |
| Logo            [ Upload ] (max 200 KB)|
| Status          Pilot (set by platform)|
| [ SAVE ]                               |
+----------------------------------------+
```

**Fields:** as FR-SCH-002. **Validations:** name required, logo PNG or JPEG up to 200 KB, time zone is shown but changing it needs the platform administrator because it decides the school day (ADR-0014). The status is read only here. **Actions:** save.

## S-SET-05 School settings (Mipangilio ya shule)

**Release:** R1 for entry mode, backdating and follow-up limits. Others as marked.  
**Roles:** `school_admin` RU; `head_teacher` R; `deputy_head` R  
**FR:** FR-LES-007, FR-ATT-011, FR-FUP-009, FR-USR-006, FR-AUT-006, FR-RPT-001, FR-ATT-008, FR-NTF-003, FR-BOK-002, BR-018, BR-019, OQ-032

```text
+-----------------------------------------------------------+
|  School settings                                          |
+-----------------------------------------------------------+
|  Lesson entry        (o) Teachers and office (both)       |
|                      ( ) Teachers only ( ) Office only    |
|  Late entry allowed  [ 2 ] school days                    |
|  Make-up reschedules [ 2 ] before Deputy Head approves    |
|  Review time limits  Attendance: L2 3 h, L3 1 day         |
|                      Lessons: L2 1 day, L3 2 days [Edit]  |
|  Two-factor required [x] School Administrator             |
|                      [x] Head  [x] Deputy  [x] Chief Acad.|
|  Attendance cut-off  [ 09:30 ]        (planned setting)   |
|  Evening report time [ 16:30 ]        (planned setting)   |
|  SMS                 [ Off ]  Monthly cap [ 0 ]  (R2)     |
|  Textbook target     1 book per [ 1 ] student  (R3)       |
|  Quiet hours         21:00 to 06:00                       |
|  Keep detail for     [ 2 ] previous years + current       |
|  Keep audit log for  [ 5 ] years                          |
|  [ SAVE ]                                                 |
+-----------------------------------------------------------+
```

**Fields:** `lesson_entry_mode` (`teacher_self`, `academic_office`, `both`, default both), `backdate_days` (default 2), `reschedule_limit` (default 2), review time limits (`sla_hours_override`), roles requiring two-factor (`mfa_roles`), quiet hours, live window years (default 2), audit retention years (default 5). **Planned settings that are not columns of the draft schema yet:** attendance cut-off time, evening report time, SMS switch and cap, textbook target. They are recorded as OQ-032 and need a migration before the screen can save them. **Validations:** backdate 0 to 30, reschedules 0 to 10, live window 1 to 10 years, audit 1 to 15 years (the ranges of the draft schema), retention values are provisional until the lawyer's advice (OQ-006). **Actions:** save. Every change is logged as `school.settings_changed`.

## S-SET-06 Privacy notice and data requests (Faragha na maombi ya data)

**Release:** R1 notice, R2 requests.  
**Roles:** ALLSCHOOL R; `school_admin` RX; `head_teacher` R  
**FR:** FR-PRV-001, FR-PRV-003, NFR-PRI-008

```text
+----------------------------------------+
| Privacy                                |
+----------------------------------------+
| Privacy notice v1, accepted 05-01-2026 |
| [ Read notice ]                        |
|                                        |
| What we keep about you                 |
|  Name, phone, email, roles, your own   |
|  records. Ask the school office to     |
|  correct or remove data.               |
|                                        |
| Requests (administrator)               |
|  Access / correction / deletion        |
|  [ + LOG A REQUEST ]                   |
|  Open requests: 0                      |
+----------------------------------------+
```

**Fields:** notice version and acceptance time, request type (access, correction, deletion), subject (student or staff), status. **Validations:** every request needs a subject and a note, handled by a documented procedure with an audit entry (FR-PRV-003). **Actions:** read notice, log request (`school_admin`). The procedure is in the operations section (later pass).

## S-SET-07 Data export and deletion request (Hamisha na ombi la kufuta)

**Release:** R2.  
**Roles:** `school_admin` RX; `head_teacher` R  
**FR:** FR-SCH-004, FR-PRV-004, FR-AUD-001, OQ-030

```text
+----------------------------------------+
| Export or close school data            |
+----------------------------------------+
| Export everything (CSV and PDF)        |
|  Last export: none                     |
|  [ REQUEST EXPORT ]                    |
|  You get a link by email or phone      |
|  code. The file lists student names,   |
|  keep it safe. It is logged.           |
|                                        |
| Close the school account               |
|  Type the school code to confirm:      |
|  [ NUNDU ]                             |
|  Backups age out within 35 days.       |
|  [ REQUEST DELETION ]                  |
+----------------------------------------+
```

**Fields:** export request, deletion request, confirmation code. **Validations:** the deletion request needs the typed school code, a recorded export, and a second confirmation from `head_teacher` (FR-SCH-004, OQ-030). Two-factor must be fresh (sign-in within 10 minutes). **Actions:** request export, request deletion. The platform administrator does not see the content. Export and deletion run as operator procedures.

## S-SET-08 Support access grant (Ruhusa ya msaada)

**Release:** R2.  
**Roles:** `school_admin` CRU (issue, revoke); `head_teacher` and `deputy_head` R, X (confirm); `platform_admin` R (own grants)  
**FR:** FR-SCH-005, FR-AUD-001, NFR-SEC-002, OQ-030

```text
+----------------------------------------+
| Support access                         |
+----------------------------------------+
| Allow the SmartSchool support team to  |
| look at the set-up of your school.     |
| They never see student names, marks    |
| or staff records.                      |
|                                        |
| Person   [ support@operator      v ]   |
| Tables   [x] Classes and timetable     |
|          [x] Attendance counts         |
| Expires  [ 7 days v ]  (max 7)         |
| Reason * [ Report numbers differ   ]   |
|                                        |
| Active grants                          |
|  Ali (support)  5 days left            |
|  Waiting for head or deputy: [CONFIRM] |
|                        [ REVOKE ]      |
| [ CANCEL ]             [ GRANT ]       |
+----------------------------------------+
```

**Fields:** grantee (platform staff only), tables (a fixed list of structure tables and attendance counts, never student, mark, staff or lesson tables), expiry, reason, active grants with their confirmation state. **Validations:** expiry is required and at most 7 days (FR-SCH-005, the same limit as the `support_grants` check in the draft schema), a reason is required, access is always read only. The grant has no effect until `head_teacher` or `deputy_head` (a different person from the issuer) presses Confirm. A longer need is met by a new grant (OQ-030). **Actions:** grant, confirm, revoke at any time. Grants, confirmations and every access under a grant are logged (`support.granted`, `support.confirmed`, `support.revoked`, FR-AUD-001). A `platform_admin` has no access without a confirmed grant (FR-SCH-005).
