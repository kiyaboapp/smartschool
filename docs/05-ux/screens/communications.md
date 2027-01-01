# Screens: announcements, conduct report and notifications

Announcements go to staff, not to students or parents (guardian contact is held for staff follow-up of absentees and is never used for announcements, FR-STU-007). Text must not hold student names or medical detail. Notification rules (no personal data in push and SMS, quiet hours, merged messages) are in [notifications.md](../../03-architecture/notifications.md).

## S-COM-01 Announcements list (Matangazo)

**Release:** R1.  
**Roles:** `school_admin` CRUD; `head_teacher` CRUD; `deputy_head` CRUD; `duty_teacher` CRU; `chief_academic` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `class_teacher` R; `subject_teacher` R; `storekeeper` R  
**FR:** FR-ANN-001, FR-ANN-003, FR-LES-009

```text
+----------------------------------------+
| Announcements             [+ New]      |
+----------------------------------------+
| [Mine] [All] [Unread 2]                |
+----------------------------------------+
| PINNED  Staff meeting Monday 08:00     |
|  Head Teacher, 12-03   All staff       |
+----------------------------------------+
| Assembly moved to the hall (rain)      |
|  Mr. Swai (on duty), 13-03 07:05       |
|  All staff                  NEW        |
+----------------------------------------+
| Class teachers of Form II: send roll   |
| corrections to the office              |
|  Deputy Head, 11-03                    |
|  Class teachers of Form II             |
+----------------------------------------+
```

**Fields:** title, author, time, audience, pinned flag, new marker. Read counts for the author and expiry dates are release R3 (FR-ANN-003). **Validations:** none (read). **Actions:** open, compose (only roles that may post), pin (R3). A person sees only announcements whose audience includes them (all staff, a role, class teachers of a level).

## S-COM-02 Compose announcement (Andika tangazo)

**Release:** R1.  
**Roles:** `school_admin` C; `head_teacher` C; `deputy_head` C; `duty_teacher` C  
**FR:** FR-ANN-001, FR-ANN-003, FR-NTF-001

```text
+------------------------------------------+
| < Announcements        New               |
+------------------------------------------+
| Title *     [ Assembly moved       ]     |
| Message *   [ Morning assembly is  ]     |
|             [ in the hall today.   ]     |
|             280 of 1000 left             |
| Audience *  (o) All staff                |
|             ( ) A role [ Class teacher v]|
|             ( ) Class teachers of a form |
|                 [ Form II v ]            |
| [ ] Urgent (sends a push, R2)            |
| [ ] Pin to top (R3)                      |
| Expires     [ none ] (R3)                |
|                                          |
| Do not write student names or            |
| medical details.                         |
| [ CANCEL ]                  [ POST ]     |
+------------------------------------------+
```

**Fields:** title, message, audience (all staff, role, class teachers of a level, matching the `announcement_audience` values), urgent flag, pin and expiry (R3). **Validations:** title up to 80 characters, message up to 1000, audience required and, for a role or a level, a value required. A `duty_teacher` can post only while inside the duty window, otherwise the screen shows S-STA-07 with the text "You can post while you are on duty". **Actions:** post. Editing after posting is allowed by the author for 15 minutes, later edits create a visible "edited" mark (the audit log keeps identifiers only, FR-AUD-001).

## S-COM-03 Duty conduct report (Ripoti ya zamu)

**Release:** R1 online, R2 offline draft.  
**Roles:** `duty_teacher` CRU; `head_teacher` R; `deputy_head` R; `school_admin` R; `chief_academic` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R  
**FR:** FR-ANN-002, FR-SYN-001, FR-PRV-002, BR-012

English:

```text
+----------------------------------------+
| Conduct report   Fri 13-03-2026        |
| On duty: Peter Swai                    |
+----------------------------------------+
| Categories * (tick all that apply)     |
| [x] Discipline     [ ] Cleanliness     |
| [x] Punctuality    [ ] Safety          |
| [ ] Facilities     [ ] General         |
| [ ] Other                              |
|                                        |
| Details *                              |
| [ Six students late after the      ]   |
| [ 07:30 bell. Spoken to by the     ]   |
| [ discipline master.               ]   |
|                                        |
| Summary only. Do not write medical     |
| detail or full student names of        |
| minor matters.                         |
| [ SAVE DRAFT ]            [ FILE ]     |
+----------------------------------------+
```

Kiswahili:

```text
+-----------------------------------------+
| Ripoti ya zamu   Ijumaa 13-03-2026      |
| Mwalimu wa zamu: Peter Swai             |
+-----------------------------------------+
| Makundi * (weka alama yote yanayohusika)|
| [x] Nidhamu        [ ] Usafi            |
| [x] Kuchelewa      [ ] Usalama          |
| [ ] Miundombinu    [ ] Jumla            |
| [ ] Mengineyo                           |
|                                         |
| Maelezo *                               |
| [ Wanafunzi sita walichelewa baada ]    |
| [ ya kengele ya 07:30. Walionywa.  ]    |
|                                         |
| Muhtasari tu. Usiandike taarifa za      |
| afya.                                   |
| [ HIFADHI RASIMU ]        [ WASILISHA ] |
+-----------------------------------------+
```

**Fields:** categories (discipline, cleanliness, punctuality, safety, facilities, general, other), details, date, author. **Validations:** at least one category, details required and at most 2000 characters, one report per duty teacher per date (two teachers sharing duty file two separate rows, offline-first-and-sync section 4), no field for medical detail (FR-PRV-002). **Actions:** save draft, file, edit own report until the end of the next school day. The report is read by the leadership roles in the matrix and is the source of the school conduct report ([S-RPT-12](reports.md#s-rpt-12-layout-school-conduct-ripoti-ya-nidhamu-ya-shule)).

## S-COM-04 Notification list (Arifa)

**Release:** R1 in-app, R2 push and SMS.  
**Roles:** ALLSCHOOL R; `platform_admin` R  
**FR:** FR-NTF-001, FR-NTF-002, FR-NTF-003, FR-FUP-007, FR-RPT-001

```text
+-----------------------------------------+
| Notifications        [Mark all read]    |
+-----------------------------------------+
| [All] [Needs action 2] [Info]           |
+-----------------------------------------+
| (!) Attendance returned      13-03 10:14|
|     Form II A  [ Open ]           NEW   |
| (!) Make-up promise overdue  13-03 09:00|
|     Physics II A 04-03 P4 [ Open ]  NEW |
| (i) Evening report ready     12-03 16:30|
|     [ Open ]                            |
| (i) Lessons approved (5)     12-03 15:02|
| (i) Announcement: Assembly   13-03 07:05|
+-----------------------------------------+
| Home | Queue | Reports | More     (2)   |
+-----------------------------------------+
```

**Fields:** kind, short text with the stream or subject but **no student names or figures** in push and SMS (notifications.md principle 2), time, read state, link target. Events: item waiting for review, item eligible by timeout, returned, revision decided, evening report ready, overdue promise, stream not submitted, announcement, account events, vacancy alert (notifications.md section 3). **Validations:** none. **Actions:** open the linked item, mark read, mark all read. Merged events show one row with a count (notifications.md principle 3). The in-app list is the record, so a person who never gets push can find everything here (FR-NTF-001). The preferences screen is [S-SET-03](audit-and-settings.md#s-set-03-notification-preferences-mapendeleo-ya-arifa).
