# Git Exercise — Reverting a Bad Commit

## A Note on Revert vs Reset

There are two main ways to undo a commit in Git: `git revert` and `git reset`. The difference comes down to history. `git revert` creates a new commit that undoes the changes from a previous commit — the original bad commit stays in the history, but its effects are reversed. `git reset` moves the branch pointer backward, effectively erasing commits from the history.

On a shared branch, `git revert` is the safe choice because it doesn't rewrite history that others are working from. We'll focus on `revert` here.

## Setup

The trainer will push a broken change to `main`. Pull it into your branch:

```
git pull origin main
```

Take a look at the file that changed — something is clearly wrong.

## Instructions

1. Run `git log` to find the bad commit. Note its commit hash (the long string of characters next to the commit, or just the first 7 characters).

2. Revert the commit:
```
git revert <commit-hash>
```
Git will open your default text editor with a pre-filled commit message. Save and close it to complete the revert.

3. Check the file — it should be back to its previous state.

4. Run `git log` again. You'll see both the original bad commit and the new revert commit in the history. The bad commit wasn't erased — it was undone by a new commit on top of it.

5. Push your branch:
```
git push
```