# Committing Work

## Staging Changes with `git add`

`git add` moves changes from the working directory into the staging area. We're telling Git which changes to include in the next commit.

```bash
git add pipeline.py              # stage a specific file
git add src/                     # stage everything in a directory
git add .                        # stage all changes in the current directory
git add -A                       # stage all changes in the entire repo
```

A common practice is to stage files selectively rather than using `git add .` so that each commit contains a focused, logical set of changes.

---

## Creating a Commit with `git commit`

Once changes are staged, `git commit` saves them as a new snapshot:

```bash
git commit -m "Add input validation for email field"
```

The `-m` flag lets us write the message inline. Without it, Git opens a text editor for a longer message.

A shortcut to stage *and* commit tracked files in one step (skips untracked files):

```bash
git commit -am "Fix typo in config"
```

---

## Reviewing Changes with `git diff`

Before committing, it's good practice to review what's actually changed. `git diff` shows the differences between the working directory and the staging area:

```bash
git diff                         # unstaged changes
git diff --staged                # staged changes (what will be committed)
git diff HEAD                    # all changes vs. last commit
```

Example output:

```diff
- connection_timeout = 30
+ connection_timeout = 60
```

Lines prefixed with `-` were removed; lines with `+` were added.

---

## Checking State with `git status`

`git status` shows the current state of the working directory and staging area — which files are modified, staged, or untracked:

```bash
git status
```

This is the command we'll run most often. Get in the habit of running it before staging, before committing, and after committing to confirm things look right.

---

## Amending Commits

If we just committed and realize the message has a typo, or we forgot to include a file, we can amend the most recent commit instead of creating a new one:

```bash
# Fix the message
git commit --amend -m "Corrected commit message"

# Add a forgotten file to the last commit
git add forgotten_file.py
git commit --amend --no-edit
```

`--no-edit` keeps the existing message. **Only amend commits that haven't been pushed** to a shared remote — amending rewrites history, which causes problems for anyone who already has the original commit.
