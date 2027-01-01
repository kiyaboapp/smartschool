# Screens: sign-in, reset and first use

Conventions for every screens file are in [README.md](README.md). Components (buttons, banners, fields) are defined in [design-tokens-and-components.md](../design-tokens-and-components.md). Copy keys are in [i18n-and-copy.md](../i18n-and-copy.md).

Design rules that apply to this group:

- One field accepts phone or email (FR-AUT-001). Phone numbers are normalised to E.164 (`0712 345 678` becomes `+255712345678`, BR-037).
- Error messages never say which of the two, account or password, was wrong. They say what to do next (NFR-USE-006).
- There is no "Register" link because public sign-up is disabled (FR-AUT-008). The screen says who to ask instead.
- Reset works without email and without paid SMS: the school office can issue a temporary password face to face (FR-AUT-002, BR-038).

## S-AUT-01 Sign in (Ingia)

**Release:** R1. **Variants:** English and Swahili shown below.  
**Roles:** ALLSCHOOL S; `platform_admin` S  
**FR:** FR-AUT-001, FR-AUT-007, FR-AUT-008, NFR-SEC-006, NFR-PER-001

English:

```text
+-----------------------------------------+
|  [logo]  SmartSchool            EN | SW |
+-----------------------------------------+
|                                         |
|  Sign in                                |
|                                         |
|  Phone number or email                  |
|  [ 0712 345 678                     ]   |
|                                         |
|  Password                               |
|  [ ************               ] [Show]  |
|                                         |
|  [x] Remember this device (30 days)     |
|                                         |
|  [            SIGN IN                ]  |
|                                         |
|  Forgot password?                       |
|  No account? Ask your school office.    |
|                                         |
|  Privacy notice  |  Help  |  v1.0       |
+-----------------------------------------+
```

Kiswahili:

```text
+-----------------------------------------+
|  [logo]  SmartSchool            EN | SW |
+-----------------------------------------+
|                                         |
|  Ingia                                  |
|                                         |
|  Namba ya simu au barua pepe            |
|  [ 0712 345 678                     ]   |
|                                         |
|  Nenosiri                               |
|  [ ************        ] [Onyesha]      |
|                                         |
|  [x] Kumbuka kifaa hiki (siku 30)       |
|                                         |
|  [              INGIA                ]  |
|                                         |
|  Umesahau nenosiri?                     |
|  Huna akaunti? Muulize ofisi ya shule.  |
|                                         |
|  Taarifa ya faragha  |  Msaada  |  v1.0 |
+-----------------------------------------+
```

**Fields**

| Field | Type | Notes |
|-------|------|-------|
| Phone or email | text, `inputmode` chosen by first character, autofill on | Trimmed. A number starting with `0` or `+255` is treated as a phone |
| Password | password with show toggle | Never trimmed, never logged |
| Remember this device | checkbox | Only on a registered Android device or when the user confirms a private device (NFR-SEC-010) |
| Language switch | toggle EN or SW | Stored per user after sign-in (NFR-USE-001). Before sign-in it is kept on the device |

**Validations**

- Phone: 9 digits after the country code, digits only, spaces allowed while typing. Email: one `@`, a dot in the domain.
- Password field is not empty. No strength rules here (strength is checked when it is set, NFR-SEC-005).
- More than 5 failures in 15 minutes: the button is disabled with a visible countdown and the text "Too many tries. Wait 2 minutes or reset your password." (NFR-SEC-006, FR-AUT-007).
- Suspended account or suspended school: "This account cannot sign in. Ask your school office." No further detail (FR-AUT-003, FR-SCH-006).

**Actions**

