#!/usr/bin/env bash
# Espejo seguro GitHub <-> GitLab (bidireccional, sin --force).
# Uso:
#   GITLAB_TOKEN=xxx bash scripts/mirror.sh --to gitlab [--verify]
#   GH_TOKEN=xxx     bash scripts/mirror.sh --to github [--verify]
# Acepta tambien GITLAB_MIRROR_TOKEN / GL_TOKEN y GITHUB_TOKEN / GH_PAT.
# Si una referencia divergio, se niega a sobrescribirla y avisa.
# Los commits con [mirror-skip] no se replican.
set -euo pipefail
if ROOT="$(git rev-parse --show-toplevel 2>/dev/null)"; then cd "$ROOT"; fi

TARGET=""; VERIFY=0
usage(){ cat <<'EOF'
Uso: mirror.sh --to github|gitlab [--verify] [--help]
  --to github   Empuja desde el repositorio actual hacia GitHub (GH_TOKEN).
  --to gitlab   Empuja desde el repositorio actual hacia GitLab (GITLAB_TOKEN).
  --verify      Solo compara SHA de ramas/etiquetas; no escribe nada.
EOF
}
while [[ $# -gt 0 ]]; do case "$1" in
  --to) TARGET="${2:-}"; shift 2;;
  --verify) VERIFY=1; shift;;
  --help|-h) usage; exit 0;;
  *) echo "[error] opcion desconocida: $1" >&2; usage; exit 2;;
esac; done

pick_token(){ local v; for v in "$@"; do if [[ -n "${!v:-}" ]]; then printf '%s' "${!v}"; return 0; fi; done; return 1; }
repo_name_from_origin(){
  local url; url="$(git remote get-url origin 2>/dev/null || true)"
  url="${url%.git}"; url="${url#https://}"; url="${url#http://}"
  url="${url#*git@github.com[:/]}"; url="${url#*git@gitlab.com[:/]}"
  url="${url#*@github.com/}"; url="${url#*@gitlab.com/}"
  printf '%s' "$(basename "$url")"
}
case "$TARGET" in
  gitlab)
    TOKEN="$(pick_token GITLAB_TOKEN GITLAB_MIRROR_TOKEN GL_TOKEN)" || { echo "[error] Define GITLAB_TOKEN (secreto en GitHub) con write_repository" >&2; exit 1; }
    NAME="${GITLAB_REPO_NAME:-$(repo_name_from_origin)}"
    REMOTE_DISPLAY="https://gitlab.com/BENDER_5000/${NAME}.git"
    REMOTE="https://oauth2:${TOKEN}@gitlab.com/BENDER_5000/${NAME}.git";;
  github)
    TOKEN="$(pick_token GH_TOKEN GITHUB_TOKEN GH_PAT)" || { echo "[error] Define GH_TOKEN (variable CI/CD en GitLab) con scope repo" >&2; exit 1; }
    NAME="${GITHUB_REPO_NAME:-$(repo_name_from_origin)}"
    REMOTE_DISPLAY="https://github.com/BENDER35/${NAME}.git"
    REMOTE="https://x-access-token:${TOKEN}@github.com/BENDER35/${NAME}.git";;
  *) usage; exit 2;;
esac
unset TOKEN
export GIT_TERMINAL_PROMPT=0
# Credenciales embebidas en la URL destino (funciona en GitHub Actions y GitLab CI;
# el token queda enmascarado en los logs de ambos). Nunca se imprime $REMOTE, solo $REMOTE_DISPLAY.
g(){ git -c credential.helper= "$@"; }
printf '[info] destino: %s\n' "$REMOTE_DISPLAY"
g fetch --quiet --prune origin '+refs/heads/*:refs/remotes/source/*' '+refs/tags/*:refs/tags/*'
if ! g fetch --quiet --prune --no-tags "$REMOTE" '+refs/heads/*:refs/remotes/target/*'; then
  echo "[error] no se pudo leer el destino $REMOTE_DISPLAY (token invalido o sin permiso write_repository)" >&2; exit 1
fi
ref_has_marker(){ local msg; msg="$(git log -1 --format=%B "$1" 2>/dev/null || true)"; [[ "$msg" == *'[mirror-skip]'* ]]; }

if [[ $VERIFY -eq 1 ]]; then
  mismatches=0
  while IFS= read -r ref; do
    branch="${ref#refs/remotes/source/}"; src_sha="$(git rev-parse "$ref")"
    if git show-ref --verify --quiet "refs/remotes/target/$branch"; then
      dst_sha="$(git rev-parse "refs/remotes/target/$branch")"
      if [[ "$src_sha" == "$dst_sha" ]]; then printf '[ok]   rama %s (%s)\n' "$branch" "${src_sha:0:8}"
      else printf '[FAIL] rama %s: origen %s / destino %s\n' "$branch" "${src_sha:0:8}" "${dst_sha:0:8}"; mismatches=$((mismatches+1)); fi
    else printf '[FAIL] rama %s no existe en el destino\n' "$branch"; mismatches=$((mismatches+1)); fi
  done < <(git for-each-ref --format='%(refname)' refs/remotes/source/)
  [[ $mismatches -eq 0 ]] && printf '[ok] espejo sincronizado hacia %s\n' "$TARGET" || { echo "[error] $mismatches referencia(s) desincronizada(s)" >&2; exit 1; }
  exit 0
fi

status=0
while IFS= read -r ref; do
  branch="${ref#refs/remotes/source/}"; src_sha="$(git rev-parse "$ref")"
  if ref_has_marker "$src_sha"; then printf '[skip] %s contiene [mirror-skip]\n' "$branch"; continue; fi
  if git show-ref --verify --quiet "refs/remotes/target/$branch"; then
    dst_sha="$(git rev-parse "refs/remotes/target/$branch")"
    if [[ "$src_sha" == "$dst_sha" ]]; then printf '[skip] %s ya sincronizada\n' "$branch"; continue; fi
    if ! git merge-base --is-ancestor "$dst_sha" "$src_sha"; then
      printf '[error] %s divergio; se rechaza force-push. Resolver manualmente.\n' "$branch" >&2; status=1; continue
    fi
  fi
  printf '[push] rama %s -> %s\n' "$branch" "$TARGET"
  g push --quiet "$REMOTE" "$ref:refs/heads/$branch"
done < <(git for-each-ref --format='%(refname)' refs/remotes/source/)

while IFS= read -r ref; do
  tag="${ref#refs/tags/}"; src_sha="$(git rev-parse "$ref")"
  dst_sha="$(g ls-remote --tags "$REMOTE" "refs/tags/$tag" | awk '{print $1}' | head -n1 || true)"
  if [[ "$src_sha" == "$dst_sha" ]]; then printf '[skip] etiqueta %s ya sincronizada\n' "$tag"; continue; fi
  if [[ -n "$dst_sha" ]]; then printf '[error] la etiqueta %s ya existe con otro SHA; no se sobrescribe.\n' "$tag" >&2; status=1; continue; fi
  printf '[push] etiqueta %s -> %s\n' "$tag" "$TARGET"; g push --quiet "$REMOTE" "$ref:refs/tags/$tag"
done < <(git for-each-ref --format='%(refname)' refs/tags/)

[[ $status -eq 0 ]] && printf '[ok] espejo hacia %s actualizado\n' "$TARGET" || echo "[error] el espejo hacia $TARGET termino con incidencias" >&2
exit $status
