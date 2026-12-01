# TrainFUEL — Sprint 4 GitHub Report

**Repository:** https://github.com/szcze006/TrainFuel  
**Contributor:** Casper Szczepaniak (szcze006)  
**Report date (corrected snapshot):** November 30, 2026  
**Sprint dates (Jira, America/Chicago):** October 20 – November 4, 2026

## Pull requests merged during the sprint

| PR | Author | Reviewers / review status | Merge date (Chicago time) | Base | PR commits |
|---|---|---|---|---|---:|
| [#27 — Sprint 4: barcode nutrition lookup, meal-count and Firebase helpers](https://github.com/szcze006/TrainFuel/pull/27) | szcze006 | No formal review recorded | November 2, 2026, 5:51 PM CST | dev | 8 |

Reviewer information comes from GitHub's review submissions. A merged PR without a recorded review is not an approved review.

## Individual contribution

Implemented barcode lookup with Open Food Facts, VisionKit interface and serving size calculations; connected the existing meal form, calendar counts, macro calorie breakdown and scoped Firestore helpers. Follow-up commits addressed scanner state and manual simulator lookup. Meal-photo estimation was primarily the partner's implementation. Broader listener audit and physical-device verification are not established.

## Commit activity

| Metric | Value |
|---|---|
| Verified feature commits listed below | 10 |
| Verified documentation/demo commits listed below | 0 |
| First listed commit date | Nov 2, 2026 |
| Last listed commit date | Nov 2, 2026 |
| Count scope | Listed unique commits; excludes merge commits and partner commits. Not represented as an exhaustive repository-wide author count. |

| Commit | Description | Date (Chicago time, 2026) |
|---|---|---|
| [169cf13](https://github.com/szcze006/TrainFuel/commit/169cf134ce280fbda4fba8d3ee6c182eee50704a) | Open Food Facts barcode nutrition lookup | Nov 2 |
| [e3de051](https://github.com/szcze006/TrainFuel/commit/e3de051eb581cb188ef8eed3bae4b40c54a098e0) | VisionKit scanner and nutrition preview | Nov 2 |
| [dc8574e](https://github.com/szcze006/TrainFuel/commit/dc8574e1ef44e654004a7e78cec1092eca105461) | Calendar counts, macro calorie helpers and scoped reads | Nov 2 |
| [45dd841](https://github.com/szcze006/TrainFuel/commit/45dd841c30b6fb0ca35b417cfa3d7b1463cc8fd7) | Integrate scanner and calendar into Xcode | Nov 2 |
| [6aa4a28](https://github.com/szcze006/TrainFuel/commit/6aa4a28288bb6e10962a008530a0ad031a682e5c) | Wire lookup to meal entry and macro breakdown | Nov 2 |
| [5bd48ac](https://github.com/szcze006/TrainFuel/commit/5bd48ac8c0136c7f080c1ee7548b60b8d05bf339) | Calendar meal badges and selected month loading | Nov 2 |
| [3d03618](https://github.com/szcze006/TrainFuel/commit/3d036184452ee8941b5e459bfc29b029b08a4851) | Load monthly calendar meals on demand | Nov 2 |
| [5c07fd3](https://github.com/szcze006/TrainFuel/commit/5c07fd3200275f8c745adb7a27f08ce418a3c4b4) | Add iOS camera privacy text | Nov 2 |
| [e77f2b1](https://github.com/szcze006/TrainFuel/commit/e77f2b1561caa3e0de968d6f2b4ed45e7112e626) | Fix barcode sheet state scope | Nov 2 |
| [0b8893c](https://github.com/szcze006/TrainFuel/commit/0b8893c898b76258658c92f638c25b28d2479df2) | Manual barcode lookup for simulator | Nov 2 |

PR #27 contains eight commits. Two verified follow-ups are listed separately; additional setup changes are not included in this count.

## Git workflow and evidence

- Feature branch feature/sprint-4-casper; PR #27 to dev. Follow-up fixes on dev.
- [Repository](https://github.com/szcze006/TrainFuel)
- [Pull requests](https://github.com/szcze006/TrainFuel/pulls)
- [Jira sprint issues](https://rangers-team-ik0pzjj8.atlassian.net/issues/?jql=project%20%3D%20TFUEL%20AND%20sprint%20%3D%205)

## Final verification checklist

- [x] Report and official sprint dates recorded
- [x] Actual PR number, author and links recorded
- [x] Review submission records checked
- [x] Commit dates and evidence links recorded
- [x] Feature PR merged and actual merge date recorded
- [ ] Formal peer approval recorded (not recorded)
- [ ] Full independent regression/device testing evidence available

**Status:** Historical report reconciled against available GitHub metadata. Missing formal reviews and test evidence are disclosed, not inferred.
