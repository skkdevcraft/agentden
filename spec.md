# Dev Container Image Specification (Pi + Herdr)

Specification for an LLM (or a person) to write the Dockerfile and its helper files. Decisions are marked **Decision**. Items you can switch on or off are marked **\[x\]** (included by default) or **\[ \]** (optional, off by default). Edit those before handing this to the implementer.

## 1. Goal and non-goals

**Goal.** A general-purpose development container. You start it, open a shell in it, and run `herdr`, which hosts the coding agent `pi` in its panes. You can also review and edit files by hand with mouse-friendly tools. It must work for .NET, Node.js, Python and other stacks without a separate image per stack.

**Non-goals.**

- The image is not a production image.
- The agent must not be able to modify the image or the system.
- No GUI. Everything runs in a terminal.

## 1a. Project profile (the implementer asks first)

This image is rebuilt for each project and contains only what that project needs. **Before writing anything, the implementer must ask the human the questions below and wait for the answers. It must not guess, and it must not add runtimes "just in case".** Questions already answered in this section are skipped.

1. What are you building? One line, for example "ASP.NET Core API with a React front end".
2. Which languages and runtimes does the project need, and which versions? (Checklist below.)
3. Does it need extra system libraries or clients, such as a database client, ImageMagick or Playwright browsers?
4. Is anything installed by default (marked below) that you want removed?

**Always present, because the agent needs them:**

- [x] **Node.js (LTS).** Required, because Pi is an npm package. It is the one runtime present in every image, even for a .NET or Go project. If Pi offers a standalone binary, the implementer asks whether to use that and drop Node for non-Node projects.
- [x] **Python 3.** Included by default, because coding agents use it constantly for scripts, data wrangling and quick checks. Remove it only if the human says so.

**Per project (tick only what applies; everything unticked stays out of the image):**

- [ ] .NET SDK, version: \_\_\_
- [ ] Node.js project tooling (`pnpm` or `yarn` through corepack, TypeScript), version: \_\_\_
- [ ] Python project tooling (`uv`, a specific Python version): \_\_\_
- [ ] Go, version: \_\_\_
- [ ] Rust (through `rustup`)
- [ ] Java: JDK version \_\_\_, plus Maven or Gradle
- [ ] Other: \_\_\_

The implementer records the answers in a header comment at the top of the Dockerfile and in the README, so the next rebuild starts from them.

## 2. Base image

**Decision: `ubuntu:24.04` (LTS), pinned by digest in the final build.**

Why:

- It is mainstream and well documented, and LLM agents know it best.
- It has glibc, which .NET, Node native modules and Python wheels expect. Alpine (musl) causes friction for all three.
- The `apt` repositories are large, so most system tools are one command away.
- Debian 12/13 slim is an acceptable alternative if you want a smaller image. Do not use Alpine.

**Do not use a language-specific base** (`mcr.microsoft.com/dotnet/sdk`, `node:22`, and so on). Those lock you to one runtime and bring that runtime's quirks.

**Decision: the image ships common tools plus only the runtimes the project selects.** Runtimes are installed per project with a version manager (section 3). Which runtimes it contains is decided per project (section 1a).

Gotchas for the implementer:

- `ubuntu:24.04` ships with a default user `ubuntu` (UID 1000). Remove or rename it before creating the dev user, otherwise the UID collides.
- Set `LANG=C.UTF-8` (or generate `en_US.UTF-8`), `TZ`, and `TERM=xterm-256color`. Set `COLORTERM=truecolor`. Without a UTF-8 locale, TUIs such as lazygit, yazi and herdr draw broken borders.
- Support `linux/amd64` and `linux/arm64`. Use `TARGETARCH` wherever a binary is downloaded.

## 3. Package management strategy

**Decision: three layers, each with one job.**

| Layer | Tool | Used for | Who runs it |
| --- | --- | --- | --- |
| System | `apt` | OS libraries and base CLI tools | Image build only (root) |
| Runtimes and tools | `mise` | The selected runtimes (Node, .NET, Go, and so on) and tools not in apt (lazygit, yazi) | Image build. At runtime only if user-space installs are enabled. |
| Per-project dependencies | npm, pip/uv, NuGet | Project packages | `dev` user |

### Why mise

