# Internationalisation and copy

Every screen exists in English and Kiswahili (NFR-USE-001). The language is a per-user setting, stored on the profile as `sw-TZ` or `en-TZ` (draft schema, `profiles.locale`), with the school default used before sign-in. All enumerated values (roles, statuses, reasons, categories) have both labels. **The Kiswahili strings are proposals and must be checked by teachers at the pilot school before release** (same status as the [glossary](../01-vision-and-scope/glossary.md)).

## 1. Rules

1. **No string in code.** Screens use keys. A missing Kiswahili key fails the build (string coverage check, NFR-USE-001).
2. **Whole sentences, with placeholders.** Never build a sentence by joining pieces. Kiswahili word order and noun classes differ from English, so "3 items" cannot be made by appending a word to a number. Use one message per case and named placeholders, in the ICU message style.
3. **Plurals.** Swahili marks number with noun prefixes ("kipengee 1", "vipengee 3"), not with a suffix. The plural rule gives two categories (`one`, `other`, checked with `Intl.PluralRules` in Node 24, ICU 78.3). Messages with a count therefore carry both forms in each language.
4. **Roles, statuses and reasons are data.** They come from tables of keys (section 4), so a report in PDF uses the same words as the screen.
5. **Tone.** Respectful and direct. Instructions use the polite imperative ("Tafadhali ...") where a request is made, and plain imperatives on buttons ("Tuma", "Hifadhi"). No slang, no English words in Kiswahili text where a settled Kiswahili word exists. Technical English terms that teachers already use (for example "PDF", "SMS") stay.
6. **Length.** Kiswahili labels are often longer than English ones. Buttons and table headers are designed with at least 40 percent spare width and may wrap to two lines (not truncate). This is a design margin, not a measured ratio, and is confirmed with a pseudo-locale test that lengthens every string by 40 percent.
7. **Errors say what to do next** (NFR-USE-006). Every error key has an `.action` part.
8. **No personal data in keys or in notification text.** Push and SMS text never holds student names, reasons or figures ([notifications.md](../03-architecture/notifications.md)).
9. **Names are not translated.** Person, school and stream names are shown as typed. Stream names (for example "Form II A" or "Kidato II A") are built from the level code plus the stream name: level codes are translated (`level.2` is "Form II" and "Kidato II"), stream names are not.

## 2. Formats

The examples were computed with Node 24 (`Intl`, ICU 78.3) for the `sw-TZ` and `en-TZ` locales and time zone `Africa/Dar_es_Salaam`, with the test date Friday 13 March 2026, 12:05 East Africa Time.

| Item | Rule | Example, Kiswahili | Example, English |
|------|------|--------------------|------------------|
| Date in lists and forms | Day-month-year with hyphens, two digits (NFR-USE-005). The hyphen pattern is applied by the app, the locale default would use slashes (`13/03/2026`) | 13-03-2026 | 13-03-2026 |
| Date in text | Weekday, day, month name, year | Ijumaa, 13 Machi 2026 | Friday, 13 March 2026 |
| Time | 24 hour clock by default, AM and PM by user setting (NFR-USE-005). The app shows the school's time zone (UTC+3, no daylight saving, ADR-0014) | 12:05 | 12:05 |
| Week start | Monday (locale data gives Monday for `sw-TZ`) | Jumatatu | Monday |
| Weekdays | Mon to Sun | Jumatatu, Jumanne, Jumatano, Alhamisi, Ijumaa, Jumamosi, Jumapili | Monday to Sunday |
| Months | January to December | Januari, Februari, Machi, Aprili, Mei, Juni, Julai, Agosti, Septemba, Oktoba, Novemba, Desemba | English names |
| Numbers | Comma for thousands, point for decimals (the locale data gives this for both locales) | 1,234,567.89 | 1,234,567.89 |
| Percent | One decimal in reports, none on dashboard cards. The formatter writes no space before the sign. The wireframes put a space before `%` only for layout | 94.8% | 94.8% |
| Money | Not used in R1 to R3 except the SMS cap. Shilling shows as `TSh` with the locale formatter | TSh 1,500,000.00 | TSh 1,500,000.00 |
| Phone | Shown as `+255 712 345 678`, stored as E.164 (BR-037). Input accepts `0712 345 678` | +255 712 345 678 | +255 712 345 678 |
| Sex | Stored `M` or `F` (BR-016). Labels: Kiswahili K (kike), M (kiume). English F, M | K, M | F, M |
| Academic terms | Term 1, Term 2 | Muhula 1, Muhula 2 | Term 1, Term 2 |
| Class level | Form I to VI | Kidato I hadi VI | Form I to VI |

