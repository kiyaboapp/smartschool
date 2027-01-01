# ADR-0008: Identity, password reset and two-factor

- **Status:** Accepted, with two items pending a spike (recovery codes and temporary password expiry, see Notes)
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [identity-and-auth.md](../03-architecture/identity-and-auth.md), FR-AUT-001 to FR-AUT-008, FR-USR-001, NFR-SEC-005, NFR-SEC-006, NFR-SEC-010, BR-037, BR-038, BR-039, OQ-013, OQ-023, OQ-024, [ADR-0002](0002-canonical-role-model.md)

## Context

The source uses username and password, with no reset and no stated identifiers. Two-factor is named for leadership and not designed. Constraints found:

- Staff have phone numbers more reliably than email addresses (planning assumption, not verified).
- The identity service supports password sign-in with email or phone, and phone one-time passwords through an SMS provider. Its documentation lists MessageBird, Twilio, Vonage and TextLocal (community supported) as SMS providers ([phone login guide](https://supabase.com/docs/guides/auth/phone-login), retrieved 2027-01-01, High). Whether any delivers reliably to Tanzanian networks and what sender ID rules apply is unverified (OQ-013).
- The identity service provides two-factor through an authenticator app (TOTP, included on all plans) and through phone messaging. The phone factor is a paid add-on: $75 per month for the first project and $10 per month per extra project ([pricing](https://supabase.com/pricing), [MFA guide](https://supabase.com/docs/guides/auth/auth-mfa), retrieved 2027-01-01, High). The guide says the assurance level (`aal1` or `aal2`) is placed in the token, and policies must enforce it. Adding a screen alone does not secure anything.
- Some hardening features (leaked password protection, single session per user, session timeouts) are listed for the Pro plan and above (pricing page).

## Decision

1. **Identifiers.** A phone number (E.164) or an email identifies an account, at least one required, each unique (BR-037). A username alone is not an identifier.
2. **Accounts are created by `school_admin`** through a server function that holds the privileged key. Self-registration is off.
3. **Reset paths, in order of availability:**
   1. Admin-issued temporary password, always available, free, R1. Valid 48 hours and single purpose: the account must set a new password before anything else works, enforced by a restrictive database policy (BR-038).
   2. Email code, R1.
   3. SMS code, R2, off by default, capped, paid by the school.
4. **Passwords:** 10 characters minimum, blocklist, no forced periodic change, throttling and CAPTCHA on request endpoints.
5. **Two-factor design.** TOTP authenticator app. Mandatory for `platform_admin` and `school_admin` in R1 and for `head_teacher`, `deputy_head`, `chief_academic` in R2. Enforced by the database: a restrictive policy and function checks require `aal2` for privileged roles. **SMS as second factor is not in R1**, because of the add-on cost and the same SMS delivery uncertainty (OQ-023). This **narrows FR-AUT-005**, whose text allows an SMS fallback. The requirement stays as a "could" for R2, and OQ-023 records the decision.
6. **Recovery.** Ten single-use recovery codes stored hashed, plus admin-assisted factor removal by another `school_admin` (or the platform administrator for the last one) requiring `aal2`, a reason and notification to the person, all audited.
7. **Roles are not placed in the token.** The token carries identity and assurance level only. Roles are read live ([ADR-0007](0007-tenant-isolation.md)).
8. **Sessions.** Web: 12 hours idle. Android device: 30 days. Revocation on suspension or reset. Sign-out clears local data.

## Consequences

- Schools with weak email use still have a reliable path (the office issues a temporary password).
- The office becomes the reset desk. The runbook must say how to verify a person before issuing one, and the log shows who issued it.
- A `school_admin` who forgets their own password needs another `school_admin`. The UI prompts for a second admin at setup.
- Leadership without smartphones cannot use TOTP. Options are a shared office device (not recommended for personal factors), a cheap smartphone bought by the school, or the paid phone factor in R2 (OQ-024).
- The recovery-code table and the temporary-password expiry job are our code, so they need tests and a security review.
- If the provider changes MFA features or prices, the design can swap the factor implementation without changing roles or data.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Username and password only (source) | No reset and no way to notify. Usernames collide across schools |
| Email only | Excludes many teachers and makes phone-first schools depend on a channel they do not use |
| Phone one-time code as the only login | Each sign-in costs an SMS, fails without coverage, and depends on an unverified SMS route |
| SMS second factor in R1 | Adds a $75 monthly add-on and SMS cost before the pilot shows who needs it. SMS is also the weakest factor against SIM swap |
| Roles in custom JWT claims for speed | Stale roles, see ADR-0007 |
| Mandatory two-factor for every user | Adoption risk with teachers on basic phones. Optional for others, mandatory where the impact is highest |
| Single sign-on with a school Google or Microsoft account | Many small schools have none. Could be a later option |
| National identity number as login | Not collected (minimisation, NFR-PRI-002) |

## Notes

Spike items before R1 build (tracked in the delivery plan, [estimates.md](../06-delivery/estimates.md) and [development-process.md](../06-delivery/development-process.md)):
1. Confirm that the identity service gives no native recovery codes and choose the table design.
2. Confirm whether a hook on the chosen plan can reject sign-in after a temporary password expires. The fallback is the scheduled job that randomises the stored password.
3. Confirm phone plus password sign-in for accounts created by an admin without a confirmation SMS.
