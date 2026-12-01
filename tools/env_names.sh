# Sourced by tools/machine.sh, so by run.sh and every tool that reads INDEMMA_* settings (ADR 0192, FEAT.441): a
# variable set under the project's old name (MUME3D_*) is exported under its INDEMMA_* name too, unless that one is
# set, so old habits and scripts keep working after the rename (rename_repos: keep-file).
for _old_name in $(compgen -e); do
  case "$_old_name" in MUME3D_*) ;; *) continue ;; esac  # rename_repos: keep
  _new_name="INDEMMA_${_old_name#MUME3D_}"  # rename_repos: keep
  [[ -n "${!_new_name+set}" ]] || export "$_new_name=${!_old_name}"
done
unset _old_name _new_name