If a browser lacks locale data for `sw-TZ`, the app falls back to `sw`, then to `en`, and the date pattern above still applies. Android 8 system WebViews differ in ICU version, so the formats above are part of the low-end device test (accessibility doc section 5).

## 3. Swahili terms used consistently

The terms below are taken from the [glossary](../01-vision-and-scope/glossary.md) and [state-machines.md section 6](../02-requirements/state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics). One English concept maps to one Kiswahili term in every screen.

| English | Kiswahili | Note |
|---------|-----------|------|
| Attendance | Mahudhurio | |
| Present, Truant, Permitted, Sick | Yupo, Mtoro, Ruhusa, Mgonjwa | Counts: Waliopo, Watoro, Ruhusa, Wagonjwa |
| Absentee | Asiyehudhuria | |
| Not entered | Haijajazwa | Never "Hakuna" or "Sifuri" (zero) |
| Draft | Rasimu | |
| Pending review | Inasubiri | Short for "inasubiri ukaguzi" where space allows |
| Submitted | Imewasilishwa | Button verb: Tuma (send) or Wasilisha (submit). Screens use **Tuma** on buttons and Imewasilishwa as the state |
| Returned | Imerudishwa | Button verb: Rudisha |
| Approved | Imeidhinishwa | Button verb: Idhinisha |
| Taught, Not taught | Imefundishwa, Haikufundishwa | |
| Promised, Overdue, Compensated | Imeahidiwa, Imechelewa, Imefidiwa | |
| Closed, Waived | Imefungwa, Imesamehewa | |
| Revision | Marekebisho | |
| Override | Kuidhinisha kwa dharura | |
| Delegation | Kukasimu | |
| Fallback approver | Mkaguzi mbadala | |
| Stream | Mkondo | |
| Period | Kipindi | |
| Timetable | Ratiba | |
| Topic, Subtopic | Mada, Mada ndogo | |
| Lesson plan, Scheme of work | Andalio la somo, Maazimio ya kazi | |
| Exercise | Zoezi (plural mazoezi) | |
| Announcement | Tangazo (plural matangazo) | |
| Evening report | Ripoti ya jioni | |
| Conduct report | Ripoti ya nidhamu ya shule | |
| Duty roster | Ratiba ya zamu | |
| Notification | Arifa | |
| Audit log | Kumbukumbu za ukaguzi | |
| Settings | Mipangilio | |
| Roles | Majukumu | The twelve role labels are in section 4 |
| Sign in, Sign out | Ingia, Toka | |
| Password | Nenosiri | |
| Save, Cancel, Send, Return, Approve | Hifadhi, Ghairi, Tuma, Rudisha, Idhinisha | |
| Yes, No | Ndiyo, Hapana | |
| Student, Students | Mwanafunzi, Wanafunzi | |
| Guardian | Mlezi (plural walezi) | Used for the adult linked to the student. "Mzazi" (parent) is not used, as the person may not be a parent |
| Admission number | Namba ya usajili | |
| Transfer | Uhamisho | |
| Promote, Repeat a class | Pandisha darasa, Rudia darasa | |
| Graduate | Hitimu | |
| Timeline | Historia | |
| Summary | Muhtasari | |
| Attendance rate | Asilimia ya mahudhurio | |
| Unexcused, Excused | Bila ruhusa, Kwa ruhusa au ugonjwa | Unexcused is the status Truant. Excused is Permitted or Sick (BR-045) |
| Flag, Dismiss a flag | Tahadhari, Ondoa tahadhari | A flag is a prompt for staff, not a finding |

## 4. Enumerated values with both labels

### 4.1 Roles

Codes and English names are those of [roles-and-permissions.md](../02-requirements/roles-and-permissions.md). The label is the name shown on screens, job titles are separate free text.

| Code | English | Kiswahili |
|------|---------|-----------|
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

### 4.2 Reasons and categories

