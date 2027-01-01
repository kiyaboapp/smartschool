# Screens: platform administration

Used only by `platform_admin` (Msimamizi wa Mfumo), who creates schools and the first `school_admin`. The role has **no access to school content** (FR-SCH-005, BR-001): these screens show school metadata (name, code, status, plan, counts) and nothing else. The platform console is a separate route from the school app and always requires two-factor (FR-AUT-005).

## S-PLT-01 Schools list (Shule)

**Release:** R1.  
**Roles:** `platform_admin` R  
**FR:** FR-SCH-001, FR-SCH-006, FR-AUT-005

```text
+-------------------------------------------------------------+
|  Schools                                   [+ Create school]|
+-------------------------------------------------------------+
|  Search [ name or code   ]  Status [All              v]     |
+-------------------------------------------------------------+
|  Code    School                 Status     Users  Created   |
|  NUNDU   Nundu Secondary        Pilot      124    02-2026   |
|  EXGIRLS Example Girls Sec.     Active     86     03-2026   |
|  TEST    Test School            Suspended  4      01-2026   |
+-------------------------------------------------------------+
|  No student or teacher names are shown here.                |
+-------------------------------------------------------------+
```

**Fields:** code, name, status (pilot, active, suspended, archived), user count, created month. **Actions:** open school ([S-PLT-03](#s-plt-03-school-detail-and-status-maelezo-ya-shule)), create school. **Validations:** none.

## S-PLT-02 Create school and first administrator (Unda shule)

**Release:** R1.  
**Roles:** `platform_admin` C  
**FR:** FR-SCH-001, FR-SCH-002, FR-USR-001, FR-AUT-008, FR-AUT-005, NFR-SEC-004

```text
+-----------------------------------------+
|  Create school              Step 1 of 2 |
+-----------------------------------------+
|  School name *   [ Nundu Secondary   ]  |
|  Short code *    [ NUNDU ]              |
|  Registration no [ S.0000 ]             |
|  Ownership       [ Government      v ]  |
|  Levels          [x] O-level [ ] A-level|
|  Region *        [ Tanga           v ]  |
|  District *      [ Tanga City      v ]  |
|  Time zone       Africa/Dar_es_Salaam   |
|  Language        [ Kiswahili       v ]  |
|  Status *        (o) Pilot ( ) Active   |
|                                         |
|  [ CANCEL ]               [ NEXT > ]    |
+-----------------------------------------+
|  Step 2 of 2: first School Administrator|
|  Full name *   [ Juma Kileo          ]  |
|  Phone or email * [ 0712 345 678     ]  |
|  [ CREATE SCHOOL AND ACCOUNT ]          |
|  A temporary password is shown once.    |
+-----------------------------------------+
```

The region and district values above are examples, not a claim about the pilot school.

**Fields:** school profile (FR-SCH-002: name, registration number, ownership government, private or faith-based, levels O and A, region, district, time zone default Africa/Dar_es_Salaam, default language, optional logo), first administrator (name, phone or email). **Validations:** short code is 3 to 10 letters or digits and unique on the platform, at least one level, one of phone or email for the administrator and normalised (BR-037), the registration number format is not enforced until the official format is confirmed with the pilot school. **Actions:** create school and account in one server call (the privileged key never reaches the browser, NFR-SEC-004). The first administrator must set up two-factor at first sign-in (FR-AUT-005). Public sign-up stays disabled (FR-AUT-008).

## S-PLT-03 School detail and status (Maelezo ya shule)

**Release:** R1 for status and counts, R2 for export and deletion.  
**Roles:** `platform_admin` RU  
**FR:** FR-SCH-006, FR-SCH-004, FR-SCH-005, FR-AUD-001

```text
+------------------------------------------+
|  < Schools       Nundu Secondary         |
+------------------------------------------+
|  Status      Pilot          [ Change ]   |
|  Created     02-2026                     |
|  Users       124 (3 never signed in)     |
|  Streams     14   Students   590         |
|  Administrators                          |
|    Juma Kileo   active  [Issue temp pw]  |
|                                          |
|  Support access                          |
|    None active. The school grants it.    |
|                                          |
|  Lifecycle                               |
|  [ Export request ]  [ Deletion request ]|
|                                          |
|  Change status: Pilot -> Suspended       |
|  Reason *  [ Unpaid term 2         ]     |
|  Effect: nobody at this school can       |
|  sign in. Data is kept.                  |
|  [ CANCEL ]           [ SUSPEND ]        |
+------------------------------------------+
```

**Fields:** status, counts (aggregates only), school administrators, support access list, lifecycle requests. **Validations:** a status change needs a reason, suspension asks for a typed confirmation (the school short code), archived is allowed only after an export is recorded. **Actions:** change status (sign-in for the whole school follows status, FR-SCH-006), issue a temporary password to a school administrator (the identity check is done by phone call, a procedure in the runbook), start an export or deletion request (FR-SCH-004, procedure in the operations section). All actions are written to the audit log. The platform administrator cannot open school records. Support access requires the school's own grant ([S-SET-08](audit-and-settings.md#s-set-08-support-access-grant-ruhusa-ya-msaada)).
