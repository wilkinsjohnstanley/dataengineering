# Branches

## What a Branch Is

A **branch** is a pointer to a specific commit. That's it. Branches are lightweight — creating one doesn't copy any files. It just creates a new pointer that can move forward independently of other branches.

The default branch is typically called `main` (older repos may use `master`). When we create a new branch and start committing on it, those commits exist on our branch without affecting `main`. This lets us develop features, fix bugs, or experiment in isolation.

---

## Creating and Switching Branches

```bash
# Create a new branch
git branch feature/add-logging

# Switch to it
git checkout feature/add-logging

# Or do both in one step
git checkout -b feature/add-logging

# Modern alternative (Git 2.23+)
git switch -c feature/add-logging
```

To see all branches:

```bash
git branch              # local branches
git branch -r           # remote branches
git branch -a           # all branches
```

The branch with the `*` next to it is the one we're currently on.

---

## How Branches Relate to Commits

Every branch points to a commit, and every commit points to its parent. When we make a new commit, the current branch pointer moves forward to the new commit. Other branches stay where they are.

```
main:     A --- B --- C
                       \
feature:                D --- E
```

Here, `main` still points to commit `C`, while `feature` has moved forward to `E`. Commits `D` and `E` only exist on the `feature` branch until we merge.

**HEAD** is a special pointer that indicates which branch we're currently on. When we switch branches, HEAD moves to point at the new branch.

---

## Branch Naming Conventions

Teams typically use prefixes to categorize branches:

- `feature/` — new functionality (`feature/add-logging`)
- `bugfix/` or `fix/` — bug fixes (`fix/null-pointer-error`)
- `hotfix/` — urgent production fixes (`hotfix/security-patch`)
- `release/` — release preparation (`release/2.1.0`)

These prefixes aren't enforced by Git — they're team conventions that keep things organized.
