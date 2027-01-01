# Identity and authentication

Decision record: [ADR-0008](../decisions/0008-identity-and-two-factor.md). Requirements: FR-AUT-001 to FR-AUT-008, NFR-SEC-005, NFR-SEC-006, NFR-SEC-010, BR-037, BR-038, BR-039.

## 1. The reality to design for

The source has "username and password" and no reset. In Tanzanian schools, as far as the planning team can tell (not verified, see [tanzania-context.md](../01-vision-and-scope/tanzania-context.md) section 3):

- Almost every teacher has a mobile phone number. Fewer have an email address they check.
- A phone may be shared, replaced or lost. Numbers change when a prepaid SIM is swapped.
- A password reset that depends on email fails for many teachers. A reset that depends on SMS costs money per message and needs a provider that can deliver to Tanzanian networks (OQ-013).
- The school office (`school_admin`) is physically near the teachers and can verify a person face to face. That is the most reliable reset channel.

So identifiers and resets must work **without** email and **without** paid SMS, and add those channels when they exist.

## 2. Identifiers

| Identifier | Use | Rules |
|------------|-----|-------|
| Phone number in E.164 (`+255...`) | Sign-in name, code delivery target | Unique per account (BR-037). Validated and normalised in the form (`0712 345 678` becomes `+255712345678`). Mobile prefixes are not hard-coded in the database |
| Email | Sign-in name, code delivery target | Optional. Unique per account (BR-037) |
| Staff number or username | **Not** an identifier | A username cannot receive a reset, so it does not solve the problem (FR-AUT-001). It may be shown as a label |

An account needs at least one of phone or email. The sign-in screen accepts either in one field. Both are stored on the person's profile. If a person has both, either signs in.

### Accounts are created, not registered

- Public sign-up is disabled at the identity service (FR-AUT-008).
- `school_admin` creates a staff account through a **server function** that uses the privileged key on the server only (FR-USR-001, NFR-SEC-004). The browser never holds that key.
- The function checks that the caller is a `school_admin` of that school, creates the identity, creates the profile and membership, generates a **temporary password**, and returns it once. The admin hands it over in person or on paper.
- Creating an account for a phone or email that already belongs to a person in another school **links the existing profile** to a new membership after the person confirms (FR-USR-005). It does not create a duplicate person.

## 3. Sign-in flow

```mermaid
sequenceDiagram
    autonumber
    actor U as User
    participant APP as Web app
    participant AUTH as Auth service
    participant DB as PostgreSQL
    U->>APP: Enter phone or email and password
    APP->>AUTH: Sign in with password
    AUTH-->>APP: Session at assurance level 1
    APP->>DB: Read my profile and memberships
    DB-->>APP: must_change_password, mfa_required, school status
    alt must change password
        APP->>U: Force new password screen
        U->>APP: New password
        APP->>AUTH: Update password
        APP->>DB: Clear must_change_password via function
    end
    alt mfa required and factor enrolled
        APP->>U: Ask for authenticator code
        U->>APP: Six digit code
        APP->>AUTH: Verify factor
        AUTH-->>APP: Session at assurance level 2
    else mfa required and no factor
        APP->>U: Enrol authenticator app
    end
    APP->>U: Show dashboard for my roles
```

