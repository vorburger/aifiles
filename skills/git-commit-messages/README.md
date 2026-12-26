# Git Commit Messages Draft Workflow

This skill uses Git's native `SQUASH_MSG` file (resolved via `git rev-parse --git-path SQUASH_MSG`) so AI agents can draft commit messages while humans retain full control over `git commit` and `git push`.

## Why `SQUASH_MSG`

- **Zero hooks, wrappers, or config**: Requires no `prepare-commit-msg` / `post-commit` hooks, shell wrappers, or `~/.gitconfig` changes. It works identically across repositories using Husky, `git-hooks.nix`, or plain `.git/hooks/`, and across linked Git worktrees (`.git/worktrees/<name>/SQUASH_MSG`).
- **Clean working tree**: Because `SQUASH_MSG` lives inside the Git directory, `git status` stays clean with no untracked files and no merge or squash warning banner.
- **Native editor pre-fill**: Running plain `git commit` opens the configured editor pre-populated with the draft followed by Git's normal `# Please enter the commit message...` and `# Changes to be committed:` comments.

## Native Git Lifecycle

- **Successful `git commit`**: Uses the reviewed message and automatically deletes `SQUASH_MSG`.
- **`git commit -m "..."`**: Uses the explicit `-m` message and automatically deletes `SQUASH_MSG`.
- **`git commit --amend`**: Uses the amended commit's message and automatically deletes `SQUASH_MSG`.
- **`git switch` / `git checkout`**: Automatically deletes `SQUASH_MSG`.
- **Editor abort (empty message), failing `pre-commit` hook, or further `git add` / `git reset HEAD -- <file>` refinements**: Preserves `SQUASH_MSG`.

## Caveats

- Exiting the editor without modifying the message commits the draft as-is (the same behavior as `git merge --squash`). To abort the commit, clear the non-comment lines before saving.
- Agents skip writing `SQUASH_MSG` when a Git operation is already in progress (`MERGE_HEAD`, `CHERRY_PICK_HEAD`, `REVERT_HEAD`, `REBASE_HEAD`, `rebase-merge`, or `rebase-apply`) to avoid interfering with merges, cherry-picks, reverts, or rebases.
- Running `git merge --squash` while an uncommitted AI `SQUASH_MSG` is still present appends to the existing file.
