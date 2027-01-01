# Design tokens and components

The visual rules that every wireframe in [screens/](screens/README.md) assumes. Targets: WCAG 2.2 level AA ([accessibility-and-low-end-devices.md](accessibility-and-low-end-devices.md)), a 360 px wide phone with 2 GB RAM (NFR-PER-005), sunlight, and black and white printing (reports-and-pdf.md section 6).

Names are tokens, not hex values in components. A component uses `color.text`, never `#1C1B1F`. Tailwind classes are mapped to these tokens in the theme file ([ADR-0005](../decisions/0005-tech-stack.md) names Tailwind). The theme file is a build task.

## 1. Colour

### 1.1 Palette

| Token | Hex | Role |
|-------|-----|------|
| `text` | #1C1B1F | Body text, headings |
| `text-muted` | #49454F | Secondary text, captions, placeholders |
| `bg` | #FFFFFF | Page background |
| `surface` | #F4F5F7 | Cards, table stripes, grouped areas |
| `border` | #79747E | Field borders, dividers that carry meaning |
| `primary` | #1A4B8C | Buttons, links, focus ring, selected tab |
| `on-primary` | #FFFFFF | Text on `primary` |
| `primary-tint` | #E3ECF9 | Selected row, selected chip |
| `success` / `success-tint` | #146C2E / #E2F4E7 | Approved, Taught, sent |
| `warning` / `warning-tint` | #7A4F00 / #FFF1CC | Returned, compliance warnings |
| `danger` / `danger-tint` | #B3261E / #FCE4E2 | Not entered, overdue, conflict, errors |
| `info` / `info-tint` | #0A5A8F / #DDEEFA | Pending, queued, offline banner |
| `neutral` / `neutral-tint` | #56606B / #E9ECEF | Draft, Not taught, Upcoming, disabled context |

High contrast theme ("sunlight mode", S-SET-01): `hc-text` #000000 on `hc-bg` #FFFFFF, `hc-primary` #003A8C, `hc-danger` #8C0009, `hc-success` #0B4F1F, `hc-border` #000000. Borders become 2 px and tints are removed.

There is no dark theme in R1 to R3. A dark theme costs a second set of contrast checks and is not a school need (OQ-010 asks for device facts at the pilot).

### 1.2 Contrast ratios (computed)

Ratios are computed with the WCAG 2.x relative luminance formula by a small script (sRGB channel linearised with the 0.03928 threshold, ratio = (L1 + 0.05) / (L2 + 0.05)). They are not estimates. Rule: text needs 4.5 or more (WCAG 1.4.3). Borders and icons that carry meaning need 3 or more (WCAG 1.4.11). 7 or more is AAA.