| Value | English | Kiswahili |
|-------|---------|-----------|
| `missed_reason.teacher_absent` | Teacher absent | Mwalimu hakuwepo |
| `missed_reason.teacher_late` | Teacher late | Mwalimu alichelewa |
| `missed_reason.students_absent` | Students absent | Wanafunzi hawakuwepo |
| `missed_reason.event` | School event | Tukio la shule |
| `missed_reason.exam` | Examination | Mtihani |
| `missed_reason.no_room` | No room | Hakuna chumba |
| `missed_reason.public_holiday` | Public holiday | Sikukuu ya umma |
| `missed_reason.other` | Other | Nyingine |
| `staff_absence.sick` | Sick | Mgonjwa |
| `staff_absence.permitted` | Permitted | Ruhusa |
| `staff_absence.official_duty` | Official duty | Kazi ya kiofisi |
| `staff_absence.unexcused` | Unexcused | Bila ruhusa |
| `duty_category.discipline` | Discipline | Nidhamu |
| `duty_category.cleanliness` | Cleanliness | Usafi |
| `duty_category.punctuality` | Punctuality | Kuchelewa |
| `duty_category.safety` | Safety | Usalama |
| `duty_category.facilities` | Facilities | Miundombinu |
| `duty_category.general` | General | Jumla |
| `duty_category.other` | Other | Mengineyo |
| `explanation.verbal` | Verbal | Kwa mdomo |
| `explanation.letter` | Letter | Barua |
| `doc.lesson_plan` | Lesson plan | Andalio la somo |
| `doc.scheme_of_work` | Scheme of work | Maazimio ya kazi |
| `doc.paper_only` | Paper only | Karatasi tu |
| `holiday.public` / `.school` / `.exam` | Public / School / Exam | Umma / Shule / Mtihani |

The missed reason and staff absence categories are the enumerated values of the draft schema (`missed_reason`, `staff_absence_reason`). The duty categories are the allowed values of `duty_reports.categories`. Medical detail has no key because the system has no field for it (BR-012).

### 4.3 Student statuses, events, guardians and flags

