# Context and containers

C4-style views drawn as Mermaid flowcharts. Level 1 shows the system and its surroundings. Level 2 shows the deployable parts. Level 3 shows what is inside the database, because most of the logic is there. Roles are named as in [roles-and-permissions.md](../02-requirements/roles-and-permissions.md).

## 1. System context (level 1)

```mermaid
flowchart LR
    subgraph People
        STAFF["School staff (11 school roles)"]
        PADM["Platform administrator (platform_admin)"]
        OPS["Operator support staff"]
    end
    SS["SmartSchool"]
    subgraph External
        FCM["Firebase Cloud Messaging (push)"]
        SMS["SMS gateway (optional, R2)"]
        MAIL["Email sender (reset codes, notices)"]
        MON["Error monitoring (no personal data)"]
        CDN["Static hosting and CDN (Cloudflare Pages)"]
        R2["Backup store (Cloudflare R2, encrypted dumps)"]
    end
    STAFF -->|"attendance, lessons, reviews, reports"| SS
    PADM -->|"create schools, first school_admin"| SS
    OPS -->|"time-boxed support access, runbook actions"| SS
    SS -->|"push with generic text"| FCM
    SS -->|"short generic text"| SMS
    SS -->|"one-time codes"| MAIL
    SS -->|"scrubbed error reports"| MON
    CDN -->|"serves the app files"| STAFF
    SS -->|"encrypted scheduled dumps"| R2
```

Notes:
- Students, parents and guardians are not users in R1 to R3. Their data is held, they do not sign in ([vision](../01-vision-and-scope/vision.md), FR-STU-005).
- The external boxes are **sub-processors** when they see personal data. FCM sees device tokens. The SMS gateway sees phone numbers. The monitoring tool must see neither. See [privacy-and-data-protection.md](privacy-and-data-protection.md).
- The static host serves only public files (HTML, JavaScript, CSS). It holds no personal data, so its location does not raise the data residency question. The primary static host is Cloudflare Pages (free plan), with Vercel Hobby as a non-commercial fallback ([ADR-0019](../decisions/0019-staged-hosting.md), [hosting-and-costs.md](hosting-and-costs.md)).
- SmartSchool is the **operator** of the system. The school is the data controller and SmartSchool the processor, to be confirmed with a lawyer ([ADR-0021](../decisions/0021-operator-and-processor-roles.md)). Students and their guardian contacts are held data, not users ([ADR-0018](../decisions/0018-student-as-central-entity.md)).
- The operator also keeps its own scheduled database dumps in a private Cloudflare R2 bucket (encrypted), a sub-processor for backup copies ([backup-and-restore.md](../08-operations/backup-and-restore.md)).

## 2. Containers (level 2)

```mermaid
flowchart TB
    subgraph Device["User device"]
        WEB["Web app (React SPA, installable PWA)"]
        SHELL["Android shell (Capacitor, R2)"]
        LOCAL[("Local store (IndexedDB), drafts and reference cache, R2")]
    end
    subgraph Static["Static hosting"]
        ASSETS["App files (dist)"]
    end
    subgraph Platform["Backend platform (one project per environment)"]
        GW["API gateway (REST and RPC)"]
        AUTH["Auth service (passwords, one-time codes, TOTP)"]
        DB[("PostgreSQL: tables, RLS, functions, scheduled jobs")]
        STORE[("Private file storage")]
        EDGE["Server functions (Edge Functions)"]
    end
    WEB -->|"loads"| ASSETS
    SHELL -->|"wraps same build"| WEB
    WEB <--> LOCAL
    WEB -->|"HTTPS with user JWT"| GW
    WEB -->|"sign in, reset, MFA"| AUTH
    WEB -->|"signed URL upload and download"| STORE
    GW -->|"queries as the user, RLS applies"| DB
    AUTH --> DB
    STORE --> DB
    EDGE -->|"service key, server side only"| DB
    EDGE -->|"service key"| AUTH
    EDGE --> STORE
    DB -->|"scheduled: evening report, escalation, retention"| EDGE
    EDGE -->|"push, SMS, email"| OUT["FCM, SMS gateway, email sender"]
```

| Container | Responsibility | Holds personal data | Release |
|-----------|----------------|---------------------|---------|
| Web app | All screens, Swahili and English strings, form validation for convenience only (the database is the authority), client PDF rendering | In memory and in the local store | R1 |
| Android shell | Push token registration, durable storage, Play Store distribution, same code as the web app | Same | R2 |
| Local store | Drafts, outbox, cached roll, timetable and syllabus for the user's role. Cleared on sign-out | Limited to the role's need (NFR-OFF-003) | R2 |
| API gateway | Turns HTTPS calls into SQL under the caller's identity. Exposes tables and functions that the policies allow | No storage | R1 |
| Auth service | Password hashing, sessions, one-time codes, TOTP enrolment. Uses its own `auth` schema | Phone, email, password hash | R1 |
| PostgreSQL | System of record. Tenant isolation, role checks, workflow state machines, derived statuses, audit log, scheduled jobs | All school data | R1 |
| File storage | Lesson plans and schemes of work in a private bucket | Documents (may name teachers) | R1 |
| Server functions | Only what the database cannot do: create accounts with the privileged key, send push, SMS and email, merge PDFs, call the provider admin API | Transient | R1 (accounts), R2 (rest) |

