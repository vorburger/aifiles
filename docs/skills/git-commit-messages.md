# Git Commit Messages

> Guidelines for Michael Vorburger's personal Git commit style.

This skill describes Michael Vorburger's preferred style for Git commit messages across his projects:

## Conventional Commits

Use Conventional Commits format where applicable: `<type>(<scope>): <description>`

Common types:

- `feat`: If it looks like any sort of new feature is introduced, even minor.
- `fix`: If it's clearly more of a sort of minor fix.
- `docs`: If only files in the `docs/` directory changed, and no files outside of it.
- `deps`: If only dependency related files changed (e.g., `MODULE.bazel`, `docs/dev/dependencies.txt`, `maven_install.json`).
- `style`: Changes that do not affect the meaning of the code (white-space, formatting, missing semi-colons, etc).
- `refactor`: A code change that neither fixes a bug nor adds a feature.
- `perf`: A code change that improves performance.
- `test`: Adding missing tests or correcting existing tests.
- `build`: Changes that affect the build system or external dependencies.
- `ci`: Changes to our CI configuration files and scripts.
- `chore`: Other changes that don't modify src or test files.

## Skills as Code

Files under a directory named `skills/` containing `name:` and `description:` YAML front-matter in their MD are considered executable code for the agent, not just documentation. Adding or modifying a skill should therefore always be of commit type `feat` or `fix`, not `docs`.

## General Guidelines

- Keep the subject line (TL;DR) short (maximum 60 characters).
- Use the imperative mood in the subject line (e.g., "Add feature" instead of "Added feature").
- Use the body to explain what and why, vs. how.
- Always separate individual `-` bullet points in the commit message body with a blank line between them.
- Do not end the subject line with a dot.
- Before creating a commit, test the repository. Refer to the `testing` skill for how to test.

## Draft Commit Messages (SQUASH_MSG)

When staging verified changes for the user to commit (without running `git commit`), write a draft commit message following the guidelines above to the worktree's native `SQUASH_MSG` file:

- Resolve the path with `git rev-parse --git-path SQUASH_MSG` (returns `.git/SQUASH_MSG` in normal repositories and `.git/worktrees/<name>/SQUASH_MSG` in linked worktrees).
- Skip writing `SQUASH_MSG` if staging was skipped due to unrelated pre-existing staged changes, or if a Git operation is already in progress (`MERGE_HEAD`, `CHERRY_PICK_HEAD`, `REVERT_HEAD`, `REBASE_HEAD`, `rebase-merge`, or `rebase-apply` exists in `$(git rev-parse --git-dir)`).
- On follow-up refinement turns before the user commits the current task, stage the refined edits and refresh `SQUASH_MSG` so it reflects the full staged change.
- In sandboxed agent environments where `.git/` is mounted read-only, write `SQUASH_MSG` with `BypassSandbox: true`.

---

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
