# Git Exercise — .gitignore

## Setup

You should already have the repo cloned and be on your own branch from the previous exercise. Run `git branch` to confirm you're not on `main`.

## Part 1: Ignoring a File

1. Create a file called `secrets.txt` in the root of the repo. Put anything in it.
2. Create a `.gitignore` file in the root of the repo and add `secrets.txt` to it.
3. Stage and commit the `.gitignore`:
   ```
   git add .gitignore
   git commit -m "Add .gitignore"
   ```
4. Now run `git status`. You should see that `secrets.txt` does not appear — Git is ignoring it.

## Part 2: Ignoring a Folder

1. Create a folder called `logs/` and add a couple of files inside it (anything works).
2. Add `logs/` to your `.gitignore`.
3. Run `git status` and confirm nothing in `logs/` shows up.
4. Commit the updated `.gitignore`.

## Part 3: Wildcard Patterns

1. Add `*.properties` to your `.gitignore`. This tells Git to ignore any file ending in `.properties`, regardless of name.
2. Create a file called `application.properties` and put anything in it.
3. Run `git status` — `application.properties` should not appear.
4. Commit the updated `.gitignore`.

## Part 4: Removing a Tracked File

1. Create a file called `temp.txt` and put anything in it.
2. Add, commit, and push it:
   ```
   git add temp.txt
   git commit -m "Add temp.txt"
   git push
   ```
3. Now remove it with `git rm`:
   ```
   git rm temp.txt
   git commit -m "Remove temp.txt"
   ```
4. Check your working directory — `temp.txt` is gone. Git deleted it from both the repo and your local filesystem.

## Part 5: Removing from Tracking Only

1. Create a file called `notes.txt` and put anything in it.
2. Add, commit, and push it:
   ```
   git add notes.txt
   git commit -m "Add notes.txt"
   git push
   ```
3. Now remove it from tracking using `--cached`:
   ```
   git rm --cached notes.txt
   git commit -m "Untrack notes.txt"
   ```
4. Check your working directory — `notes.txt` is still there. Git stopped tracking it, but the file itself was not deleted.
5. Add `notes.txt` to your `.gitignore` so it stays untracked going forward.