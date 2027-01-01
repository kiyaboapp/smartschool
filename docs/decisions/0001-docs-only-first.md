# ADR-0001: Documentation first, no application code yet

- **Status:** Accepted
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [source review](../00-source-review.md), [requirements](../02-requirements/README.md)

## Context

The only input is a Swahili SRS (v7.0) for a school attendance and teaching-records system in Tanzania. It contains contradictions (who approves, who is absent, which schema file is canonical), gaps (no academic year, no student entity, no password reset) and unverified legal claims. The owner asked for a plan, diagrams, mock-ups and a database design, and said not to trust the source blindly. The source schema was not shown to run on an empty project.

Starting to build on the source would copy its contradictions into code and data.

## Decision

This repository holds documentation only until the requirements, roles, state machines, data model and legal checks are reviewed and accepted by the product owner. The only non-prose artefact is a draft SQL schema that is validated against a real PostgreSQL instance but is not a migration. No application code, scaffolding, build files or CI are added in this phase.

The exit criteria for this phase are: open questions with owner "product owner" answered or given a default, ADRs for the decisions listed in the roadmap accepted, and a lawyer's view on the points marked "verify with a lawyer".

## Consequences

- Cheaper to change a decision now than after code and data exist.
- Nothing runs yet, so usability risks stay unproven until a prototype exists. The roadmap includes a clickable prototype test with teachers before R1 starts.
- Reviewers must read documents, so each document states its decisions and their reasons in short tables.
- The draft schema is validated but must be re-derived into migrations when the build starts (NFR-MNT-001).

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Build R1 straight from the SRS and its SQL | Copies contradictions, and the SQL was not shown to run on an empty database. |
| Write code and docs together | Requirements, roles and data model are still moving. Rework cost is high and review is harder. |
| A prototype without docs | A prototype cannot record which source contradictions were resolved and why. |
