# Screens

108 screens in 13 files. Each screen has an ASCII wireframe in a fenced `text` block, and the fields, validations, actions, roles and requirement IDs that belong to it. The screens are the design input for the build. They are not pixel designs.

## How to read a screen

Every screen section has the same parts:

| Part | Meaning |
|------|---------|
| Heading | Screen ID, English name, Kiswahili name in brackets. The ID is stable. Other documents link to it |
| Release | R1 pilot (web, online), R2 hardening (Android, offline, notifications, PDF), R3 extensions (see [functional.md](../../02-requirements/functional.md)) |
| Roles | Role codes from [roles-and-permissions.md](../../02-requirements/roles-and-permissions.md) with the letters C create, R read, U update, D delete (soft), S submit, A approve or return (review), X special action described in the text. `ALLSCHOOL` means the eleven school roles. This line is the source of [screen-role-matrix.md](../screen-role-matrix.md) |
| FR | Requirement IDs. Every `FR-` ID exists in [functional.md](../../02-requirements/functional.md). Other IDs (BR, NFR, AT, OQ) exist in their files |
| Wireframe | Mobile wireframes are 42 characters wide (a 360 dp phone). Desktop and report layouts are wider. Markers: `[ Text ]` button or field, `(o)` chosen radio, `( )` radio, `[x]` ticked box, `(!)` warning sign, `[ok]` success sign, `v` dropdown |
| Fields, Validations, Actions | What the person enters or sees, what the system checks before accepting it, and what they can do |

Example data are invented. Dates use 13-03-2026 (a Friday) as "today". Names are invented. Period times and public holiday dates are examples that each school replaces.

Wireframes show a state, not every state. The states that every screen needs (loading, empty, error, permission denied, offline) are in [system-states.md](system-states.md).

## Kiswahili variants

Full English and Kiswahili wireframes exist for the four screens that the UX plan requires: sign in (S-AUT-01), class attendance form (S-ATT-01), approval queue (S-REV-01) and missed-lesson follow-up (S-REV-03, S-REV-04). Further Kiswahili variants: all eleven student screens in [students.md](students.md) (S-STU-01 to S-STU-11), S-REV-02, S-REV-07, S-COM-03, S-RPT-01, S-STA-01, S-STA-02, S-SET-01. Every other screen is built from the string keys in [i18n-and-copy.md](../i18n-and-copy.md), so it exists in both languages at build time (NFR-USE-001), and the bracketed name in the heading is the Kiswahili title.

## Index

