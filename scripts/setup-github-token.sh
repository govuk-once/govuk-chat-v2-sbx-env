#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  "") reset=false ;;
  --reset) reset=true ;;
  *)
    echo "Usage: $0 [--reset]" >&2
    exit 1
    ;;
esac

GITHUB_TOKEN_KEYCHAIN_ITEM="govuk-chat-v2-sbx-github"
GITHUB_TOKEN_URL="https://github.com/settings/personal-access-tokens/new?name=govuk-chat-v2+sandbox&description=Used+by+the+govuk-chat-v2+Docker+sandbox&target_name=govuk-once&expires_in=90&contents=write&pull_requests=write"

stored_github_token() {
  security find-generic-password -s "$GITHUB_TOKEN_KEYCHAIN_ITEM" -w 2>/dev/null
}

# Passing the header on stdin keeps the token out of the process list.
github_api_accepts() {
  printf 'Authorization: Bearer %s\n' "$1" |
    curl -fs -o /dev/null -H @- "https://api.github.com/$2"
}

github_token_accepted() {
  github_api_accepts "$1" user
}

# govuk-chat-v2 is public, so only the private repository shows whether the
# token has been approved and given access.
github_token_works() {
  github_api_accepts "$1" repos/govuk-once/govuk-chat-v2-private
}

store_github_token() {
  echo "Paste the token below to store it in your Keychain."
  security add-generic-password -U -s "$GITHUB_TOKEN_KEYCHAIN_ITEM" -a "$USER" -w
  github_token=$(stored_github_token)

  if github_token_works "$github_token"; then
    echo "GitHub token works and is in your Keychain 🪄"
  elif github_token_accepted "$github_token"; then
    echo "GitHub token is in your Keychain, but can't access govuk-chat-v2-private yet."
    echo "A govuk-once admin needs to approve new tokens, so it won't work until then ⏳"
  else
    security delete-generic-password -s "$GITHUB_TOKEN_KEYCHAIN_ITEM" >/dev/null
    echo "GitHub didn't accept that token 😩. Check you copied all of it and try again." >&2
    return 1
  fi
}

if ! $reset && github_token=$(stored_github_token) && github_token_works "$github_token"; then
  echo "Confirmed that the GitHub token in Keychain works ☺️"
elif ! $reset && github_token_accepted "$github_token"; then
  echo "The GitHub token in Keychain can't access govuk-chat-v2-private yet."
  echo "If it's waiting for a govuk-once admin to approve it, try again once"
  echo "they have. Otherwise, run $0 --reset to replace it."
else
  echo "The sandbox needs a GitHub token to install private dependencies,"
  echo "push branches and open pull requests."
  PS3="Choose an option: "
  select _ in "Help me create one" "Paste in a token" "Skip this step"; do
    case $REPLY in
      1)
        echo "GitHub's token form will be filled in apart from the repositories:"
        echo "select govuk-chat-v2 and govuk-chat-v2-private."
        read -rp "Press Enter to open it in your browser. "
        open "$GITHUB_TOKEN_URL"
        store_github_token && break
        ;;
      2)
        store_github_token && break
        ;;
      3)
        echo "Skipping the GitHub token"
        break
        ;;
      *) echo "Choose 1, 2 or 3" ;;
    esac
  done
fi
