# Day 1 · Git lab — your first commit (10 min)

**Goal:** make your first save point (commit). Local only — no `push` in this lab.

You already cloned this repository in the setup guide, so step 1 is done.

## Steps

**0. Tell Git who you are** (once per VM). Use the placeholder e-mail, not your real one.

```bash
git config --global user.name "Student NN"
git config --global user.email "studentNN@example.com"
```

Expected: no output.

**1. Go to the repository folder**

```bash
cd ~/k8s-lab        # the folder you cloned
git status
```

Expected: `On branch main` … `nothing to commit, working tree clean`.

**2. Change one file** — open `participants.md` and add a line with your name.

```bash
nano participants.md
```

**3. See what Git noticed**

```bash
git status
```

Expected: `modified: participants.md` (red — changed, not saved yet).

**4. Stage and commit**

```bash
git add participants.md
git commit -m "Add my name"
```

Expected: `1 file changed, 1 insertion(+)`.

**5. Check it**

```bash
git log --oneline
```

Expected: your commit `Add my name` on top.

## Common problems

| Message | Cause | Fix |
|---|---|---|
| `Please tell me who you are` | step 0 skipped | run the two `git config` lines |
| `not a git repository` | wrong folder | `cd ~/k8s-lab` |
| `nothing to commit` | forgot `git add` or did not save the file | save the file, `git add` it |
| an editor opens | you ran `git commit` without `-m` | type a message, save, exit (`Ctrl+O`, `Enter`, `Ctrl+X` in nano) |

## Fast finishers — branch and merge

```bash
git switch -c my-change          # new branch
echo "- hello from a branch" >> participants.md
git add participants.md && git commit -m "Change on a branch"
git switch main                  # your change is gone... is it lost?
git merge my-change              # bring it back
git log --oneline
```

## Cleanup

Nothing to clean up. Keep your commits — you will add more files this week.