| Screen | English name | Kiswahili name | Release | Wireframe languages |
|--------|--------------|----------------|---------|---------------------|
| [S-AUT-01](auth.md#s-aut-01-sign-in-ingia) | Sign in | Ingia | R1 | EN, SW |
| [S-AUT-02](auth.md#s-aut-02-reset-password-weka-nenosiri-jipya) | Reset password | Weka nenosiri jipya | R1 | EN |
| [S-AUT-03](auth.md#s-aut-03-first-sign-in-and-privacy-notice-kuingia-mara-ya-kwanza) | First sign-in and privacy notice | Kuingia mara ya kwanza | R1 | EN |
| [S-AUT-04](auth.md#s-aut-04-two-factor-code-msimbo-wa-hatua-mbili) | Two-factor code | Msimbo wa hatua mbili | R1/R2 | EN |
| [S-AUT-05](auth.md#s-aut-05-switch-school-badilisha-shule) | Switch school | Badilisha shule | R2 | EN |
| [S-DSH-01](dashboards.md#s-dsh-01-dashboard-platform-administrator-msimamizi-wa-mfumo) | Dashboard: Platform Administrator | Msimamizi wa Mfumo | R1 | EN |
| [S-DSH-02](dashboards.md#s-dsh-02-dashboard-school-administrator-msimamizi-wa-shule) | Dashboard: School Administrator | Msimamizi wa Shule | R1 | EN |
| [S-DSH-03](dashboards.md#s-dsh-03-dashboard-head-teacher-mkuu-wa-shule) | Dashboard: Head Teacher | Mkuu wa Shule | R1 | EN |
| [S-DSH-04](dashboards.md#s-dsh-04-dashboard-deputy-head-teacher-makamu-mkuu-wa-shule) | Dashboard: Deputy Head Teacher | Makamu Mkuu wa Shule | R1 | EN |
| [S-DSH-05](dashboards.md#s-dsh-05-dashboard-chief-academic-master-mtaaluma-mkuu) | Dashboard: Chief Academic Master | Mtaaluma Mkuu | R1 | EN |
| [S-DSH-06](dashboards.md#s-dsh-06-dashboard-assistant-academic-master-mtaaluma-msaidizi) | Dashboard: Assistant Academic Master | Mtaaluma Msaidizi | R1 | EN |
| [S-DSH-07](dashboards.md#s-dsh-07-dashboard-senior-discipline-master-mwalimu-mkuu-wa-nidhamu) | Dashboard: Senior Discipline Master | Mwalimu Mkuu wa Nidhamu | R1 | EN |
| [S-DSH-08](dashboards.md#s-dsh-08-dashboard-assistant-discipline-master-mwalimu-msaidizi-wa-nidhamu) | Dashboard: Assistant Discipline Master | Mwalimu Msaidizi wa Nidhamu | R1 | EN |
| [S-DSH-09](dashboards.md#s-dsh-09-dashboard-teacher-on-duty-mwalimu-wa-zamu) | Dashboard: Teacher on Duty | Mwalimu wa Zamu | R1 | EN |
| [S-DSH-10](dashboards.md#s-dsh-10-dashboard-class-teacher-mwalimu-wa-darasa) | Dashboard: Class Teacher | Mwalimu wa Darasa | R1 | EN |
| [S-DSH-11](dashboards.md#s-dsh-11-dashboard-subject-teacher-mwalimu-wa-somo) | Dashboard: Subject Teacher | Mwalimu wa Somo | R1 | EN |
| [S-DSH-12](dashboards.md#s-dsh-12-dashboard-storekeeper-mtunza-stoo) | Dashboard: Storekeeper | Mtunza Stoo | R3 | EN |
| [S-ADM-01](admin.md#s-adm-01-staff-list-walimu-na-wafanyakazi) | Staff list | Walimu na wafanyakazi | R1 | EN |
| [S-ADM-02](admin.md#s-adm-02-create-or-edit-staff-member-ongeza-au-hariri-mfanyakazi) | Create or edit staff member | Ongeza au hariri mfanyakazi | R1 | EN |
| [S-ADM-03](admin.md#s-adm-03-staff-import-from-csv-leta-walimu-kwa-csv) | Staff import from CSV | Leta walimu kwa CSV | R2 | EN |
| [S-ADM-04](admin.md#s-adm-04-role-assignments-majukumu) | Role assignments | Majukumu | R1 | EN |
| [S-ADM-05](admin.md#s-adm-05-unavailability-and-delegation-kutokuwepo-na-kukabidhi) | Unavailability and delegation | Kutokuwepo na kukabidhi | R1 | EN |
| [S-ADM-06](admin.md#s-adm-06-academic-year-and-terms-mwaka-wa-masomo-na-mihula) | Academic year and terms | Mwaka wa masomo na mihula | R1 | EN |
| [S-ADM-07](admin.md#s-adm-07-classes-and-streams-madarasa-na-mikondo) | Classes and streams | Madarasa na mikondo | R1 | EN |
| [S-ADM-08](admin.md#s-adm-08-subjects-masomo) | Subjects | Masomo | R1 | EN |
| [S-ADM-09](admin.md#s-adm-09-topics-and-subtopics-mada-na-mada-ndogo) | Topics and subtopics | Mada na mada ndogo | R1 | EN |
| [S-ADM-10](admin.md#s-adm-10-period-grid-and-timetable-ratiba) | Period grid and timetable | Ratiba | R1 | EN |
| [S-ADM-11](admin.md#s-adm-11-timetable-cover-and-swaps-mbadala-wa-kipindi) | Timetable cover and swaps | Mbadala wa kipindi | R2 | EN |
| [S-ADM-12](admin.md#s-adm-12-duty-roster-ratiba-ya-zamu) | Duty roster | Ratiba ya zamu | R1 | EN |
| [S-ADM-13](admin.md#s-adm-13-holidays-and-non-school-days-likizo) | Holidays and non-school days | Likizo | R1 | EN |
| [S-ADM-14](admin.md#s-adm-14-student-roll-and-enrolment-orodha-ya-wanafunzi) | Student roll and enrolment | Orodha ya wanafunzi | R1 | EN |
| [S-ADM-15](admin.md#s-adm-15-student-import-from-csv-leta-wanafunzi-kwa-csv) | Student import from CSV | Leta wanafunzi kwa CSV | R1 | EN |
| [S-ADM-16](admin.md#s-adm-16-term-and-year-rollover-and-promotion-mwisho-wa-muhula-na-mwaka) | Term and year rollover and promotion | Mwisho wa muhula na mwaka | R2 | EN |
| [S-STU-01](students.md#s-stu-01-student-list-orodha-ya-wanafunzi) | Student list | Orodha ya wanafunzi | R1 | EN, SW |
| [S-STU-02](students.md#s-stu-02-student-profile-and-timeline-wasifu-wa-mwanafunzi) | Student profile and timeline | Wasifu wa mwanafunzi | R1 | EN, SW |
| [S-STU-03](students.md#s-stu-03-add-or-edit-student-and-guardians-ongeza-au-hariri-mwanafunzi) | Add or edit student and guardians | Ongeza au hariri mwanafunzi | R1 | EN, SW |
| [S-STU-04](students.md#s-stu-04-record-a-status-event-and-enrolment-rekodi-tukio-la-mwanafunzi) | Record a status event and enrolment | Rekodi tukio la mwanafunzi | R1 | EN, SW |
| [S-STU-05](students.md#s-stu-05-import-students-from-a-file-leta-wanafunzi-kwa-faili) | Import students from a file | Leta wanafunzi kwa faili | R1 | EN, SW |
| [S-STU-06](students.md#s-stu-06-tick-the-absentees-with-context-weka-alama-kwa-wasiokuwepo) | Tick the absentees, with context | Weka alama kwa wasiokuwepo | R1 | EN, SW |
| [S-STU-07](students.md#s-stu-07-student-attendance-history-historia-ya-mahudhurio-ya-mwanafunzi) | Student attendance history | Historia ya mahudhurio ya mwanafunzi | R1 | EN, SW |
| [S-STU-08](students.md#s-stu-08-at-risk-list-wanafunzi-wanaohitaji-ufuatiliaji) | At-risk list | Wanafunzi wanaohitaji ufuatiliaji | R1 | EN, SW |
| [S-STU-09](students.md#s-stu-09-derived-statistics-card-takwimu-za-mwanafunzi) | Derived statistics card | Takwimu za mwanafunzi | R1 | EN, SW |
| [S-STU-10](students.md#s-stu-10-dismiss-a-flag-ondoa-tahadhari) | Dismiss a flag | Ondoa tahadhari | R1 | EN, SW |
| [S-STU-11](students.md#s-stu-11-alert-thresholds-of-the-school-viwango-vya-tahadhari) | Alert thresholds of the school | Viwango vya tahadhari | R1 | EN, SW |
| [S-PLT-01](platform.md#s-plt-01-schools-list-shule) | Schools list | Shule | R1 | EN |
| [S-PLT-02](platform.md#s-plt-02-create-school-and-first-administrator-unda-shule) | Create school and first administrator | Unda shule | R1 | EN |
| [S-PLT-03](platform.md#s-plt-03-school-detail-and-status-maelezo-ya-shule) | School detail and status | Maelezo ya shule | R1/R2 | EN |
| [S-ATT-01](attendance.md#s-att-01-class-attendance-form-fomu-ya-mahudhurio-ya-darasa) | Class attendance form | Fomu ya mahudhurio ya darasa | R1/R2 | EN, SW |
| [S-ATT-02](attendance.md#s-att-02-attendance-status-and-correction-request-hali-na-marekebisho) | Attendance status and correction request | Hali na marekebisho | R1 | EN |
| [S-ATT-03](attendance.md#s-att-03-submission-status-by-stream-hali-ya-mahudhurio) | Submission status by stream | Hali ya mahudhurio | R1 | EN |
| [S-ATT-04](attendance.md#s-att-04-absent-students-and-discipline-follow-up-wanafunzi-wasiohudhuria) | Absent students and discipline follow-up | Wanafunzi wasiohudhuria | R1/R2 | EN |
| [S-ATT-05](attendance.md#s-att-05-staff-attendance-entry-mahudhurio-ya-walimu) | Staff attendance entry | Mahudhurio ya walimu | R1 | EN |
| [S-ATT-06](attendance.md#s-att-06-staff-attendance-review-ukaguzi-wa-mahudhurio-ya-walimu) | Staff attendance review | Ukaguzi wa mahudhurio ya walimu | R1 | EN |
| [S-ATT-07](attendance.md#s-att-07-stream-attendance-history-historia-ya-mahudhurio) | Stream attendance history | Historia ya mahudhurio | R1 | EN |
| [S-LES-01](lessons.md#s-les-01-todays-lessons-vipindi-vya-leo) | Today's lessons | Vipindi vya leo | R1/R2 | EN |
| [S-LES-02](lessons.md#s-les-02-lesson-form-fomu-ya-somo) | Lesson form | Fomu ya somo | R1 | EN |
| [S-LES-03](lessons.md#s-les-03-weekly-lesson-status-hali-ya-vipindi-wiki-hii) | Weekly lesson status | Hali ya vipindi wiki hii | R1 | EN |
| [S-LES-04](lessons.md#s-les-04-lesson-plans-and-schemes-of-work-andalio-na-maazimio-ya-kazi) | Lesson plans and schemes of work | Andalio na maazimio ya kazi | R1 | EN |
| [S-LES-05](lessons.md#s-les-05-upload-or-edit-document-pakia-andalio) | Upload or edit document | Pakia andalio | R1/R3 | EN |
| [S-LES-06](lessons.md#s-les-06-plan-and-scheme-compliance-ufuatiliaji-wa-maandalio) | Plan and scheme compliance | Ufuatiliaji wa maandalio | R1 | EN |
| [S-LES-07](lessons.md#s-les-07-my-information-taarifa-zangu) | My information | Taarifa zangu | R1 | EN |
| [S-REV-01](review-and-followup.md#s-rev-01-approval-queue-foleni-ya-idhini) | Approval queue | Foleni ya idhini | R1 | EN, SW |
| [S-REV-02](review-and-followup.md#s-rev-02-review-detail-and-return-with-reason-kagua-na-rudisha) | Review detail and return with reason | Kagua na rudisha | R1 | EN, SW |
| [S-REV-03](review-and-followup.md#s-rev-03-missed-lesson-follow-up-list-vipindi-vilivyokosekana) | Missed-lesson follow-up list | Vipindi vilivyokosekana | R1 | EN, SW |
| [S-REV-04](review-and-followup.md#s-rev-04-missed-lesson-case-detail-kesi-ya-kipindi-kilichokosekana) | Missed-lesson case detail | Kesi ya kipindi kilichokosekana | R1 | EN, SW |
| [S-REV-05](review-and-followup.md#s-rev-05-teacher-acknowledges-and-reports-make-up-thibitisha-na-ripoti-ya-fidia) | Teacher acknowledges and reports make-up | Thibitisha na ripoti ya fidia | R1 | EN |
| [S-REV-06](review-and-followup.md#s-rev-06-confirm-or-waive-make-up-thibitisha-au-samehe-fidia) | Confirm or waive make-up | Thibitisha au samehe fidia | R1 | EN |
| [S-REV-07](review-and-followup.md#s-rev-07-head-comment-and-close-maoni-ya-mkuu-wa-shule) | Head comment and close | Maoni ya Mkuu wa Shule | R1 | EN, SW |
| [S-COM-01](communications.md#s-com-01-announcements-list-matangazo) | Announcements list | Matangazo | R1 | EN |
| [S-COM-02](communications.md#s-com-02-compose-announcement-andika-tangazo) | Compose announcement | Andika tangazo | R1 | EN |
| [S-COM-03](communications.md#s-com-03-duty-conduct-report-ripoti-ya-zamu) | Duty conduct report | Ripoti ya zamu | R1/R2 | EN, SW |
| [S-COM-04](communications.md#s-com-04-notification-list-arifa) | Notification list | Arifa | R1/R2 | EN |
| [S-RPT-01](reports.md#s-rpt-01-report-picker-chagua-ripoti) | Report picker | Chagua ripoti | R1 | EN, SW |
| [S-RPT-02](reports.md#s-rpt-02-report-preview-pdf-print-and-merge-hakiki-pdf-chapa-unganisha) | Report preview, PDF, print and merge | Hakiki, PDF, chapa, unganisha | R1/R2 | EN |
| [S-RPT-03](reports.md#s-rpt-03-layout-evening-report-ripoti-ya-jioni) | Layout: evening report | Ripoti ya jioni | R1 | EN |
| [S-RPT-04](reports.md#s-rpt-04-layout-attendance-by-stream-class-or-school-mahudhurio) | Layout: attendance by stream, class or school | Mahudhurio | R1 | EN |
| [S-RPT-05](reports.md#s-rpt-05-layout-absent-students-wanafunzi-wasiohudhuria) | Layout: absent students | Wanafunzi wasiohudhuria | R1 | EN |
| [S-RPT-06](reports.md#s-rpt-06-layout-teaching-per-teacher-ufundishaji-kwa-mwalimu) | Layout: teaching per teacher | Ufundishaji kwa mwalimu | R1 | EN |
| [S-RPT-07](reports.md#s-rpt-07-layout-missed-lessons-vipindi-vilivyokosekana) | Layout: missed lessons | Vipindi vilivyokosekana | R1 | EN |
| [S-RPT-08](reports.md#s-rpt-08-layout-lesson-plans-and-schemes-of-work-compliance-andalio-na-maazimio) | Layout: lesson plans and schemes of work compliance | Andalio na maazimio | R1 | EN |
| [S-RPT-09](reports.md#s-rpt-09-layout-exercises-mazoezi) | Layout: exercises | Mazoezi | R1 | EN |
| [S-RPT-10](reports.md#s-rpt-10-layout-topic-coverage-mada-zilizofundishwa) | Layout: topic coverage | Mada zilizofundishwa | R1 | EN |
| [S-RPT-11](reports.md#s-rpt-11-layout-staff-attendance-mahudhurio-ya-walimu) | Layout: staff attendance | Mahudhurio ya walimu | R1 | EN |
| [S-RPT-12](reports.md#s-rpt-12-layout-school-conduct-ripoti-ya-nidhamu-ya-shule) | Layout: school conduct | Ripoti ya nidhamu ya shule | R1 | EN |
| [S-RPT-13](reports.md#s-rpt-13-layout-summary-muhtasari-wa-shule) | Layout: summary | Muhtasari wa shule | R1 | EN |
| [S-RPT-14](reports.md#s-rpt-14-layout-textbook-ratio-uwiano-wa-vitabu) | Layout: textbook ratio | Uwiano wa vitabu | R3 | EN |
| [S-BOK-01](textbooks.md#s-bok-01-stock-list-vitabu-vilivyopo) | Stock list | Vitabu vilivyopo | R3 | EN |
| [S-BOK-02](textbooks.md#s-bok-02-add-or-edit-stock-ongeza-au-hariri-vitabu) | Add or edit stock | Ongeza au hariri vitabu | R3 | EN |
| [S-BOK-03](textbooks.md#s-bok-03-ratio-and-shortfall-by-subject-and-form-uwiano-na-upungufu) | Ratio and shortfall by subject and form | Uwiano na upungufu | R3 | EN |
| [S-STA-01](system-states.md#s-sta-01-offline-and-sync-banner-and-queue-hali-ya-mtandao-na-foleni-ya-kutuma) | Offline and sync banner and queue | Hali ya mtandao na foleni ya kutuma | R1/R2 | EN, SW |
| [S-STA-02](system-states.md#s-sta-02-conflict-already-submitted-mgongano-tayari-imetumwa) | Conflict: already submitted | Mgongano: tayari imetumwa | R2 | EN, SW |
| [S-STA-03](system-states.md#s-sta-03-conflict-roll-changed-mgongano-orodha-imebadilika) | Conflict: roll changed | Mgongano: orodha imebadilika | R2 | EN |
| [S-STA-04](system-states.md#s-sta-04-empty-states-hakuna-data-bado) | Empty states | Hakuna data bado | R1 | EN |
| [S-STA-05](system-states.md#s-sta-05-loading-states-inapakia) | Loading states | Inapakia | R1 | EN |
| [S-STA-06](system-states.md#s-sta-06-error-states-hitilafu) | Error states | Hitilafu | R1 | EN |
| [S-STA-07](system-states.md#s-sta-07-permission-denied-huna-ruhusa) | Permission denied | Huna ruhusa | R1 | EN |
| [S-STA-08](system-states.md#s-sta-08-session-network-and-school-suspended-kikao-na-hali-ya-shule) | Session, network and school suspended | Kikao na hali ya shule | R1 | EN |
| [S-STA-09](system-states.md#s-sta-09-stale-reference-data-data-ya-zamani) | Stale reference data | Data ya zamani | R2 | EN |
| [S-STA-10](system-states.md#s-sta-10-rejected-draft-haikukubaliwa) | Rejected draft | Haikukubaliwa | R2 | EN |
| [S-AUD-01](audit-and-settings.md#s-aud-01-audit-log-viewer-kumbukumbu-za-ukaguzi) | Audit log viewer | Kumbukumbu za ukaguzi | R1 | EN |
| [S-SET-01](audit-and-settings.md#s-set-01-profile-and-language-wasifu-na-lugha) | Profile and language | Wasifu na lugha | R1 | EN, SW |
| [S-SET-02](audit-and-settings.md#s-set-02-security-password-two-factor-and-devices-usalama) | Security: password, two-factor and devices | Usalama | R1/R2 | EN |
| [S-SET-03](audit-and-settings.md#s-set-03-notification-preferences-mapendeleo-ya-arifa) | Notification preferences | Mapendeleo ya arifa | R2 | EN |
| [S-SET-04](audit-and-settings.md#s-set-04-school-profile-wasifu-wa-shule) | School profile | Wasifu wa shule | R1 | EN |
| [S-SET-05](audit-and-settings.md#s-set-05-school-settings-mipangilio-ya-shule) | School settings | Mipangilio ya shule | R1 | EN |
| [S-SET-06](audit-and-settings.md#s-set-06-privacy-notice-and-data-requests-faragha-na-maombi-ya-data) | Privacy notice and data requests | Faragha na maombi ya data | R1/R2 | EN |
| [S-SET-07](audit-and-settings.md#s-set-07-data-export-and-deletion-request-hamisha-na-ombi-la-kufuta) | Data export and deletion request | Hamisha na ombi la kufuta | R2 | EN |
| [S-SET-08](audit-and-settings.md#s-set-08-support-access-grant-ruhusa-ya-msaada) | Support access grant | Ruhusa ya msaada | R2 | EN |

## Files

| File | Group | Screens |
|------|-------|---------|
| [auth.md](auth.md) | Sign-in, reset and first use | 5 |
| [dashboards.md](dashboards.md) | Role dashboards | 12 |
| [admin.md](admin.md) | School administration | 16 |
| [platform.md](platform.md) | Platform administration | 3 |
| [students.md](students.md) | Students, guardians, history and derived measures | 11 |
| [attendance.md](attendance.md) | Attendance | 7 |
| [lessons.md](lessons.md) | Lessons, plans and My information | 7 |
| [review-and-followup.md](review-and-followup.md) | Approval queue and missed-lesson follow-up | 7 |
| [communications.md](communications.md) | Announcements, conduct report, notifications | 4 |
| [reports.md](reports.md) | Reports | 14 |
| [textbooks.md](textbooks.md) | Textbook module | 3 |
| [system-states.md](system-states.md) | Offline, sync, conflict and system states | 10 |
| [audit-and-settings.md](audit-and-settings.md) | Audit log, profile, security and settings | 9 |
