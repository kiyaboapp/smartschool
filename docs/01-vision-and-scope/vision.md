# Vision

## One sentence

SmartSchool lets a Tanzanian secondary school see, every day and without chasing paper, which students came, which lessons were taught, and which lessons still owe a make-up.

## The problem

In a typical secondary school the daily facts live in exercise books, registers and on WhatsApp. The head, deputy and academic office learn about missed lessons and absent students late, in different formats, and often verbally. Three things get lost:

1. **Whether a lesson happened.** A blank in a register could mean "not taught", "taught but not written" or "not checked". Nobody can tell which.
2. **Who has reviewed what.** Attendance and teaching records are checked by different officers. When one is away the check is skipped or done informally.
3. **Follow-through.** A missed lesson should lead to an explanation, a promised make-up and a confirmation. Today the promise is rarely tracked.

## The product

A web and Android application, in Kiswahili and English, used by teachers and school leaders:

- Class teachers record student attendance per stream each day.
- Teachers record what each timetabled period covered (taught or not taught, topic, exercise).
- Discipline and academic masters review the records. Deputy head and head see approved figures and the open problems.
- Missed lessons become cases with an explanation, a promise, a make-up and a confirmation.
- Reports (daily, weekly, term, year), including an evening report of what is still missing, replace hand-compiled summaries.

The design is built for weak networks, shared low-end Android phones, and small schools where one person holds several duties.

## Principles

| Principle | What it means in practice |
|-----------|---------------------------|
| Tell the truth about gaps | "Not entered" is never shown as "not taught" or as zero absent. See [ADR-0004](../decisions/0004-not-entered-semantics.md). |
| Review is separate from entry | Nobody approves their own record. Fallback never deadlocks. See [ADR-0003](../decisions/0003-fallback-approver-design.md). |
| Roles are duties, not titles | See [ADR-0002](../decisions/0002-canonical-role-model.md). |
| Collect less | Only data with a purpose. No diagnoses, no photos, no national ID. Guardian contact is only a name and one phone, read by few roles (ADR-0018). |
| Works on a bad day | Low bandwidth, cheap phones, power cuts. Drafts should survive. |
| Schools own their data | Export and deletion are part of the product. |
| Plan before building | See [ADR-0001](../decisions/0001-docs-only-first.md). |

## Where it starts and where it might go

- **Start:** one pilot secondary school (Nundu Secondary School in the source) in release R1.
- **Grow:** more Tanzanian secondary schools (R2), then extensions such as textbook stock, exams analysis and parent SMS (R3) if schools ask for them and the legal position is clear.
- **Not the aim:** a full school information system. Fees, health and HR are out of scope (see [goals-and-non-goals.md](goals-and-non-goals.md)).

## Success looks like

Targets for the pilot term, to be confirmed with the school:

- 95 percent of timetabled periods have a record within one school day.
- 95 percent of attendance records are reviewed within the SLA.
- Every missed lesson has an explanation and a promised date within 3 school days.
- The head reads a single daily view instead of assembling registers.
- Teachers rate the system as faster than paper (timed test, NFR-USE-003).
