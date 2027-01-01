# ADR-0005: Technology stack

- **Status:** Accepted (default for R1, reviewed at the end of the pilot)
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [context-and-containers.md](../03-architecture/context-and-containers.md), NFR-PER-001, NFR-PER-002, NFR-SEC-002, NFR-AVA-005, NFR-MNT-001, NFR-COS-001, NFR-USE-002, [ADR-0006](0006-hosting-and-data-residency.md), [ADR-0009](0009-offline-sync.md)

## Context

The source names this stack: React, Vite, TypeScript and Tailwind for the front end, Capacitor for Android, Supabase (PostgreSQL, Auth, Storage, Edge Functions) for the back end, Cloudflare Pages for hosting, Firebase Cloud Messaging for push, jsPDF and pdf-lib for PDF, a private GitHub repository. Free tiers for testing, a paid Supabase plan for production.

The choice has to fit these forces:
- **Small team.** One to three developers for several years. Every custom server is a long-term cost.
- **Rule-heavy, data-centred product.** Most logic is about rows, roles and states, which suits a relational database with row level security.
- **Weak devices and links** (NFR-PER-001, NFR-PER-002): small JavaScript budget, 2 GB RAM phones.
- **Children's data** and a location question (ADR-0006). The platform must allow an exit.
- **Android only** for the app (no iOS requirement in the source; Android 8 or later, NFR-USE-002).

This record re-examines each part rather than accepting the list.

## Decision

1. **Database and back end: a managed PostgreSQL platform with built-in auth, storage and server functions. Default: Supabase.** The application logic lives in Postgres (constraints, RLS, workflow functions). There is no custom API server in R1 to R2.
2. **Front end: React, TypeScript and Vite, with a utility CSS approach (Tailwind).** One single-page app for web and Android.
3. **Delivery to phones: web first (installable PWA) in R1, Capacitor Android shell in R2, from the same code.** The shell is adopted when the pilot shows a need for reliable push, durable local storage or Play Store distribution. If the pilot shows that the PWA is enough, the shell can be delayed.
4. **Static hosting: Cloudflare Pages (free plan) for the build output.** The output is plain static files, so the host is replaceable.
5. **Push: Firebase Cloud Messaging** for Android push in R2 ([ADR-0013](0013-notification-channels.md)).
6. **PDF: print stylesheet in R1, client PDF library in R2, server merge only** ([ADR-0012](0012-reports-and-pdf.md)).
7. **Portability rule (exit plan):** the database schema is plain PostgreSQL migrations in the repository. Provider-specific features are used only for: the `auth` schema (users and sessions), the `storage` schema (objects), the gateway that exposes tables and functions, server functions and the scheduler. Each of these has a named replacement (table below). Tests run on plain PostgreSQL with stubs for the `auth` and `storage` schemas, which proves that the schema does not depend on more than those.

### Re-examination of each part

