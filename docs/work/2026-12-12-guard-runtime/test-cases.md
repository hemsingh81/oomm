# Test cases: Shell guard run-time targets

| # | Check | Result |
|---|-------|--------|
| TC1–TC8 | Requirement items 1–8: 142 probe rows against the requirement's "After" column, 0 mismatches | pass |
| TC9 | Regression: 23 everyday commands on main, all allowed | pass |
| TC10 | Regression: 10 everyday commands at implement, all allowed | pass |
| TC11 | Deep nesting fails closed in 0.06 s | pass |
| TC12 | Full suite on bash 3.2: all suites pass, e2e 1142/0 | pass |
| TC13 | Docs: CHANGELOG, flow page, known issues, README index | pass |

Automated: `tests/e2e.sh` (1142 cases) holds every requirement row and review-round case.
