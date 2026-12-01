#!/usr/bin/env bash
# Installs tools/hooks/pre-commit as the pre-commit hook of THIS repository's every worktree (AGT.2, FEAT.135).
#
#   tools/install_hooks.sh [--check | --uninstall]
#
# The hook goes to `<git common dir>/hooks/pre-commit`, which the main checkout and every linked worktree share. What
# is installed is a three-line stub that runs the tools/hooks/pre-commit of the checkout being committed in (so a branch
# carries its own version; a checkout without that file passes). An existing pre-commit hook that is not this stub is
# never overwritten (it is named, exit 1). --check says whether it is installed (exit 0/1); --uninstall removes the stub.
set -euo pipefail
cd "$(dirname "$0")/.."
hooks="$(git rev-parse --path-format=absolute --git-common-dir)/hooks"
target="$hooks/pre-commit"
marker="# Indemma pre-commit stub (tools/install_hooks.sh)"
case "${1:-}" in
  --check) if [[ -f "$target" ]] && grep -qxF "$marker" "$target"; then echo "install_hooks: installed at $target"; exit 0; fi
           echo "install_hooks: not installed"; exit 1 ;;
  --uninstall) if [[ -f "$target" ]] && grep -qxF "$marker" "$target"; then rm -f "$target"; echo "install_hooks: removed $target"
               else echo "install_hooks: no stub of ours at $target; nothing removed"; fi; exit 0 ;;
  "") ;;
  *) echo "install_hooks: unknown argument $1" >&2; exit 5 ;;
esac
if [[ -e "$target" ]] && ! grep -qxF "$marker" "$target"; then
  echo "install_hooks: $target exists and is not ours; not overwritten" >&2; exit 1
fi
mkdir -p "$hooks"
cat > "$target" <<STUB
#!/usr/bin/env bash
$marker
hook="\$(git rev-parse --show-toplevel)/tools/hooks/pre-commit"
[[ -x "\$hook" ]] && exec "\$hook" "\$@"
exit 0
STUB
chmod +x "$target"
echo "install_hooks: installed $target (runs tools/hooks/pre-commit of the checkout; git commit --no-verify skips it)"
