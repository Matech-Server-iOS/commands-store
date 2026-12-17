#!/usr/bin/env bash
# Installs or updates backend-deploy-kit in the project's backend folder (the one with compose.yaml).
# Run it from that folder:
#   curl -fsSL https://raw.githubusercontent.com/Matech-Server-iOS/commands-store/main/backend-deploy-kit/backend-deploy-kit-installer.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/Matech-Server-iOS/commands-store/main/backend-deploy-kit/backend-deploy-kit-installer.sh | bash -s -- --force   # options go to install.sh
# The kit repo is private: it is cloned with the dev's GitHub access (SSH key, else HTTPS
# credentials), so the dev must have accepted the invite. DEPLOY_KIT_REPO clones another repo.
set -euo pipefail

main() {
  local repos=("${DEPLOY_KIT_REPO:-git@github.com:Matech-Server-iOS/backend-deploy-kit.git}")
  [[ -n "${DEPLOY_KIT_REPO:-}" ]] || repos+=(https://github.com/Matech-Server-iOS/backend-deploy-kit.git)

  command -v git >/dev/null || die "git is not installed."
  # curl | bash runs wherever the dev happens to be: refuse to drop scripts/ outside a backend folder.
  [[ -e compose.yaml || -e compose.yml || -e docker-compose.yaml || -e docker-compose.yml ]] \
    || die "No compose.yaml in $PWD. Run this from the project's backend folder."

  local repo
  # Global, not local: the EXIT trap runs after main has returned.
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  for repo in "${repos[@]}"; do
    # Prompts go to the terminal, not stdin: under curl | bash, stdin is this script.
    if git clone -q --depth 1 "$repo" "$tmp/kit" </dev/null 2>>"$tmp/clone.log"; then break; fi
    rm -rf "$tmp/kit"
  done
  [[ -d "$tmp/kit" ]] || die "Cannot clone the kit:
$(sed 's/^/    /' "$tmp/clone.log")
  Accept the GitHub invite to Matech-Server-iOS/backend-deploy-kit, and check: ssh -T git@github.com"

  "$tmp/kit/install.sh" "$@" "$PWD"
  echo "Then commit: git add scripts deploy deploy.env.example .gitignore && git commit"
}

die() { echo "✖ $*" >&2; exit 1; }

# Last line: bash reads the whole file before running, so a cut-off download runs nothing.
main "$@"
