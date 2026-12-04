# Sprint 5 — Static analysis evidence and manual source review

**Date:** December 4, 2026 (CST; after scheduled sprint end, sprint still active in Jira).
**Scope:** Swift/SwiftUI nutrition changes in [PR #38](https://github.com/szcze006/TrainFuel/pull/38), merged into dev at [44ecd10](https://github.com/szcze006/TrainFuel/commit/44ecd10e6154daf1c73adb26a68020b1c92d6083), MyApp/ContentView.swift. main and dev have diverged; scanning main alone would not establish coverage of this feature.

## Automated analysis evidence

- [SonarQube report (PDF)](SonarQube-Report.pdf) — dashboard-derived summary of the December 4, 2026, 11:19 AM analysis; exact analyzed revision and branch not visible in the supplied screenshots.
- [Trivy report (PDF)](Trivy-Report.pdf) — generated from the December 4, 2026, 11:35 AM CST automated filesystem scan of merge commit 44ecd10e6154daf1c73adb26a68020b1c92d6083, using Trivy 0.77.0 on macOS.

| SonarQube metric | Sprint 4 dashboard baseline | December 4 dashboard |
|---|---|---|
| Reliability issues | 0 | 0 (A) |
| Security issues | 3 | 5 (C): 1 high, 4 medium |
| Maintainability issues | 0 | 0 (A) |
| Security hotspots | 0 | Count not shown; 100% reviewed |
| Duplication | 0.0% | 0.0% |
| Quality Gate | Not computed | Failed (1 condition) |

Sprint 4 baseline: [dashboard-derived report generator](../../scripts/sprint4_sonar_pdf.py).

Trivy identified 13 Swift packages in one Package.resolved file and returned no vulnerability records: CRITICAL 0, HIGH 0, MEDIUM 0, LOW 0. The scan was configured for dependency vulnerabilities only; secrets, misconfigurations and runtime behavior were not tested. Both scans were recorded on December 4 after the scheduled midnight sprint end, while Jira remained active. No scan was backdated.

## Manual source review (not automated scanner findings)

| Area | Potential issue | Recommendation |
|---|---|---|
| Sprint5MealTools.log / MealStore.addMeal | Success feedback is shown before Firestore confirms persistence; addMeal logs failures to console while retaining optimistic local entry. | Return completion or async result, reconcile optimistic entry on failure, surface retry UI. |
| Sprint5EditMeal.valid / MealStore totals | Nonnegative integers have no realistic upper bound; extreme accepted values could overflow totals or macro arithmetic. | Apply domain limits and safe aggregate arithmetic; test extreme inputs. |
| Sprint5MealTools.saveFavorites | Encoding failures are silently ignored and favorite feedback can imply persistence succeeded. | Surface persistence failure or log it appropriately; test relaunch and account switching. |
| Sprint5NutritionAnalytics / history | Analytics depend on loaded MealStore data; completeness across all seven days and 30-day history needs verification. | Test cold launch, unloaded dates, empty days and reload. |

These are manual review observations, not SonarQube or Trivy issue counts. No Xcode runtime test was performed.

## Remaining verification and reproducibility

Run SonarQube Cloud on the actual Sprint 5 dev code, verifying the dashboard branch and analyzed commit. Record analysis date/time, edition, quality profile/gate, scanned paths and exclusions, reliability/security/maintainability counts, hotspots and gate status. If the plan only supports main analysis, integrate dev through the team's normal reviewed PR process before scanning main.

For Trivy, from an authenticated local checkout:

```sh
git fetch origin
git worktree add --detach ../trainfuel-sprint5-scan 44ecd10e6154daf1c73adb26a68020b1c92d6083
cd ../trainfuel-sprint5-scan
trivy --version
trivy fs --scanners vuln --severity CRITICAL,HIGH,MEDIUM,LOW --format json --output ../trivy-sprint5.json .
```

Record tool version, scan time, commit, scope and exclusions. Both PDF summaries are now in this folder. The outstanding automated-analysis verification is the exact SonarQube branch and revision, not the Trivy scan. Do not backdate scans or substitute old results.

## Reflection

The December 4 SonarQube dashboard showed five security issues, up from three in Sprint 4; prioritize the high-severity finding and identify the failed Quality Gate condition. Trivy found no dependency vulnerabilities in the verified feature merge. Verify SonarQube coverage of the actual Sprint 5 source. Prioritize reliable meal persistence and numerical validation, then verify with simulator and regression tests.