| Foreground token | Hex | Background token | Hex | Use | Ratio | Result |
|---|---|---|---|---|---:|---|
| `text` | #1C1B1F | `bg` | #FFFFFF | text, needs 4.5 | 17.13 | AAA (7 or more) |
| `text` | #1C1B1F | `surface` | #F4F5F7 | text, needs 4.5 | 15.70 | AAA (7 or more) |
| `text-muted` | #49454F | `bg` | #FFFFFF | text, needs 4.5 | 9.34 | AAA (7 or more) |
| `text-muted` | #49454F | `surface` | #F4F5F7 | text, needs 4.5 | 8.57 | AAA (7 or more) |
| `on-primary` | #FFFFFF | `primary` | #1A4B8C | text, needs 4.5 | 8.65 | AAA (7 or more) |
| `primary` | #1A4B8C | `bg` | #FFFFFF | text, needs 4.5 | 8.65 | AAA (7 or more) |
| `primary` | #1A4B8C | `primary-tint` | #E3ECF9 | text, needs 4.5 | 7.26 | AAA (7 or more) |
| `text` | #1C1B1F | `primary-tint` | #E3ECF9 | text, needs 4.5 | 14.38 | AAA (7 or more) |
| `success` | #146C2E | `bg` | #FFFFFF | text, needs 4.5 | 6.53 | Pass |
| `success` | #146C2E | `success-tint` | #E2F4E7 | text, needs 4.5 | 5.70 | Pass |
| `text` | #1C1B1F | `success-tint` | #E2F4E7 | text, needs 4.5 | 14.95 | AAA (7 or more) |
| `warning` | #7A4F00 | `bg` | #FFFFFF | text, needs 4.5 | 7.13 | AAA (7 or more) |
| `warning` | #7A4F00 | `warning-tint` | #FFF1CC | text, needs 4.5 | 6.35 | Pass |
| `text` | #1C1B1F | `warning-tint` | #FFF1CC | text, needs 4.5 | 15.26 | AAA (7 or more) |
| `danger` | #B3261E | `bg` | #FFFFFF | text, needs 4.5 | 6.54 | Pass |
| `danger` | #B3261E | `danger-tint` | #FCE4E2 | text, needs 4.5 | 5.40 | Pass |
| `text` | #1C1B1F | `danger-tint` | #FCE4E2 | text, needs 4.5 | 14.14 | AAA (7 or more) |
| `info` | #0A5A8F | `bg` | #FFFFFF | text, needs 4.5 | 7.31 | AAA (7 or more) |
| `info` | #0A5A8F | `info-tint` | #DDEEFA | text, needs 4.5 | 6.16 | Pass |
| `text` | #1C1B1F | `info-tint` | #DDEEFA | text, needs 4.5 | 14.43 | AAA (7 or more) |
| `neutral` | #56606B | `bg` | #FFFFFF | text, needs 4.5 | 6.40 | Pass |
| `neutral` | #56606B | `neutral-tint` | #E9ECEF | text, needs 4.5 | 5.40 | Pass |
| `text` | #1C1B1F | `neutral-tint` | #E9ECEF | text, needs 4.5 | 14.45 | AAA (7 or more) |
| `bg` | #FFFFFF | `success` | #146C2E | text, needs 4.5 | 6.53 | Pass |
| `bg` | #FFFFFF | `warning` | #7A4F00 | text, needs 4.5 | 7.13 | AAA (7 or more) |
| `bg` | #FFFFFF | `danger` | #B3261E | text, needs 4.5 | 6.54 | Pass |
| `bg` | #FFFFFF | `info` | #0A5A8F | text, needs 4.5 | 7.31 | AAA (7 or more) |
| `bg` | #FFFFFF | `neutral` | #56606B | text, needs 4.5 | 6.40 | Pass |
| `border` | #79747E | `bg` | #FFFFFF | border or icon, needs 3 | 4.55 | Pass |
| `border` | #79747E | `surface` | #F4F5F7 | border or icon, needs 3 | 4.17 | Pass |
| `primary` | #1A4B8C | `bg` | #FFFFFF | border or icon, needs 3 | 8.65 | Pass |
| `hc-text` | #000000 | `hc-bg` | #FFFFFF | text, needs 4.5 | 21.00 | AAA (7 or more) |
| `hc-primary` | #003A8C | `hc-bg` | #FFFFFF | text, needs 4.5 | 10.59 | AAA (7 or more) |
| `hc-danger` | #8C0009 | `hc-bg` | #FFFFFF | text, needs 4.5 | 9.91 | AAA (7 or more) |
| `hc-success` | #0B4F1F | `hc-bg` | #FFFFFF | text, needs 4.5 | 9.76 | AAA (7 or more) |
| `hc-border` | #000000 | `hc-bg` | #FFFFFF | border or icon, needs 3 | 21.00 | Pass |

Every pair in the palette passes AA. The lowest text ratio is 5.40 (`danger` text on `danger-tint`, `neutral` text on `neutral-tint`). The lowest border ratio is 4.17 (`border` on `surface`).

Rules that follow from the table:

- Body text is always `text` or `text-muted`. Coloured text is used only in the pairs listed above, on their own tint or on `bg`.
- A status is never shown by colour alone. Each status has a word and a symbol (section 1.3), so black and white printing and colour blindness do not remove information (WCAG 1.4.1).
- Placeholder text is `text-muted`, never lighter. Labels stay visible above fields. A placeholder is an example, not a label.

### 1.3 Colours that were tried and rejected

Common "material" shades look fine but fail on white. They are listed so nobody re-introduces them.

| Candidate | Ratio on white | Needs | Result |
|---|---:|---|---|
| green #2E9E4F | 3.43 | 4.5 for text | FAIL |
| amber #F5A623 | 2.03 | 4.5 for text | FAIL |
| red #E53935 | 4.23 | 4.5 for text | FAIL |
| grey #9E9E9E | 2.68 | 4.5 for text | FAIL |
| blue #1E88E5 | 3.68 | 4.5 for text | FAIL |
| placeholder #A0A0A0 | 2.61 | 4.5 for text | FAIL |

