# ER: Documents

Lesson plans and schemes of work, with versions, a generated storage path and the same review workflow.

Requirements and decisions: FR-DOC-001 to FR-DOC-007, BR-005, NFR-SEC-007, OQ-020, file-storage.md.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Every school-owned table also has `school_id` with a foreign key to `schools`, and columns such as `entered_by_membership_id` reference `memberships`. Those two relations are left out of the drawing to keep it readable, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    document_versions {
        uuid id PK
        uuid school_id
        uuid document_id FK
        integer version_no
        review_status status
        boolean paper_only
        text storage_path
        text file_label
        text mime_type
        bigint size_bytes
        text sha256
        timestamptz attached_at
        integer submission_no
        uuid entered_by_membership_id FK
        timestamptz submitted_at
        timestamptz approved_at
        timestamptz created_at
    }
    documents {
        uuid id PK
        uuid school_id
        doc_kind kind
        text title
        uuid subject_id FK
        uuid stream_id FK
        uuid term_id FK
        uuid owner_membership_id FK
        uuid entered_by_membership_id FK
        timestamptz removed_at
        timestamptz created_at
        timestamptz updated_at
    }
    documents ||--o{ document_versions : "document_id"
    subjects ||--o{ documents : "subject_id"
    streams |o--o{ documents : "stream_id"
    terms ||--o{ documents : "term_id"
    memberships ||--o{ documents : "owner_membership_id"
    documents |o--o{ lesson_records : "document_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`document_versions`](data-dictionary.md#document_versions) | A version of a document with its own review state and a database-generated storage path. A paper-only version has no file (FR-DOC-003). |
| [`documents`](data-dictionary.md#documents) | A lesson plan or scheme of work as a logical document: metadata, owner, who keyed it. Files live in document_versions. |

## Design notes

- `documents` is the logical document. `document_versions` is a version with its own state: draft, submitted, returned, approved, superseded. Two partial unique indexes allow at most one version in progress and at most one approved version per document.
- The client never chooses a storage path. `create_document_version` writes `storage_path = school/owner/document/version.ext`. The storage policies accept only an upload to the path of a draft version that the caller created, and reads only for callers who may read the document. A forged path matches no row.
- A paper-only version (FR-DOC-003) has no file and no path. Only `chief_academic` creates it, as an attestation that is audited under its own event `document.paper_only_marked`.
- `private.document_visible` is the single visibility rule. The table policy and the storage policy both call it, so they cannot drift.
- The mime list excludes macro-enabled Office types. Size is limited to 10 MB by a check and by the bucket. The magic-byte check and malware scanning are R2 work (FR-DOC-007).

Back to the [data section](README.md).
