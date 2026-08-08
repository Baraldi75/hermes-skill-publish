---
name: hermes-skill-publish
description: "Publica skills do Hermes no GitHub de forma segura, lendo o token SÓ de um arquivo local (nunca do chat). Use quando for disponibilizar uma skill em repositório público/privado para outras instalações."
---

# Publicar skill do Hermes no GitHub (token nunca no chat)

## Princípio de segurança
O token do GitHub NUNCA deve ser colado no chat (fica no histórico da conversa).
Ele é lido apenas de um arquivo com permissão 600, e o script redige o token de
qualquer saída antes de imprimir.

## Passo a passo

### 1. Salvar o token em arquivo (feito pelo usuário, fora do chat)
No servidor, o usuário executa:
```bash
echo 'COLE_O_TOKEN_AQUI' > /root/.github_token
chmod 600 /root/.github_token
```
Depois avisa: "token salvo".

### 2. O agente publica usando o script
```bash
bash /root/.hermes/skills/hermes-skill-publish/publish_skill.sh \
  --repo hermes-baralog-file-export \
  --dir /root/.hermes/skills/baralog-file-export \
  --desc "Gera arquivos baixáveis xlsx/docx/csv/txt/pdf via túnel" \
  --user Baraldi75 --public
```
O script:
- Lê o token de `/root/.github_token` (ou `$GITHUB_TOKEN_FILE`).
- Cria o repo via API (ignora se já existir).
- Faz commit e push do diretório da skill.
- Redige o token em toda saída (git push, curl).

### 3. Resultado
URL: `https://github.com/<user>/<repo>`

## Instalar a skill em outra máquina
```bash
git clone https://github.com/<user>/<repo>.git ~/.hermes/skills/<nome>
```

## Pitfalls
- NÃO repassar o token como argumento (`--token=...`) — o script não aceita isso de propósito.
- Se o push falhar com "já existe conteúdo divergente", faça `git pull` ou use repo novo.
- Após publicar, o usuário deve REVOGAR o token no GitHub (Settings → Developer settings → PAT), pois qualquer token exposto deve ser invalidado.
- O script só faz `git init` se ainda não for repo; num repo existente ele faz commit/push do estado atual.
