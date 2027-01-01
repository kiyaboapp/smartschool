# ADR-0009: Offline drafts, idempotent submit and conflict rules

- **Status:** Accepted for release R2. R1 carries the keys that make R2 possible.
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [offline-first-and-sync.md](../03-architecture/offline-first-and-sync.md), FR-SYN-001 to FR-SYN-004, NFR-OFF-001 to NFR-OFF-003, BR-009, BR-010, BR-029, [ADR-0005](0005-tech-stack.md), [ADR-0014](0014-time-zone-handling.md)

## Context

The source asks for offline-first forms that "save on the phone and send later", together with an approval state machine and unique constraints, and defines no conflict resolution. Teachers fill attendance early in the morning in rooms with weak signal. A submit that times out after the server processed it is the classic duplicate. A second device or another person may submit the same class and day. An approved record must not be overwritten by an old draft.

The domain is small: six kinds of record can be created offline, each with one author and a natural business key. Reviews, follow-up and admin work need current data and stay online.

## Decision

1. **Scope.** Offline: attendance drafts and submit, lesson record drafts and submit, document metadata and queued upload, staff attendance, duty report, and read access to cached reference data. Online only: reviews, follow-up actions, announcements, accounts, roles, timetable.
2. **Local store: IndexedDB through a thin wrapper (for example Dexie), in both browser and Android shell.** Tables for cached reference data with versions, drafts and an outbox.
3. **Idempotency.** The client generates a UUID **request id** when the user presses Submit. The server stores a receipt `(school_id, request_id)` with a hash of the request and the response, **in the same transaction** as the work. A repeated request returns the stored response. The same id with different content is an error. Receipts are kept 30 days.
4. **Business keys** (`stream+day`, `slot+date`, `staff+date`) are unique in the database (BR-010). They catch the same real-world event arriving through different request ids.
5. **Conflict rules:** the server state wins for anything Submitted or Approved. Drafts are never overwritten by the server. Every conflict shows who submitted what and when, and offers discard or request correction (a revision). No silent merge. Roll changes since the draft base force the user to mark only the new students. Full table in the architecture file.
6. **Revision numbers** (`base_revision`) detect drafts made on an older version of a record.
7. **Time.** The server decides "today" and `submitted_at`. Device clock values are advisory only ([ADR-0014](0014-time-zone-handling.md)).
8. **Sync triggers.** App open, network-online event, "Send now", and Android background task when allowed. The browser Background Sync API is not relied on.
9. **R1 preparation.** From the first release, submit functions take a request id, session and record tables carry `revision_no`, reference tables carry `updated_at` and soft delete.
10. **Protect the device.** Store only the user's own streams' roll, purge after 14 days without refresh, clear on sign-out, no approvals or phone numbers cached.

## Consequences

- Retries are safe, so teachers can tap Submit again without fear of duplicates.
- Users must understand the conflict messages. Copy is written in both languages and tested with teachers.
- Every submit function carries extra code for receipts and conflict codes, and an R2 test suite covers them.
- The local store holds names of students for the user's streams. It is not encrypted by the app in R2 (risk accepted and recorded in the threat model). A later release may add encryption if a key can be protected properly on the device.
- Reference data versioning adds `updated_at` maintenance on many tables.
- Offline review is not possible. A reviewer with no network cannot clear the queue. That is acceptable because reviewers work in the office.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| **Online only** | Fails the source requirement and the classroom reality. Kept as R1 to learn before investing |
| **SQLite in the Android shell** (community plugin) | Better for large local data and queries, but needs a second implementation for the web app (or a WASM SQLite), and local data here is small. Can be revisited if the roll cache grows |
| **Replication engines (PowerSync, ElectricSQL, RxDB, WatermelonDB)** | General sync with conflict handling, attractive on paper. They add a service or a protocol, interact with RLS in non-trivial ways, and their default conflict rules (last write wins or merge) are the wrong rule for approved records. Cost and lock-in are not justified for six entities. Re-evaluate if offline scope grows |
| **Last write wins** | Overwrites approved records and hides disagreement |
| **Automatic field merge or CRDT** | Produces states no person has seen. Attendance is a statement about real events, so a person should decide |
| **Server-side draft saving only** | Needs network, which is the problem |
| **Service-worker background sync as the main path** | Not available in every browser, timing uncertain, cannot be tested reliably on the target phones |
| **Offline approvals** | Approvals act on current state. Compare-and-set (BR-029) needs the server |

## Notes

- R2 spike: test storage durability and persistence on the lowest device, including low-storage conditions and app data clearing by the OS.
- Measure the real size of the cached roll for the largest stream before fixing the purge period.
