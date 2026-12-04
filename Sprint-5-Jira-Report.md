# TrainFUEL — Sprint 5 Jira Report

**Contributor:** Casper Szczepaniak (szcze006)  
**Report date:** December 4, 2026 (America/Chicago)  
**Sprint dates:** November 30 – December 4, 2026  
**Sprint ID:** 38; scheduled start Nov 30, 1:21 AM CST; scheduled end Dec 4, 12:00 AM CST  
**Actual closure:** Active in Jira at time of verification; not yet closed.  
**Project:** [Fitness/Nutrition (TFUEL)](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/summary)

## Sprint focus

Fitness improvements (training plans, workout editing, exercise logging and trends) and nutrition improvements (analytics, consistency, favorites, suggestions, editing and searchable history). No formal sprint goal was entered in Jira.

## Sprint commitment vs delivery

| Metric | Count |
|---|---:|
| Issues committed at start (per Kacper's sprint report) | 7 |
| Issues added during sprint | 6 |
| Current sprint membership | 13 |
| Issues completed (Done) | 7 |
| Issues not completed (In Review) | 6 |

The six nutrition issues were created Nov 30 at 6:06 PM CST, after the sprint started. Kacper's report identifies TFUEL-65–71 as the seven original commitments; their creation dates precede the start. Historical start membership is reported by Kacper rather than independently reconstructed from every transition. The six nutrition tasks were merged to dev on Dec 1 and remain In Review in Jira.

## Issue breakdown by type and status

| Issue type | To Do | In Progress | In Review | Done | Total |
|---|---:|---:|---:|---:|---:|
| Task | 0 | 0 | 6 | 7 | 13 |
| Story | 0 | 0 | 0 | 0 | 0 |
| Bug | 0 | 0 | 0 | 0 | 0 |

## Sprint issues and GitHub implementation

| Issue | Description | Assignee | Points | Jira status | PR |
|---|---|---|---:|---|---|
| [TFUEL-65](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-65) | Add goal-based Weight Training plans | Kacper Miczek | 3 | Done | [#31](https://github.com/szcze006/TrainFuel/pull/31) |
| [TFUEL-66](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-66) | Edit, delete and backdate workouts | Kacper Miczek | 3 | Done | [#32](https://github.com/szcze006/TrainFuel/pull/32) |
| [TFUEL-67](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-67) | Add weekly workout streaks and trends | Kacper Miczek | 3 | Done | [#33](https://github.com/szcze006/TrainFuel/pull/33) |
| [TFUEL-68](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-68) | Reduce scrolling in Fitness and Profile | Kacper Miczek | 1 | Done | [#34](https://github.com/szcze006/TrainFuel/pull/34) |
| [TFUEL-69](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-69) | Log exercises, sets, reps and weight | Kacper Miczek | 3 | Done | [#35](https://github.com/szcze006/TrainFuel/pull/35) |
| [TFUEL-70](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-70) | Fill in exercises when logging a planned workout | Kacper Miczek | 3 | Done | [#36](https://github.com/szcze006/TrainFuel/pull/36) |
| [TFUEL-71](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-71) | Add goal-based plans for other sports | Kacper Miczek | 3 | Done | [#37](https://github.com/szcze006/TrainFuel/pull/37) |
| [TFUEL-72](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-72) | Add weekly nutrition analytics | Casper Szczepaniak | 3 | In Review | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-73](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-73) | Track nutrition consistency and average intake | Casper Szczepaniak | 3 | In Review | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-74](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-74) | Add favorite meals and quick meal logging | Casper Szczepaniak | 2 | In Review | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-75](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-75) | Add smart meal suggestions based on remaining macros | Casper Szczepaniak | 3 | In Review | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-76](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-76) | Enable editing of previously logged meals | Casper Szczepaniak | 3 | In Review | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-77](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-77) | Add searchable meal history and date filtering | Casper Szczepaniak | 2 | In Review | [#38](https://github.com/szcze006/TrainFuel/pull/38) |

## Per-student work allocation

| Student | Assigned | Done | In Review | Assigned points | Done points |
|---|---:|---:|---:|---:|---:|
| Casper Szczepaniak | 6 | 0 | 6 | 16 | 0 |
| Kacper Miczek | 7 | 7 | 0 | 19 | 19 |
| Total | 13 | 7 | 6 | 35 | 19 |

My six issues are assigned to me and include acceptance criteria. PR #38 covers all six and received peer approval on December 1 before merging. Acceptance checks remain outstanding as independently verified evidence: seven-day chart and target calculations; averages excluding unlogged days; favorite persistence and quick logging; suggestions responding to remaining macros; Firestore edit persistence and input validation; and search/date filter behavior.

## Estimation and accuracy

| Metric | Value |
|---|---:|
| Original committed points (per partner report) | 19 |
| Added points | 16 |
| Final recorded scope | 35 |
| Completed points | 19 |
| Original commitment delivery | 19/19 = 100% |
| Overall point completion | 19/35 = 54.3% |
| Overall issue completion | 7/13 = 53.8% |

The six added tasks account for all 16 points still in review. Current statuses and estimates exactly match Kacper's Jira report in PR #41 as checked December 4. A code merge does not alone establish that acceptance criteria were tested.

## Workflow discipline

- [x] Report date, sprint dates, ID, project and evidence links included.
- [x] All 13 tickets reconciled with Jira; all six nutrition tickets assigned to Casper.
- [x] Estimates, status totals, individual allocation and delivery percentages reconciled with Kacper.
- [x] Nutrition PR peer approval and merge verified against GitHub.
- [ ] All nutrition acceptance criteria independently tested — no verified simulator evidence available.
- [ ] Sprint closed in Jira — still active at snapshot time.

## Blockers, scope changes and spillover

The nutrition PR is approved and merged. Simulator, Firebase persistence and regression checks are not independently confirmed; keep TFUEL-72–77 In Review until those checks pass. Kacper reports the seven fitness tasks as simulator-tested, with VoiceOver and small-device checks outstanding; this is partner-reported evidence. Six nutrition issues (16 points) expanded the scope mid-sprint. No original commitment remains unfinished; the six In Review tasks are potential spillover if the sprint closes before acceptance. Actual spillover cannot be confirmed before Jira closure.

## Evidence links

- [Sprint issues](https://rangers-team-ik0pzjj8.atlassian.net/issues/?jql=project%20%3D%20TFUEL%20AND%20sprint%20%3D%2038)
- [Sprint report](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1/reports/sprint-retrospective?sprint=38)
- [Board](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1)
- [Backlog](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1/backlog)
- [Nutrition feature PR #38](https://github.com/szcze006/TrainFuel/pull/38)
- [Kacper's Jira report PR #41](https://github.com/szcze006/TrainFuel/pull/41) (open at report time)
- [Companion GitHub report](Sprint-5-GitHub-Report_Casper-Szczepaniak.md)

**Snapshot:** December 4, 2026; supersedes the November 30 snapshot without changing historical records.
