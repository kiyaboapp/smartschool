# ADR-0012: Reports and PDF generation

- **Status:** Accepted for R1 (print) and R2 (client PDF, server merge). The R2 parts are confirmed by a spike on the lowest-end device.
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [reports-and-pdf.md](../03-architecture/reports-and-pdf.md), FR-RPT-002 to FR-RPT-008, FR-PRV-004, BR-014, BR-032 to BR-035, NFR-PER-002, NFR-PER-004, NFR-PER-005

## Context

The source lists jsPDF with autotable and pdf-lib, and requires online view, PDF, merge and print. It does not say where figures are computed or where PDFs are made. Constraints: a 2 GB RAM phone, a 200 KB initial JavaScript budget, children's data in reports, Swahili and English text, and the need for one definition of each figure so the screen and the document agree.

## Decision

1. **Figures are computed in the database**, by functions that check the caller's role and return JSON with a header (range, filters, generated time, data cut-off, school days, separate counts of pending and returned). Approved data only (BR-032).
2. **R1 output:** online view and **print stylesheet**. The browser's "Save as PDF" covers the need on PC.
3. **R2 output:** PDF for one report rendered **in the browser** from the same JSON, with jsPDF and autotable loaded on demand (not in the main bundle), and a font subset embedded.
4. **Merge in R2:** a server function with pdf-lib merges PDFs that the client uploaded to a temporary private location. Limit 20 files and 10 MB. The function re-checks ownership of the files, returns a signed link and deletes inputs and outputs within an hour.
5. **No scheduled PDF emails.** Lists of names do not go by email.
6. **Font:** an open-licence sans font subset (Latin and Latin Extended), regular and bold, about 150 KB each, loaded on first PDF.
7. **Watermark** with the user and date on any PDF that lists student names (FR-PRV-004).
8. **Fallback:** if the spike shows that client rendering fails on the lowest device for tables above about 500 rows, render large tables on the server and keep the small ones on the client.
9. **Reproducibility:** each saved or exported report stores its parameters, cut-off and checksum (FR-RPT-008).

## Consequences

- One source of truth for every figure. A change of definition is a change in one function.
- R1 needs no PDF code at all. The print layout still needs design effort and testing on common printers and on Android Chrome.
- Client PDF needs a memory budget and a device test. Fonts add download once.
- A server function touches PDFs with names during a merge. It is short-lived and audited, and it is listed in the definer and server function register.
- Reports need database functions for each report, which are SQL to write and test. Changing a layout does not need a database change, a change of a figure does.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| **Compute figures in the browser** from raw rows | Moves thousands of rows to weak phones, duplicates definitions, and exposes more data than needed |
| **All PDFs on the server with a headless browser** | Best layout fidelity. Too heavy for the function runtime, a separate service to run, and names pass through it. Kept as a fallback for large tables |
| **pdf-lib for everything** | Drawing library without layout. Table layout by hand is slow to build and maintain |
| **Server-side merge via a paid PDF API** | Student data to a third party |
| **Client-side merge** | A 2 GB phone merging many pages risks out-of-memory. Acceptable for two or three small files and allowed for those |
| **Stored PDFs as the record of a report** | Not needed. The report can be regenerated from stored parameters and a cut-off. A stored PDF would be another file of names to protect |
| **Spreadsheet export as the main output** | Requested by some administrators (CSV is provided in R2), but the source and the users expect printable reports |
