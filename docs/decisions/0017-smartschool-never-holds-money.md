# ADR-0017: SmartSchool never holds or moves money

- **Status:** Accepted (applies if fees are ever built)
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [fees-and-mobile-money.md](../09-roadmap/fees-and-mobile-money.md), OQ-038, [goals-and-non-goals.md](../01-vision-and-scope/goals-and-non-goals.md)

## Context

The source addendum lists fees and mobile money. Payment services in Tanzania are regulated, and the rules for a school software provider that touches payments were not verified (confidence Low, a lawyer is needed). A mistake with money has a legal and a financial cost and touches families directly.

## Decision

1. The product does not hold, transfer or settle money in any release. It may record fees owed and payments received by the school (ledger) and reconcile a statement the school provides.
2. Any collection through mobile money or banks goes through a **licensed third party** chosen with a lawyer's written opinion, with the school as merchant. Settlement goes to the school's account.
3. Fee data is personal data of children and their families and enters the DPIA and the retention rules before build.

## Consequences

- F0 (ledger) and F1 (statement reconciliation) in [fees-and-mobile-money.md](../09-roadmap/fees-and-mobile-money.md) are possible without a payment licence. F2 needs a partner and is not estimated.
- A `bursar` role would be a new canonical role and needs an amendment of [ADR-0002](0002-canonical-role-model.md).

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Become a payment aggregator | Needs its own licence and capital, far outside the team |
| Integrate directly with each mobile money operator | Four contracts and four sets of rules, with the same licensing question |
| Exclude all fee features forever | Possible, but schools may ask. The ledger is low risk and useful |