### What is deliberately not here

- **No custom API server.** A separate server adds a second place for authorization rules and a second thing to run. The cost is that complex rules must be written in SQL. That fits because most rules are about rows and states ([ADR-0005](../decisions/0005-tech-stack.md)).
- **No realtime subscription in R1.** Screens refresh on open and on pull. The lists are small and realtime has its own connection and message quotas (see [scalability-and-cost.md](scalability-and-cost.md)).
- **No queue broker.** A table (`notification_outbox`) plus a scheduled function is enough for the volume.

## 3. Inside the database (level 3)

```mermaid
flowchart TB
    subgraph Exposed["Schema public, reachable through the gateway"]
        T["Tables with RLS and school_id"]
        V["Views with security_invoker"]
        RPC["Workflow functions: submit, review, revise, follow-up actions"]
    end
    subgraph Private["Schema private, not reachable through the gateway"]
        H["Helper functions: my_school_ids, has_role, review_level_for, school_today"]
        JOB["Job functions: evening report, escalation alerts, retention, outbox"]
        AUD["Audit writer"]
    end
    subgraph Platform["Platform schemas"]
        AU["auth: users, sessions, factors"]
        ST["storage: buckets, objects"]
        CR["cron: scheduler"]
    end
    T --- H
    RPC --> H
    RPC --> AUD
    V --> T
    JOB --> T
    JOB --> AUD
    CR -->|"runs every 5 minutes"| JOB
    H --> AU
    ST --- H
```

Rules for this layout (details in [authorization-and-tenancy.md](authorization-and-tenancy.md)):
1. Everything the browser can call is in `public`. Everything that must not be called directly is in `private`.
2. Policies call helper functions. Helpers read `auth.uid()` and the role tables. No function takes "who is the user" as an argument.
3. Tables grant `select` to `authenticated` through RLS. Writes to workflow tables go through functions. Writes to plain reference data (streams, subjects) use RLS-checked inserts and updates for the roles in the matrix.
4. Scheduled jobs run in `private` and write through the same audit writer.

## 4. Deployment view

```mermaid
flowchart LR
    DEV["Developer laptop: local database, migrations, tests"] -->|"push to Git"| CI["CI: migrations on empty database, RLS tests, lint, bundle size"]
    CI -->|"merge to main"| STG["Staging project: synthetic data only"]
    STG -->|"release tag, manual approval"| PRD["Production project: real data, approved region"]
    CI -->|"build dist"| HOST["Static host"]
    HOST --> USERS["Users"]
    PRD --> USERS
```

- Three environments: local, staging (synthetic data only, any region), production (real data, region approved under [ADR-0006](../decisions/0006-hosting-and-data-residency.md)).
- One production project serves all schools. A dedicated project per school stays possible because the schema is the same ([ADR-0007](../decisions/0007-tenant-isolation.md)).
- Schema changes are ordered migrations applied by CI. Nobody edits production tables in the dashboard. Rollback and backups: [08-operations](../08-operations/README.md) and [06-delivery](../06-delivery/README.md).

## 5. Example data flow: class teacher submits, reviewer approves (online)

```mermaid
sequenceDiagram
    autonumber
    actor CT as Class teacher
    participant APP as Web app
    participant GW as API gateway
    participant DB as PostgreSQL
    actor SD as Senior discipline
    CT->>APP: Mark students, press Submit
    APP->>GW: RPC submit_attendance with client request id
    GW->>DB: Run as CT, RLS and function checks
    DB->>DB: Check assignment, school day, roll complete
    DB->>DB: Write session and marks, status Submitted, audit event
    DB-->>APP: Session id, revision 1, status Submitted
    DB->>DB: Insert notification for the level 1 reviewer
    SD->>APP: Open review queue
    APP->>GW: Select pending sessions
    GW->>DB: Run as SD, RLS applies
    DB-->>APP: Counts and absentee names for permitted streams
    SD->>APP: Approve
    APP->>GW: RPC review_attendance approve
    DB->>DB: Compare and set on status and revision, check no self review, record level used
    DB-->>APP: Status Approved
```

The figures the reviewer sees are computed from marks by the `attendance_counts` view, so approval cannot be given to numbers that disagree with names (BR-006).
