# Git Exercise — Merge Conflicts

## Setup (Trainer)

Before this exercise, make sure `hello.py` exists on `main` with the following content:

```python
greeting = "Hello, World!"
print(greeting)
```

Push this to `main` and have everyone pull it into their branch:

```
git pull origin main
```

## Instructions

1. **Edit `hello.py`.** Change the `greeting` variable to something unique — your name, a favorite quote, whatever you like.
2. **Commit and push** your branch to the remote.
3. **Open a Pull Request** against `main` on GitHub.
4. **Wait here.** Do not merge yet.

Once everyone has a PR open, the trainer will merge one PR into `main`. This changes the line everyone else also edited, which means every remaining PR now has a merge conflict.

## Resolving the Conflict

1. **Pull the updated `main`** into your branch. From the previous exercise, we know how to do this:
   ```
   git pull origin main
   ```
2. Git will report a merge conflict in `hello.py`. Open the file — you'll see something like:
   ```
   <<<<<<< HEAD
   greeting = "Hey there, from Kyle!"
   =======
   greeting = "Howdy, partner!"
   >>>>>>> main
   ```
3. **Resolve the conflict** by choosing which version to keep (or combining them), then remove the conflict markers (`<<<<<<<`, `=======`, `>>>>>>>`).
4. **Stage, commit, and push:**
   ```
   git add hello.py
   git commit -m "Resolved merge conflict"
   git push
   ```
5. Your PR should now be mergeable.