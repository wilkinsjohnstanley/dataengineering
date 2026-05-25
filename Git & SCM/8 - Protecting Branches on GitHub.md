# Protecting Branches on GitHub

## What Branch Protection Rules Are

**Branch protection rules** are settings on GitHub that restrict what can be done to specific branches. They're typically applied to `main` (or whatever branch represents production-ready code) to prevent accidental or unreviewed changes from being pushed directly.

Without protection, anyone with write access can push directly to `main`, force-push over history, or merge without review. Protection rules enforce the team's workflow at the platform level.

---

## Common Protection Rules

**Require pull request reviews** — changes can only reach the protected branch through a PR that has been approved by one or more reviewers. This ensures no code lands without someone else looking at it.

**Require status checks to pass** — automated checks (tests, linting, builds) must pass before the PR can be merged. This prevents broken code from being merged even if a reviewer approves it.

**Prevent force pushes** — force-pushing rewrites history. On a shared branch like `main`, this can overwrite other people's work. Blocking force pushes protects the branch's history.

**Require branches to be up to date** — the feature branch must include the latest changes from the base branch before merging. This ensures the code was tested against the current state of `main`, not a stale version.

**Restrict who can push** — limit direct push access to specific people or teams (e.g., only release managers can push to `release/` branches).

---

## Why We Protect `main`

`main` typically represents the deployable state of the project. Protecting it ensures that:

- Every change has been reviewed by at least one other person
- Automated tests have passed
- History isn't accidentally rewritten
- The team's agreed-upon workflow is enforced consistently

Branch protection rules are configured in GitHub under **Settings → Branches → Branch protection rules**. They're one of the first things to set up when creating a team repository.
