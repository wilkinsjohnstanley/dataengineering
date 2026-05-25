# Working Directory

## The Three Areas

Git organizes work into three areas. Understanding how files move between them is the key to understanding Git's workflow.

**Working Directory** — the actual files on disk. This is what we see in our file explorer or editor. When we edit a file, the change happens here first.

**Staging Area** (also called the **index**) — a holding area where we prepare changes before committing them. Think of it as a draft of the next commit. We explicitly choose which changes to include.

**Repository** (the `.git` directory) — the permanent history. When we commit, the staged changes become a new snapshot stored in the repository. This is the full record of every commit ever made.

---

## How Files Move Between Areas

The flow is always the same:

```
Working Directory  →  Staging Area  →  Repository
                 git add         git commit
```

1. We modify a file in the working directory
2. We stage it with `git add` — this tells Git "include this change in my next commit"
3. We commit with `git commit` — this saves the staged changes as a permanent snapshot

This two-step process (add then commit) is intentional. It lets us make many changes in the working directory but only commit a specific subset of them. We might fix a bug and refactor a function in the same session — the staging area lets us commit those as two separate, clean commits.

---

## File States

Every file in a Git repository is in one of four states:

**Untracked** — the file exists in the working directory but Git doesn't know about it. New files start here. Git will ignore them until we explicitly add them.

**Modified** — Git is tracking the file and we've changed it since the last commit, but we haven't staged the change yet.

**Staged** — the change has been added to the staging area and is ready to be included in the next commit.

**Committed** — the file's current state matches what's stored in the repository. No pending changes.

We can see which state each file is in at any time by running `git status`:

```bash
git status
```

```
On branch main
Changes to be committed:
  (use "git restore --staged <file>..." to unstage)
        modified:   pipeline.py

Changes not staged for commit:
  (use "git add <file>..." to update what will be committed)
        modified:   config.yaml

Untracked files:
  (use "git add <file>..." to include in what will be committed)
        notes.txt
```

In this example, `pipeline.py` is staged, `config.yaml` is modified but not staged, and `notes.txt` is untracked.
