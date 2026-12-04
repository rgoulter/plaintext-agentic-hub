set shell := ["bash", "-euo", "pipefail", "-c"]

# Repos swept for open pull requests by `just sitrep`.
# Replace with your own repositories.
sitrep_repos := "octocat/hello-world"

# Bare `just` prints the sitrep; `just --list` still lists recipes.
default: sitrep

# Plaintext session-start situation report (sitrep): tree, inbox, NEXT, WAIT [#B], open PRs.
sitrep:
    @echo "== Working tree =="
    @git status --short --branch
    @git log --oneline -5
    @echo ""
    @emacs --batch --load todo/setup.el --eval '(todo-sitrep)'
    @echo ""
    @echo "== Open pull requests =="
    @if ! command -v gh >/dev/null; then echo "(gh not available; skipping PR sweep)"; exit 0; fi
    @for r in {{sitrep_repos}}; do \
      out="$(gh pr list --repo "$r" --state open --limit 20 --json number,title,author,isDraft,updatedAt --jq '.[] | "#\(.number) \(if .isDraft then "[DRAFT] " else "" end)\(.title) (@\(.author.login), \(.updatedAt | split("T")[0]))"')" || { echo "$r: (query failed)"; continue; }; \
      if [ -z "$out" ]; then echo "$r: (none)"; else printf '%s\n' "$out" | sed "s|^|$r |"; fi; \
    done