- One tool installs the selected runtimes and standalone binaries with exact version pinning, so the Dockerfile has one install pattern instead of one per tool.
- It runs entirely in user space, so it works as the `dev` user during the build and never needs root.
- It reads project files (`mise.toml`, `.tool-versions`, `.nvmrc`, `global.json`), so versions can come from the project profile or the project itself.
- Agent shells are non-interactive and do not read `.bashrc`. Put `~/.local/share/mise/shims` on `PATH` through a Dockerfile `ENV` line, not only through shell activation.

* [ ] **OPTION: user-space installs at runtime.** Keep `~/.local/share/mise` on a volume so the agent can add another runtime version without `sudo`. Off by default, because this image is meant to hold only the project's runtimes. Anything extra goes through the sudo-shim request flow instead.

### What about Nix?

Nix is excellent, but it is the wrong default here.

**For Nix:**

- It gives true reproducibility.
- Per-project environments (`flake.nix`, `nix develop`) are very good.
- It has a huge package set.

**Against Nix (in a Docker dev container):**

- The installer wants a `/nix` store owned by root, and often a daemon and build users. That works against the "no root for the agent" goal.
- The store grows large, and you need a volume for it.
- .NET and other binary-distributed toolchains need patching or FHS workarounds on NixOS-style systems.
- It adds a learning curve for a problem that Docker already mostly solves.
- LLM agents are much less reliable at writing Nix than at writing `apt` or `npm` commands.

**Decision: do not use Nix in the base image.** Revisit it only if you want per-project reproducible environments across machines, and then add it as an opt-in layer.

- [ ] **OPTION: Nix (single-user install, `/nix` on a volume, owned by `dev`).** Only if you decide you want it.

### Runtimes (chosen per project)

The runtimes come from the project profile (section 1a), not from a fixed list. The implementer installs only the selected ones, pinned to the chosen versions, at build time. How to install each:

- **Node.js:** always, through `mise`, pinned version.
- **Python 3:** from `apt` (`python3`, `python3-venv`, `python3-pip`, `pipx`). Ubuntu enforces PEP 668, so use venvs or `uv`, never `pip install --break-system-packages`.
- **.NET SDK:** through `mise`, or Microsoft's `dotnet-install` script. Needs ICU libraries (`libicu-dev`).
- **Go:** through `mise`.
- **Rust:** through `rustup`, user-space.
- **Java:** through `mise`, or `apt` OpenJDK for the chosen version.

* [x] **Native build toolchain** (`build-essential`, `pkg-config`, `libssl-dev`, `zlib1g-dev`): lets native npm modules and Python wheels compile. Remove only if the human confirms the project never builds native code.

A runtime that was not selected must not be present in the image, and its environment variables must not be set. For .NET, set `DOTNET_CLI_TELEMETRY_OPTOUT=1` and `DOTNET_NOLOGO=1`.

## 4. Users, privileges and the `sudo` behaviour

### Decision summary

- One non-root user: **`dev`**, UID/GID configurable via build args (`USER_UID`, `USER_GID`, default 1000). This keeps file ownership correct on bind-mounted project folders.
- **No usable `sudo` for `dev`, and no password-protected admin user inside the container.**
- Your admin access comes from the **host**: `docker exec -u root -it <container> bash`. Only someone with access to the Docker daemon can do this, and the agent cannot.
- A **`sudo` shim** gives the agent a clear, instructive refusal.

### Why not a second sudo-capable user or a sudo password

An agent that can run `su`, or that can read a password from the environment or shell history, or that can type a password it was shown, can escalate. Any in-container escalation path is a path the agent can reach. The Docker host is the only boundary the agent cannot cross, so use it as your admin channel. This is also simpler.

### Why not leave sudo fully open

The point of this image is a controlled environment you maintain in the Dockerfile. If the agent can `apt install` things freely, the container drifts, and the next rebuild loses the changes without you knowing what they were. It also defeats the isolation the container is meant to give you.

### The prompt idea: what is realistic

A prompt on stdin would not work reliably. Agent tool calls such as `bash` in Pi run non-interactively. There is usually no TTY, so an interactive prompt hangs or fails. Even with a TTY, the model would receive your keystrokes as input to the command.

Instead, the shim **prints the explanation to stderr and exits non-zero**. The agent reads that as the command's output and acts on it. It is the same effect as your prompt, delivered to the model rather than to you.

### `sudo` shim specification

Install at `/usr/local/bin/sudo` (root-owned, mode 0755). Do **not** install the real `sudo` package. If some package pulls it in, the shim must come first in `PATH` and the real binary must have its setuid bit removed (`chmod u-s`) or be removed with `dpkg-divert`.