Codes are those of [state-machines.md section 7](../02-requirements/state-machines.md#7-student-status), the enumerated types in [schema.draft.sql](../04-data/schema.draft.sql) and [derived-student-measures.md](../04-data/derived-student-measures.md).

| Value | English | Kiswahili |
|-------|---------|-----------|
| `student_status.active` | Active | Anasoma |
| `student_status.transferred` | Transferred | Amehamia shule nyingine |
| `student_status.withdrawn` | Withdrawn | Ameacha shule |
| `student_status.graduated` | Graduated | Amehitimu |
| `student_status.deceased` | Deceased | Amefariki |
| `student_event.admission` | Admission | Kuandikishwa |
| `student_event.transfer_in` | Transfer in | Amehamia hapa |
| `student_event.promoted` | Promoted | Amepandishwa darasa |
| `student_event.repeated` | Repeated | Amerudia darasa |
| `student_event.transfer_out` | Transfer out | Amehama |
| `student_event.discontinued` | Discontinued | Ameacha |
| `student_event.graduated` | Graduated | Amehitimu |
| `student_event.deceased` | Deceased | Amefariki |
| `student_event.readmitted` | Readmitted | Amerudi shuleni |
| `enrol_reason.admission` | Admission | Kuandikishwa |
| `enrol_reason.promotion` | Promotion | Kupandishwa |
| `enrol_reason.repeat` | Repeat | Kurudia |
| `enrol_reason.transfer_in` | Transfer in | Kuhamia hapa |
| `enrol_reason.readmission` | Readmission | Kurudi shuleni |
| `enrol_reason.stream_change` | Stream change | Kubadilisha mkondo |
| `enrol_reason.correction` | Correction | Marekebisho |
| `guardian.mother` | Mother | Mama |
| `guardian.father` | Father | Baba |
| `guardian.grandparent` | Grandparent | Babu au bibi |
| `guardian.sibling` | Sibling | Kaka au dada |
| `guardian.aunt_uncle` | Aunt or uncle | Shangazi, mama mdogo, mjomba au baba mdogo |
| `guardian.guardian` | Guardian | Mlezi |
| `guardian.other` | Other | Mwingine |
| `flag.low_rate` | Low attendance rate | Asilimia ndogo ya mahudhurio |
| `flag.consecutive_absence` | Absent days in a row | Siku mfululizo bila kuhudhuria |
| `flag.repeated_absence` | Repeated unexcused absence | Utoro unaorudiwa |
| `flag.truancy_pattern` | Truancy on the same weekday | Utoro wa siku moja ya wiki |
| `flag.declining_trend` | Attendance going down | Mahudhurio yanashuka |
| `stu.prompt` | A prompt for staff, not a finding about the child. | Kidokezo kwa walimu, si hukumu kuhusu mtoto. |
| `stu.punctuality` | Punctuality: not measured. | Kuchelewa shuleni: hakipimwi. |
| `stu.frommarks` | From the marks you can see. | Kutoka kwa mahudhurio unayoweza kuona. |

Enrolment reasons and event kinds share some words on purpose: an event is what happened, an enrolment reason is why a row of the roll was added. The student-level Kiswahili strings are proposals marked `needs-review` (section 6).

## 5. Key table (selected, the screens use more)

Key names follow `area.screen.element`. The table lists the strings of the four screens that have full Kiswahili wireframes plus the shared states, so the wireframes can be checked against it.

| Key | English | Kiswahili |
|-----|---------|-----------|
| `auth.signin.title` | Sign in | Ingia |
| `auth.signin.identifier` | Phone number or email | Namba ya simu au barua pepe |
| `auth.signin.password` | Password | Nenosiri |
| `auth.signin.show` | Show | Onyesha |
| `auth.signin.remember` | Remember this device (30 days) | Kumbuka kifaa hiki (siku 30) |
| `auth.signin.submit` | SIGN IN | INGIA |
| `auth.signin.forgot` | Forgot password? | Umesahau nenosiri? |
| `auth.signin.noaccount` | No account? Ask your school office. | Huna akaunti? Muulize ofisi ya shule. |
| `auth.signin.locked` | Too many tries. Wait 2 minutes or reset your password. | Umejaribu mara nyingi. Subiri dakika 2 au weka nenosiri jipya. |
| `auth.signin.suspended` | This account cannot sign in. Ask your school office. | Akaunti hii haiwezi kuingia. Muulize ofisi ya shule. |
| `auth.reset.sent` | If the account exists, a code was sent. | Kama akaunti ipo, msimbo umetumwa. |
| `att.form.title` | Class attendance | Mahudhurio ya darasa |
| `att.form.hint` | Tap a name only if the student is NOT present. | Gusa jina la mwanafunzi ASIYEKUWEPO tu. |
| `att.status.present` | Present | Yupo |
| `att.status.truant` | Truant | Mtoro |
| `att.status.permitted` | Permitted | Ruhusa |
| `att.status.sick` | Sick | Mgonjwa |
| `att.livecount.title` | Live count | Hesabu ya papo hapo |
| `att.livecount.enrolled` | Enrolled | Walioandikishwa |
| `att.livecount.check` | Check | Ukaguzi |
| `att.form.savedraft` | SAVE DRAFT | HIFADHI RASIMU |
| `att.form.submit` | SUBMIT ({n} absent) | TUMA (wasiopo {n}) |
| `att.form.confirm_all_present` | All {n} present? | Wote {n} wapo? |
| `att.form.holiday` | This is a holiday. Attendance is not taken. | Leo ni likizo. Mahudhurio hayachukuliwi. |
| `rev.queue.title` | Approval queue | Foleni ya idhini |
| `rev.queue.tab.toreview` | To review | Za kukagua |
| `rev.queue.tab.done` | Reviewed today | Zilizokaguliwa leo |
| `rev.queue.why` | Why you | Kwa nini wewe |
| `rev.queue.why.normal` | normal | kawaida |
| `rev.queue.why.timeout` | timeout, level {n} | muda umepita, ngazi {n} |
| `rev.queue.why.delegation` | delegation | umekabidhiwa |
| `rev.queue.why.exclusion` | exclusion | mwandishi hawezi kukagua |
| `rev.queue.why.vacant` | role vacant | jukumu halina mtu |
| `rev.return.title` | Return to {name} | Rudisha kwa {name} |
| `rev.return.reason` | Reason (at least 10 characters) | Sababu (angalau herufi 10) |
| `rev.return.nochange` | You cannot change these figures. | Huwezi kubadilisha takwimu hizi. |
| `rev.already` | Already reviewed by {name} at {time}. Nothing was changed. | Tayari imekaguliwa na {name} saa {time}. Hakuna kilichobadilishwa. |
| `fup.list.title` | Missed lessons | Vipindi vilivyokosekana |
| `fup.step.recorded` | Recorded | Imerekodiwa |
| `fup.step.explanation` | Explanation received | Maelezo yamepokelewa |
| `fup.step.promised` | Promised | Imeahidiwa |
| `fup.step.makeup_reported` | Make-up reported | Fidia imeripotiwa |
| `fup.step.compensated` | Compensated | Imefidiwa |
| `fup.step.closed` | Closed | Imefungwa |
| `fup.promise.future` | Must be in the future. | Lazima iwe siku ijayo. |
| `fup.badge.compensated` | compensated on {date} | imefidiwa tarehe {date} |
| `period.status.upcoming` | Upcoming | Inakuja |
| `period.status.not_entered` | Not entered | Haijajazwa |
| `period.status.draft` | Draft | Rasimu |
| `period.status.pending` | Pending review | Inasubiri |
| `period.status.returned` | Returned | Imerudishwa |
| `period.status.taught` | Taught | Imefundishwa |
| `period.status.not_taught` | Not taught | Haikufundishwa |
| `period.status.holiday` | Holiday | Likizo |
| `sync.localdraft` | Draft on this phone | Rasimu kwenye simu hii |
| `sync.queued` | Waiting for network | Inasubiri mtandao |
| `sync.sending` | Sending | Inatumwa |
| `sync.retry` | Will retry | Itajaribu tena |
| `sync.conflict` | Needs your decision | Inahitaji uamuzi wako |
| `sync.rejected` | Not accepted, see reason | Haikukubaliwa |
| `sync.accepted` | Sent | Imetumwa |
| `sync.offline.banner` | No network. You can keep working. | Hakuna mtandao. Endelea kufanya kazi. |
| `sync.offline.waiting` | No network. {n} items will be sent when it returns. | Hakuna mtandao. Vitu {n} vitatumwa mtandao ukirudi. |
| `empty.queue.title` | Nothing to review | Hakuna cha kukagua |
| `empty.queue.body` | New items appear here when a teacher submits. | Vipengee vipya vitaonekana hapa mwalimu akiwasilisha. |
| `error.network.title` | Could not reach the server | Seva haipatikani |
| `error.network.action` | Your changes are not lost. Check your network and try again. | Mabadiliko yako hayajapotea. Angalia mtandao kisha ujaribu tena. |
| `error.server.title` | Something went wrong on our side | Hitilafu imetokea upande wetu |
| `denied.title` | You do not have access | Huna ruhusa |
| `denied.action` | Think this is wrong? Ask the school administrator to check your roles. | Unaona si sahihi? Muulize msimamizi wa shule akague majukumu yako. |
| `common.retry` | Retry | Jaribu tena |
| `common.cancel` | Cancel | Ghairi |
| `common.save` | Save | Hifadhi |
| `common.back` | Back | Rudi |

### Strings in notifications

Push and SMS have no names or figures ([notifications.md](../03-architecture/notifications.md)). Examples, with the stream name only:

| Key | English | Kiswahili |
|-----|---------|-----------|
| `ntf.returned` | Attendance for {stream} was returned. Open SmartSchool. | Mahudhurio ya {stream} yamerudishwa. Fungua SmartSchool. |
| `ntf.review_needed` | {n} items are waiting for your review. Open SmartSchool. | Vipengee {n} vinasubiri ukaguzi wako. Fungua SmartSchool. |
| `ntf.overdue` | A make-up lesson is overdue. Open SmartSchool. | Kipindi cha kufidia kimechelewa. Fungua SmartSchool. |
| `ntf.evening` | The evening report is ready. | Ripoti ya jioni iko tayari. |

## 6. Copy review process

1. Engineering writes the English key and string. A Kiswahili proposal is written with it and marked `needs-review`.
2. Before the pilot, two teachers of the pilot school review all strings on the four key screens, then the rest. Changes are recorded in the string file history.
3. A string changes only through the string file. Screens and PDFs read the same file.
4. Open: who owns Kiswahili copy after the pilot ([OQ-031](../01-vision-and-scope/open-questions.md)). Proposed default: the product owner, with a school contact for review.
