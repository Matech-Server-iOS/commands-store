#!/usr/bin/env bash
# Installs or updates backend-deploy-kit in the project's backend folder (the one with compose.yaml).
# Run it from that folder:
#   curl -fsSL https://raw.githubusercontent.com/Matech-Server-iOS/commands-store/main/backend-deploy-kit/backend-deploy-kit-installer.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/Matech-Server-iOS/commands-store/main/backend-deploy-kit/backend-deploy-kit-installer.sh | bash -s -- --force   # options go to install.sh
# The kit repo is private: it is cloned with the dev's GitHub access (SSH key, else HTTPS
# credentials), so the dev must have accepted the invite. DEPLOY_KIT_REPO clones another repo.
# Published to commands-store by .github/workflows/sync-installer.yml.
set -euo pipefail

REPO=Matech-Server-iOS/backend-deploy-kit
INSTALLER_URL=https://raw.githubusercontent.com/Matech-Server-iOS/commands-store/main/backend-deploy-kit/backend-deploy-kit-installer.sh

main() {
  # Same look as the kit's scripts/lib/ui.sh.
  if [[ -t 1 && -z "${NO_COLOR:-}" && "${TERM:-dumb}" != dumb ]]; then
    TTY=1 C_0=$'\033[0m' C_B=$'\033[1m' C_RED=$'\033[31m' C_GRN=$'\033[32m' C_CYAN=$'\033[36m' C_GRAY=$'\033[90m'
  else
    TTY=0 C_0='' C_B='' C_RED='' C_GRN='' C_CYAN='' C_GRAY=''
  fi
  local repos=("${DEPLOY_KIT_REPO:-git@github.com:$REPO.git}")
  [[ -n "${DEPLOY_KIT_REPO:-}" ]] || repos+=("https://github.com/$REPO.git")

  echo
  echo "  ${C_B}${C_CYAN}◆${C_0} ${C_B}backend-deploy-kit${C_0}  ${C_GRAY}$PWD${C_0}"
  echo "  ${C_GRAY}────────────────────────────────────────────────────────────${C_0}"

  command -v git >/dev/null || die "Chưa cài git"
  # curl | bash runs wherever the dev happens to be: refuse to drop scripts/ outside a backend folder.
  [[ -e compose.yaml || -e compose.yml || -e docker-compose.yaml || -e docker-compose.yml ]] \
    || die "Không thấy compose.yaml ở thư mục này" "Chạy lệnh trong thư mục backend của project (nơi có compose.yaml)."

  # Global, not local: the EXIT trap runs after main has returned.
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"; [[ "$TTY" == 0 ]] || printf "\033[?25h"' EXIT
  spin "Tải kit" clone_kit "${repos[@]}" \
    || die "Không tải được kit" \
      "$(grep -iE 'fatal|error|denied' "$tmp/log" | sed "s/^/  $C_GRAY/; s/\$/$C_0/")
Kiểm tra:
  • Đã nhận lời mời vào repo $REPO trên GitHub
  • ssh -T git@github.com chào đúng tài khoản GitHub của bạn"

  KIT_FORCE_CMD="curl -fsSL $INSTALLER_URL | bash -s -- --force" "$tmp/kit/install.sh" "$@" "$PWD"
}

# Tries each repo URL. Never prompts: a password prompt would be drawn over by the spinner, and the
# failure message says how to set up access instead.
clone_kit() {
  export GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh} -o BatchMode=yes"
  local repo
  for repo in "$@"; do
    git clone -q --depth 1 "$repo" "$tmp/kit" && return 0
    rm -rf "$tmp/kit"
  done
  return 1
}

# spin label command...: runs the command with its output in $tmp/log, showing a spinner and the
# elapsed time meanwhile, then "✔ label". Returns the command's status.
spin() {
  local label="$1" pid i=0 start=$SECONDS status=0
  local -a frames=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
  shift
  "$@" </dev/null >"$tmp/log" 2>&1 &
  pid=$!
  # A script's background commands ignore Ctrl+C, so pass it on.
  trap 'kill "$pid" 2>/dev/null; echo; exit 130' INT TERM
  if [[ "$TTY" == 1 ]]; then
    printf '\033[?25l'
    while kill -0 "$pid" 2>/dev/null; do
      printf '\r  %s%s%s %s  %s%ss%s' "$C_CYAN" "${frames[i++ % 10]}" "$C_0" "$label" "$C_GRAY" $((SECONDS - start)) "$C_0"
      sleep 0.08
    done
    printf '\r\033[K\033[?25h'
  fi
  wait "$pid" || status=$?
  trap - INT TERM
  ((status == 0)) || return "$status"
  echo "  ${C_GRN}✔${C_0} $label  ${C_GRAY}$((SECONDS - start))s${C_0}"
}

die() {
  echo "  ${C_RED}✖ $1${C_0}" >&2
  [[ -z "${2:-}" ]] || sed 's/^/    /' <<<"$2" >&2
  exit 1
}

# Last line: bash reads the whole file before running, so a cut-off download runs nothing.
main "$@"