- Sign in. On success go to [S-AUT-03](#s-aut-03-first-sign-in-and-privacy-notice-kuingia-mara-ya-kwanza) if the password is temporary or the notice is not accepted, to [S-AUT-04](#s-aut-04-two-factor-code-msimbo-wa-hatua-mbili) if two-factor is required, otherwise to the dashboard of the role ([dashboards.md](dashboards.md)).
- Forgot password opens [S-AUT-02](#s-aut-02-reset-password-weka-nenosiri-jipya).
- Privacy notice opens the notice read-only (FR-PRV-001).

## S-AUT-02 Reset password (Weka nenosiri jipya)

**Release:** R1.  
**Roles:** ALLSCHOOL S; `platform_admin` S  
**FR:** FR-AUT-002, FR-AUT-004, NFR-SEC-005, NFR-SEC-006, BR-038

Three steps on one screen path: request, code, new password. Offline: the screen shows "You need a network to reset a password" (S-STA-08 style banner).

```text
+-----------------------------------------+
|  < Back                  Reset password |
+-----------------------------------------+
|  Step 1 of 3                  [o][ ][ ] |
|                                         |
|  Phone number or email                  |
|  [ 0712 345 678                     ]   |
|                                         |
|  We send a 6 digit code. The code       |
|  works for 10 minutes.                  |
|                                         |
|  [         SEND CODE                 ]  |
|                                         |
|  No signal or no code?                  |
|  Go to the school office. The           |
|  administrator can give you a           |
|  temporary password. It works once      |
|  and expires in 48 hours.               |
+-----------------------------------------+
```

```text
+-----------------------------------------+
|  Step 3 of 3                  [x][x][o] |
|                                         |
|  New password                           |
|  [ ************               ] [Show]  |
|  [####------] Fair                      |
|  - At least 10 characters        [ok]   |
|  - Not a common password         [ ]    |
|                                         |
|  Repeat new password                    |
|  [ ************                     ]   |
|                                         |
|  [       SAVE NEW PASSWORD           ]  |
+-----------------------------------------+
```

**Fields:** identifier, 6 digit code (numeric keypad, one field with `autocomplete="one-time-code"`), new password, repeat password.

**Validations**

- The reply to step 1 is always "If the account exists, a code was sent". It does not reveal whether the account exists.
- Code: 6 digits, 10 minutes, 5 tries, then a new code is needed.
- New password: at least 10 characters, not on the common-password list, equal to the repeat field (NFR-SEC-005). No forced mix of symbols.
- A temporary password from the office (BR-038) is used on S-AUT-01 and leads to step 3 directly.

**Actions:** send code, resend (after 60 seconds), save new password. After saving, all other sessions of the account end and the user signs in again.

## S-AUT-03 First sign-in and privacy notice (Kuingia mara ya kwanza)

**Release:** R1.  
**Roles:** ALLSCHOOL S; `platform_admin` S  
**FR:** FR-AUT-004, FR-PRV-001, FR-AUT-005, FR-AUT-006

```text
+-----------------------------------------+
|  Welcome, Asha                          |
+-----------------------------------------+
|  1. Choose your own password            |
|  New password     [ ************    ]   |
|  Repeat           [ ************    ]   |
|                                         |
|  2. Privacy notice (short)              |
|  SmartSchool keeps attendance and       |
|  lesson records of students and         |
|  staff of your school. Only people      |
|  who need them can see them. We do      |
|  not store illness details.             |
|  [Read the full notice]                 |
|                                         |
|  [x] I have read the privacy notice     |
|                                         |
|  [            CONTINUE               ]  |
+-----------------------------------------+
```

**Fields:** new password, repeat, acceptance checkbox. **Validations:** same password rules as S-AUT-02. The checkbox must be ticked, the acceptance time and notice version are stored. **Actions:** continue. For roles that must use two-factor (FR-AUT-005, FR-AUT-006) the next screen is S-AUT-04 in setup mode.

The notice text itself is owned by the [legal checklist](../../06-delivery/legal-checklist.md) and must exist in English and Kiswahili before the pilot (NFR-PRI-008).

## S-AUT-04 Two-factor code (Msimbo wa hatua mbili)

**Release:** R1 for `platform_admin` and `school_admin`, R2 for leadership.  
**Roles:** `platform_admin` S; `school_admin` S; `head_teacher` S; `deputy_head` S; `chief_academic` S; ALLSCHOOL S  
**FR:** FR-AUT-005, FR-AUT-006, NFR-SEC-006

```text
+-----------------------------------------+
|  Second step                            |
+-----------------------------------------+
|  Enter the 6 digit code from your       |
|  authenticator app.                     |
|                                         |
|  [ _ ][ _ ][ _ ][ _ ][ _ ][ _ ]         |
|                                         |
|  [            VERIFY                 ]  |
|                                         |
|  Use a recovery code instead            |
|  Send a code by SMS (if enabled)        |
|                                         |
|  No smartphone? Ask your school         |
|  administrator for another way.         |
+-----------------------------------------+
```

Setup mode (first time) shows a QR code and the text key, asks for one code to confirm, and then shows 8 one-time recovery codes once with "Copy" and "I saved them".

**Fields:** 6 digit code or recovery code. **Validations:** digits only, 5 tries then a 2 minute delay. **Actions:** verify, use recovery code, SMS code when the school enabled it (OQ-023, OQ-024). Options for leaders without a smartphone are an open question and the screen text must not promise one.

## S-AUT-05 Switch school (Badilisha shule)

**Release:** R2.  
**Roles:** ALLSCHOOL R  
**FR:** FR-USR-005

```text
+-----------------------------------------+
|  Which school?                          |
+-----------------------------------------+
|  ( ) Nundu Secondary School             |
|      Subject Teacher, Class Teacher     |
|  (o) Example Girls Secondary            |
|      Deputy Head Teacher                |
|                                         |
|  [           OPEN SCHOOL             ]  |
|  The app shows one school at a time.    |
+-----------------------------------------+
```

**Fields:** school (radio list of active memberships with role names in the user's language). **Validations:** only memberships with status `active` in a school whose status allows sign-in (FR-SCH-006). **Actions:** open school. Switching clears the local cache of the previous school (NFR-OFF-003). A person with one membership never sees this screen.
