#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "== Setting up the govuk-chat-v2 repo"
scripts/setup-repo.sh

echo "== Setting up GitHub Token"
scripts/setup-github-token.sh

echo "== Setting up CDK GitHub Token"
scripts/setup-cdk-github-token.sh

echo "== Setting up GitHub signing key"
scripts/setup-github-signing-key.sh

echo "== Creating the sandbox"
if sbx ls 2>/dev/null | awk 'NR>1 {print $1}' | grep -qx govuk-chat-v2; then
  echo "govuk-chat-v2 sandbox already exists, skipping (sbx env rm to recreate)"
else
  sbx env create
fi

echo "== Setting up AWS credentials"
scripts/setup-aws-credentials.sh

echo "== Sandbox ready =="
echo "run 'sbx env run' to start it"
