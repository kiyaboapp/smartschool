# Personas

Personas are composite and fictional, built from the roles in [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) and the source SRS. They must be checked with real teachers before R1 (OQ-009). Names are examples only. Each persona may hold several roles.

| Persona | Roles | Day in a sentence | Main pain today | Needs from the product | Device and context |
|---------|-------|-------------------|-----------------|------------------------|--------------------|
| Mama Asha, Form II A teacher | `class_teacher`, `subject_teacher` | Takes morning roll, teaches Biology, four periods | Counting by sex and status on paper, then carrying the book to the discipline office | A two-minute attendance form, default present, totals done for her | Shared Android phone of 2 GB, mobile data bundles, weak signal in the classroom block |
| Mwalimu Juma, Physics teacher | `subject_teacher` | Teaches 18 periods a week across 4 streams | Has to report periods verbally, forgets which lesson was missed | One-tap period record, a list of what is owed | Own Android phone, 1 GB bundle per week |
| Mr. Kessy, Senior Discipline Master | `senior_discipline` | Walks the compound, collects attendance books | Waiting for class books, counting, re-adding, chasing the late streams | A list of which streams have not submitted, quick approve or return | Phone in the office, Wi-Fi sometimes |
| Mwalimu Neema, Assistant Discipline Master | `assistant_discipline` | Covers for Mr. Kessy when he is away | Not sure whether she is allowed to approve and who knows | Clear "waiting for you" list with the reason (delegation, timeout) | Phone, shared PC |
| Mwalimu Baraka, Chief Academic Master | `chief_academic` | Owns the timetable, reviews teaching | Cannot see who taught what without reading piles of books | Approval queue, coverage report, follow-up alerts | Laptop in the office, phone |
| Mwalimu Rehema, Assistant Academic Master | `assistant_academic` | Keys lesson data for colleagues, chases plans | Paper, repeated follow-up of the same teachers | Fast entry on behalf, follow-up page, overdue alerts | PC in the academic office |
| Makamu Mkuu Mr. Lyimo, Deputy Head | `deputy_head` | Runs daily discipline and covers for the academic office | Gets incomplete verbal summaries | Evening report, visibility of everything, override when others are away | Laptop and phone |
| Mkuu wa Shule Mrs. Mwakyusa, Head Teacher | `head_teacher` | Oversees the school, answers to district education office | Hears of problems late | One daily view of approved figures, open cases, ability to comment and close | Phone, sometimes PC |
| Mr. Said, Office and IT | `school_admin` | Creates accounts, fixes mistakes, prints reports | Every change is a request from someone | Clear role assignment, safe reset, import, audit | PC |
| Mwalimu Grace, Teacher on Duty | `duty_teacher` | Posts announcements, writes the daily conduct report | Hand-written report passed around | A short form for announcements and conduct | Phone |
| Mzee Joseph, Storekeeper | `storekeeper` | Counts textbooks in the store | Stock lists on paper | A simple stock list and shortfall view (R3) | PC or phone |
| Platform operator | `platform_admin` | Creates schools, supports them | Each school is different | Safe onboarding, limited and audited support access | Laptop |

## Design implications

- Most users are teachers on phones with limited data. Forms must be short, and static assets must be small (NFR-PER-002).
- Several personas hold more than one role. Screens are composed from the roles a person holds, not from a single "profile type".
- The discipline and academic offices act as reviewers and as fallbacks for each other. The "waiting for you" list must say why an item reached them (see [state-machines.md](../02-requirements/state-machines.md)).
- Leadership (head and deputy) wants summaries, not data entry. They are rarely on the system, so the evening report and the daily view must come to them.

## Anti-personas

- A parent wanting live attendance (not in scope until R3, OQ-015).
- A district officer wanting cross-school comparisons (not in scope, OQ-016).
- A student logging in (no student accounts).