| Part | Source choice | Verdict | Reason and conditions |
|------|---------------|---------|-----------------------|
| PostgreSQL | Yes | Keep | Relational, strong constraints, RLS, exclusion constraints for enrolments (BR-017), mature, portable |
| Supabase | Yes | Keep as default, with an exit plan | Gives auth, storage, gateway and functions without building them. The region constraint and plan limits are real (see ADR-0006 and [scalability-and-cost.md](../03-architecture/scalability-and-cost.md)) |
| Capacitor | Yes | Keep for R2, not R1 | See alternatives. The current major version's minimum Android is 8.0 (API 26), which matches NFR-USE-002. The previous major requires only Android 7.0. Source: [Capacitor support policy](https://capacitorjs.com/docs/main/reference/support-policy), retrieved 2027-01-01, confidence High |
| React, Vite, TypeScript | Yes | Keep | Common skills, good code-splitting for the bundle budget |
| Tailwind | Yes | Keep, optional | Produces small CSS. Not a risk decision. Component library kept minimal for bundle size |
| Cloudflare Pages | Yes | Keep | Free plan limits are ample (500 builds a month, 25 MiB per file, rollback to retained deployments; [limits page](https://developers.cloudflare.com/pages/platform/limits/), retrieved 2027-01-01, High). The platform documentation now also promotes other products for large deployments, so the build must stay product-neutral |
| FCM | Yes | Keep for Android push | The de facto way to deliver push to Android. Google is a sub-processor with a location question. Mitigated by generic payloads |
| jsPDF and pdf-lib | Yes | Keep with limits | See ADR-0012 |
| Free tiers in production | Implied | **Reject** | The free plan has no automatic backups and pauses projects after a week of inactivity (pricing page, retrieved 2027-01-01, High), which violates NFR-AVA-003 and NFR-AVA-005 |

### Exit plan

| Provider feature | If the provider is lost or forbidden | Effort (estimate) |
|------------------|--------------------------------------|-------------------|
| Postgres with schema and data | Dump and restore to any Postgres 15 or later | Days |
| Auth users and password hashes | Export users table including hashes, import into a self-hosted version of the same open-source auth server, or into another identity system with a hash-compatible import | 1 to 2 weeks and a forced reset if hashes cannot be imported |
| Storage objects | Copy the bucket with the API, then repoint the path resolver | Days, plus file backup job already planned |
| Gateway (REST over tables and functions) | The same open-source gateway runs against any Postgres. Or a thin custom API | 1 to 2 weeks if custom |
| Server functions | Rewrite as small services (Deno or Node) behind the same URLs | Days, because there are few |
| Scheduler | Extension or external cron calling protected functions | Days |

The platform is open source and can be self-hosted (the pricing page's FAQ states a Docker setup is available, retrieved 2027-01-01). A self-hosted install in a Tanzanian data centre is the named fallback if the cross-border permit path proves impractical (ADR-0006). Self-hosting moves backups, patches, monitoring and uptime to the operator, which is a cost that the cost model must price.

## Consequences

- Authorization rules are written in SQL. Developers need SQL and RLS skills, and every table needs tests under a non-owner role ([ADR-0007](0007-tenant-isolation.md)).
- The platform plan is a fixed monthly cost that does not shrink with few schools (see scale file).
- Region and plan choices are per project and cannot be moved later without a migration (region page: "you cannot change it", retrieved 2027-01-01).
- The PWA-first path means R1 can start earlier, and the pilot shows whether the Android shell is needed.
- Server functions are few and reviewed, because they hold a privileged key.
- A vendor dependency remains on one provider. Exit plan and restore drills keep it honest.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| **Firebase (Firestore) for data and auth** | Document database with security rules. Weak fit for relational rules (enrolment history, composite keys, reports with joins and aggregates). Security rules are another language to test. Data location options also do not include Africa (not verified in this session) |
| **Custom API (Node, Django or Laravel) with self-managed Postgres** | Most flexible, in-country hosting possible. Needs building and running auth, storage, migrations, rate limiting and deployment. A very large share of the budget for a small team, and a second place for authorization rules. Kept as the **fallback** if the platform is not viable |
| **Self-hosted Supabase or Postgres at a local provider from day one** | Solves residency but needs an operator skilled in Postgres operations, backups and security from the pilot. The pilot and R1 carry this risk only if ADR-0006 forces it |
| **PocketBase or other single-binary back ends** | SQLite-based. Good for one small school, weak for multi-school RLS and heavy reports |
| **Hasura or PostGraphile on a managed Postgres** | Gateway layer only. Still needs auth, storage and hosting decisions |
| **Native Android (Kotlin) plus a separate web app** | Two code bases for a team of one to three. Better background work and storage, but not needed for forms and lists |
| **Flutter or React Native** | One code base for mobile, but does not give the web app for PCs that leadership uses for reports. Splits skills from the web stack |
| **PWA only, permanently** | Lowest cost. Limits: push on some Android builds is unreliable when the browser is killed by battery savers, no Play Store presence, storage eviction risk. Kept as an option by adopting Capacitor only at R2 |
| **Capacitor from R1** | Adds build, signing and Play Store work before the pilot has validated the workflow. Android-only pilot schools will open a web link on day one |
| **Netlify, Vercel or GitHub Pages instead of Cloudflare Pages** | All adequate. Cloudflare is already the source choice and has a free tier with clear limits. Not a strong preference. The static output keeps this reversible |
| **Serve the app from the same origin as the API** | Would remove cross-origin configuration, but static hosting from the database platform is not offered, so it needs another host anyway |

## Notes

- Build tool versions are not pinned here. The repository's lockfile is the source of truth when code starts.
- Review date: end of the pilot term.