Behaviour:

1. Write a message to **stderr**. Suggested text (editable):

   ```
   sudo is disabled in this container.
   This is a development image. Its system packages are defined in the
   Dockerfile and are changed only by the human owner.
   Do NOT try to work around this (su, apt, dpkg, curl | sh as root, etc.).
   Instead, tell the user:
     1. What you wanted to run (exact command)
     2. Why it is needed
     3. Whether a user-space alternative exists (mise, npm, pip --user, uv, a venv)
   The user will add it to the Dockerfile if appropriate.
   Prefer user-space installs first (`npm i -g`, `uv tool install`, a project venv). A new runtime or system package is a Dockerfile change.
   ```
2. Append a line to `~/.local/state/sudo-requests.log`: timestamp, working directory, and the full command line (`$*`).
3. Exit with code **1**.
4. Never read from stdin and never wait.

Optional wrappers, using the same message and logging:

- [x] Wrappers for `apt`, `apt-get`, `dpkg` at `/usr/local/bin/`. Without root these already fail, but the wrapper gives the agent a useful explanation instead of "permission denied".
- [ ] A `request-package` helper: `request-package <name> "<reason>"`, which appends to `~/dockerfile-requests.md`. Makes it easy for the agent to leave you a structured list.

### Hardening (runtime flags, set in compose.yaml)

- `--security-opt no-new-privileges:true`: blocks setuid escalation.
- `--cap-drop ALL`: add back nothing unless a need is proven.
- **Never** mount `/var/run/docker.sock` and never use `--privileged`. Either one gives the agent root on the host.
- Run with an init process (`--init`, or `tini` as the entrypoint) so zombie processes are reaped.

## 5. Lifecycle: how you start and use it

**Decision: long-lived container, many shells.**

Herdr is a persistent multiplexer: it runs a background server, and your agents keep running after you detach. That only works if the container itself stays alive. Therefore:

- The container's main process is a keep-alive (`tini -- sleep infinity`), **not** an interactive shell.
- You enter with `docker exec -it -u dev <container> bash -l`, then run `herdr`.
- You can detach from herdr (`ctrl+b`, then `q`), close the terminal, and re-attach later with another `docker exec`. The agent keeps working.

Deliverables (section 9 gives the details):

- `Dockerfile`, `.dockerignore`, `compose.yaml` and `.env.example`, which define the image and the container: name, volumes, environment, security options.
- `shell.sh`, which runs `docker compose exec -u dev dev bash -l`.
- `admin-shell.sh`, which runs `docker compose exec -u root dev bash` for your maintenance sessions.
- `README.md`, and the shim scripts under `rootfs/`.

### Mounts and volumes

| Path in container | Source | Purpose |
| --- | --- | --- |
| `/workspace` | Bind mount of your projects folder | The code. Working directory. |
| `~/.pi` | Named volume | Pi config, auth and sessions |
| `~/.config/herdr` and herdr state dir | Named volume | Herdr config and session state |
| `~/.local/share/mise` | Named volume | Extra runtimes (only if user-space installs are enabled) |
| `~/.cache`, `~/.npm`, `~/.nuget` | Named volume | Package caches |
| `~/.local/state` | Named volume | Contains `sudo-requests.log` |
| `~/.gitconfig`, SSH keys | See below | Git identity and auth |

Secrets:

- **Never bake API keys or tokens into the image.** Pass them with `--env-file` or runtime `-e`, or use the agent's own login flow (stored in the `~/.pi` volume).
- **No Git credentials of any kind.** See the Git policy below.

* [ ] Mount `~/.gitconfig` read-only. Not recommended, because a host config can carry credential helpers. The default is to set the commit identity through build args or environment variables.

### Git policy

**Decision: the container can read and commit. It cannot push, pull or fetch. You do those from the host.**

- `/workspace` includes the `.git` directory, so commits made in the container show up in the host repository immediately.
- No credentials: no SSH keys, no forwarded SSH agent, no tokens, no `gh auth`, no credential helper from the host. `~/.ssh` is absent or empty.

