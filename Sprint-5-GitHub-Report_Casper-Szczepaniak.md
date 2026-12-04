# TrainFUEL — Sprint 5 GitHub Report

**Repository:** https://github.com/szcze006/TrainFuel  
**Contributor:** Casper Szczepaniak (szcze006)  
**Report date:** December 4, 2026 (America/Chicago)  
**Sprint dates (Jira):** November 30 – December 4, 2026 (CST)  
**Official window:** Nov 30, 1:21 AM CST – Dec 4, 12:00 AM CST (Jira sprint 38; still active at report time).

## Pull requests merged during Sprint 5

| PR / title | Author | Reviewer / decision | Merge date and time (CST) | Target | PR commits |
|---|---|---|---|---|---:|
| [#38 — Sprint 5: nutrition analytics and meal management](https://github.com/szcze006/TrainFuel/pull/38) | szcze006 | micze001 — Approved Dec 1, 12:47 PM | Dec 1, 2026, 2:46:42 PM | dev | 2 |
| [#39 — Correct Sprint 2–5 GitHub and Jira reports](https://github.com/szcze006/TrainFuel/pull/39) | szcze006 | micze001 — Approved Dec 1, 12:49 PM | Dec 1, 2026, 2:46:27 PM | main | 2 |

PR #38 opened Nov 30 at 6:13 PM CST and was merged after Kacper Miczek approved it. PR #39 opened Nov 30 at 6:15 PM CST and was documentation-only. The merge commits are [44ecd10](https://github.com/szcze006/TrainFuel/commit/44ecd10e6154daf1c73adb26a68020b1c92d6083) and [a346a35](https://github.com/szcze006/TrainFuel/commit/a346a357a3138e7e7365b652ce85fe22e08a7213), respectively. No unmerged PR is counted as delivered.

## Individual contribution

- [TFUEL-72](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-72): seven-day calorie/protein analytics and target line.
- [TFUEL-73](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-73): days logged, goal attainment and logged-day averages.
- [TFUEL-74](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-74): account-local meal favorites and quick logging.
- [TFUEL-75](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-75): rule-based meal suggestions with estimated macros.
- [TFUEL-76](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-76): meal editing with validation and Firestore update retaining ID and date.
- [TFUEL-77](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-77): searchable recent history and today-only filter.

PR #38 adds 309 lines to MyApp/ContentView.swift. Source integration is verified in the merged PR, not a substitute for running the app.

## Commit activity

| Metric | Value |
|---|---|
| Unique authored commits in merged PRs above | 4 |
| Feature commits | 2 |
| Documentation commits | 2 |
| Date range (CST) | November 30, 2026, 5:52–6:15 PM |
| Scope | Individual commits in the listed merged PRs; excludes merge commits, Kacper's work and post-window report revisions. |

| Commit | Description | Date/time (CST) |
|---|---|---|
| [104d80d](https://github.com/szcze006/TrainFuel/commit/104d80dc2cbfbe8d94b9a9d6dda18adf2431a708) | Add weekly nutrition analytics and target tracking | Nov 30, 5:52:23 PM |
| [b5031bf](https://github.com/szcze006/TrainFuel/commit/b5031bfbcd36aaa0ca4403d78b6e972d4e324fb0) | Add favorite meals, smart suggestions, searchable history and meal editing | Nov 30, 5:53:52 PM |
| [6dc3099](https://github.com/szcze006/TrainFuel/commit/6dc30994278e11ba0c3d6d825ad0aa36865d142e) | Reconcile Sprint 2–5 Jira reports with verified sprint records | Nov 30, 6:13:57 PM |
| [0a3eece](https://github.com/szcze006/TrainFuel/commit/0a3eeceabf2c7e3a1406cc1300335965bc73cace) | Correct Sprint 2–5 GitHub reports using actual commits and PR metadata | Nov 30, 6:15:08 PM |

## Workflow and evidence

Feature branch feature/sprint-5 → dev; documentation branch docs/correct-sprint-reports → main. Both PRs received recorded peer approval before merging. The feature is merged into dev, not claimed released on main. GitHub Actions runs for the inspected feature head and merge commit were not found; Xcode build, simulator acceptance testing and regression evidence are not independently verified. Jira records all six nutrition issues as Done following the December 4 status transitions at approximately 11:51 AM CST, after the scheduled sprint end. These status changes reflect the contributor's decision based on the peer-approved, merged implementation, not independent confirmation of simulator testing.

- [PR #38 review and merge](https://github.com/szcze006/TrainFuel/pull/38)
- [PR #39 review and merge](https://github.com/szcze006/TrainFuel/pull/39)
- [Sprint-filtered Jira issues](https://rangers-team-ik0pzjj8.atlassian.net/issues/?jql=project%20%3D%20TFUEL%20AND%20sprint%20%3D%2038)
- [Companion Jira report](Sprint-5-Jira-Report.md)

## Final verification checklist

- [x] Report date and official sprint dates recorded.
- [x] Only PRs merged within the sprint window included in the delivery table.
- [x] Actual author, reviewer, approval, merge dates, target branches and PR links recorded.
- [x] Individual commit count, date range and SHA links recorded.
- [x] Feature and documentation work distinguished.
- [x] Jira and GitHub status reconciled; evidence links included.
- [ ] Independent simulator/build/regression evidence available — pending verification.

**Status:** Code merged to dev and peer-approved; all six Jira issues now Done. Acceptance testing not independently verified. Report updated on December 4 after the Jira transitions.
