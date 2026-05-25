# Core Agile Concepts

## Iterations / Sprints

A **sprint** is a fixed-length time period during which the team commits to completing a set of work. Most teams use two-week sprints, though one-week and three-week sprints are also common. The key characteristic is that the length is consistent — every sprint is the same duration, which creates a predictable rhythm for the team and stakeholders.

Each sprint begins with planning (what will we work on?) and ends with a review (what did we build?) and a retrospective (how can we improve?). The work selected for a sprint should be completable within that sprint — if it's not done by the end, it doesn't carry over automatically. It goes back to the backlog and gets re-prioritized.

Sprints create a cadence that forces regular delivery and regular reflection. Even if the team could theoretically be more efficient with longer cycles, the discipline of delivering something every two weeks keeps the project honest and visible.

---

## Incremental Delivery

Agile teams build the product in **increments** — small, functional pieces that add up over time. Each increment should be a working, potentially shippable addition to the product. The idea is not to build the foundation first, then the walls, then the roof. Instead, you build a small, complete room that someone could actually use, then add another room, then another.

This is a mindset shift from traditional development, where teams often build horizontal layers (database first, then backend, then frontend) and nothing works end-to-end until near the end. Incremental delivery means slicing work vertically — delivering a thin but complete feature that touches all layers and provides real value to the user.

The benefit is that you always have something working. If the project gets cut short or priorities change, you've already delivered usable functionality rather than a half-finished system that does nothing.

---

## Continuous Feedback

Feedback is the mechanism that makes Agile work. Without it, iterating is just repeating — you need information from real users, stakeholders, and the team itself to know whether you're heading in the right direction.

Feedback comes from multiple sources. **Stakeholder feedback** happens during sprint reviews, where the team demonstrates what they built and stakeholders react. **User feedback** comes from putting working software in front of actual users as early and as often as possible. **Team feedback** happens in retrospectives, where the team reflects on their own process. **Technical feedback** comes from automated tests, code reviews, and continuous integration — the code itself tells you whether things are working.

The shorter the feedback loop, the cheaper it is to correct mistakes. Finding out in week two that a feature doesn't meet the customer's needs is far less expensive than finding out in month six.

---

## Self-Organizing Teams

In Agile, the team decides **how** to do the work. Management and product owners decide **what** to build and **why**, but the team has autonomy over implementation decisions — who works on what, how tasks are broken down, what technical approach to take.

This doesn't mean there's no leadership or structure. It means the people closest to the work are trusted to make decisions about the work. A self-organizing team still operates within constraints (sprint goals, Definition of Done, architectural standards), but within those constraints, they have the authority and responsibility to figure out the best path forward.

Self-organization works because the team has information that managers don't — they know the codebase, they understand the technical tradeoffs, and they can see dependencies that aren't visible from the outside. Pushing decisions down to the team level results in faster, better-informed choices.

---

## Timeboxing

A **timebox** is a fixed maximum amount of time allocated to an activity. When the time is up, the activity ends — regardless of whether it's "finished." Sprints are timeboxes. Sprint planning meetings are timeboxed. Standups are timeboxed (typically 15 minutes).

Timeboxing prevents activities from expanding to fill all available time. Without it, a planning meeting could easily consume an entire day as the team debates every detail. A 15-minute standup keeps updates concise and forces people to raise problems rather than give status reports.

Timeboxing also forces prioritization. If you have two hours for sprint planning and can't plan everything, you focus on the most important items first. If a sprint is two weeks and you can't finish everything, you scope down to what matters most. The constraint is a feature, not a limitation.

---

## Definition of Done (DoD)

The **Definition of Done** is a shared checklist that defines what it means for a piece of work to be "done." Without it, "done" is subjective — one developer might consider a feature done when the code compiles, another when it's tested, another when it's deployed to production.

A typical Definition of Done might include: code is written and peer-reviewed, unit tests are written and passing, the feature has been tested against its acceptance criteria, documentation is updated if needed, and the code is merged to the main branch and deployable.

The DoD is agreed upon by the team and applies to every piece of work. It prevents the accumulation of hidden work — things that were "done" but still needed testing, review, or integration. When something meets the DoD, it's genuinely complete and ready to ship.

Having a clear DoD also makes sprint velocity meaningful. If the team's definition of "done" is inconsistent, velocity numbers are meaningless — you can't measure how much work was completed if "completed" means different things for different items.

---

## Velocity

**Velocity** is a measure of how much work a team completes in a sprint, typically measured in story points. If the team completes stories worth a total of 30 points in a sprint, their velocity for that sprint is 30.

Velocity is a planning tool, not a performance metric. Its purpose is to help the team forecast how much work they can realistically take on in future sprints. After several sprints, the team's average velocity becomes a reliable predictor — if the team averages 28 points per sprint, planning 50 points of work into the next sprint is a recipe for failure.

Velocity should never be used to compare teams. Different teams estimate differently, work on different types of problems, and define story points differently. A team with a velocity of 20 is not "worse" than a team with a velocity of 40 — the numbers are only meaningful within the context of a single team's history.

It's also important not to game velocity. If management pressures teams to increase velocity, the natural response is to inflate estimates — a task that was 3 points becomes 5 points, velocity goes up, but actual output stays the same. Velocity works when it's treated as an honest internal planning metric.