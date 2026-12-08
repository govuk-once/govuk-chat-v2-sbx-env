#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

REPO_URL="https://github.com/govuk-once/govuk-chat-v2"
REPO_DIR="govuk-chat-v2"

if [ ! -d "$REPO_DIR/.git" ]; then
  git clone "$REPO_URL" "$REPO_DIR"
  echo "Cloned $REPO_DIR 📦"
  exit 0
fi

echo "Fetching the latest changes for $REPO_DIR"
git -C "$REPO_DIR" fetch

fast_forward_main() {
  if ! git -C "$REPO_DIR" merge --ff-only origin/main; then
    echo "main can't be fast-forwarded, it may have diverged from origin/main 😬" >&2
    return 1
  fi
  echo "main is up to date with origin/main ✨"
}

switch_to_main_and_fast_forward() {
  if ! git -C "$REPO_DIR" switch main; then
    echo "Couldn't switch to main. Commit or stash your changes and try again." >&2
    return 1
  fi
  fast_forward_main
}

branch=$(git -C "$REPO_DIR" branch --show-current)
PS3="Choose an option: "

if [ "$branch" = "main" ]; then
  behind=$(git -C "$REPO_DIR" rev-list --count main..origin/main)
  if [ "$behind" -eq 0 ]; then
    echo "$REPO_DIR is on main and up to date ☺️"
    exit 0
  fi

  echo "$REPO_DIR is on main, which is $behind commit(s) behind origin/main."
  select _ in "Fast-forward main" "Skip this step"; do
    case $REPLY in
      1) fast_forward_main && break ;;
      2)
        echo "Skipping updating $REPO_DIR"
        break
        ;;
      *) echo "Choose 1 or 2" ;;
    esac
  done
else
  echo "$REPO_DIR is on ${branch:-a detached HEAD}, not main."
  select _ in "Switch to main and fast-forward it" "Skip this step"; do
    case $REPLY in
      1) switch_to_main_and_fast_forward && break ;;
      2)
        echo "Skipping updating $REPO_DIR"
        break
        ;;
      *) echo "Choose 1 or 2" ;;
    esac
  done
fi