* [x] **Distinct commit identity.** Set `user.name`, `user.email` (and the `GIT_AUTHOR_*` / `GIT_COMMITTER_*` variables) from GIT\_USER\_NAME and GIT\_USER\_EMAIL in .env (passed through compose.yaml), with a name such as "Your Name (agent)", so you can tell agent commits from your own.
* [x] Run `git config --global --add safe.directory /workspace` to avoid "dubious ownership" errors on bind mounts.
* [x] **Push guard.** Without credentials, `git push` fails with generic errors, and an agent may try to work around them. Set `GIT_TERMINAL_PROMPT=0`. In the system gitconfig, point `core.sshCommand` and `credential.helper` at small scripts that print to stderr: "This container has no remote Git access. Commit locally; the human pushes and pulls from the host. Do not try to authenticate or work around this." Then they exit 1.

- Commits made in the container are unsigned. If you require signed commits, re-sign them on the host before pushing.

## 6. Coding agent and multiplexer

### Herdr

Herdr is a single Rust binary and an agent multiplexer for the terminal. It has workspaces, tabs and panes, is mouse-native, and keeps sessions alive after you detach. It needs Linux or macOS.

- **Install:** download a **pinned release binary** from the project's GitHub releases for the correct architecture, verify its checksum if one is published, and put it in `/usr/local/bin`. Alternative: `mise use -g herdr`. Avoid `curl ... | sh` in the Dockerfile, because it is unpinned and not reproducible.
- Disable or ignore self-update inside the image (the `herdr update` command). Version changes happen by rebuilding.
- After install, as the `dev` user, run `herdr integration install pi` so Herdr gets Pi's state (working, blocked, done). Do this in the Dockerfile as `dev`, or in the entrypoint on first run if it needs a writable home volume.
- Default prefix key is `ctrl+b`, which is the same as tmux. Do not also install tmux unless you want nesting. Herdr replaces it.

### Pi

Pi is an npm package, a minimal terminal coding agent.

- **Install:** `npm install -g @mariozechner/pi-coding-agent` as the `dev` user, with an npm global prefix inside the home directory (`~/.npm-global`, added to `PATH`) or via the mise-managed Node. The implementer must **verify the current package name and install command in Pi's own README** before writing this, because it can change.
- Pin the version with a build arg (`PI_VERSION`).
- Do not install it as root and do not use `sudo npm`.

## 7. Tooling for the human (you)

You will sometimes review or edit by hand, so the image includes mouse-friendly tools. Pick one per category, or keep several.

### Editor

- [x] **`micro`**: terminal editor with full mouse support (click, drag-select, scroll), familiar shortcuts (`ctrl+s`, `ctrl+c`, `ctrl+v`, `ctrl+q`), syntax highlighting, and almost no learning curve. Available in `apt`. **Recommended default.** Set `EDITOR=micro`, `VISUAL=micro`.
- [ ] `helix`: modal, with LSP built in and excellent defaults, but a different keymap and a learning curve.
- [ ] `neovim` (with a distribution such as LazyVim): the most powerful, the least friendly. It also needs more setup and pulls node and git dependencies.
- [x] `nano`: a safe fallback that is nearly always expected to exist.

### File explorer

- [x] **`yazi`**: fast, mouse-aware, previews files, and handles large directories well. Install via mise or a pinned release binary (not in apt for 24.04).
- [ ] `ranger`: the classic you mentioned. In `apt`, written in Python, mouse support is basic, and it is slower than yazi.
- [ ] `mc` (Midnight Commander): the **most mouse-friendly**, dual-pane, with a built-in viewer and editor. In `apt`. Pick this if mouse use matters most.
- [ ] `broot`: tree navigation and fuzzy search.

### Git

- [x] **`lazygit`**: the TUI you were thinking of. Mouse-friendly, good for staging, reviewing diffs and local commits. Its pull and push actions will not work here, by design. Not in `apt`, so install via mise or a pinned release binary.
- [x] `git`, and `delta` as the pager for readable diffs.
- [ ] `gh` (GitHub CLI): off, because it needs credentials this container does not have.
- [ ] `tig`: a lighter text-based history browser.

### Search, view, navigate

- [x] `ripgrep`, `fd-find` (the binary is `fdfind` on Ubuntu, so symlink it to `fd`), `fzf`, `bat` (binary is `batcat`, symlink to `bat`), `eza`, `jq`, `yq`, `tree`.
- [x] `htop` or \[ \] `btop`: resource view. Useful for seeing what agents are doing.
- [x] `ncdu`: disk usage.
- [ ] `zoxide`: smarter `cd`.
- [ ] `starship`: prompt. Optional, cosmetic.

### Network and general utilities