### 1.4 Status vocabulary

One status, one word, one symbol, one token. The symbols are ASCII-safe in wireframes and are drawn as icons plus the word in the UI. Statuses that BR-014 forbids merging have distinct symbols.

| Status | Swahili | Symbol | Token pair | Where |
|--------|---------|--------|------------|-------|
| Not entered | Haijajazwa | `(!)` | `danger` on `danger-tint` | Periods, attendance, evening report |
| Draft | Rasimu | pencil `[/]` | `neutral` on `neutral-tint` | Forms, lists |
| Pending review | Inasubiri | clock `(~)` | `info` on `info-tint` | Queue, lists |
| Returned | Imerudishwa | back arrow `<-` | `warning` on `warning-tint` | Lists, dashboards |
| Approved, Taught | Imeidhinishwa, Imefundishwa | check `[ok]` | `success` on `success-tint` | Lists, reports |
| Not taught | Haikufundishwa | cross `[x]` | `neutral` on `neutral-tint` | Lessons, cases |
| Compensated | Imefidiwa | check with plus `[ok+]` | `success` on `success-tint` | Case badge on the original period |
| Overdue | Imechelewa | `(!)` solid, white on `danger` | `bg` on `danger` | Cases, dashboards |
| Upcoming | Inakuja | none, plain text | `text-muted` | Periods |
| Holiday | Likizo | none, plain text | `text-muted` | Calendar, lists |
| Conflict | Inahitaji uamuzi wako | `(!)` | `danger` on `danger-tint` | Sync |
| Sent | Imetumwa | `[ok]` | `success` on `success-tint` | Sync |

## 2. Typography

- **Font:** the system font stack (`system-ui`, Roboto on Android, "Segoe UI" on Windows, sans-serif). No web font is loaded for the UI, which saves the download (the PDF font subset alone is budgeted at 150 KB per weight) and avoids a flash of invisible text on 3G. Swahili and English use basic Latin. Accented letters in names come from the system font. PDFs embed a Noto Sans or Open Sans subset (reports-and-pdf.md section 5).
- **Base size** 16 sp. The UI scales with the phone's font-size setting up to 200 percent without loss of content (WCAG 1.4.4).
- **Line height** 1.5 for body text, 1.3 for headings.
- **Numbers** use tabular figures in tables and the live count so columns align.

| Token | Size (sp) | Weight | Use |
|-------|-----------|--------|-----|
| `type.display` | 28 | 700 | Report totals on dashboards |
| `type.headline` | 24 | 700 | Screen title on large screens |
| `type.title` | 20 | 600 | Screen title on phones, card titles |
| `type.body-large` | 18 | 400 | Key values (status, counts) |
| `type.body` | 16 | 400 | Default |
| `type.body-small` | 14 | 400 | Secondary text, table cells on phones |
| `type.caption` | 12 | 400 | Timestamps and hints only. Never the only place for an instruction |

Nothing is set below 12 sp and nothing important is set below 14 sp.

## 3. Spacing and layout

- **Base unit** 4 dp. Scale: 4, 8, 12, 16, 24, 32, 48. Screen side padding 16 dp, 8 dp on screens narrower than 340 dp.
- **Breakpoints:** phone 320 to 599 dp (one column, bottom navigation), tablet 600 to 1023 dp (two columns, navigation rail), desktop 1024 dp and up (side navigation, tables). The design starts at 360 dp and must still work at 320 dp with reflow (WCAG 1.4.10).
- **Touch targets:** at least **48 x 48 dp** for anything tapped, with at least 8 dp between neighbours. This is stricter than NFR-USE-004 (44 px) and the WCAG 2.2 AA minimum of 24 x 24 CSS px (2.5.8), so one figure covers all three. Small glyphs (a 16 dp icon) sit inside a 48 dp hit area.
- **Attendance row fit at 360 dp:** 8 dp padding + name column 120 dp + sex 24 dp + four status cells of 48 dp (192 dp) + 8 dp padding = 352 dp. It fits with 8 dp to spare, so the 4-option control keeps 48 dp cells without a second line. At 320 dp the row switches to two lines (name above, control below). The arithmetic is the reason the status set stays at four (present, truant, permitted, sick).
- **Elevation:** none, except dialogs. Separation is by borders and `surface`, because shadows cost paint time on old GPUs and vanish in sunlight.
- **Motion:** 150 ms fades at most. Honour "reduce motion". No animation is needed to understand state.

