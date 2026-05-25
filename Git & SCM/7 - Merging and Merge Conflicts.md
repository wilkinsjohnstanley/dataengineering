# Merging & Merge Conflicts

## What a Merge Does

**Merging** combines the work from one branch into another. When we merge `feature` into `main`, Git takes the commits that exist on `feature` and integrates them into `main`.

```bash
git checkout main
git merge feature/add-logging
```

---

## Fast-Forward vs. Three-Way Merge

**Fast-forward merge** — if `main` hasn't changed since we branched off, Git simply moves the `main` pointer forward to the latest commit on the feature branch. No merge commit is created because there's nothing to reconcile.

```
Before:  main: A --- B       feature: A --- B --- C --- D
After:   main: A --- B --- C --- D
```

**Three-way merge** — if `main` has new commits that the feature branch doesn't have, Git creates a **merge commit** that combines both lines of work. This commit has two parents.

```
Before:  main: A --- B --- E
                      \
         feature:      C --- D

After:   main: A --- B --- E --- M (merge commit)
                      \         /
                       C --- D
```

---

## What Causes a Merge Conflict

A **merge conflict** happens when Git can't automatically combine changes because both branches modified the same lines in the same file. Git doesn't guess which version is correct — it stops and asks us to resolve it.

Common scenarios:

- Two people edited the same line of code differently
- One branch deleted a file that the other branch modified
- Two branches added different content at the same location

---

## Reading Conflict Markers

When a conflict occurs, Git marks the conflicting sections in the file:

```
<<<<<<< HEAD
connection_timeout = 30
=======
connection_timeout = 120
>>>>>>> feature/update-config
```

- Everything between `<<<<<<< HEAD` and `=======` is the version on our current branch
- Everything between `=======` and `>>>>>>> feature/update-config` is the incoming version

---

## Resolving Conflicts

1. Open the file and find the conflict markers
2. Decide which version to keep (or combine them)
3. Remove the conflict markers (`<<<<<<<`, `=======`, `>>>>>>>`)
4. Stage the resolved file and commit

```bash
# After editing the file to resolve the conflict
git add config.yaml
git commit -m "Resolve merge conflict in config.yaml"
```

Most modern editors and IDEs (including VS Code) highlight conflicts and offer buttons to accept one side, the other, or both. This makes resolution much easier than editing the markers by hand.

If a merge goes badly and we want to abort and start over:

```bash
git merge --abort
```
