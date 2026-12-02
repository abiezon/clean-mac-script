# Clean Mac Script

Script modular para limpeza e higienização do macOS, focado em liberar espaço em disco com segurança.

## O que ele limpa

1. **Node.js & Package Managers (`modules/node.sh`)**
   - Caches do `npm`, `yarn`, `pnpm` e `bun`.
   - Busca opcional por pastas `node_modules` em `~/Projects` (configurável via `PROJECTS_DIR`).

2. **Caches de IAs (`modules/ai_caches.sh`)**
   - **Codex** (`~/.codex/cache`, `logs`, `tmp`)
   - **Claude** (Desktop e CLI: caches, logs, debug)
   - **Antigravity** (caches e logs)
   - **Outras IAs** (Cursor, Windsurf, HuggingFace, LM Studio)
   - *Nota:* Configurações, credenciais e históricos de conversa são preservados.

3. **Docker (`modules/docker.sh`)**
   - Análise de uso de disco (`docker system df`).
   - Listagem dos containers parados/órfãos exibindo **quando foram utilizados pela última vez** (`Status`), imagem e tamanho.
   - Remoção de containers parados/órfãos, imagens *dangling* (ou todas as imagens sem container ativo com `--aggressive`), volumes órfãos, *build cache* e redes não utilizadas.

4. **DevTools (`modules/devtools.sh`)**
   - **Homebrew** (`brew cleanup -s`).
   - **Xcode** (`DerivedData`, `iOS DeviceSupport`, `CoreSimulator/Caches`, simuladores indisponíveis).
   - **Linguagens** (`pip`, `uv`, `go`, `cargo`, `gradle`, `maven`).

5. **Sistema & Apps (`modules/system.sh`)**
   - Lixeira (`~/.Trash`), logs (`~/Library/Logs`), caches de VS Code, Chrome, Slack e Spotify.
   - Redução de snapshots locais do Time Machine (`tmutil thinlocalsnapshots`).

## Uso

```bash
chmod +x clean-mac.sh

# Simular limpeza sem apagar nada (recomendado na primeira vez)
./clean-mac.sh --dry-run

# Executar limpeza interativa
./clean-mac.sh

# Executar apenas um módulo específico
./clean-mac.sh --only docker
./clean-mac.sh --only docker --aggressive
./clean-mac.sh --only ai
./clean-mac.sh --only node
./clean-mac.sh --only devtools
./clean-mac.sh --only system

# Executar sem confirmações interativas
./clean-mac.sh --yes
```

## App Desktop (.dmg) no macOS Sequoia

Os instaladores estão nas [releases](https://github.com/abiezon/clean-mac-script/releases) e na pasta [`installers/`](installers/) (via Git LFS): `-arm64` para Apple Silicon e sem sufixo para Intel.

O app é distribuído com assinatura *ad-hoc* (sem certificado Apple Developer). No primeiro acesso no macOS Sequoia, caso o Gatekeeper bloqueie a abertura:

```bash
xattr -cr "/Applications/Clean Mac.app"
```

Ou acesse **Ajustes do Sistema → Privacidade e Segurança** e clique em **Abrir Mesmo Assim**.

## Compilar o app pelo terminal

Requisitos: macOS 11 ou mais novo, [Node.js](https://nodejs.org/) 22 (com `npm`) e as ferramentas de linha de comando do Xcode, que trazem o `codesign`:

```bash
xcode-select --install
```

1. Clone o repositório. A variável evita baixar os instaladores da pasta `installers/`, que não são necessários para compilar:

   ```bash
   GIT_LFS_SKIP_SMUDGE=1 git clone https://github.com/abiezon/clean-mac-script.git
   cd clean-mac-script/app
   ```

2. Instale as dependências:

   ```bash
   npm ci
   ```

3. Para rodar o app sem gerar instalador:

   ```bash
   npm start
   ```

4. Para gerar os `.dmg` de Apple Silicon e Intel:

   ```bash
   npm run dist
   ```

   Para gerar só o da sua arquitetura, use `npx electron-builder --mac dmg --arm64` (Apple Silicon) ou `npx electron-builder --mac dmg --x64` (Intel).

Os instaladores ficam em `app/dist/`: `Clean Mac-<versão>-arm64.dmg` para Apple Silicon e `Clean Mac-<versão>.dmg` para Intel. Para conferir a assinatura dos apps gerados, rode na raiz do repositório:

```bash
bash tests/test_app_signing.sh
```

Um app compilado na própria máquina não recebe a quarentena do macOS, então abre sem passar pela liberação do Gatekeeper.

## Licença

Distribuído sob a licença MIT. Veja [LICENSE](LICENSE).
