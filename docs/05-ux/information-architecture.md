# Information architecture

How the screens in [screens/](screens/README.md) are organised and reached, per role. The screen IDs (S-XXX-NN) are stable. Which role may open which screen is in [screen-role-matrix.md](screen-role-matrix.md).

## 1. Structure in one view

The app has **five top-level areas** and the same shell for every role. What changes per role is which areas appear and what the Home dashboard shows.

| Area | Kiswahili | Purpose | Main screens |
|------|-----------|---------|--------------|
| Home | Nyumbani | What needs action today, by role | S-DSH-01 to S-DSH-12 |
| Work | Kazi | Enter and review: attendance, lessons, documents, queue, cases | S-ATT-*, S-LES-*, S-REV-* |
| Reports | Ripoti | Pick, preview, print, PDF | S-RPT-* |
| People and structure | Watu na muundo | Staff, roles, classes, subjects, timetable, calendar, students | S-ADM-*, S-PLT-* |
| More | Zaidi | Notifications, announcements, profile, security, settings, audit, help | S-COM-*, S-SET-*, S-AUD-01 |

```mermaid
flowchart TD
    SI["Sign in S-AUT-01"] --> FS["First sign-in S-AUT-03"]
    SI --> TF["Two-factor S-AUT-04"]
    SI --> H["Home: role dashboard S-DSH-01 to 12"]
    FS --> H
    TF --> H
    H --> W["Work"]
    H --> R["Reports"]
    H --> P["People and structure"]
    H --> M["More"]
    W --> A["Attendance S-ATT-01 to 07"]
    W --> L["Lessons and documents S-LES-01 to 07"]
    W --> Q["Approval queue S-REV-01, 02"]
    W --> F["Missed-lesson cases S-REV-03 to 07"]
    R --> RP["Picker S-RPT-01, preview S-RPT-02, layouts S-RPT-03 to 14"]
    P --> AD["Staff, roles, structure, timetable, students S-ADM-01 to 16"]
    P --> PL["Platform console S-PLT-01 to 03"]
    M --> N["Notifications S-COM-04"]
    M --> AN["Announcements S-COM-01 to 03"]
    M --> SE["Profile, security, settings S-SET-01 to 08"]
    M --> AU["Audit log S-AUD-01"]
    M --> TB["Textbooks S-BOK-01 to 03"]
    SY["System states S-STA-01 to 10"] -.-> H
```

System states are not destinations. They appear on top of any screen (banners, conflicts, errors).

## 2. Navigation rules

1. **Phone (under 600 dp):** bottom navigation with at most **4 destinations plus More**, labels always visible, badge for counts. The four are chosen per role (section 3).
2. **Tablet and desktop:** side navigation with the same groups, expanded.
3. **Depth:** any screen is reachable in 3 taps from Home. The daily task of each role (table below) is reachable in **1 tap** from Home.
4. **Back** always returns to the list the user came from, with the filters kept.
5. **Multi-role people** see the union of the navigation of their roles, ordered by the role order of [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) section 2. The bottom navigation shows the four destinations with the highest action counts for that person, the rest go to More. A role filter chip on Home can narrow the cards to one role.
6. **Time-boxed roles** (`duty_teacher`) appear in the navigation only inside their duty dates.
7. **Hidden, not greyed:** a destination a person has no role for is not shown. A link that is followed anyway ends on S-STA-07. Modules that a school has not enabled (textbooks, R3) are hidden.
8. **School switcher** (S-AUT-05) is in the profile menu, only for people with more than one membership (FR-USR-005).
9. **Help and the privacy notice** are in the footer of the sign-in screen and in More, in the same place on every screen (WCAG 3.2.6).

## 3. Navigation per role

"Daily task" is what the role does most often and is one tap from Home. Phone navigation lists the four bottom destinations. Everything else is under More.

| Role | Phone bottom navigation (4 + More) | Daily task (1 tap) | More contains |
|------|------------------------------------|--------------------|---------------|
| `platform_admin` | Home, Schools, Settings | Create school (S-PLT-02) | Security, notifications |
| `school_admin` | Home, People, Students, Structure | Staff list (S-ADM-01) | Roles, settings and alert thresholds (S-STU-11), school profile, audit, data export, support grant, announcements, reports |
| `head_teacher` | Home, Reports, Cases, Announcements | Head comment (S-REV-07) | Audit, attendance status, students and at-risk list (S-STU-01, S-STU-08), notifications |
| `deputy_head` | Home, Queue, Reports, Cases | Queue (S-REV-01) | Unavailability, staff attendance review, announcements, attendance status, evening report, students and at-risk list (S-STU-01, S-STU-08) |
| `chief_academic` | Home, Queue, Timetable, Reports | Queue (S-REV-01) | Cases, cover, compliance, subjects, topics, announcements |
| `assistant_academic` | Home, Lessons, Cases, Documents | Not entered periods (S-LES-01 for a teacher) | Cover proposals, reports, topics, announcements |
| `senior_discipline` | Home, Attendance, Queue, Staff | Queue (S-REV-01) | Absent students, at-risk list (S-STU-08), students (S-STU-01), duty roster, reports, announcements |
| `assistant_discipline` | Home, Attendance, Queue, Staff | Queue (S-REV-01) | Absent students, at-risk list (S-STU-08), students (S-STU-01), duty roster, reports, announcements |
| `duty_teacher` | Home, Report, Announce | Conduct report (S-COM-03) | My information, duty roster |
| `class_teacher` | Home, Attendance, Lessons, More | Take attendance (S-ATT-01) | My information, my students and at-risk list (S-STU-01, S-STU-08), stream history, announcements |
| `subject_teacher` | Home, Lessons, My information, More | Today's lessons (S-LES-01) | Documents, cases, announcements, reports (own) |
| `storekeeper` | Home, Stock, Reports, More | Add stock (S-BOK-02) | Announcements |