## 4. Components

Each component lists its states. Every interactive component has: default, focused (3 px `primary` ring with 2 px offset, at least 3:1 against neighbours), pressed, disabled (with a reason where a person needs to know why).

| Component | Anatomy and rules | States beyond the base | Used in |
|-----------|-------------------|------------------------|---------|
| Button, primary | `primary` fill, `on-primary` text, 48 dp high, full width on phones, one per screen | Loading (label stays, spinner replaces the icon) | Submit, Sign in |
| Button, secondary | Border `primary`, text `primary` | Loading | Save draft, Cancel |
| Button, danger | `danger` text and border, confirm dialog follows | Loading | Return, Suspend, Deactivate |
| Text field | Label above, 48 dp high, helper text below, error text below in `danger` with `(x)` | Error, read only | All forms |
| Password field | Text field with Show toggle, paste allowed (WCAG 3.3.8) | Error | S-AUT-01 |
| Code field | 6 digit boxes, numeric keypad, one-time-code autofill | Error, locked | S-AUT-02, S-AUT-04 |
| Select | Native select on phones (small lists), searchable list for more than 15 options | Empty, error | Forms |
| Segmented control | 2 to 4 options, 48 dp cells, selected cell has border, fill and check, not colour alone | Disabled | Attendance status, Taught or not |
| Checkbox and radio | 24 dp glyph in a 48 dp hit area, label is part of the target | Indeterminate (checkbox) | Forms |
| Status badge | Symbol + word on a tint (section 1.4) | none | Lists, headers |
| Card | `surface`, 1 px `border`, 16 dp padding, one tap target | Loading skeleton | Dashboards |
| Count card | Card with number (`type.display`), label, one tap target | Stale (shows age), alert ring (!) | Dashboards |
| List row | 56 dp minimum, title, secondary line, trailing badge | Selected, swipe is never the only way | Queue, lists |
| Table, desktop | Fixed header, sortable columns, zebra on `surface`, wraps long names | Empty, loading | Admin, reports |
| Table, phone | Each row becomes a card with label and value pairs | As above | Admin |
| Tabs | 48 dp high, max 4 visible, others in More | Selected, badge count | Queue, cases |
| Bottom navigation | 4 destinations + More, label always visible, badge for counts | Selected | Phones |
| Banner | Full width under the header, icon + text + optional action, `info` for offline and sending, `warning` for stale data, `danger` for conflicts | Dismissible only when informational | S-STA-01 |
| Dialog | Title, one sentence, two buttons, focus trapped, Esc closes | Destructive | Return reason, confirm |
| Bottom sheet | Up to 70 percent height, drag handle with a button alternative | none | Queue sheet, pickers |
| Toast | 4 s, at the bottom, never the only confirmation of a save (the screen state also changes) | Undo where reversible | Saves |
| Stepper | Numbered steps with current step announced | Error step | Reset, import, rollover |
| Empty state | Title, one cause, one action | none | S-STA-04 |
| Skeleton | Grey blocks in the layout | none | S-STA-05 |
| File chooser | Button, file name, size, progress, remove | Uploading, waiting for network, error | S-LES-05 |
| Filter chip | 48 dp target, selected state with check | Disabled | Lists |
| Live count panel | Table of derived totals, updates as marks change, announces changes in a polite live region at most once per second | Mismatch impossible by design, shows `[ok]` | S-ATT-01 |

## 5. Iconography

A single SVG sprite under 10 KB. Every icon has a text label nearby or an accessible name. Icons carry no meaning alone (a padlock means "no access" only next to the words).

## 6. What the theme file must contain

A list for the build, not a design: the palette and hc palette (section 1), the 7 type tokens, spacing scale, radius 8 dp for cards and 4 dp for fields, the focus ring, the minimum target rule, and a lint rule that fails the build when a foreground and background pair outside the contrast table is used.