- [x] `curl`, `wget`, `ca-certificates`, `openssh-client`, `unzip`, `zip`, `xz-utils`, `less`, `file`, `procps`, `locales`, `tzdata`, `gnupg`, `man-db`.
- [x] `bash-completion`.
- [ ] `zsh` and a plugin set: only if you prefer it. Bash is fine, and fewer moving parts is easier to maintain.
- [ ] `sqlite3`, `postgresql-client`, `redis-tools`: database clients.

### Terminal behaviour (important for mouse use)

- **No terminal emulator goes in the image.** Ghostty, foot, iTerm2 and similar are GUI programs that run on the host. The container only runs the programs inside them.

* [x] **`ncurses-term`:** extra terminfo entries, so TUIs recognise terminals such as foot, kitty, alacritty and wezterm. Needed because the host's `TERM` value is passed into the container.

- **TERM fallback.** Ghostty's `xterm-ghostty` entry may be missing from Ubuntu 24.04's terminfo. `shell.sh` checks `infocmp "$TERM"` inside the container and falls back to `TERM=xterm-256color` if it is unknown. It always passes `COLORTERM`.
- Mouse works through `docker compose exec` if the host terminal supports mouse reporting. All mainstream terminals do. Document this in the README.
- Copy and paste from inside TUIs depends on the host terminal supporting OSC 52. Document the key to bypass mouse capture for native selection (usually `Shift`, or `Option` in some macOS terminals).
- Herdr has its own copy mode. Mention it in the README.

**Per host OS (goes into the README):**

- **macOS:** Docker Desktop or OrbStack. Bind-mount ownership is mapped for you, so `USER_UID` matters little.
- **Windows:** Docker Desktop with the WSL2 backend. Keep the project inside the WSL filesystem, because bind mounts from `C:\` are slow. Run `shell.sh` from a WSL shell, or use the plain `docker compose exec` commands from the README.
- **Linux (Omarchy):** native Docker. Set `USER_UID` and `USER_GID` to your own (`id -u`, `id -g`) so files in `/workspace` keep your ownership.

## 8. Build requirements for the Dockerfile

- BuildKit syntax (`# syntax=docker/dockerfile:1`). Use cache mounts for `apt` and npm where useful.
- `apt-get install --no-install-recommends -y`, with `DEBIAN_FRONTEND=noninteractive` set only for the build step (an `ARG`, not a persistent `ENV`). Clean `/var/lib/apt/lists` in the same layer.
- Order layers by change frequency: system packages first, then user and mise, then tool binaries, then Pi and Herdr.
- Every downloaded binary: pinned version through an `ARG`, correct architecture via `TARGETARCH`, checksum verification where available.
- Group related tools into a few layers. Avoid a long chain of tiny layers, and avoid one huge layer that rebuilds on any change.
- Create `dev` with a home directory, `bash` shell, and no password (`passwd -l`).
- Set `WORKDIR /workspace`, `USER dev`, `ENTRYPOINT` through `tini`, and `CMD ["sleep", "infinity"]`.
- Add `LABEL` metadata (source, version, description).
- Keep the Dockerfile readable. Comment each block with why it exists. It must pass `hadolint` without ignored warnings, except where documented.
- Produce a short `README.md` covering build, run, enter, admin access, and how to add a package.

## 8a. Dockerfile commenting rules

The Dockerfile is a document you will edit and trim for each project, so it must explain itself.

- **Every package, tool and non-obvious setting gets a short comment saying why it is there.** Write the reason, not the name: "fast recursive search; agents and humans use it for code search", not "installs ripgrep".
- **Exempt:** trivial, universally known packages (`git`, `curl`, `wget`, `ca-certificates`, `unzip`, `tar`, `less`, `tzdata`, `locales`). Anything a reader might wonder about needs a comment, for example `libicu` (.NET needs ICU), `tini`, `micro`, `yazi`, `lazygit`, `delta`, `jq`, `yq`, `fzf`, `ncdu`, `pkg-config`.
- **One package per line**, grouped by purpose under a group comment, so removing one is a one-line delete.
- **Mark optional groups** with a `# [OPTIONAL]` tag that matches the checklist items in this specification.
- **Explain every workaround:** symlinks (`fdfind` to `fd`, `batcat` to `bat`), pinned versions, diverted binaries, `passwd -l`, the UID/GID build args, each `ENV`, each security option.
- Start the file with a header comment holding the project profile from section 1a.

Example of the expected style:

```dockerfile
RUN apt-get update && apt-get install -y --no-install-recommends \
    # --- search and navigation ---
    # fast recursive search; agents and humans use it for code search
    ripgrep \
    # fuzzy finder; used by shell history search and some TUIs
    fzf \
    # --- .NET runtime dependencies ---
    # .NET needs ICU for globalization support
    libicu-dev \
    && rm -rf /var/lib/apt/lists/*
```

## 9. Compose file, .dockerignore and .env

The implementer delivers more than the Dockerfile. Everything below is part of the task.

### Deliverables and layout

```
dev-env/
  Dockerfile
  .dockerignore
  compose.yaml
  .env.example        # committed template; the real .env is never committed
  .gitignore          # contains .env
  README.md
  shell.sh            # docker compose exec -u dev dev bash -l
  admin-shell.sh      # docker compose exec -u root dev bash
  rootfs/usr/local/bin/   # sudo, apt, apt-get, dpkg shims, git push-guard scripts
```

The shims and scripts are real files copied into the image with `COPY --chmod`, not heredocs inside the Dockerfile. Same commenting rules as section 8a apply to `compose.yaml` and `.env.example`.

### .dockerignore

The build context must contain only what the Dockerfile copies. Without this, a `workspace/` folder next to the Dockerfile, or a `.env` with secrets, would be sent to the build daemon.

```
# Send nothing by default; whitelist what the Dockerfile COPYs.
*
!rootfs/
```

### compose.yaml requirements