`school_admin` has four primary destinations because its work is setup, not daily entry. `duty_teacher` has three because the role has three functions (report, announce, read).

## 4. Home dashboard content rule

A dashboard card exists only if the role can act on it or must know it. The cards per role are in [screens/dashboards.md](screens/dashboards.md). Cards are ordered by urgency: items that block others (for example a returned record) first, information last. Cards show a count, a word and one tap target.

## 5. Screen map by group

| Group | Screens | Files |
|-------|---------|-------|
| Sign-in | S-AUT-01 to S-AUT-05 | [auth.md](screens/auth.md) |
| Dashboards | S-DSH-01 to S-DSH-12 | [dashboards.md](screens/dashboards.md) |
| Administration | S-ADM-01 to S-ADM-16 | [admin.md](screens/admin.md) |
| Platform | S-PLT-01 to S-PLT-03 | [platform.md](screens/platform.md) |
| Students | S-STU-01 to S-STU-11 | [students.md](screens/students.md) |
| Attendance | S-ATT-01 to S-ATT-07 | [attendance.md](screens/attendance.md) |
| Lessons | S-LES-01 to S-LES-07 | [lessons.md](screens/lessons.md) |
| Review and follow-up | S-REV-01 to S-REV-07 | [review-and-followup.md](screens/review-and-followup.md) |
| Communications | S-COM-01 to S-COM-04 | [communications.md](screens/communications.md) |
| Reports | S-RPT-01 to S-RPT-14 | [reports.md](screens/reports.md) |
| Textbooks | S-BOK-01 to S-BOK-03 | [textbooks.md](screens/textbooks.md) |
| System states | S-STA-01 to S-STA-10 | [system-states.md](screens/system-states.md) |
| Audit and settings | S-AUD-01, S-SET-01 to S-SET-08 | [audit-and-settings.md](screens/audit-and-settings.md) |

## 6. Coverage of the source screen list

The source (digest item 7) lists these screens. Each has a mockup, and the review added the rest of the table.

| Source screen | Where it is now |
|---------------|-----------------|
| Login | S-AUT-01, plus S-AUT-02 reset (the source had none), S-AUT-03, S-AUT-04 |
| Role dashboards | S-DSH-01 to S-DSH-12, one per canonical role |
| Admin: teachers | S-ADM-01 to S-ADM-03 |
| Admin: roles | S-ADM-04, S-ADM-05 |
| Admin: classes | S-ADM-06, S-ADM-07 |
| Admin: subjects, topics | S-ADM-08, S-ADM-09 |
| Admin: timetable | S-ADM-10, S-ADM-11 |
| Admin: duty | S-ADM-12 |
| Class attendance form | S-ATT-01, S-ATT-02, S-ATT-07 |
| Teacher attendance form | S-ATT-05, S-ATT-06 |
| Today's lessons and lesson form | S-LES-01, S-LES-02, S-LES-03 |
| Scheme of work and lesson plan | S-LES-04, S-LES-05, S-LES-06 |
| "My information" (teacher, read-only) | S-LES-07 |
| Approval queue | S-REV-01, S-REV-02 |
| Follow-up and compensation page | S-REV-03 to S-REV-06 |
| Head comments | S-REV-07 |
| Announcements | S-COM-01, S-COM-02 |
| Conduct report | S-COM-03 |
| Reports (type and date, PDF) | S-RPT-01, S-RPT-02 and the 12 layouts S-RPT-03 to S-RPT-14 |

### Added by the review

| Addition | Why | Screens |
|----------|-----|---------|
| Password reset, first sign-in, two-factor, school switch | Source had no reset and named two-factor without design | S-AUT-02 to S-AUT-05 |
| Platform admin and school creation | Source names the role and no screen | S-PLT-01 to S-PLT-03 |
| Student roll, import, rollover, calendar, terms, holidays, delegation and cover | Source had no student entity, no year or term, and a deadlock in the fallback | S-ADM-03, S-ADM-05, S-ADM-06, S-ADM-11, S-ADM-13, S-ADM-16 |
| Student register: list, profile with timeline, guardians, status events, import, history, at-risk list, derived card, thresholds | ADR-0018 makes the student the central entity | S-STU-01 to S-STU-11 (S-ADM-14 and S-ADM-15 point to them) |
| Attendance status, correction request, discipline follow-up, submission status | Revisions and the "not entered" rule | S-ATT-02 to S-ATT-04 |
| Notification list, preferences | Source names push only | S-COM-04, S-SET-03 |
| Textbook module | v7 addendum | S-BOK-01 to S-BOK-03 |
| Offline, sync, conflict, empty, loading, error, permission-denied and session states | "Offline-first" without states | S-STA-01 to S-STA-10 |
| Audit log viewer | Source had an audit table and no viewer | S-AUD-01 |
| Profile, language, security, school settings, privacy, export, support access | Languages, privacy and exit were in requirements only | S-SET-01 to S-SET-08 |
