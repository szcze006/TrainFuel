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
| Issues completed (Done) at updated snapshot | 13 |
| Issues not completed | 0 |

The six nutrition issues were created Nov 30 at 6:06 PM CST, after the sprint started. Kacper's report identifies TFUEL-65–71 as the seven original commitments; their creation dates precede the start. Historical start membership is reported by Kacper rather than independently reconstructed from every transition. The six nutrition tasks were merged to dev on Dec 1 and moved to Done on Dec 4 at approximately 11:51 AM CST, after the scheduled sprint end but before actual Jira closure.

## Issue breakdown by type and status

| Issue type | To Do | In Progress | In Review | Done | Total |
|---|---:|---:|---:|---:|---:|
| Task | 0 | 0 | 0 | 13 | 13 |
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
| [TFUEL-72](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-72) | Add weekly nutrition analytics | Casper Szczepaniak | 3 | Done | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-73](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-73) | Track nutrition consistency and average intake | Casper Szczepaniak | 3 | Done | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-74](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-74) | Add favorite meals and quick meal logging | Casper Szczepaniak | 2 | Done | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-75](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-75) | Add smart meal suggestions based on remaining macros | Casper Szczepaniak | 3 | Done | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-76](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-76) | Enable editing of previously logged meals | Casper Szczepaniak | 3 | Done | [#38](https://github.com/szcze006/TrainFuel/pull/38) |
| [TFUEL-77](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-77) | Add searchable meal history and date filtering | Casper Szczepaniak | 2 | Done | [#38](https://github.com/szcze006/TrainFuel/pull/38) |

## Per-student work allocation

| Student | Assigned | Done | In Review | Assigned points | Done points |
|---|---:|---:|---:|---:|---:|
| Casper Szczepaniak | 6 | 6 | 0 | 16 | 16 |
| Kacper Miczek | 7 | 7 | 0 | 19 | 19 |
| Total | 13 | 13 | 0 | 35 | 35 |

My six issues are assigned to me and include acceptance criteria. PR #38 covers all six and received peer approval on December 1 before merging. The six tasks were marked Done at the contributor's direction based on the reviewed, merged implementation; independent runtime acceptance evidence remains outstanding for: seven-day chart and target calculations; averages excluding unlogged days; favorite persistence and quick logging; suggestions responding to remaining macros; Firestore edit persistence and input validation; and search/date filter behavior.

## Estimation and accuracy

| Metric | Value |
|---|---:|
| Original committed points (per partner report) | 19 |
| Added points | 16 |
| Final recorded scope | 35 |
| Completed points at updated snapshot | 35 |
| Original commitment delivery | 19/19 = 100% |
| Overall point completion | 35/35 = 100% |
| Overall issue completion | 13/13 = 100% |

Kacper's report in PR #41 captured the earlier Dec 4 snapshot (7 Done, 6 In Review; 19 of 35 points Done). The later Jira transitions account for the difference: all six added tasks, totaling 16 points, are now Done. At the scheduled sprint end, those six tasks had not yet been moved to Done. A code merge and a Jira status change do not independently establish that acceptance criteria were tested.

## Workflow discipline

- [x] Report date, sprint dates, ID, project and evidence links included.
- [x] All 13 tickets reconciled with Jira; all six nutrition tickets assigned to Casper.
- [x] Estimates and allocation reconciled with Kacper; later status changes and resulting totals explained.
- [x] Nutrition PR peer approval and merge verified against GitHub.
- [ ] All nutrition acceptance criteria independently tested — no verified simulator evidence available.
- [ ] Sprint closed in Jira — still active at snapshot time.

## Blockers, scope changes and spillover

The nutrition PR is approved and merged, and its six tickets are now Done at the contributor's direction. Simulator, Firebase persistence and regression checks are not independently confirmed. Kacper reports the seven fitness tasks as simulator-tested, with VoiceOver and small-device checks outstanding; this is partner-reported evidence. Six nutrition issues (16 points) expanded the scope mid-sprint. All 13 issues are Done at this updated snapshot, with no currently open sprint issues; actual spillover remains unconfirmed until Jira closure.

## Evidence links

- [Sprint issues](https://rangers-team-ik0pzjj8.atlassian.net/issues/?jql=project%20%3D%20TFUEL%20AND%20sprint%20%3D%2038)
- [Sprint report](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1/reports/sprint-retrospective?sprint=38)
- [Board](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1)
- [Backlog](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1/backlog)
- [Nutrition feature PR #38](https://github.com/szcze006/TrainFuel/pull/38)
- [Kacper's Jira report PR #41](https://github.com/szcze006/TrainFuel/pull/41) (open at report time)
- [Companion GitHub report](Sprint-5-GitHub-Report_Casper-Szczepaniak.md)

**Snapshot:** December 4, 2026, after the 11:51 AM CST status changes; supersedes the earlier December 4 and November 30 snapshots without backdating any records.
