# File storage

Requirements: FR-DOC-001 to FR-DOC-007, NFR-SEC-007, OQ-020, FR-SCH-004. Files are lesson plans and schemes of work (teaching documents). There are no student photos or identity documents in R1 to R3 (NFR-PRI-002).

## 1. What is stored

| Item | Format | Limit | Notes |
|------|--------|-------|-------|
| Teaching document file | PDF, DOC, DOCX, JPG, PNG | 10 MB (OQ-020) | A teacher often photographs a handwritten plan with a phone, so images must be accepted |
| Temporary merge files | PDF | 10 MB total per merge | Deleted after an hour ([reports-and-pdf.md](reports-and-pdf.md)) |
| School logo | PNG or JPG | 500 KB | Public branding, not personal data |
| Export bundles (school exit) | ZIP of CSV and PDF | none fixed | FR-SCH-004. Short-lived link |

## 2. Buckets and paths

| Bucket | Public | Path | Who reads |
|--------|--------|------|-----------|
| `teaching` | No | `{school_id}/{owner_membership_id}/{document_id}/{version}.{ext}` | Author, reviewers for the record type, roles with read access to documents in the matrix |
| `tmp` | No | `{school_id}/{profile_id}/{uuid}.pdf` | Only the creator |
| `branding` | Yes (no personal data) | `{school_id}/logo.png` | Anyone |
| `exports` | No | `{school_id}/{export_id}.zip` | `school_admin` of that school |

The source used `school_id/teacher_id/filename`. Two problems: the filename chosen by the user can collide or carry personal data, and a **file name is not a permission check**. This design uses a database-generated `document_id` and version in the path, and storage policy looks the row up in the `documents` table.

## 3. Access control

Storage policies are RLS on the storage objects table.

| Action | Rule |
|--------|------|
| Upload to `teaching` | The first path segment equals a school in `my_school_ids()`, the second equals the caller's own membership, and a `documents` row with that id exists in Draft by the caller (so nobody uploads without metadata, and paths cannot be invented) |
| Read from `teaching` | `exists (select 1 from documents d where d.id = path document id and d.school_id = path school and read-allowed-by-matrix)`. The read check is the **same function** as the table policy, so the two cannot drift |
| Update and delete | Never by users. A replacement is a new version. Deletion is a database function that marks the document removed, and a job removes the file after the retention rule |
| `anon` | No access |
| Service key | Only inside server functions that first check the caller |

The browser gets files only by **signed URL** created after the database check. Lifetime 10 minutes (NFR-SEC-007). The URL is never stored in the database and never put in an audit log or notification.

## 4. Upload flow

```mermaid
sequenceDiagram
    autonumber
    actor T as Teacher
    participant APP as Web app
    participant DB as PostgreSQL
    participant ST as Private storage
    T->>APP: Choose file and fill metadata
    APP->>APP: Check type and size in the browser
    APP->>DB: RPC create_document with client document id and metadata
    DB-->>APP: Document id, status Draft, upload path
    APP->>ST: Upload to the path (session token, policy checks the row)
    ST-->>APP: OK
    APP->>DB: RPC attach_file with size, checksum
    DB->>DB: Verify object exists and size matches, store checksum
    APP->>DB: RPC submit_document
    DB-->>APP: Status Submitted
```

- A document cannot be submitted until the file is attached or the flag-only option is chosen by the allowed role (FR-DOC-003).
- If the upload fails, the row stays Draft and the offline queue resumes the upload (see [offline-first-and-sync.md](offline-first-and-sync.md)). The upload uses a resumable protocol when the file is above 6 MB, to suit weak links (provider feature to be confirmed in the R2 spike).

## 5. Validation

| Check | Where | Release |
|-------|-------|---------|
| File extension and declared MIME type in allowed list | Browser and bucket configuration | R1 |
| Size at most 10 MB | Bucket limit and function check | R1 |
| File name sanitised: the stored name is generated. The original name is kept only as a display label after stripping path characters and control characters, at most 100 characters | Function | R1 |
| Magic-byte check (the file really is a PDF, Office file, JPEG or PNG) | Server function after upload | R2 (FR-DOC-007) |
| Malware scan | Out of scope until a scanning service is chosen and paid. Compensating control: files are never executed or rendered by the server, and are served with `Content-Disposition: attachment` and `X-Content-Type-Options: nosniff` | R2 decision |
| Macro-enabled Office files | Not allowed: `.docm`, `.xlsm` rejected | R1 |

## 6. Delivery and browser safety

- Downloads use `attachment` disposition for Office files and open PDFs and images inline in a sandboxed viewer route. The app domain and the storage domain are different origins, so a malicious PDF cannot read the session storage of the app.
- The app's content security policy blocks inline scripts and restricts frames to the storage origin for the PDF viewer.

## 7. Storage growth and retention

- Rough volume: 80 staff, each with about 40 documents per year, at 1 MB average gives about 3.2 GB per school per year. With 50 schools this is about 160 GB per year, above the included storage of the paid plan in year one (100 GB included, $0.021 per GB beyond, Supabase pricing page retrieved 2027-01-01). The cost is small. See [scalability-and-cost.md](scalability-and-cost.md).
- Documents follow the record retention rule in [ADR-0011](../decisions/0011-retention-and-archive.md): kept for the current and previous two academic years, then deleted or exported on request, because a plan is the teacher's and the school's work product and not a legal record. Period to be confirmed (OQ-006).
- Superseded versions are kept until the document is purged.
- Backups: the database backup does **not** include stored objects, only their metadata (Supabase backup docs, retrieved 2027-01-01). File backups are a separate job (see `docs/08-operations/backup-and-restore.md`, later pass). Until then a deletion of a file is not recoverable from the database backup.

## 8. Orphans and integrity

| Problem | Control |
|---------|---------|
| File exists with no document row (failed attach) | Nightly job lists objects with no row older than 24 hours and deletes them |
| Row exists with no file | `attach_file` verifies existence. The nightly job flags Submitted documents whose object is missing |
| Two versions with the same number | Unique `(document_id, version)` |
| Path forged by a client | Policy joins to the row, so a forged path matches nothing |

## 9. Leaving the service (FR-SCH-004)

On termination the school can export all documents and data, then request deletion. Objects are deleted from the bucket. Database backups age out within 35 days (FR-SCH-004). The provider's own backup retention is 7 days on the Pro plan (backups page retrieved 2027-01-01), so the 35 days is met by the shorter of the two.
