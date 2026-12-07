# Updater do OTClientV8

Servidor de atualização automática para o OTClientV8, sem hospedagem externa.
Roda na mesma máquina do servidor do jogo.

## Como funciona
O updater do OTC faz `POST` em `Services.updater` (init.lua). O `updater_server.py` responde com
a lista de arquivos + CRC32; o client baixa só o que mudou (e o .exe se mudou) e reinicia.
O updater só roda quando o client é carregado de um `data.zip` (não roda na pasta solta de desenvolvimento).

## Uso
0. Copie `config.example.json` para `config.json` e ajuste `source` e `public_url` (o IP real fica só no config.json, que não vai para o git).
1. `start-updater.bat` (precisa de Python 3). Porta 8080 (config.json).
2. Liberar a porta 8080/TCP no firewall do Windows e no roteador (encaminhar para esta máquina).
3. Para publicar uma atualização: edite os arquivos na pasta do OTC (`source` no config.json).
   Em até 5 s o servidor passa a oferecer a versão nova. Nada a rodar.
4. Primeira instalação dos jogadores: `python build_client.py` gera `dist/` (exes + DLLs + data.zip).
   Zipe e distribua uma vez. Depois disso tudo é automático.

## Arquivos
- `config.json`: `source` (pasta do OTC), `public_url` (IP/porta que os jogadores acessam), `port`, `include`.
- `updater_server.py`: servidor (só serve arquivos listados no manifest).
- `build_client.py`: monta o pacote da primeira instalação.

## Detalhes
- Checksum = CRC32 hex minúsculo. Chaves do manifest com barra inicial (`/data/...`).
- Executável por plataforma: `WIN32-WGL` -> otclient_gl.exe, `WIN32-EGL` -> otclient_dx.exe.
- O client grava atualizações em `%APPDATA%\<APP_NAME>\` (APP_NAME no init.lua). O exe atualizado
  roda de lá (`otclient_gl-<n>.exe`); o exe original da pasta não é alterado.
- Se o IP público mudar: atualizar `public_url` aqui E `Services.updater` no init.lua
  (e redistribuir o client, pois quem já instalou aponta para o IP antigo).
- DLLs não são atualizadas pelo updater (só data e o exe).
