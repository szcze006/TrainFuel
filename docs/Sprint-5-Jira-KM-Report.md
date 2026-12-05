# Sprint 5 – Jira Report

## Jira Project

- **Project Name:** Fitness/Nutrition (TrainFUEL)
- **Project Link:** [https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/summary](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/summary)
- **Sprint:** Sprint 5
- **Sprint Dates:** November 30 - December 4, 2026

### Sprint Focus

Make the Fitness side of the app more useful for real training: goal-based training plans for every sport, editing and backdating workouts, weekly streaks and trends, and logging exercises with sets, reps and weight. On the Nutrition side, add weekly nutrition analytics, favorite meals, meal suggestions, meal editing and searchable meal history.

No sprint goal was entered in the Jira goal field for Sprint 5.

---

## Sprint Commitment vs Delivery

| Metric | Count |
|---|---:|
| Issues committed at sprint start | 7 |
| Issues completed | 13 |
| Issues not completed | 0 |
| Issues added mid-sprint | 6 |

Sprint 5 was started in Jira on November 30, 2026 at 1:21 AM (Central time). The 7 fitness issues (TFUEL-65 to TFUEL-71) were added to the sprint before it started, so they count as committed. The 6 nutrition issues (TFUEL-72 to TFUEL-77) were created and added on November 30 at 6:06 PM, after the sprint had started. They were moved to Done on December 4 at about 11:51 AM, after the scheduled sprint end (December 4, 12:00 AM) but while the sprint was still open in Jira.

---

## Issue Breakdown by Type

| Type | To Do | In Progress | In Review | Done |
|---|---:|---:|---:|---:|
| Story | 0 | 0 | 0 | 0 |
| Task | 0 | 0 | 0 | 13 |
| Bug | 0 | 0 | 0 | 0 |

All 13 Sprint 5 issues were Tasks. Each fitness task has a user story, acceptance criteria and test steps in its description.

---

## Sprint 5 Issues

| Issue | Description | Assignee | Story Points | Status |
|---|---|---|---:|---|
| TFUEL-65 | Add goal-based Weight Training plans | Kacper Miczek | 3 | Done |
| TFUEL-66 | Edit, delete and backdate workouts | Kacper Miczek | 3 | Done |
| TFUEL-67 | Add weekly workout streaks and trends | Kacper Miczek | 3 | Done |
| TFUEL-68 | Reduce scrolling in Fitness and Profile | Kacper Miczek | 1 | Done |
| TFUEL-69 | Log exercises, sets, reps and weight | Kacper Miczek | 3 | Done |
| TFUEL-70 | Fill in exercises when logging a planned workout | Kacper Miczek | 3 | Done |
| TFUEL-71 | Add goal-based plans for other sports | Kacper Miczek | 3 | Done |
| TFUEL-72 | Add weekly nutrition analytics | Casper Szczepaniak | 3 | Done |
| TFUEL-73 | Track nutrition consistency and average intake | Casper Szczepaniak | 3 | Done |
| TFUEL-74 | Add favorite meals and quick meal logging | Casper Szczepaniak | 2 | Done |
| TFUEL-75 | Add smart meal suggestions based on remaining macros | Casper Szczepaniak | 3 | Done |
| TFUEL-76 | Enable editing of previously logged meals | Casper Szczepaniak | 3 | Done |
| TFUEL-77 | Add searchable meal history and date filtering | Casper Szczepaniak | 2 | Done |

---

## Jira Work Items and Implementation