- **One service, `dev`.** Built from the local Dockerfile, long-lived, entered with `docker compose exec`. No `ports` and no `command` that starts an app. The image's `CMD` (`sleep infinity` under `tini`) keeps it alive. Do not also set `init: true` if `tini` is the entrypoint.
- **Names come from `COMPOSE_PROJECT_NAME`** (set in `.env`, one per project). It prefixes the container and volume names, so two projects never share volumes.
- **Identity from the environment.** `GIT_USER_NAME` and `GIT_USER_EMAIL` are required (`${VAR:?message}`) and mapped to `GIT_AUTHOR_NAME`, `GIT_AUTHOR_EMAIL`, `GIT_COMMITTER_NAME`, `GIT_COMMITTER_EMAIL`.
- **Only listed variables reach the container.** Compose reads `.env` for substitution, but the container sees just what `environment:` lists. API keys are passed by name only (`- ANTHROPIC_API_KEY`), never written into the file. List the key names your provider needs.
- **Build args** for `USER_UID`, `USER_GID` and the version of every selected runtime and tool (Node, .NET, Pi, Herdr), each with a default.
- **Workspace bind mount.** `${WORKSPACE_DIR:?set WORKSPACE_DIR in .env}:/workspace`. Required, no default, so it can never silently mount an empty folder.
- **Named volumes** for state that must survive a rebuild or `down`. They are listed below.
- **Hardening** from section 4: `no-new-privileges`, `cap_drop: [ALL]`, `pids_limit`. No `privileged`, no Docker socket, no `network_mode: host`.
- **Optional settings**, present but commented out, each with a one-line comment:
  - [ ] `ports`, always bound to `127.0.0.1` (for example `127.0.0.1:3000:3000`). The app inside must listen on `0.0.0.0`, not `localhost`.
  - [ ] `mem_limit` and `cpus`, from `DEV_MEMORY` and `DEV_CPUS`.
  - [ ] `extra_hosts: host.docker.internal:host-gateway`, to reach services running on the host.
  - [ ] `restart: unless-stopped`, so the container (and Herdr's sessions) come back after a reboot. Default is `"no"`.

### Ports and provider keys (chosen per project)

The implementer asks you to tick these together with the section 1a questions. Ticked ports become uncommented `ports:` lines in `compose.yaml`, always bound to `127.0.0.1`. Ticked keys become pass-through names under `environment:` and commented lines in `.env.example`. Nothing is ticked by default.

**Ports to publish (host:container, default numbers shown):**

- [ ] 3000: Node, React, Next.js dev servers
- [ ] 5173: Vite
- [ ] 4200: Angular
- [ ] 8080: generic HTTP, Spring, the .NET 8+ container default
- [ ] 5000 and 5001: classic ASP.NET Core http and https (check `launchSettings.json` for the real ports)
- [ ] 8000: Django, FastAPI (uvicorn)
- [ ] 9229: Node debugger
- [ ] Other: \_\_\_

If two projects run at the same time, their host ports must differ. In that case use variables, for example `"127.0.0.1:${WEB_PORT:-3000}:3000"`.

**LLM provider keys (passed by name only):**

- [ ] `ANTHROPIC_API_KEY`
- [ ] `OPENAI_API_KEY`
- [ ] `GEMINI_API_KEY`
- [ ] `OPENROUTER_API_KEY`
- [ ] Other: \_\_\_

* Leave all unticked to use Pi's own login flow, which stores credentials in the `pi` volume. The implementer verifies the exact variable names in Pi's documentation.

### Volumes

| Volume | Mounted at | Why |
| --- | --- | --- |
| `pi` | `~/.pi` | Pi settings, login and sessions |
| `herdr-config`, `herdr-state` | Herdr's config and state directories | Layout, keybindings and session restore. The implementer must confirm both paths in Herdr's docs. |
| `cache` | `~/.cache` | pip, uv and other tool caches |
| `npm` | `~/.npm` | npm download cache |
| `nuget` | `~/.nuget/packages` | Only if .NET is selected |
| `state` | `~/.local/state` | Holds `sudo-requests.log`, so you can read what the agent asked for |
| `mise` | `~/.local/share/mise` | Only if the user-space installs option in section 3 is enabled |

**Gotcha:** an empty named volume takes its ownership from the directory in the image. The Dockerfile must create every mount point as `dev` (`mkdir` + `chown`) before `USER dev`, otherwise the volumes come up root-owned and `dev` cannot write to them. Do not mount one volume over the whole home directory: it would hide everything the image installed there.

### .env.example

```
# Prefixes container and volume names. One value per project.
COMPOSE_PROJECT_NAME=myproject
# Absolute path of the project folder on the host.
WORKSPACE_DIR=/home/you/src/myproject
# Identity for commits made by the agent.
GIT_USER_NAME=Your Name (agent)
GIT_USER_EMAIL=you@example.com
# Match the host user so bind-mounted files keep your ownership (id -u, id -g).
USER_UID=1000
USER_GID=1000
TZ=UTC
# Pinned versions; one line per selected runtime and tool.
# NODE_VERSION=22
# PI_VERSION=
# HERDR_VERSION=
# Provider keys, if not using Pi's own login flow. Names must match compose.yaml.
# ANTHROPIC_API_KEY=
```

### Illustrative compose.yaml

A skeleton of the intended shape. The implementer adapts it to the project profile and adds the required comments.

```yaml
services:
  dev:
    build:
      context: .
      args:
        USER_UID: ${USER_UID:-1000}
        USER_GID: ${USER_GID:-1000}
    image: ${COMPOSE_PROJECT_NAME:-devenv}:dev
    container_name: ${COMPOSE_PROJECT_NAME:-devenv}-dev
    hostname: dev
    working_dir: /workspace
    restart: "no"
    environment:
      TZ: ${TZ:-UTC}
      COLORTERM: truecolor
      GIT_AUTHOR_NAME: ${GIT_USER_NAME:?set GIT_USER_NAME in .env}
      GIT_AUTHOR_EMAIL: ${GIT_USER_EMAIL:?set GIT_USER_EMAIL in .env}
      GIT_COMMITTER_NAME: ${GIT_USER_NAME}
      GIT_COMMITTER_EMAIL: ${GIT_USER_EMAIL}
      # - ANTHROPIC_API_KEY   # passed through by name only
    volumes:
      - ${WORKSPACE_DIR:?set WORKSPACE_DIR in .env}:/workspace
      - pi:/home/dev/.pi
      - cache:/home/dev/.cache
      - npm:/home/dev/.npm
      - state:/home/dev/.local/state
    security_opt:
      - no-new-privileges:true
    cap_drop:
      - ALL
    pids_limit: 1024
    # ports:
    #   - "127.0.0.1:3000:3000"

volumes:
  pi:
  cache:
  npm:
  state:
```

### Daily use (goes into the README)

- Build and start: `docker compose build`, then `docker compose up -d`.
- Enter as `dev`: `./shell.sh`, then run `herdr`.
- Enter as root for maintenance: `./admin-shell.sh`.
- Stop: `docker compose down`. Volumes survive. `docker compose down -v` deletes them, including Pi's login and Herdr's sessions.

## 10. Open questions to settle before implementing

1. The project profile questions in section 1a, together with the ports and provider-key checklist in section 9. Ask these first, before anything else.
