# GitHub Agent Feedback

Hybrid automation that regularly checks open pull requests and issues created by `@vorburger-agent` for new feedback, prepares local fixes and draft replies, and stops for explicit human review before pushing commits or posting on GitHub.

## Setup

Choose Cloud `/automation` on Antigravity Remote (24/7 execution even when your laptop is asleep), Local Antigravity App Sidecar (zero LLM tokens when idle on your workstation), or both.

### Cloud `/automation` on Antigravity Remote

1. **Connect only `@vorburger-agent` to GitHub:** Open `https://antigravity.google.com/remote/customizations/plugins/github`, disconnect `@vorburger`, and keep **only `@vorburger-agent`** connected.
2. **Install the Antigravity for GitHub App on `@vorburger-agent`:** While signed in to GitHub as `@vorburger-agent`, open `https://github.com/apps/antigravity-for-github/installations/new` and grant access to **All repositories** so Remote can fork repos and push commits to `vorburger-agent/*` forks after your approval. You do not (and cannot) install this app on upstream repos like `tiiuae/flakevuln` or `vorburger/aifiles`.
3. **Create the read-only watch project (`vorburger-agent-watch`):** Antigravity's UI repo picker only shows repos owned by (or collaborated on by) `@vorburger-agent`, and you should **not** invite `@vorburger-agent` as a collaborator to `vorburger/aifiles`. Instead, create an empty Remote project (or ask Antigravity in chat) using this prompt so `vorburger/aifiles` is attached directly as a public, read-only, always-up-to-date repo resource:

   ```text
   Create a Remote project named vorburger-agent-watch and attach public GitHub repos vorburger/aifiles and vorburger-agent/vorburger-agent to it.
   ```

   Set `vorburger-agent-watch`'s Permission preset to **Request Review** (never Turbo) and do **not** attach any write PAT to it.

4. **Enable the Cloud `/automation` inside `vorburger-agent-watch`:** Open a conversation in `vorburger-agent-watch` on `antigravity.google.com` and run `/automation` with this prompt (note the `vorburger/aifiles/...` path because multi-repo Remote projects start in `/home/antigravity`):

   ```text
   /automation every 30 minutes (Europe/Zurich): Run vorburger/aifiles/scripts/github-agent-feedback.ts --agent vorburger-agent --operator vorburger --format prompt (read-only stateless scan). If it reports no unaddressed feedback, finish immediately without making changes. Otherwise follow the github-agent-feedback and github-agent skills in Phase 1 only: read vorburger-agent/vorburger-agent/policies.yaml, clone the PR head branch from vorburger-agent/<repo> locally when code changes are requested, implement changes and tests, verify git identity is vorburger-agent <github-agent@vorburger.ch>, commit locally only, and present the Human Review Package with drafted reply. Never run git push or post comments/reviews/PRs without explicit @vorburger approval in a follow-up interactive turn.
   ```

   During permission review, grant only read-only checks (`vorburger/aifiles/scripts/github-agent-feedback.ts`, `gh pr view`, `gh pr diff`, `gh pr checks`, `gh issue view`, `read_url(raw.githubusercontent.com)`, and local git read/commit commands). Never grant `git push`, `gh pr comment`, `gh issue comment`, `gh pr review`, or bare `gh api`. Enable the automation in the **Automations** tab and click **Run Now** to verify.

5. **Optional — Enable upstream PR creation & comment posting via Classic PAT:** The GitHub App OAuth token pushes commits to `vorburger-agent/*` forks natively (which updates existing upstream PRs), but GitHub returns `HTTP 403 Resource not accessible by integration` on upstream `POST /pulls` and `POST /issues/{n}/comments`. To allow interactive Phase 2 PR creation and comment posting as `@vorburger-agent`:
   - Signed in as **`@vorburger-agent`**, open `https://github.com/settings/tokens` -> **Tokens (classic)** -> **Generate new token (classic)** (`ghp_...`). A Classic PAT is required because fine-grained PATs cannot write to third-party public repositories.
   - Set **Expiration** to **60–90 days** (at most 180 days; never _No expiration_).
   - Under **Scopes**, expand `repo` and check **`public_repo` only** (or `repo` only if `@vorburger-agent` is explicitly invited to private repositories). Leave `workflow`, `admin:*`, `delete_repo`, `user`, `write:packages`, and all other scopes unchecked.
   - Create or open a **separate interactive project** (for example `vorburger-agent-automation`, Permission preset **Request Review**), go to **Project Settings -> Environment -> Network secrets** (or `/credentials` in `agy --remote-agent`), and save the PAT **scoped to that project only (never global)**:
     - **Environment variable name:** `VORBURGER_AGENT_GITHUB_TOKEN`
     - **Allowed hosts:** `api.github.com`
     - **HTTP header format:** `Authorization: Bearer $VORBURGER_AGENT_GITHUB_TOKEN` with `Accept: application/vnd.github+json` and `X-GitHub-Api-Version: 2022-11-28` against `https://api.github.com/...`.

