# Screen and role matrix

Which role can open which screen and what it can do there. **This matrix is generated from the `Roles` line of every wireframe** in [screens/](screens/README.md), so the two cannot drift apart. Role codes and names are exactly those of [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) (section 2). A screen that a role cannot open shows a dash. If the role opens it anyway the database refuses the data and the person sees the permission-denied screen ([S-STA-07](screens/system-states.md#s-sta-07-permission-denied-huna-ruhusa)).

Letters: C create, R read, U update, D delete (soft), S submit, A approve or return (review), X special action described on the screen. "Own" or "stream" limits (for example a class teacher sees only the assigned stream) are stated on the screen and enforced in the database (NFR-SEC-002), not shown in this table.

## Roles used as column headings

| Code | English name | Swahili label |
|------|--------------|---------------|
| `platform_admin` | Platform Administrator | Msimamizi wa Mfumo |
| `school_admin` | School Administrator | Msimamizi wa Shule |
| `head_teacher` | Head Teacher | Mkuu wa Shule |
| `deputy_head` | Deputy Head Teacher | Makamu Mkuu wa Shule |
| `chief_academic` | Chief Academic Master | Mtaaluma Mkuu |
| `assistant_academic` | Assistant Academic Master | Mtaaluma Msaidizi |
| `senior_discipline` | Senior Discipline Master | Mwalimu Mkuu wa Nidhamu |
| `assistant_discipline` | Assistant Discipline Master | Mwalimu Msaidizi wa Nidhamu |
| `duty_teacher` | Teacher on Duty | Mwalimu wa Zamu |
| `class_teacher` | Class Teacher | Mwalimu wa Darasa |
| `subject_teacher` | Subject Teacher | Mwalimu wa Somo |
| `storekeeper` | Storekeeper | Mtunza Stoo |

## Matrix

| Screen | Name | `platform_admin` | `school_admin` | `head_teacher` | `deputy_head` | `chief_academic` | `assistant_academic` | `senior_discipline` | `assistant_discipline` | `duty_teacher` | `class_teacher` | `subject_teacher` | `storekeeper` |
|---|---|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|
| [S-AUT-01](screens/auth.md#s-aut-01-sign-in-ingia) | Sign in | S | S | S | S | S | S | S | S | S | S | S | S |
| [S-AUT-02](screens/auth.md#s-aut-02-reset-password-weka-nenosiri-jipya) | Reset password | S | S | S | S | S | S | S | S | S | S | S | S |
| [S-AUT-03](screens/auth.md#s-aut-03-first-sign-in-and-privacy-notice-kuingia-mara-ya-kwanza) | First sign-in and privacy notice | S | S | S | S | S | S | S | S | S | S | S | S |
| [S-AUT-04](screens/auth.md#s-aut-04-two-factor-code-msimbo-wa-hatua-mbili) | Two-factor code | S | S | S | S | S | S | S | S | S | S | S | S |
| [S-AUT-05](screens/auth.md#s-aut-05-switch-school-badilisha-shule) | Switch school | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-DSH-01](screens/dashboards.md#s-dsh-01-dashboard-platform-administrator-msimamizi-wa-mfumo) | Dashboard: Platform Administrator | R | - | - | - | - | - | - | - | - | - | - | - |
| [S-DSH-02](screens/dashboards.md#s-dsh-02-dashboard-school-administrator-msimamizi-wa-shule) | Dashboard: School Administrator | - | R | - | - | - | - | - | - | - | - | - | - |
| [S-DSH-03](screens/dashboards.md#s-dsh-03-dashboard-head-teacher-mkuu-wa-shule) | Dashboard: Head Teacher | - | - | R | - | - | - | - | - | - | - | - | - |
| [S-DSH-04](screens/dashboards.md#s-dsh-04-dashboard-deputy-head-teacher-makamu-mkuu-wa-shule) | Dashboard: Deputy Head Teacher | - | - | - | R | - | - | - | - | - | - | - | - |
| [S-DSH-05](screens/dashboards.md#s-dsh-05-dashboard-chief-academic-master-mtaaluma-mkuu) | Dashboard: Chief Academic Master | - | - | - | - | R | - | - | - | - | - | - | - |
| [S-DSH-06](screens/dashboards.md#s-dsh-06-dashboard-assistant-academic-master-mtaaluma-msaidizi) | Dashboard: Assistant Academic Master | - | - | - | - | - | R | - | - | - | - | - | - |
| [S-DSH-07](screens/dashboards.md#s-dsh-07-dashboard-senior-discipline-master-mwalimu-mkuu-wa-nidhamu) | Dashboard: Senior Discipline Master | - | - | - | - | - | - | R | - | - | - | - | - |
| [S-DSH-08](screens/dashboards.md#s-dsh-08-dashboard-assistant-discipline-master-mwalimu-msaidizi-wa-nidhamu) | Dashboard: Assistant Discipline Master | - | - | - | - | - | - | - | R | - | - | - | - |
| [S-DSH-09](screens/dashboards.md#s-dsh-09-dashboard-teacher-on-duty-mwalimu-wa-zamu) | Dashboard: Teacher on Duty | - | - | - | - | - | - | - | - | R | - | - | - |
| [S-DSH-10](screens/dashboards.md#s-dsh-10-dashboard-class-teacher-mwalimu-wa-darasa) | Dashboard: Class Teacher | - | - | - | - | - | - | - | - | - | R | - | - |
| [S-DSH-11](screens/dashboards.md#s-dsh-11-dashboard-subject-teacher-mwalimu-wa-somo) | Dashboard: Subject Teacher | - | - | - | - | - | - | - | - | - | - | R | - |
| [S-DSH-12](screens/dashboards.md#s-dsh-12-dashboard-storekeeper-mtunza-stoo) | Dashboard: Storekeeper | - | - | - | - | - | - | - | - | - | - | - | R |
| [S-ADM-01](screens/admin.md#s-adm-01-staff-list-walimu-na-wafanyakazi) | Staff list | - | CRUD | R | R | R | R | R | R | R | - | - | - |
| [S-ADM-02](screens/admin.md#s-adm-02-create-or-edit-staff-member-ongeza-au-hariri-mfanyakazi) | Create or edit staff member | - | CRU | - | - | - | - | - | - | - | - | - | - |
| [S-ADM-03](screens/admin.md#s-adm-03-staff-import-from-csv-leta-walimu-kwa-csv) | Staff import from CSV | - | C | - | - | - | - | - | - | - | - | - | - |
| [S-ADM-04](screens/admin.md#s-adm-04-role-assignments-majukumu) | Role assignments | - | CRUD | R | R | - | - | - | - | - | - | - | - |
| [S-ADM-05](screens/admin.md#s-adm-05-unavailability-and-delegation-kutokuwepo-na-kukabidhi) | Unavailability and delegation | - | R | CRU | CRU | CRU | - | CRU | CRU | - | - | - | - |
| [S-ADM-06](screens/admin.md#s-adm-06-academic-year-and-terms-mwaka-wa-masomo-na-mihula) | Academic year and terms | - | CRU | R | R | R | R | R | R | R | R | R | R |
| [S-ADM-07](screens/admin.md#s-adm-07-classes-and-streams-madarasa-na-mikondo) | Classes and streams | - | CRUD | R | R | CRUD | R | R | R | R | R | R | R |
| [S-ADM-08](screens/admin.md#s-adm-08-subjects-masomo) | Subjects | - | CRUD | R | R | CRUD | R | R | R | R | R | R | R |
| [S-ADM-09](screens/admin.md#s-adm-09-topics-and-subtopics-mada-na-mada-ndogo) | Topics and subtopics | - | CRUD | R | R | CRUD | RU | - | - | - | - | R | - |
| [S-ADM-10](screens/admin.md#s-adm-10-period-grid-and-timetable-ratiba) | Period grid and timetable | - | CRU | R | R | CRU | R | R | R | R | R | R | - |
| [S-ADM-11](screens/admin.md#s-adm-11-timetable-cover-and-swaps-mbadala-wa-kipindi) | Timetable cover and swaps | - | CRU | R | R | CRU | C | - | - | - | R | R | - |
| [S-ADM-12](screens/admin.md#s-adm-12-duty-roster-ratiba-ya-zamu) | Duty roster | - | CRU | R | CRU | R | R | CRU | CRU | R | R | R | - |
| [S-ADM-13](screens/admin.md#s-adm-13-holidays-and-non-school-days-likizo) | Holidays and non-school days | - | CRU | R | R | R | R | R | R | R | R | R | R |
| [S-ADM-14](screens/admin.md#s-adm-14-student-roll-and-enrolment-orodha-ya-wanafunzi) | Student roll and enrolment | - | CRU | R | R | R | R | R | R | - | RU | R | - |
| [S-ADM-15](screens/admin.md#s-adm-15-student-import-from-csv-leta-wanafunzi-kwa-csv) | Student import from CSV | - | C | - | - | - | - | - | - | - | - | - | - |
| [S-ADM-16](screens/admin.md#s-adm-16-term-and-year-rollover-and-promotion-mwisho-wa-muhula-na-mwaka) | Term and year rollover and promotion | - | CRU | R | R | RU | - | - | - | - | - | - | - |
| [S-STU-01](screens/students.md#s-stu-01-student-list-orodha-ya-wanafunzi) | Student list | - | R | R | R | R | R | R | R | - | R | R | - |
| [S-STU-02](screens/students.md#s-stu-02-student-profile-and-timeline-wasifu-wa-mwanafunzi) | Student profile and timeline | - | R | R | R | R | R | R | R | - | R | R | - |
| [S-STU-03](screens/students.md#s-stu-03-add-or-edit-student-and-guardians-ongeza-au-hariri-mwanafunzi) | Add or edit student and guardians | - | CRU | - | - | - | - | - | - | - | - | - | - |
| [S-STU-04](screens/students.md#s-stu-04-record-a-status-event-and-enrolment-rekodi-tukio-la-mwanafunzi) | Record a status event and enrolment | - | C | - | - | - | - | - | - | - | - | - | - |
| [S-STU-05](screens/students.md#s-stu-05-import-students-from-a-file-leta-wanafunzi-kwa-faili) | Import students from a file | - | C | - | - | - | - | - | - | - | - | - | - |
| [S-STU-06](screens/students.md#s-stu-06-tick-the-absentees-with-context-weka-alama-kwa-wasiokuwepo) | Tick the absentees, with context | - | - | - | - | - | - | - | - | - | CUS | - | - |
| [S-STU-07](screens/students.md#s-stu-07-student-attendance-history-historia-ya-mahudhurio-ya-mwanafunzi) | Student attendance history | - | - | R | R | - | - | R | R | - | R | - | - |
| [S-STU-08](screens/students.md#s-stu-08-at-risk-list-wanafunzi-wanaohitaji-ufuatiliaji) | At-risk list | - | - | R | RX | - | - | RX | RX | - | RX | - | - |
| [S-STU-09](screens/students.md#s-stu-09-derived-statistics-card-takwimu-za-mwanafunzi) | Derived statistics card | - | - | R | R | - | - | R | R | - | R | - | - |
| [S-STU-10](screens/students.md#s-stu-10-dismiss-a-flag-ondoa-tahadhari) | Dismiss a flag | - | - | C | C | - | - | C | C | - | C | - | - |
| [S-STU-11](screens/students.md#s-stu-11-alert-thresholds-of-the-school-viwango-vya-tahadhari) | Alert thresholds of the school | - | RU | R | R | R | R | R | R | R | R | R | R |
| [S-PLT-01](screens/platform.md#s-plt-01-schools-list-shule) | Schools list | R | - | - | - | - | - | - | - | - | - | - | - |
| [S-PLT-02](screens/platform.md#s-plt-02-create-school-and-first-administrator-unda-shule) | Create school and first administrator | C | - | - | - | - | - | - | - | - | - | - | - |
| [S-PLT-03](screens/platform.md#s-plt-03-school-detail-and-status-maelezo-ya-shule) | School detail and status | RU | - | - | - | - | - | - | - | - | - | - | - |
| [S-ATT-01](screens/attendance.md#s-att-01-class-attendance-form-fomu-ya-mahudhurio-ya-darasa) | Class attendance form | - | - | - | R | - | - | R | R | - | CUS | - | - |
| [S-ATT-02](screens/attendance.md#s-att-02-attendance-status-and-correction-request-hali-na-marekebisho) | Attendance status and correction request | - | - | R | R | - | - | R | R | - | RUS | - | - |
| [S-ATT-03](screens/attendance.md#s-att-03-submission-status-by-stream-hali-ya-mahudhurio) | Submission status by stream | - | R | R | R | R | R | R | R | R | - | - | - |
| [S-ATT-04](screens/attendance.md#s-att-04-absent-students-and-discipline-follow-up-wanafunzi-wasiohudhuria) | Absent students and discipline follow-up | - | - | R | R | - | - | CRU | CRU | - | R | - | - |
| [S-ATT-05](screens/attendance.md#s-att-05-staff-attendance-entry-mahudhurio-ya-walimu) | Staff attendance entry | - | R | R | CUS | R | R | CUS | CUS | - | - | - | - |
| [S-ATT-06](screens/attendance.md#s-att-06-staff-attendance-review-ukaguzi-wa-mahudhurio-ya-walimu) | Staff attendance review | - | - | RA | RA | R | R | R | R | - | - | - | - |
| [S-ATT-07](screens/attendance.md#s-att-07-stream-attendance-history-historia-ya-mahudhurio) | Stream attendance history | - | - | R | R | - | - | R | R | - | R | - | - |
| [S-LES-01](screens/lessons.md#s-les-01-todays-lessons-vipindi-vya-leo) | Today's lessons | - | - | - | R | R | CRUS | - | - | - | R | CRUS | - |
| [S-LES-02](screens/lessons.md#s-les-02-lesson-form-fomu-ya-somo) | Lesson form | - | R | R | R | CRUS | CRUS | - | - | - | R | CRUS | - |
| [S-LES-03](screens/lessons.md#s-les-03-weekly-lesson-status-hali-ya-vipindi-wiki-hii) | Weekly lesson status | - | - | - | R | R | R | - | - | - | R | R | - |
| [S-LES-04](screens/lessons.md#s-les-04-lesson-plans-and-schemes-of-work-andalio-na-maazimio-ya-kazi) | Lesson plans and schemes of work | - | R | R | RA | RA | CRUS | - | - | - | - | CRUS | - |
| [S-LES-05](screens/lessons.md#s-les-05-upload-or-edit-document-pakia-andalio) | Upload or edit document | - | - | - | - | CUS | CUS | - | - | - | - | CUS | - |
| [S-LES-06](screens/lessons.md#s-les-06-plan-and-scheme-compliance-ufuatiliaji-wa-maandalio) | Plan and scheme compliance | - | R | R | R | R | R | - | - | - | - | - | - |
| [S-LES-07](screens/lessons.md#s-les-07-my-information-taarifa-zangu) | My information | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-REV-01](screens/review-and-followup.md#s-rev-01-approval-queue-foleni-ya-idhini) | Approval queue | - | - | RA | RA | RA | - | RA | RA | - | - | - | - |
| [S-REV-02](screens/review-and-followup.md#s-rev-02-review-detail-and-return-with-reason-kagua-na-rudisha) | Review detail and return with reason | - | - | RA | RA | RA | - | RA | RA | - | - | - | - |
| [S-REV-03](screens/review-and-followup.md#s-rev-03-missed-lesson-follow-up-list-vipindi-vilivyokosekana) | Missed-lesson follow-up list | - | R | R | R | R | CRU | - | - | - | - | R | - |
| [S-REV-04](screens/review-and-followup.md#s-rev-04-missed-lesson-case-detail-kesi-ya-kipindi-kilichokosekana) | Missed-lesson case detail | - | R | RX | RX | RX | CRUX | - | - | - | - | RX | - |
| [S-REV-05](screens/review-and-followup.md#s-rev-05-teacher-acknowledges-and-reports-make-up-thibitisha-na-ripoti-ya-fidia) | Teacher acknowledges and reports make-up | - | - | - | - | - | CRUX | - | - | - | - | RX | - |
| [S-REV-06](screens/review-and-followup.md#s-rev-06-confirm-or-waive-make-up-thibitisha-au-samehe-fidia) | Confirm or waive make-up | - | - | R | RX | RX | RX | - | - | - | - | - | - |
| [S-REV-07](screens/review-and-followup.md#s-rev-07-head-comment-and-close-maoni-ya-mkuu-wa-shule) | Head comment and close | - | - | RX | R | R | R | - | - | - | - | - | - |
| [S-COM-01](screens/communications.md#s-com-01-announcements-list-matangazo) | Announcements list | - | CRUD | CRUD | CRUD | R | R | R | R | CRU | R | R | R |
| [S-COM-02](screens/communications.md#s-com-02-compose-announcement-andika-tangazo) | Compose announcement | - | C | C | C | - | - | - | - | C | - | - | - |
| [S-COM-03](screens/communications.md#s-com-03-duty-conduct-report-ripoti-ya-zamu) | Duty conduct report | - | R | R | R | R | R | R | R | CRU | - | - | - |
| [S-COM-04](screens/communications.md#s-com-04-notification-list-arifa) | Notification list | R | R | R | R | R | R | R | R | R | R | R | R |
| [S-RPT-01](screens/reports.md#s-rpt-01-report-picker-chagua-ripoti) | Report picker | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-RPT-02](screens/reports.md#s-rpt-02-report-preview-pdf-print-and-merge-hakiki-pdf-chapa-unganisha) | Report preview, PDF, print and merge | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-RPT-03](screens/reports.md#s-rpt-03-layout-evening-report-ripoti-ya-jioni) | Layout: evening report | - | R | R | R | R | R | - | - | - | - | R | - |
| [S-RPT-04](screens/reports.md#s-rpt-04-layout-attendance-by-stream-class-or-school-mahudhurio) | Layout: attendance by stream, class or school | - | R | R | R | R | R | R | R | R | R | - | - |
| [S-RPT-05](screens/reports.md#s-rpt-05-layout-absent-students-wanafunzi-wasiohudhuria) | Layout: absent students | - | - | R | R | - | - | R | R | - | R | - | - |
| [S-RPT-06](screens/reports.md#s-rpt-06-layout-teaching-per-teacher-ufundishaji-kwa-mwalimu) | Layout: teaching per teacher | - | R | R | R | R | R | - | - | - | - | R | - |
| [S-RPT-07](screens/reports.md#s-rpt-07-layout-missed-lessons-vipindi-vilivyokosekana) | Layout: missed lessons | - | R | R | R | R | R | - | - | - | - | R | - |
| [S-RPT-08](screens/reports.md#s-rpt-08-layout-lesson-plans-and-schemes-of-work-compliance-andalio-na-maazimio) | Layout: lesson plans and schemes of work compliance | - | R | R | R | R | R | - | - | - | - | - | - |
| [S-RPT-09](screens/reports.md#s-rpt-09-layout-exercises-mazoezi) | Layout: exercises | - | R | R | R | R | R | - | - | - | - | R | - |
| [S-RPT-10](screens/reports.md#s-rpt-10-layout-topic-coverage-mada-zilizofundishwa) | Layout: topic coverage | - | R | R | R | R | R | - | - | - | - | R | - |
| [S-RPT-11](screens/reports.md#s-rpt-11-layout-staff-attendance-mahudhurio-ya-walimu) | Layout: staff attendance | - | R | R | R | R | R | R | R | - | - | R | - |
| [S-RPT-12](screens/reports.md#s-rpt-12-layout-school-conduct-ripoti-ya-nidhamu-ya-shule) | Layout: school conduct | - | R | R | R | R | R | R | R | R | - | - | - |
| [S-RPT-13](screens/reports.md#s-rpt-13-layout-summary-muhtasari-wa-shule) | Layout: summary | - | R | R | R | - | - | - | - | - | - | - | - |
| [S-RPT-14](screens/reports.md#s-rpt-14-layout-textbook-ratio-uwiano-wa-vitabu) | Layout: textbook ratio | - | R | R | R | R | R | - | - | - | - | - | R |
| [S-BOK-01](screens/textbooks.md#s-bok-01-stock-list-vitabu-vilivyopo) | Stock list | - | R | R | R | R | R | - | - | - | - | - | CRUD |
| [S-BOK-02](screens/textbooks.md#s-bok-02-add-or-edit-stock-ongeza-au-hariri-vitabu) | Add or edit stock | - | - | - | - | - | - | - | - | - | - | - | CRU |
| [S-BOK-03](screens/textbooks.md#s-bok-03-ratio-and-shortfall-by-subject-and-form-uwiano-na-upungufu) | Ratio and shortfall by subject and form | - | R | R | R | R | R | - | - | - | - | - | R |
| [S-STA-01](screens/system-states.md#s-sta-01-offline-and-sync-banner-and-queue-hali-ya-mtandao-na-foleni-ya-kutuma) | Offline and sync banner and queue | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-STA-02](screens/system-states.md#s-sta-02-conflict-already-submitted-mgongano-tayari-imetumwa) | Conflict: already submitted | - | - | - | - | RUX | RUX | RUX | RUX | - | RUX | RUX | - |
| [S-STA-03](screens/system-states.md#s-sta-03-conflict-roll-changed-mgongano-orodha-imebadilika) | Conflict: roll changed | - | - | - | - | - | R | - | - | - | RU | - | - |
| [S-STA-04](screens/system-states.md#s-sta-04-empty-states-hakuna-data-bado) | Empty states | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-STA-05](screens/system-states.md#s-sta-05-loading-states-inapakia) | Loading states | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-STA-06](screens/system-states.md#s-sta-06-error-states-hitilafu) | Error states | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-STA-07](screens/system-states.md#s-sta-07-permission-denied-huna-ruhusa) | Permission denied | - | R | R | R | R | R | R | R | R | R | R | R |
| [S-STA-08](screens/system-states.md#s-sta-08-session-network-and-school-suspended-kikao-na-hali-ya-shule) | Session, network and school suspended | R | R | R | R | R | R | R | R | R | R | R | R |
| [S-STA-09](screens/system-states.md#s-sta-09-stale-reference-data-data-ya-zamani) | Stale reference data | - | - | - | - | - | R | R | R | - | R | R | - |
| [S-STA-10](screens/system-states.md#s-sta-10-rejected-draft-haikukubaliwa) | Rejected draft | - | - | - | - | - | RU | RU | RU | - | RU | RU | - |
| [S-AUD-01](screens/audit-and-settings.md#s-aud-01-audit-log-viewer-kumbukumbu-za-ukaguzi) | Audit log viewer | - | R | R | - | - | - | - | - | - | - | - | - |
| [S-SET-01](screens/audit-and-settings.md#s-set-01-profile-and-language-wasifu-na-lugha) | Profile and language | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU |
| [S-SET-02](screens/audit-and-settings.md#s-set-02-security-password-two-factor-and-devices-usalama) | Security: password, two-factor and devices | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU |
| [S-SET-03](screens/audit-and-settings.md#s-set-03-notification-preferences-mapendeleo-ya-arifa) | Notification preferences | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU | RU |
| [S-SET-04](screens/audit-and-settings.md#s-set-04-school-profile-wasifu-wa-shule) | School profile | - | RU | R | R | R | R | R | R | R | R | R | R |
| [S-SET-05](screens/audit-and-settings.md#s-set-05-school-settings-mipangilio-ya-shule) | School settings | - | RU | R | R | - | - | - | - | - | - | - | - |
| [S-SET-06](screens/audit-and-settings.md#s-set-06-privacy-notice-and-data-requests-faragha-na-maombi-ya-data) | Privacy notice and data requests | - | RX | R | R | R | R | R | R | R | R | R | R |
| [S-SET-07](screens/audit-and-settings.md#s-set-07-data-export-and-deletion-request-hamisha-na-ombi-la-kufuta) | Data export and deletion request | - | RX | R | - | - | - | - | - | - | - | - | - |
| [S-SET-08](screens/audit-and-settings.md#s-set-08-support-access-grant-ruhusa-ya-msaada) | Support access grant | R | CRU | RX | RX | - | - | - | - | - | - | - | - |

## How to check the matrix against the permission matrix

1. Review rights (letter A) appear only for `senior_discipline`, `assistant_discipline`, `deputy_head`, `chief_academic` and `head_teacher`, the five roles with a review level in [roles-and-permissions.md section 6](../02-requirements/roles-and-permissions.md#6-approval-chains-and-the-fallback-approver-design). `assistant_academic` never has an A, and neither does `school_admin`.
2. `platform_admin` appears only on platform screens, its dashboard, the sign-in, profile, security and notification screens, the session state, and the read-only list of support grants (S-SET-08). It has no school content screen (FR-SCH-005).
3. `storekeeper` appears on the textbook screens, its dashboard, announcements and the common screens.
4. `head_teacher` has read access to approved data. Screens that show unapproved figures do not list it with figures (FR-ATT-009).

## Screens per role

| Role | Screens |
|------|---------|
| `platform_admin` | 14 |
| `school_admin` | 70 |
| `head_teacher` | 77 |
| `deputy_head` | 78 |
| `chief_academic` | 66 |
| `assistant_academic` | 66 |
| `senior_discipline` | 55 |
| `assistant_discipline` | 55 |
| `duty_teacher` | 35 |
| `class_teacher` | 51 |
| `subject_teacher` | 51 |
| `storekeeper` | 31 |
