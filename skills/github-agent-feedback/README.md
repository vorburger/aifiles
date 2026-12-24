# GitHub Agent Feedback

Hybrid automation that regularly checks open pull requests and issues created by `@vorburger-agent` for new feedback, prepares local fixes and draft replies, and stops for explicit human review before pushing commits or posting on GitHub.

## Why Two Phases (Mechanical Write Blocking)

Public GitHub PR and issue comments are untrusted input. Relying only on prompt text like "never push without asking" is vulnerable to indirect prompt injection. This setup separates work into two phases:

1. **Deterministic poller (`scripts/github-agent-feedback.ts`)**: Strictly read-only (`GET` only). Uses zero LLM tokens when there is no new feedback. Collects unaddressed feedback from anyone other than `@vorburger-agent` itself, **including** `@vorburger` (tagged as `operator` so you can steer the agent via GitHub comments), maintainers, external contributors, and review bots (optional `--ignore-bots`).
2. **Phase 1 agent (unattended, read-only on GitHub)**: Reads `policies.yaml`, implements requested edits and tests locally, commits locally as `vorburger-agent`, drafts the reply, and stops. Unattended runs deny any ungranted action, and no `git push`, `gh pr comment`, `gh api` write, or GitHub write MCP grants are included.
3. **Phase 2 (interactive approval)**: You inspect the local diff and drafted reply, request tweaks if needed, and explicitly approve pushing to `vorburger-agent/<repo>` and posting the comment.

## Dual Auth Backend (NixOS + Antigravity Remote)

`scripts/github-agent-feedback.ts` supports both environments automatically (`--backend auto`):

- **Direct REST API (`--backend api`)**: Uses `fetch()` against `https://api.github.com` with `GITHUB_TOKEN`, `GH_TOKEN`, `--token-file`, or readable `/run/secrets/github-mcp-pat`. Works on NixOS where the `gh` CLI is intentionally removed.
- **`gh` CLI (`--backend gh`)**: Shells out to `gh api --method GET` with pagination. Works on Antigravity Remote Agents where `/opt/antigravity/bin/gh` provides proxy-injected OAuth credentials.

## Mode 1: Local Antigravity App Sidecar (Zero-Token Idle Polling)

The repository ships a ready-to-use sidecar under `sidecars/github-agent-feedback/`:

- `sidecars/github-agent-feedback/sidecar.json` runs `run.sh` on `CRON_TZ=Europe/Zurich */30 * * * *` using the `schedule` builtin and declares strictly read-only `agent_permissions`.
- `sidecars/github-agent-feedback/run.sh` converts the `aifiles_dir` `file://` URI and runs `scripts/github-agent-feedback.ts --trigger-sidecar`.
- State is persisted in `$ANTIGRAVITY_EXECUTABLE_DATA_DIR/github-agent-feedback-state.json` (`<kind>:<id>:<updatedAt>` keys), so edited comments re-trigger and no LLM conversation is launched when idle.
- When new feedback exists, `agentapi new-conversation` starts one isolated conversation per PR or issue for easy human review.

To enable it locally in Antigravity App:

```bash
ln -sfn ~/git/github.com/vorburger/aifiles/sidecars/github-agent-feedback \
  ~/.gemini/config/sidecars/github-agent-feedback
```

Open the **Automations** tab in Antigravity App, review the declared arguments (`aifiles_dir`, `agent_login`, `operator_login`) and read-only permissions, and enable the automation.

## Mode 2: Cloud `/automation` on Antigravity Remote Agents

For 24/7 cloud execution even when your laptop is off:

1. Open `https://antigravity.google.com/remote/customizations/plugins/github`, **disconnect `@vorburger`**, and keep **only `@vorburger-agent`** connected.
2. On `@vorburger-agent`, install **Antigravity for GitHub** at `https://github.com/apps/antigravity-for-github/installations/new` with **All repositories** selected so Remote can fork repos and push to `vorburger-agent/*` forks after your approval (you do not install the app on upstream repos like `tiiuae/flakevuln`).
3. Create a Remote project containing `vorburger/aifiles` (or `vorburger-agent/aifiles` once forked) and `vorburger-agent/vorburger-agent`.
4. Run `/automation` on Antigravity Web/App with schedule `CRON_TZ=Europe/Zurich */30 * * * *` (or hourly) and this self-contained prompt:

   ```text
   Run scripts/github-agent-feedback.ts --agent vorburger-agent --operator vorburger --format prompt (read-only stateless scan). If it reports no unaddressed feedback, finish immediately without making changes. Otherwise follow the github-agent-feedback and github-agent skills in Phase 1 only: read vorburger-agent/vorburger-agent/policies.yaml, clone the PR head branch from vorburger-agent/<repo> locally when code changes are requested, implement changes and tests, verify git identity is vorburger-agent <github-agent@vorburger.ch>, commit locally only, and present the Human Review Package with drafted reply. Never run git push or post comments/reviews/PRs without explicit @vorburger approval in a follow-up interactive turn.
   ```

5. During permission review, grant only read-only checks (`scripts/github-agent-feedback.ts`, `gh pr view`, `gh pr diff`, `gh pr checks`, `gh issue view`, `read_url(raw.githubusercontent.com)`, local git read/commit commands). Never grant `git push`, `gh pr comment`, `gh issue comment`, `gh pr review`, or bare `gh api`.

Cloud automations run in fresh VMs without local disk persistence across runs, so they rely on stateless detection (comments/reviews newer than `@vorburger-agent`'s last commit or reply).

## Manual CLI Usage

```bash
# Inspect all unaddressed feedback in Markdown
scripts/github-agent-feedback.ts --format markdown

# Check a single repository (including @vorburger comments, excluding bots)
scripts/github-agent-feedback.ts --repo tiiuae/flakevuln --ignore-bots --format markdown

# Preview sidecar agentapi triggers without launching conversations or saving state
scripts/github-agent-feedback.ts --repo tiiuae/flakevuln --trigger-sidecar --dry-run

# Force direct REST API backend with an explicit token file (for NixOS)
scripts/github-agent-feedback.ts --backend api --token-file /run/secrets/github-mcp-pat --format json
```
