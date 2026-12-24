#!/usr/bin/env bash
set -eux -o pipefail

raw_dir="${AIFILES_DIR:?AIFILES_DIR must be set (workspace_arg URI or local path)}"
if [[ "${raw_dir}" == file://* ]]; then
  aifiles_path="$(bun -e 'const u = new URL(process.argv[1]); process.stdout.write(decodeURIComponent(u.pathname));' "${raw_dir}")"
else
  aifiles_path="${raw_dir}"
fi

exec "${aifiles_path}/scripts/github-agent-feedback.ts" \
  --agent "${GITHUB_AGENT_LOGIN:-vorburger-agent}" \
  --operator "${GITHUB_OPERATOR_LOGIN:-vorburger}" \
  --trigger-sidecar