The app is a convenience. The database enforces the same rules:
- While `must_change_password` is true, a restrictive policy on every table and function denies everything except the password change function. So a temporary password is **single-purpose** (BR-038).
- While `mfa_required` is true and the session is not at assurance level 2 (`aal2`), a restrictive policy denies access to the role-protected data of privileged roles ([section 6](#6-two-factor-design)).

### Throttling (NFR-SEC-006)

More than 5 failed attempts per account in 15 minutes cause a delay. The identity service applies per-IP and per-account limits. A CAPTCHA is enabled on the reset request and on code requests, because those can cost money and can be abused to harass a user. Settings are part of the production checklist.

## 4. Passwords

| Item | Decision |
|------|----------|
| Minimum length | 10 characters (NFR-SEC-005) |
| Composition rules | None (no forced symbols). A blocklist of common and leaked passwords instead. The identity service's leaked-password check is a paid-plan feature (Pro and above, see pricing in [scalability-and-cost.md](scalability-and-cost.md)), so the build also ships a local top-10,000 blocklist check in the password form and in the server function |
| Forced periodic change | None |
| Storage | Hashed by the identity service. The application never sees or stores a password except the temporary one at creation, returned once and not logged |
| Temporary password | Generated server-side, 12 random characters from an unambiguous alphabet (no `0O1lI`). Valid 48 hours, single use (BR-038). Expiry is enforced by a scheduled job that replaces the password with a random value when `temp_expires_at` has passed and the user has not changed it. Single use is enforced by `must_change_password` (section 3) |
| Password managers and shared phones | The form allows paste and does not block the browser's save prompt. Staff on shared phones are told to sign out (and the sign-out clears local data, NFR-OFF-003) |

## 5. Reset flows

| Path | When | Steps | Cost | Release |
|------|------|-------|------|---------|
| **Admin-issued temporary password** | Default. Always available | Teacher tells the school office. `school_admin` verifies the person face to face or by a known contact, presses "Issue temporary password". Server function replaces the password and sets `must_change_password`. The event is audited | Free | R1 |
| **Email one-time code or link** | Person has a working email | "Forgot password" sends a code to the email. Code valid 15 minutes. Then the new-password screen | Email provider cost only | R1 |
| **SMS one-time code** | A provider is configured and the school enabled it | Code to the phone. Valid 15 minutes, one use, rate limited and capped per school per month | Per SMS, school pays (OQ-013) | R2 |

Reset rules:
- The response to a reset request is the same whether or not the account exists, so the screen does not reveal who has an account.
- A reset revokes all existing sessions for that user (NFR-SEC-010).
- A reset of a **privileged** account (`platform_admin`, `school_admin`, `head_teacher`, `deputy_head`, `chief_academic`) does not bypass two-factor. The next sign-in still asks for the second factor, and a reset by SMS or email alone does not lower the assurance level.
- `school_admin` cannot reset their own password with the admin-issued path. Another `school_admin`, or the platform administrator through a logged support action, must do it. A school with a single `school_admin` uses the email path or the platform administrator path. This is the reason FR-USR-007 recommends at least two `school_admin` holders per school (the UI prompts for a second one).

## 6. Two-factor design

| Item | Decision |
|------|----------|
| Who | Mandatory for `platform_admin` and `school_admin` in R1 (FR-AUT-005). Mandatory for `head_teacher`, `deputy_head`, `chief_academic` in R2 (FR-AUT-006). Optional for others |
| Factor | Authenticator app (time-based one-time password). Basic TOTP multi-factor is included on all plans (pricing page, retrieved 2027-01-01). The phone (SMS) factor is a **paid add-on** ($75 per month for the first project, then $10 per month per extra project, same page), so SMS as a second factor is **not** part of R1 and is decided in R2 (OQ-023) |
| Enforcement | Restrictive RLS policy on tables and a check in workflow functions: if the caller holds a privileged role and the token's `aal` is not `aal2`, deny. Not only a UI screen |
| Enrolment | First sign-in after the role is assigned forces enrolment (scan a QR code or type the key). Until enrolled, the person works only with the non-privileged baseline, or is blocked for `platform_admin` and `school_admin` |
| Lost phone | See recovery below |
| Authenticator availability | A teacher with a keypad phone cannot run an authenticator app. Leadership roles are the audience for 2FA. If a leader has no smartphone, the school decides between a shared office device kept by the school, or an SMS factor paid by the school in R2. Recorded as OQ-024 |

### Recovery without locking people out

1. **Ten single-use recovery codes** are generated at enrolment, shown once, stored hashed in a `recovery_codes` table (salted hash). Using a code signs in at `aal2` once and prompts re-enrolment. (The identity service does not provide recovery codes by itself, as far as the planning team saw in its MFA guide. To be verified in a spike.)
2. **Admin-assisted reset of the factor**: another `school_admin` (or the platform administrator for the last one) removes the factor through a server function. The action needs the requester's own `aal2` session, a written reason, and notifies the person by every channel they have. Logged.
3. A person can hold at most 5 enrolled factors and sees them in "My devices" (FR-AUT-007).

## 7. Sessions

| Item | Decision |
|------|----------|
| Access token life | 1 hour (provider default, shortened to 15 to 60 minutes for privileged roles if supported) |
| Refresh | Rotating refresh token. Web: idle timeout 12 hours (NFR-SEC-010). Registered Android device: 30 days |
| Storage | Web: the identity library's storage (browser local storage or cookies). Android (R2): secure storage via plugin, not plain local storage |
| Revocation | Suspending an account or removing a role takes effect at the next database call (roles are read live, see [authorization-and-tenancy.md](authorization-and-tenancy.md)). Session tokens are revoked at the identity service on suspension. Target: within 5 minutes (FR-AUT-003) |
| Sign-out | Clears the local store (NFR-OFF-003) and revokes the refresh token |
| Devices | "My devices" lists sessions with device label and last use. The user can revoke (FR-AUT-007, R2) |
| School suspended | `my_school_ids()` returns nothing for a suspended school, so a token cannot be used (FR-SCH-006) |

Some session features (single session per user, session timeouts, leaked password protection) are marked Pro plan and above on the pricing page. Production is on a paid plan by NFR-AVA-005, so they are available. See [scalability-and-cost.md](scalability-and-cost.md).

## 8. Privacy of identity data

- Phone and email are personal data of staff. They are visible only to `school_admin` (manage) and, as masked values, to the person. Other staff see names only (matrix: "R (names only)").
- The identity service holds a copy of phone and email in its own tables. The profile table holds the display copy. Both are in the same database project and region.
- The notice at first sign-in explains what is held (FR-PRV-001).
- Leavers are deactivated, never deleted (BR-039). Their sign-in is disabled, their roles are closed, and their phone and email are cleared from the profile after the retention period in [privacy-and-data-protection.md](privacy-and-data-protection.md).

## 9. Open points

| Point | Where tracked |
|-------|---------------|
| SMS provider that reliably delivers in Tanzania, sender ID rules, cost, TCRA requirements | OQ-013 |
| SMS as second factor, and who pays | OQ-023 |
| Leaders without smartphones | OQ-024 |
| Recovery codes and password expiry hooks on the chosen plan, confirmed in a spike before R1 build | Spike list in [06-delivery](../06-delivery/estimates.md) |
