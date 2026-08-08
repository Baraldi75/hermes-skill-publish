#!/usr/bin/env bash
#
# publish_skill.sh — Publica uma skill do Hermes no GitHub de forma SEGURA.
# O token do GitHub NUNCA é passado por argumento nem impresso no chat.
# Ele é lido APENAS de um arquivo local com perm 600 (ex.: /root/.github_token).
# O script redige o token de qualquer saída antes de imprimir.
#
# Uso:
#   ./publish_skill.sh --repo NOME --dir /caminho/da/skill --desc "descrição" \
#       [--user Baraldi75] [--private|--public] [--branch main]
#
# Antes de rodar, salve o token:
#   echo 'ghp_xxx' > /root/.github_token && chmod 600 /root/.github_token
#
set -euo pipefail

TOKEN_FILE="${GITHUB_TOKEN_FILE:-/root/.github_token}"
GH_USER="${GITHUB_USER:-Baraldi75}"
VISIBILITY="public"
BRANCH="main"
REPO=""
DIR=""
DESC=""

redact() { sed "s/$TOKEN/***REDACTED***/g"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --repo)   REPO="$2"; shift 2;;
    --dir)    DIR="$2"; shift 2;;
    --desc)   DESC="$2"; shift 2;;
    --user)   GH_USER="$2"; shift 2;;
    --branch) BRANCH="$2"; shift 2;;
    --public) VISIBILITY="public"; shift;;
    --private) VISIBILITY="private"; shift;;
    *) echo "arg desconhecido: $1" >&2; exit 1;;
  esac
done

[ -z "$REPO" ] && { echo "ERRO: --repo obrigatório" >&2; exit 1; }
[ -z "$DIR" ]  && { echo "ERRO: --dir obrigatório" >&2; exit 1; }
[ -d "$DIR" ]  || { echo "ERRO: diretório não existe: $DIR" >&2; exit 1; }

if [ ! -f "$TOKEN_FILE" ]; then
  echo "ERRO: token não encontrado em $TOKEN_FILE" >&2
  echo "Salve com: echo 'SEU_TOKEN' > $TOKEN_FILE && chmod 600 $TOKEN_FILE" >&2
  exit 1
fi
TOKEN="$(cat "$TOKEN_FILE")"
[ -z "$TOKEN" ] && { echo "ERRO: token vazio em $TOKEN_FILE" >&2; exit 1; }

echo "Usuário GitHub: $GH_USER"
echo "Repositório: $REPO (-> github.com/$GH_USER/$REPO)"
echo "Diretório: $DIR"
echo "Visibilidade: $VISIBILITY"

# 1) Criar repo (ignora se já existir)
echo "==> Criando repositório (se não existir)..."
curl -s -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $TOKEN" \
  -H "Accept: application/vnd.github+json" \
  -d "{\"name\":\"$REPO\",\"description\":\"$DESC\",\"private\":$([ "$VISIBILITY" = "private" ] && echo true || echo false)}" \
  https://api.github.com/user/repos 2>/dev/null | redact >/dev/null || true

# 2) Commit e push
echo "==> Fazendo commit e push..."
cd "$DIR"
git init -q 2>/dev/null || true
git config user.email "hermes@local" 2>/dev/null || true
git config user.name "Hermes Agent" 2>/dev/null || true
git add -A
git commit -q -m "Add Hermes skill: $REPO" 2>/dev/null || echo "(nada novo para commit)"
git branch -M "$BRANCH" 2>/dev/null || true
git remote remove origin 2>/dev/null || true
git remote add origin "https://$GH_USER:$TOKEN@github.com/$GH_USER/$REPO.git" 2>/dev/null
# Push com saída redigida (o token não aparece)
git push -q origin "$BRANCH" 2>&1 | redact || {
  echo "Push falhou. Verifique: token válido? repo já existe com conteúdo divergente?"
  exit 1
}

echo "==> PRONTO: https://github.com/$GH_USER/$REPO"
