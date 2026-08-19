#!/usr/bin/env bash
# ============================================================================
#  Fliparo — one-shot GitHub setup
#  Run this from inside the unzipped fliparo folder:
#      bash setup-github.sh
#
#  Your token is read from your own terminal and never leaves your machine.
# ============================================================================
set -euo pipefail

BOLD=$'\033[1m'; DIM=$'\033[2m'; RED=$'\033[31m'; GRN=$'\033[32m'; YEL=$'\033[33m'; OFF=$'\033[0m'

echo
echo "${BOLD}Fliparo → GitHub${OFF}"
echo "${DIM}────────────────────────────────────────${OFF}"

# ---- sanity: are we in the right folder? ----
if [[ ! -f server/server.js || ! -f public/index.html ]]; then
  echo "${RED}✗ Run this from inside the fliparo folder${OFF}"
  echo "  (the one containing server/ and public/)"
  exit 1
fi

# ---- git identity ----
if ! git config user.email >/dev/null 2>&1; then
  read -rp "Your email for git commits: " GIT_EMAIL
  read -rp "Your name for git commits: " GIT_NAME
  git config --global user.email "$GIT_EMAIL"
  git config --global user.name "$GIT_NAME"
fi

# ---- init ----
if [[ ! -d .git ]]; then
  git init -q
  git branch -M main
fi
git add -A

# ---- THE SAFETY CHECK: refuse to continue if the key would be committed ----
echo
echo "${BOLD}Checking for secrets…${OFF}"
LEAKS="$(git ls-files | grep -E '(^|/)\.env$|\.tokens\.json$' || true)"
if [[ -n "$LEAKS" ]]; then
  echo "${RED}✗ STOP — these files contain secrets and would be published:${OFF}"
  echo "$LEAKS" | sed 's/^/    /'
  echo
  echo "  Fix with:"
  echo "    git rm --cached server/.env"
  echo "  then run this script again."
  exit 1
fi

# belt and braces: scan staged content for anything shaped like a live key
if git diff --cached | grep -qE 'sk-ant-api[0-9]{2}-[A-Za-z0-9_-]{20,}'; then
  echo "${RED}✗ STOP — an Anthropic API key appears inside a file you're about to commit.${OFF}"
  echo "  Find it with:  git diff --cached | grep -n 'sk-ant-api'"
  echo "  Remove it, then run this script again."
  exit 1
fi
echo "${GRN}✓ No secrets staged${OFF}"
echo "${DIM}  Committing:${OFF}"
git ls-files | sed 's/^/    /'

# ---- commit ----
if git diff --cached --quiet; then
  echo "${DIM}  (nothing new to commit)${OFF}"
else
  git commit -qm "Fliparo — AI resale scanner and multi-marketplace lister"
  echo "${GRN}✓ Committed${OFF}"
fi

# ---- remote ----
echo
if git remote get-url origin >/dev/null 2>&1; then
  echo "${GRN}✓ Remote already set:${OFF} $(git remote get-url origin)"
else
  echo "${BOLD}Create the repo${OFF}"
  echo "  I can create it for you via the GitHub API, or you can make it"
  echo "  yourself at ${BOLD}https://github.com/new${OFF} and paste the URL."
  echo
  read -rp "Create it automatically with a token? [y/N] " AUTO

  if [[ "$AUTO" =~ ^[Yy]$ ]]; then
    echo
    echo "  Make a ${BOLD}fine-grained${OFF} token here:"
    echo "    ${BOLD}https://github.com/settings/personal-access-tokens/new${OFF}"
    echo "    • Repository access: ${BOLD}All repositories${OFF} (needed to create a new one)"
    echo "    • Permissions → Repository → ${BOLD}Administration: Read and write${OFF}"
    echo "    • Permissions → Repository → ${BOLD}Contents: Read and write${OFF}"
    echo "    • Expiration: ${BOLD}7 days${OFF} — you only need it once"
    echo
    read -rsp "  Paste token (hidden): " GH_TOKEN; echo
    read -rp  "  Repo name [fliparo]: " REPO_NAME
    REPO_NAME="${REPO_NAME:-fliparo}"

    echo "  Creating…"
    RESP="$(curl -sS -w '\n%{http_code}' -X POST https://api.github.com/user/repos \
      -H "Authorization: Bearer ${GH_TOKEN}" \
      -H "Accept: application/vnd.github+json" \
      -d "{\"name\":\"${REPO_NAME}\",\"private\":true,\"description\":\"AI resale scanner and multi-marketplace lister\"}")"
    CODE="$(tail -n1 <<<"$RESP")"
    BODY="$(sed '$d' <<<"$RESP")"

    if [[ "$CODE" != "201" ]]; then
      echo "${RED}✗ GitHub said no (HTTP $CODE)${OFF}"
      grep -o '"message":"[^"]*"' <<<"$BODY" | head -1 | sed 's/^/    /'
      echo "    Check the token's permissions and try again."
      exit 1
    fi

    OWNER="$(grep -o '"login":"[^"]*"' <<<"$BODY" | head -1 | cut -d'"' -f4)"
    echo "${GRN}✓ Created github.com/${OWNER}/${REPO_NAME} (private)${OFF}"
    git remote add origin "https://${GH_TOKEN}@github.com/${OWNER}/${REPO_NAME}.git"
    PUSHED_WITH_TOKEN=1
  else
    echo
    echo "  Create an ${BOLD}empty private repo${OFF} at https://github.com/new"
    echo "  ${DIM}(no README, no .gitignore — this folder already has both)${OFF}"
    read -rp "  Paste the repo URL: " REPO_URL
    git remote add origin "$REPO_URL"
    PUSHED_WITH_TOKEN=0
  fi
fi

# ---- push ----
echo
echo "${BOLD}Pushing…${OFF}"
git push -u origin main

# scrub the token out of the stored remote URL
if [[ "${PUSHED_WITH_TOKEN:-0}" == "1" ]]; then
  CLEAN="$(git remote get-url origin | sed -E 's#https://[^@]*@#https://#')"
  git remote set-url origin "$CLEAN"
  echo "${DIM}  (token removed from local git config)${OFF}"
fi

REMOTE="$(git remote get-url origin)"
echo
echo "${GRN}${BOLD}✓ Done${OFF} → ${REMOTE%.git}"
echo
echo "${BOLD}Next:${OFF}"
echo "  1. ${BOLD}https://render.com${OFF} → sign up with GitHub (no card)"
echo "  2. New → ${BOLD}Blueprint${OFF} → pick this repo → paste your ANTHROPIC_API_KEY → Apply"
echo "  3. ${BOLD}https://cron-job.org${OFF} → ping https://YOURAPP.onrender.com/api/health every 10 min"
echo
if [[ "${PUSHED_WITH_TOKEN:-0}" == "1" ]]; then
  echo "${YEL}  Now go delete that token — you don't need it again:${OFF}"
  echo "  https://github.com/settings/tokens"
  echo
fi
