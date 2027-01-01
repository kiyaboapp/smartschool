# Accessibility and low-end devices

Two goals that push in the same direction: a teacher on a 2 GB phone with a weak signal, and a person using a screen reader or large text. Fast, plain, high contrast, big targets and no hover-only controls help both. Related requirements: NFR-USE-004, NFR-PER-001 to NFR-PER-005, NFR-OFF-001, NFR-OFF-003.

## 1. Target

**WCAG 2.2 level AA** for the web app and the Android shell (Capacitor shows the same web content). No claim of conformance is made before an audit: the claim needs a test with a screen reader on a real Android phone at the pilot (planned in the test strategy, later pass).

WCAG 2.2 criteria that shape specific screens:

| Criterion | What it means here | Where it shows |
|-----------|--------------------|----------------|
| 1.1.1 Non-text content | Icons have text or an accessible name. Charts have a table alternative | Dashboards, S-RPT-10 |
| 1.3.1 Info and relationships | Forms use real labels, tables use header cells, lists are lists | All |
| 1.4.1 Use of colour | Status has word and symbol | [design tokens section 1.4](design-tokens-and-components.md#14-status-vocabulary) |
| 1.4.3, 1.4.11 Contrast | Text 4.5 or more, borders and icons 3 or more, measured | [design tokens section 1.2](design-tokens-and-components.md#12-contrast-ratios-computed) |
| 1.4.4, 1.4.10 Resize and reflow | 200 percent text, no sideways scroll at 320 dp except data tables that scroll on purpose | Reports preview |
| 2.1.1 Keyboard | Everything reachable by keyboard on desktop. Switch and TalkBack on Android | Admin screens |
| 2.2.1 Timing adjustable | A 2 minute warning before the 12 hour idle sign-out. Drafts are kept | S-STA-08 |
| 2.4.3, 2.4.7, 2.4.11 Focus | Logical order, visible ring, focus not hidden by the sticky header or banner | Sticky footers |
| 2.5.7 Dragging movements | Reordering topics has Up and Down buttons, no drag-only control | S-ADM-09 |
| 2.5.8 Target size (minimum) | 48 dp targets meet and exceed the 24 px minimum | All |
| 3.1.1, 3.1.2 Language | `lang` on the page and on mixed-language pieces (an English term in a Swahili sentence) | All |
| 3.2.6 Consistent help | Help link in the same place on every screen | Footer and More |
| 3.3.1, 3.3.3 Error identification and suggestion | Error summary with links, plain next step | Forms |
| 3.3.7 Redundant entry | The app does not ask twice for data it has (stream, date, teacher are pre-filled from the context) | S-ATT-01, S-LES-02 |
| 3.3.8 Accessible authentication | No memory puzzle or transcription test. Password and code fields allow paste and autofill | S-AUT-01, S-AUT-02, S-AUT-04 |
| 4.1.3 Status messages | The live count, toasts and the sync banner use polite live regions | S-ATT-01, S-STA-01 |

## 2. Screen reader behaviour for the three hardest screens

| Screen | Behaviour |
|--------|-----------|
| S-ATT-01 attendance form | Each student row is a radio group with the student's name as the group label. The current status is read as "Amina Hassan, Present". The live count panel is a table. It announces "Absent 3, present 39 of 42" after a change, at most once per second and only after marking stops for 500 ms |
| S-REV-02 review | Headings for the figures, the return dialog traps focus and returns it to the button, the reason field announces its 10 character minimum and the count |
| S-RPT tables | Real table markup with a caption (report name and range), `scope` on headers, no layout tables |

## 3. Devices and networks

### 3.1 Reference device and network

| Item | Value | Source |
|------|-------|--------|
| Screen | 360 dp wide, tested also at 320 dp | NFR-PER-005 |
| RAM | 2 GB | NFR-PER-005 |
| Android | 8.0 (API 26) and later | NFR-USE-002 |
| Browser | Chrome and Firefox from the last 3 years, Samsung Internet | NFR-USE-002 |
| Network profile | 400 kbit/s, 400 ms round trip, for the budgets below | NFR-PER-001 |

The real devices and speeds at the pilot school are unknown (OQ-010). The profile is a planning value and is replaced by measurements at the pilot.

### 3.2 Transfer time at 400 kbit/s (computed)

Transfer time = bytes x 8 / bandwidth, not counting round trips or parsing. Computed with a one line script.

| Payload (compressed) | At 400 kbit/s | At 1 Mbit/s |
|----------------------|--------------:|------------:|
| 100 KB | 2.0 s | 0.8 s |
| 200 KB | 4.1 s | 1.6 s |
| 250 KB | 5.1 s | 2.0 s |
| 400 KB | 8.2 s | 3.3 s |
| 500 KB | 10.2 s | 4.1 s |

**Finding for the requirements.** NFR-PER-001 says the sign-in page loads in 8 s or less at 400 kbit/s and 400 ms round trip. NFR-PER-002 allows 500 KB of route data, which alone takes 10.2 s at that speed. The two figures agree only if the **sign-in route is much smaller than the main route**. With about 4 round trips for HTML, CSS, JavaScript and the first API call (4 x 0.4 s = 1.6 s), the sign-in page must transfer at most about 250 KB (5.1 s) to stay under 8 s with margin for parsing. Recommendation for the next revision of the requirements: sign-in route at most 250 KB in total and 150 KB of JavaScript, main route at most 200 KB of JavaScript (as NFR-PER-002), and a service worker that precaches the app shell after sign-in so that repeat visits load in 3 s or less. This was recorded as [OQ-033](../01-vision-and-scope/open-questions.md) and is now applied in [non-functional.md](../02-requirements/non-functional.md) (NFR-PER-001 and NFR-PER-002 state the budget per route).

### 3.3 Performance rules for screens

1. **Server-light first paint.** Render the shell from the service worker cache, then the data. The skeleton appears within 1 s (S-STA-05).
2. **Lists page at 25 rows.** The attendance form is the exception: the whole roll of up to 60 students is in the DOM, about 60 rows of 5 elements, which is small. A roll above 100 rows uses a windowed list.
3. **No web fonts, no photos, no video** in the UI. Icons come from one sprite under 10 KB.
4. **Lazy load heavy parts:** the PDF library and the font subset (400 KB at most, only on the first PDF, NFR budget in reports-and-pdf.md section 8), the chart code (none in R1, tables first), the CSV parser.
5. **No polling.** Lists refresh on open and on pull to refresh. The only background traffic is the sync queue and push.
6. **Small payloads.** Attendance sends the exceptions and the request id, not 60 rows, when the defaults apply (the roll is already on the server). A typical absentee list is a few hundred bytes.
7. **Images of documents** uploaded by teachers are resized on the phone to 1600 px on the long side before upload when they exceed 1 MB, within the 10 MB limit (FR-DOC-001).
8. **Memory.** No unbounded in-memory lists. Report tables over 1,500 rows ask to narrow the range on phones (S-RPT-02). The local store keeps only what the role needs (NFR-OFF-003).
9. **CPU.** No layout animation. No heavy runtime work on the main thread during typing (the live count recomputes 60 rows, which is trivial, but it is debounced).

### 3.4 Data saver mode

A per-user switch (S-SET-01), on by default for Android devices on mobile data (detected by the Network Information API where it exists, otherwise asked once).

| With data saver on | Effect |
|--------------------|--------|
| Images | School logo not loaded in the header |
| Refresh | No automatic refresh of dashboards when the app returns to the foreground. Pull to refresh only |
| Prefetch | Off. Only the current screen's data is fetched |
| Documents | Files open only on tap, with the size shown before download ("forces-plan.pdf, 2.4 MB") |
| Reports | The PDF library loads only when PDF is pressed, with a size notice above 200 KB |

### 3.5 Offline

Offline behaviour is in [offline-first-and-sync.md](../03-architecture/offline-first-and-sync.md) and [screens/system-states.md](screens/system-states.md). For accessibility: the offline banner is text (not only an icon), the sync state words are read by screen readers, and a conflict moves focus to its title.

### 3.6 Battery and shared devices

- Many phones are shared or lent. Sign out clears cached personal data (NFR-OFF-003). The sign-in screen does not show the name of the last user.
- "Remember this device" is offered only on a registered Android device or after the user confirms it is private (S-AUT-01, NFR-SEC-010).
- The app holds no wake locks and starts no timers in the background except the sync retry.

## 4. Sunlight and print

- **High contrast mode** (S-SET-01) uses the `hc-` tokens (21:1 black on white). It is the answer to outdoor use, where the screen backlight is weak (NFR-USE-004).
- Reports print in black and white with text and symbols for status, A4, portrait for lists and landscape for wide tables ([reports.md](screens/reports.md)).

## 5. Test plan for this section

| Check | How | When |
|-------|-----|------|
| Contrast pairs | The contrast table is a unit test over the theme file: any pair not in the table fails the build | R1 build |
| Automated checks | Axe or Lighthouse accessibility audit on each screen in the screens list | Each release |
| Screen reader | TalkBack walk through S-AUT-01, S-ATT-01, S-REV-02, S-LES-02 on a real phone | Before the pilot |
| Text size | 200 percent and 320 dp reflow on S-ATT-01 and S-RPT-02 | Before the pilot |
| Low-end run | A phone of 2 GB RAM on the 400 kbit/s profile: NFR-PER-001 and NFR-PER-003 | Before the pilot, see the [performance test plan](../07-quality/performance-test-plan.md) |
| Usability | 5 teachers, timed: attendance in 2 minutes, a lesson record in 1 minute (NFR-USE-003) | Pilot |