### [TFUEL-65 - Add goal-based Weight Training plans](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-65)
- Added Full Body, Upper, Push, Pull, Legs and Mobility sessions for Weight Training.
- Built the weekly plan from the user's training days (1-7 days per week).
- Changed sets, reps and session length based on the user's goal (Build Muscle, Lose Fat, Maintain Weight, Improve Performance).
- Kept the Plan tab and training calendar in sync when the sport, goal or training days change.
- **PR:** [#31](https://github.com/szcze006/TrainFuel/pull/31)

### [TFUEL-66 - Edit, delete and backdate workouts](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-66)
- Added a past date and time picker when logging a workout (future times are blocked).
- Tapping a workout in Fitness opens it for editing (name, type, duration and date).
- Added delete with a confirmation step, removing workouts by ID so only the selected one is deleted.
- Added checks so a blank name or a duration outside 1-600 minutes cannot be saved.
- **PR:** [#32](https://github.com/szcze006/TrainFuel/pull/32)

### [TFUEL-67 - Add weekly workout streaks and trends](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-67)
- Added a streak showing how many weeks in a row the weekly workout goal was met.
- Added a 12-week chart (Swift Charts) that switches between workouts and minutes, with the weekly goal line.
- Compared the average of the last 4 full weeks with the 4 weeks before.
- Added loading, error (with Try Again) and empty states so incomplete data is never shown.
- **PR:** [#33](https://github.com/szcze006/TrainFuel/pull/33)

### [TFUEL-68 - Reduce scrolling in Fitness and Profile](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-68)
- Kept the Log Workout button visible above the tab bar while scrolling in Fitness.
- Removed extra space in Profile so Edit Training Plan is visible without scrolling.
- Kept every Profile button, including Log Out, reachable with larger text.
- **PR:** [#34](https://github.com/szcze006/TrainFuel/pull/34)

### [TFUEL-69 - Log exercises, sets, reps and weight](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-69)
- Added optional exercises to every workout, each with sets, reps and an optional weight.
- Added a quick entry (3 x 8 by default) with + and - buttons, and a "Sets were different" option for set-by-set entry.
- Showed up to 6 recent exercises that fill in the last sets, reps and weight used.
- Saved weights in kg and showed them in the units chosen in Profile.
- Added an optional exercises list to workouts in Firestore; older workouts still load without changes.
- **PR:** [#35](https://github.com/szcze006/TrainFuel/pull/35)

### [TFUEL-70 - Fill in exercises when logging a planned workout](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-70)
- Log Completed Workout now opens the workout form filled in with the session's name, sport, duration and exercises.
- Filled in the last weight used for an exercise when every set used the same weight.
- Left out timed or distance exercises instead of guessing, and showed a note telling the user to check the details.
- Nothing is saved until the user taps Save Workout.
- **PR:** [#36](https://github.com/szcze006/TrainFuel/pull/36)

### [TFUEL-71 - Add goal-based plans for other sports](https://rangers-team-ik0pzjj8.atlassian.net/browse/TFUEL-71)
- Made Soccer, Basketball, Football, Running, Volleyball and Other plans follow the user's goal.
- Changed the session order and the sets and reps of lifts based on the goal, while drills, jumps and runs stay the same.
- Added a short explanation in the Plan tab of how the goal changes the plan.
- Kept Plan, the training calendar and Performance > Coach using the same plan.
- **PR:** [#37](https://github.com/szcze006/TrainFuel/pull/37)

### TFUEL-72 to TFUEL-77 - Nutrition analytics and meal management
- Weekly nutrition analytics, consistency and average intake, favorite meals, meal suggestions, meal editing and searchable meal history.
- Implemented by Casper Szczepaniak, reviewed and approved by Kacper Miczek, and merged into `dev` on December 1, 2026.
- Moved to Done in Jira on December 4, 2026 at about 11:51 AM, based on the reviewed and merged code.
- **PR:** [#38](https://github.com/szcze006/TrainFuel/pull/38)

---

## Per-Student Work Allocation

| Student | Issues Assigned | Issues Completed |
|---|---:|---:|
| Casper Szczepaniak | 6 | 6 |
| Kacper Miczek | 7 | 7 |

### Kacper Miczek's Assigned Issues

- TFUEL-65 - Add goal-based Weight Training plans
- TFUEL-66 - Edit, delete and backdate workouts
- TFUEL-67 - Add weekly workout streaks and trends
- TFUEL-68 - Reduce scrolling in Fitness and Profile
- TFUEL-69 - Log exercises, sets, reps and weight
- TFUEL-70 - Fill in exercises when logging a planned workout
- TFUEL-71 - Add goal-based plans for other sports

Kacper completed all 7 assigned Sprint 5 issues (19 story points).

---

## Estimation & Accuracy

| Metric | Value |
|---|---:|
| Total story points committed at sprint start | 19 |
| Story points added during sprint | 16 |
| Final sprint story points | 35 |
| Total story points completed | 35 |
| Completion % | 100% |

19 story points were committed at sprint start (Kacper Miczek's 7 issues). 16 story points were added during the sprint (Casper Szczepaniak's 6 issues). All 19 committed points were completed. The 16 added points were moved to Done on December 4, after the scheduled sprint end.

**Completion Percentage:**

35 completed story points / 35 final story points × 100 = **100%**

---

## Workflow Discipline

- ☑ Issues moved through workflow states (To Do → In Progress → In Review → Done)
- ☑ Issues closed only after acceptance criteria were met
- ☐ Sprint completed/closed in Jira

Kacper's 7 fitness issues went through In Progress and In Review before Done. TFUEL-65, TFUEL-66 and TFUEL-70 were briefly moved straight to In Review by mistake and then moved back to the correct state. Each fitness issue lists its acceptance criteria and test steps in Jira, and was tested manually in the iOS Simulator before being moved to Done.

Casper's 6 nutrition issues were moved to Done on December 4 based on the peer-reviewed and merged code. As noted in Casper's own Sprint 5 Jira report, their acceptance criteria have not yet been independently tested in the simulator, so the acceptance criteria checkbox above applies to the 7 fitness issues. Sprint 5 had not been closed in Jira at the time of this report.

---

## Blockers & Scope Changes

### Major Blockers

- **Testing limits:** All fitness features were tested in the iOS Simulator. The VoiceOver check for the streak chart (TFUEL-67) and the smaller-iPhone check for the Fitness and Profile layout (TFUEL-68) were not done.
- **Late status updates:** The 6 nutrition issues were merged into `dev` on December 1 but stayed in In Review until December 4 at about 11:51 AM, after the scheduled sprint end.
- **Short sprint:** Sprint 5 ran for about 4 days, so most of the work was planned and finished in a short time.

### Scope Changes

- 6 issues (16 story points) were added after the sprint started (TFUEL-72 to TFUEL-77).
- TFUEL-70 and TFUEL-71 were added as follow-ups once exercise logging (TFUEL-69) and Weight Training plans (TFUEL-65) were done.

### Work Spilled Over

- No committed issues spilled over. All 7 issues that were in the sprint at its start were completed.
- The 6 nutrition issues (TFUEL-72 to TFUEL-77) were moved to Done on December 4, so no issues are left open in the sprint.

---

## Jira Evidence Links

- **Sprint Report:** [https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1/reports/sprint-retrospective?sprint=38](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1/reports/sprint-retrospective?sprint=38)
- **Backlog:** [https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1/backlog](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1/backlog)
- **Sprint Board:** [https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1](https://rangers-team-ik0pzjj8.atlassian.net/jira/software/projects/TFUEL/boards/1)
