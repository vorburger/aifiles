---
name: git-workflow
description: Guidelines for Michael Vorburger's preferred Git workflow.
---

# Git Workflow

This skill describes Michael Vorburger's preferred Git workflow across his projects:

## Pre-Commit Testing

- Before creating a commit, always ensure the project passes its tests.
- Refer to the `testing` skill to determine how to run tests for the current repository.

## Staging, Draft Commit Messages & Human-Controlled Commits

- Once verification passes, check whether the Git index has unrelated pre-existing staged changes (`git diff --cached --quiet` on the first turn of a task).
- If the index is clean (or if only the current task's earlier edits are staged on a follow-up refinement turn), stage only the exact paths created or modified by the task (`git add <paths>`, never `git add -A` or `git add .`) and write or refresh a draft commit message in `$(git rev-parse --git-path SQUASH_MSG)` following the `git-commit-messages` skill (skipping `SQUASH_MSG` if a merge, cherry-pick, revert, or rebase is in progress).
- If unrelated staged changes already exist in the index, leave edits unstaged, do not write `SQUASH_MSG`, and notify the user so commits are not tangled.
- Never run `git commit` or `git push` unless explicitly instructed by the user.
