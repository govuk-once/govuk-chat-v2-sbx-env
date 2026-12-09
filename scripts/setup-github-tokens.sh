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

stored_token() {
  security find-generic-password -s "$1" -w 2>/dev/null
}

token_in_keychain() {
  security find-generic-password -s "$1" >/dev/null 2>&1
}

# Passing the header on stdin keeps the token out of the process list.
github_api_accepts() {
  printf 'Authorization: Bearer %s\n' "$1" |
    curl -fs -o /dev/null -H @- "https://api.github.com/$2"
}

token_accepted() {
  github_api_accepts "$1" user
}

# govuk-chat-v2 is public, so only the private repository shows whether the
# token has been approved and given access. Both tokens need it.
token_works() {
  github_api_accepts "$1" repos/govuk-once/govuk-chat-v2-private
}

explain_token_waiting() {
  echo "The $1 in your Keychain can't access govuk-chat-v2-private 👎"
  echo
  echo "This is most likely because you've got a valid token that is awaiting"
  echo "an approval from a GitHub admin ⏳ - ask your tech lead for help. It"
  echo "could also be because the token doesn't have sufficient access."
  echo
  echo "Skip this step to keep it and run setup again once it's approved."
  echo "Otherwise, replace it."
}

# Usage: store_token <label> <Keychain item>
store_token() {
  local label=$1 item=$2 token

  echo "Paste the token below to store it in your Keychain."
  security add-generic-password -U -s "$item" -a "$USER" -w
  token=$(stored_token "$item")

  if token_works "$token"; then
    echo "$label works and is in your Keychain 🪄"
  elif token_accepted "$token"; then
    explain_token_waiting "$label"
    return 1
  else
    security delete-generic-password -s "$item" >/dev/null
    echo "GitHub didn't accept that token 😩. Check you copied all of it and try again." >&2
    return 1
  fi
}

# Usage: setup_token <label> <Keychain item> <token form URL> <repositories> <intro>
setup_token() {
  local label=$1 item=$2 url=$3 repositories=$4 intro=$5 token options option

  if ! $reset && token=$(stored_token "$item"); then
    echo "Checking whether the stored $label works"
    echo
    if ! token_accepted "$token"; then
      echo "GitHub doesn't accept the $label in your Keychain 😩. It may have"
      echo "expired or been deleted, so replace it."
    elif ! token_works "$token"; then
      explain_token_waiting "$label"
    else
      echo "Confirmed that the $label in your Keychain works ☺️"
      return
    fi
  else
    echo "$intro"
  fi

  PS3="Choose an option: "
  # Otherwise select lays out four options in two columns.
  local COLUMNS=1
  # select only lists the options once, so after a failed attempt, break out
  # and start it again to show them. It fails at the end of input, such as
  # Ctrl-D, which stops the loop.
  while true; do
    echo
    options=("Help me create one" "Paste in a token")
    if token_in_keychain "$item"; then
      options+=("Remove the stored token")
    fi
    options+=("Skip this step")

    select option in "${options[@]}"; do
      case $option in
        "Help me create one")
          echo "GitHub's token form will be filled in apart from the repositories:"
          echo "select $repositories."
          read -rp "Press Enter to open it in your browser. "
          open "$url"
          store_token "$label" "$item" && return
          break
          ;;
        "Paste in a token")
          store_token "$label" "$item" && return
          break
          ;;
        "Remove the stored token")
          security delete-generic-password -s "$item" >/dev/null
          echo "Removed the $label from your Keychain. It still works until you"
          echo "delete it at https://github.com/settings/personal-access-tokens"
          return
          ;;
        "Skip this step")
          echo "Skipping the $label"
          return
          ;;
        *) echo "Choose one of the numbers above" ;;
      esac
    done || return
  done
}

setup_token "GitHub token" \
  govuk-chat-v2-sbx-github \
  "https://github.com/settings/personal-access-tokens/new?name=govuk-chat-v2+sandbox&description=Used+by+the+govuk-chat-v2+Docker+sandbox&target_name=govuk-once&expires_in=90&contents=write&pull_requests=write" \
  "govuk-chat-v2 and govuk-chat-v2-private" \
  "The sandbox needs a GitHub token to install private dependencies,
push branches and open pull requests."

echo

setup_token "CDK GitHub token" \
  govuk-chat-v2-sbx-cdk-github \
  "https://github.com/settings/personal-access-tokens/new?name=govuk-chat-v2+sandbox+CDK&description=Used+by+CDK+bundling+in+the+govuk-chat-v2+Docker+sandbox&target_name=govuk-once&expires_in=90&contents=read" \
  "govuk-chat-v2-private only" \
  "CDK synth in the sandbox needs its own GitHub token to install the
private govuk-chat-v2-private dependency. The sandbox can read this
token, so it should only have read access to that one repository.
You can skip this if you won't run CDK synth in the sandbox."
