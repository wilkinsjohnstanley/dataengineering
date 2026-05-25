# Commits

## What a Commit Is

A **commit** is a snapshot of the project at a specific point in time. It captures the state of every tracked file in the repository at the moment the commit was made. Commits are the fundamental unit of Git's history — the entire timeline of a project is a chain of commits.

Each commit records:

- The changes (what was added, modified, or deleted)
- The author (who made the change)
- A timestamp (when)
- A commit message (why)
- A pointer to the previous commit (its parent)

---

## Commit Hashes

Every commit is identified by a **SHA-1 hash** — a 40-character hexadecimal string like `e4a1f2c9b7d3a5f8e6c0b2d4a6f8e0c2b4d6a8f0`. This hash is generated from the commit's contents, so it's unique. In practice, we usually only need the first 7–8 characters to identify a commit:

```bash
git log --oneline
```

```
a3f7c2d Fix null check in user validation
9e1b4a8 Add retry logic to API client
c5d2f6e Initial project setup
```

---

## Commit Messages

The commit message explains *why* a change was made. Good messages make the project history useful; bad ones make it worthless.

**Good commit messages:**

- `Fix off-by-one error in pagination logic`
- `Add input validation for email field`
- `Remove deprecated auth middleware`

**Bad commit messages:**

- `fix` — fix what?
- `updates` — what updates?
- `WIP` — this shouldn't be in the permanent history

A widely used convention is to write the message as an imperative statement — "Fix bug" not "Fixed bug" or "Fixes bug." Think of it as completing the sentence: "If applied, this commit will ___."

For larger changes, use a short summary line (under 50 characters) followed by a blank line and a more detailed explanation:

```
Add retry logic to API client

The external pricing API occasionally returns 503 errors during
peak hours. This adds exponential backoff with a maximum of 3
retries before failing.
```

---

## Viewing Commit History

`git log` shows the commit history for the current branch:

```bash
git log
```

```
commit a3f7c2d (HEAD -> main)
Author: Jane Smith <jane@example.com>
Date:   Mon Mar 23 14:32:00 2026 -0500

    Fix null check in user validation
```

Some useful variations:

```bash
git log --oneline              # compact, one line per commit
git log --oneline --graph      # show branch structure visually
git log -5                     # show only the last 5 commits
git log --author="Jane"        # filter by author
```
