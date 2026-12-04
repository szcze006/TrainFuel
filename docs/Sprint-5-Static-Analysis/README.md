# Sprint 5 — Static analysis evidence and manual source review

**Date:** December 4, 2026 (CST; after scheduled sprint end, sprint still active in Jira).
**Scope:** Swift/SwiftUI nutrition changes in [PR #38](https://github.com/szcze006/TrainFuel/pull/38), merged into dev at [44ecd10](https://github.com/szcze006/TrainFuel/commit/44ecd10e6154daf1c73adb26a68020b1c92d6083), MyApp/ContentView.swift. main and dev have diverged; scanning main alone would not establish coverage of this feature.

## Automated results — not yet verified

| SonarQube metric | Sprint 4 dashboard baseline | Sprint 5 |
|---|---|---|
| Reliability issues | 0 | Not measured |
| Security issues | 3 | Not measured |
| Maintainability issues | 0 | Not measured |
| Security hotspots | 0 | Not measured |
| Quality Gate | Not computed | Not measured |

Sprint 4 baseline: [dashboard-derived report generator](../../scripts/sprint4_sonar_pdf.py). Sprint 5 Trivy CRITICAL/HIGH/MEDIUM/LOW counts and previous Sprint 4 Trivy PDF counts were not verified. No new scanner result is asserted.

## Manual source review (not automated scanner findings)

| Area | Potential issue | Recommendation |
|---|---|---|
| Sprint5MealTools.log / MealStore.addMeal | Success feedback is shown before Firestore confirms persistence; addMeal logs failures to console while retaining optimistic local entry. | Return completion or async result, reconcile optimistic entry on failure, surface retry UI. |
| Sprint5EditMeal.valid / MealStore totals | Nonnegative integers have no realistic upper bound; extreme accepted values could overflow totals or macro arithmetic. | Apply domain limits and safe aggregate arithmetic; test extreme inputs. |
| Sprint5MealTools.saveFavorites | Encoding failures are silently ignored and favorite feedback can imply persistence succeeded. | Surface persistence failure or log it appropriately; test relaunch and account switching. |
| Sprint5NutritionAnalytics / history | Analytics depend on loaded MealStore data; completeness across all seven days and 30-day history needs verification. | Test cold launch, unloaded dates, empty days and reload. |

These are manual review observations, not SonarQube or Trivy issue counts. No Xcode runtime test was performed.

## Required automated evidence

Run SonarQube Cloud on the actual Sprint 5 dev code, verifying the dashboard branch and analyzed commit. Record analysis date/time, edition, quality profile/gate, scanned paths and exclusions, reliability/security/maintainability counts, hotspots and gate status. If the plan only supports main analysis, integrate dev through the team's normal reviewed PR process before scanning main.

For Trivy, from an authenticated local checkout:

```sh
git fetch origin
git worktree add --detach ../trainfuel-sprint5-scan 44ecd10e6154daf1c73adb26a68020b1c92d6083
cd ../trainfuel-sprint5-scan
trivy --version
trivy fs --scanners vuln --severity CRITICAL,HIGH,MEDIUM,LOW --format json --output ../trivy-sprint5.json .
```

Record tool version, scan time, commit, scope and exclusions. Save real SonarQube and Trivy PDF summaries in this folder, compare against Sprint 4, and include the required automated-analysis statement only if true. Do not backdate scans or substitute old results.

## Reflection

The previous SonarQube dashboard identified three security issues in scan automation. Review those rules and rerun both tools against the actual Sprint 5 source. Prioritize reliable meal persistence and numerical validation, then verify with simulator and regression tests.
