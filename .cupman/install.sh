#!/usr/bin/env bash
# Install or update the Cupman workflows in an existing repository.
# Run this from anywhere inside the target repository:
#   curl -fsSL https://raw.githubusercontent.com/coder-ka/cupman/main/.cupman/install.sh | bash
set -euo pipefail

# Always replaced with the latest version.
managed=(
  .cupman/opencode.json
  .github/workflows/cupman-implement-issue.yml
  .github/workflows/cupman-polish-pr.yml
  .github/workflows/cupman-reply-ask-on-issue.yml
  .github/workflows/cupman-reply-ask-on-pr.yml
  .github/workflows/cupman-validate.yml
)
# Copied only when missing, because projects customize them.
seeded=(
  .cupman/validate.sh
  AGENTS.md
)

# Wrapped in a function so a partially downloaded script does nothing.
main() {
  local root file status
  root=$(git rev-parse --show-toplevel) || {
    echo "Run this inside a Git repository." >&2
    exit 1
  }
  cd "$root"

  # Never overwrite changes that Git cannot restore.
  status=$(git status --porcelain --untracked-files=all --ignored -- "${managed[@]}")
  if [[ -n "$status" ]]; then
    printf 'Commit, stash, or move these files first:\n%s\n' "$status" >&2
    exit 1
  fi

  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL https://github.com/coder-ka/cupman/archive/refs/heads/main.tar.gz |
    tar -xzf - -C "$tmp" --strip-components=1

  for file in "${managed[@]}"; do
    mkdir -p "$(dirname "$file")"
    cp "$tmp/$file" "$file"
    echo "Installed $file"
  done

  for file in "${seeded[@]}"; do
    if [[ -e "$file" ]]; then
      echo "Kept existing $file (compare: https://github.com/coder-ka/cupman/blob/main/$file)"
    else
      mkdir -p "$(dirname "$file")"
      cp "$tmp/$file" "$file"
      echo "Installed $file"
    fi
  done

  for file in implement-issue polish-pr reply-ask-on-issue reply-ask-on-pr; do
    file=.github/workflows/$file.yml
    if grep -qs OPENCODE_API_KEY "$file"; then
      echo "Warning: $file looks like an old Cupman workflow. Delete it, or it runs twice."
    fi
  done
  if grep -qs "\.github/scripts/validate\.sh" .github/workflows/validate.yml; then
    echo "Warning: .github/workflows/validate.yml is an old Cupman workflow. Move your checks to .cupman/validate.sh, then delete it."
  fi

  cat <<'EOF'

Next steps:
  1. Review the changes with "git status" and "git diff", then commit them.
  2. Set the OPENCODE_API_KEY Actions secret.
  3. Allow GitHub Actions to create pull requests (Settings > Actions > General).
EOF
}

main "$@"