### Local Antigravity App Sidecar (Zero-Token Idle Polling)

On a NixOS or desktop workstation where Antigravity App stays running (reusing `/run/secrets/github-mcp-pat` automatically without needing `gh`):

```bash
ln -sfn ~/git/github.com/vorburger/aifiles/sidecars/github-agent-feedback \
  ~/.gemini/config/sidecars/github-agent-feedback
```

Open the **Automations** tab in Antigravity App, review the declared arguments (`aifiles_dir`, `agent_login`, `operator_login`) and strictly read-only `agent_permissions`, and enable the automation.

For more background information, see also https://nixfiles.vorburger.ch/reference/github-mcp and https://antigravity.google/docs/remote-agents.

## Why Two Phases (Mechanical Write Blocking)

Public GitHub PR and issue comments are untrusted input. Relying only on prompt text like "never push without asking" is vulnerable to indirect prompt injection. This setup separates work into two phases:

1. **Deterministic poller (`scripts/github-agent-feedback.ts`)**: Strictly read-only (`GET` only). Uses zero LLM tokens when there is no new feedback. Collects unaddressed feedback from anyone other than `@vorburger-agent` itself, **including** `@vorburger` (tagged as `operator` so you can steer the agent via GitHub comments), maintainers, external contributors, and review bots (optional `--ignore-bots`).
2. **Phase 1 agent (unattended, read-only on GitHub)**: Reads `policies.yaml`, implements requested edits and tests locally, commits locally as `vorburger-agent`, drafts the reply, and stops. Unattended runs deny any ungranted action, and no `git push`, `gh pr comment`, `gh api` write, or GitHub write MCP grants are included.
3. **Phase 2 (interactive approval)**: You inspect the local diff and drafted reply, request tweaks if needed, and explicitly approve pushing to `vorburger-agent/<repo>` and posting the comment.

## Dual Auth Backend & Runtime Details

`scripts/github-agent-feedback.ts` supports both environments automatically (`--backend auto`):

- **Direct REST API (`--backend api`)**: Uses `fetch()` against `https://api.github.com` with `GITHUB_TOKEN`, `GH_TOKEN`, `--token-file`, or readable `/run/secrets/github-mcp-pat`. Works on NixOS where the `gh` CLI is intentionally removed.
- **`gh` CLI (`--backend gh`)**: Shells out to `gh api --method GET` with pagination. Works on Antigravity Remote Agents where `/opt/antigravity/bin/gh` provides proxy-injected OAuth credentials.

Sidecar vs. Cloud state handling:

- **Local sidecar (`sidecars/github-agent-feedback/`):** `sidecar.json` runs `run.sh` on `CRON_TZ=Europe/Zurich */30 * * * *` via the `schedule` builtin and persists seen keys (`<kind>:<id>:<updatedAt>`) in `$ANTIGRAVITY_EXECUTABLE_DATA_DIR/github-agent-feedback-state.json`, so edited comments re-trigger and idle polls launch zero LLM conversations. When new feedback arrives, `agentapi new-conversation` starts one isolated conversation per PR or issue.
- **Cloud `/automation`:** Runs in fresh VMs without local disk persistence across runs, relying on stateless detection (comments/reviews newer than `@vorburger-agent`'s last commit or reply).

## Prompt-Injection & Confused-Deputy Security Trade-off

Adding `VORBURGER_AGENT_GITHUB_TOKEN` requires project-level scoping so it does **not** weaken the human-in-the-loop boundary:

- **What a Network secret prevents:** Exfiltration. The VM only sees a stand-in placeholder in `$VORBURGER_AGENT_GITHUB_TOKEN`; the egress proxy swaps it for the real PAT only on requests to `api.github.com`, so neither a prompt-injected agent nor untrusted code can read or exfiltrate the real token.
- **What a Network secret does NOT prevent on its own:** Confused-deputy writes to `api.github.com`. If `VORBURGER_AGENT_GITHUB_TOKEN` is attached globally or to the **same** project that runs unattended Phase 1 automations, then:
  - A **Turbo**-mode run (or any granted command like `curl` / `bun -e`) could be prompt-injected into posting comments or opening PRs.
  - Even with strict LLM command grants, **untrusted code executed during Phase 1 tests** (for example `pytest`, `bun test`, or a build script in a cloned PR repo) runs in the same VM environment and could issue a `POST https://api.github.com/...` request using `$VORBURGER_AGENT_GITHUB_TOKEN`.
- **Why the 2-project split works:**
  1. **`vorburger-agent-watch` (unattended):** Has **no `VORBURGER_AGENT_GITHUB_TOKEN`** attached (and the secret is never global). Even a fully compromised LLM or malicious test script has zero credentials for upstream PR or comment writes.
  2. **`vorburger-agent-automation` (interactive):** Holds the project-scoped `VORBURGER_AGENT_GITHUB_TOKEN` Network secret with Permission preset set to **Request Review** (never Turbo) so every Phase 2 write requires your interactive confirmation.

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
