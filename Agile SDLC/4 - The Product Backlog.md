# The Product Backlog: Epics, Features, User Stories & Tasks

## What is a Product Backlog?

The **product backlog** is a single, ordered list of everything that might need to be done on a product. It is the team's authoritative source of work — if something isn't in the backlog, it doesn't get worked on. The Product Owner owns the backlog and is responsible for its content and prioritization.

The backlog is not a static document. It's a living artifact that changes constantly as the team learns more, as stakeholders provide feedback, and as priorities shift. Items at the top of the backlog are well-defined, estimated, and ready to be pulled into a sprint. Items further down may be vague or loosely described — and that's fine, because they'll be refined before they reach the top.

A healthy backlog has a few sprints' worth of well-refined items at the top and a longer tail of less-defined work below. It should never be treated as a commitment to deliver everything on the list. It's a prioritized menu of options, and the team pulls from the top.

---

## Hierarchy: Epic, Feature, User Story, Task

Work in the backlog is organized in a hierarchy that helps teams manage both big-picture goals and day-to-day execution.

An **Epic** is a large body of work that represents a significant business objective or initiative. Epics are too big to complete in a single sprint — they span multiple sprints or even multiple releases. Example: "Customer self-service portal."

A **Feature** breaks an epic into distinct functional areas. Each feature delivers a meaningful capability to the user, but it's still too large for a single sprint. Example: under the self-service portal epic, features might include "Account management," "Order history," and "Support ticket submission."

A **User Story** is the smallest unit of work that delivers value to the user. Stories are sized to be completable within a single sprint. They describe what the user wants to accomplish and why, without dictating the technical implementation. Example: "As a customer, I want to reset my password so that I can regain access to my account."

A **Task** is a technical step needed to implement a user story. Tasks are the actual work — write the API endpoint, create the database migration, build the UI form, write the tests. Tasks are typically estimated in hours and are assigned to individual team members.

The hierarchy isn't always this rigid. Some teams skip the Feature level, or use different terminology. The important thing is having a way to connect high-level objectives to the specific work happening day-to-day.

---

## Writing Good User Stories

User stories follow a simple template:

**As a** [type of user], **I want** [some goal], **so that** [some reason].

This format forces three important things: it identifies who benefits, what they need, and why they need it. The "so that" clause is often skipped by teams in a hurry, but it's arguably the most important part — understanding the underlying need helps the team make better implementation decisions and sometimes reveals that a different solution would serve the user better.

Good user stories meet the **INVEST** criteria:

**Independent** — Stories should be self-contained and not depend on other stories being completed first. This allows the team to prioritize and reorder them freely. In practice, some dependencies are unavoidable, but minimizing them gives the team flexibility.

**Negotiable** — A story is not a contract or a detailed specification. It's a placeholder for a conversation between the team and the Product Owner. The details get worked out during refinement and planning, not locked in when the story is written.

**Valuable** — Every story should deliver something meaningful to the user or the business. If a story only benefits the development team (like a technical refactor), it should be framed in terms of the value it enables — faster page loads, fewer errors, ability to support a new feature.

**Estimable** — The team needs to be able to estimate the effort involved. If a story is too vague or too complex to estimate, it needs to be broken down or refined further. Not being able to estimate is a signal that you don't understand the work well enough yet.

**Small** — Stories should be small enough to be completed within a single sprint. A story that takes an entire sprint is risky because there's no room for error. Ideally, the team can complete multiple stories per sprint.

**Testable** — There should be a clear way to verify that the story is done. If you can't define what "done" looks like for a story, the story isn't ready.

---

## Acceptance Criteria

Acceptance criteria define the specific conditions that a user story must satisfy to be considered complete. They bridge the gap between the story's high-level intent and the team's concrete implementation.

Good acceptance criteria are written from the user's perspective and describe observable behavior, not internal implementation details. For the password reset story, acceptance criteria might include: the user can request a reset link via email, the link expires after 24 hours, the user must enter a password that meets the security policy, and the user receives a confirmation email after resetting.

Each criterion should be independently verifiable — someone should be able to look at the running software and confirm whether each condition is met. Acceptance criteria are also the basis for testing. When QA writes test cases, they're essentially verifying the acceptance criteria.

---

## Prioritization Techniques

Not everything in the backlog is equally important, and the Product Owner needs systematic ways to decide what comes first.

**MoSCoW** is a simple categorization method. Every item is classified as **Must have** (non-negotiable for this release), **Should have** (important but not critical), **Could have** (nice to have, include if there's capacity), or **Won't have** (explicitly out of scope for now). MoSCoW is easy to understand and good for communicating priorities to stakeholders, but it doesn't help much when you need to rank items within the same category.

**Weighted scoring** assigns numerical scores across multiple factors — business value, user impact, risk, effort, strategic alignment — and calculates a weighted total. This forces a more objective comparison and is useful when stakeholders disagree about priorities because it makes the reasoning transparent.

In practice, many teams use a simpler approach: the Product Owner ranks the backlog based on business value, stakeholder input, and dependencies, and the team reviews the ordering during refinement. The method matters less than the discipline of regularly revisiting and updating priorities.

---

## Backlog Health and Refinement Basics

**Backlog refinement** is the ongoing process of reviewing, clarifying, and updating backlog items so they're ready when the team needs them. Without regular refinement, the backlog becomes a graveyard of outdated, vague, or irrelevant items, and sprint planning becomes a painful exercise in figuring out what the stories actually mean.

A healthy backlog has several characteristics. The top items are small, well-defined, estimated, and have clear acceptance criteria — ready to be pulled into a sprint at a moment's notice. Items in the middle are understood at a high level but may need further breakdown. Items at the bottom are rough ideas that haven't been refined yet.

Refinement typically happens in a recurring meeting (often weekly or mid-sprint), where the team and Product Owner review upcoming stories, ask clarifying questions, split large stories into smaller ones, add acceptance criteria, and estimate effort. The goal is to ensure the team never enters sprint planning and encounters stories they don't understand.

Stale items should be regularly pruned. If a story has been sitting in the backlog for months and keeps getting deprioritized, it may not be worth keeping. A bloated backlog creates noise and makes it harder to see what actually matters.