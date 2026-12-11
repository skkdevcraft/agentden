<!--
  Filled copy of the template prompt at
  https://github.com/skkdevcraft/agentden/blob/main/prompt.md, the input that
  produced the files in this folder. A1 is filled with placeholders on purpose:
  this is a den, not a project. Replace the A1 values with your own before you
  reuse it.
-->

# agentden: container specification prompt

You are the implementer. Your job is to create an isolated development container for coding agents, as a set of files (listed in Part C), following the rules in Part B and the choices in Part A.

How to read this document:

- **Part A** is a form that the human has filled in. A ticked box `[x]` is a requirement. An unticked box `[ ]` means leave it out. `___` is a blank the human filled in.
- If a blank that matters is still empty, or a choice is contradictory, **ask the human before writing anything**.
- **Part B** contains binding rules. Do not change them on your own.
- **Part C** lists the files to produce and what each must contain.
- Install nothing that is not ticked in Part A or required by something that is ticked.
- **Verify** every fact you are not certain of — package names, install commands, config paths, supported agents, default keybindings — in the project's official documentation, and ship what the documentation says over what this document guesses. Where a rule names a source for a fact (for example `herdr --skill`, or GitHub's published host keys), use that source.
- When you are done, give a short summary: the files created, what you verified, and anything you could not verify.

---

## Part A: Your choices

### A1. Project

- Project name (becomes `COMPOSE_PROJECT_NAME`, lowercase, no spaces): dotnet-sqlserver
- What I am building, in one line: a .NET 10 LTS API with a SQL Server database beside it
- Project folder on the host (`WORKSPACE_DIR`): /absolute/path/to/your/project
- Git identity for commits made by agents. Name (for example `Your Name (agent)`): Your Name (agent) Email: you@example.com

Host operating system(s), used for the README notes:

- [x] macOS
- [x] Windows (Docker with WSL2)
- [x] Linux

### A2. Coding agents

Tick every agent you want installed. You can run several at once, each in its own Herdr pane. Each ticked agent is installed at a pinned version, gets its own persistent volume for settings and login, and has its self-updater disabled where it has one.

- [x] **Pi** (npm `@mariozechner/pi-coding-agent`)
- [ ] **Claude Code** (npm `@anthropic-ai/claude-code`, or Anthropic's native installer)
- [ ] **OpenAI Codex CLI** (npm `@openai/codex`)
- [ ] **Gemini CLI** (npm `@google/gemini-cli`)
- [ ] **OpenCode** (npm `opencode-ai`)
- [ ] **GitHub Copilot CLI** (npm `@github/copilot`)
- [ ] **Amp** (npm `@sourcegraph/amp`)
- [ ] **Aider** (Python package `aider-chat`, installed with `pipx` or `uv tool`)
- [ ] Other: ___ (give the name and the official install command)

The multiplexer that hosts them:

- [x] **Herdr**, so several agents can run side by side, with sessions that survive detaching

The runtime each agent needs is added automatically: Node.js for the npm agents, Python for Aider. Do not tick those below.

### A3. Runtimes for your project

- [x] **Python 3**: included by default because agents use it constantly for scripts and quick checks. Untick to remove.
- [x] .NET SDK, version: 10.0.405 (the .NET 10 LTS SDK: runtime and ASP.NET Core 10.0.16)
- [ ] Node.js project tooling (`pnpm` or `yarn` through corepack, TypeScript), version: ___
- [ ] Python project tooling (`uv`, a specific Python version): ___
- [ ] Go, version: ___
- [ ] Rust (through `rustup`)
- [ ] Java: JDK version ___, plus Maven or Gradle
- [x] Other: `dotnet-ef` 10.0.16, the EF Core migrations tool, installed as a pinned global tool through mise's `dotnet:` backend rather than into a project's tool manifest
- [ ] **Native build toolchain** (`build-essential`, `pkg-config`, `libssl-dev`, `zlib1g-dev`), so native npm modules and Python wheels can compile

Nothing that is unticked here, and not needed by a ticked agent, may be present in the image.

### A4. Tools for you

**Editor** (pick one or more)

- [x] `micro`: mouse support and familiar shortcuts. Becomes `EDITOR` and `VISUAL`.
- [x] `nano`: safe fallback
- [ ] `helix`
- [ ] `neovim`

**File explorer**

- [x] `yazi`
- [ ] `mc` (Midnight Commander): the most mouse-friendly
- [ ] `ranger`
- [ ] `broot`

**Git** (remote access is decided in A7)

- [x] `git`
- [x] `lazygit`: mouse-friendly Git interface. Its pull and push actions only work if you choose Mode 2 or 3 in A7.
- [x] `delta`: readable diffs
- [ ] `tig`
- [ ] `git-lfs`
- [ ] `gh` (GitHub CLI): installed automatically if you choose Mode 2 in A7

**Search, view, navigate**

- [x] `ripgrep`, `fd-find`, `fzf`, `bat`, `eza`, `jq`, `yq`, `tree`
- [x] `htop`
- [x] `ncdu`
- [ ] `btop`
- [ ] `zoxide`
- [ ] `starship` (prompt)
- [ ] `zsh` instead of bash

**Utilities**

- [x] `curl`, `wget`, `ca-certificates`, `unzip`, `zip`, `xz-utils`, `less`, `file`, `procps`, `locales`, `tzdata`, `gnupg`, `man-db`, `bash-completion`, `ncurses-term`
- [ ] Database client: `sqlite3`
- [ ] Database client: `postgresql-client`
- [ ] Database client: `redis-tools`
- [x] Database client: `usql` (universal SQL client, one static binary) so agents can query the `mssql` sidecar from inside `dev`
- [ ] Other system packages: ___

### A5. Ports and keys

Ticked ports are published to `127.0.0.1` only (host:container, same number on both sides). Sidecars from A6.1 need no entry here: `dev` reaches them on the compose network by service name.

- [ ] 3000: Node, React, Next.js
- [ ] 5173: Vite
- [ ] 4200: Angular
- [x] 8080: generic HTTP, Spring, the .NET 8+ container default
- [x] 5000 and 5001: classic ASP.NET Core (check `launchSettings.json`)
- [ ] 8000: Django, FastAPI
- [ ] 9229: Node debugger
- [ ] Other: ___

Keys passed into the container by name (the values stay in your `.env`, never in a file that is committed):

- [ ] `ANTHROPIC_API_KEY`
- [ ] `OPENAI_API_KEY`
- [ ] `GEMINI_API_KEY`
- [ ] `OPENROUTER_API_KEY`
- [ ] Other: ___

If none is ticked, each agent uses its own login flow, and the login is kept in that agent's volume. Browser-based logins sometimes need a local callback port. The implementer checks each ticked agent's documentation and, if one is needed, adds it as a commented-out `ports:` line with an explanation.

### A6. Other options

- [x] Reach services running on the host (`host.docker.internal`)
- [ ] Allow user-space installs at runtime: keep `~/.local/share/mise` on a volume so an agent can add a runtime version without `sudo`
- [ ] Restart policy `unless-stopped`, so the container and Herdr sessions return after a reboot
- [ ] Memory and CPU limits: memory ___ CPUs ___

### A6.1 Dev services beside the container

Compose sidecars that run next to `dev`, in the same project and on the same network, so agents reach them by service name without a Docker daemon inside `dev`. Nothing here is installed in the image. Tick the ones you want; the implementer picks the image digest, version, credentials, data volume, healthcheck and ports.

- [ ] **PostgreSQL**
- [x] **SQL Server**: SQL Server 2025, Developer edition, reachable as `mssql:1433` from `dev`
- [ ] **Redis**
- [ ] **Mailpit**: catches outgoing mail and shows it in a web UI

### A7. Git remote access

Tick **one** mode. Whichever you choose, agents can always read the repository and make commits.

- [x] **Mode 1: local only.** No credentials in the container. Agents cannot push, pull or fetch. You do that from the host. Safest.
- [ ] **Mode 2: GitHub CLI (`gh`).** `gh` is installed and agents can push, pull and fetch over HTTPS. Authentication, tick one:
  - [ ] A token passed in as `GH_TOKEN` from your `.env` (use a fine-grained token limited to this repository)
  - [ ] Log in once inside the container with `gh auth login`, kept in a `gh` volume
- [ ] **Mode 3: SSH key.** `openssh-client` is installed and agents use Git over SSH. Key source, tick one:
  - [ ] A dedicated key file from your host, mounted read-only. Path: ___ (never use your main personal key)
  - [ ] A key generated inside the container, kept in an `ssh` volume. You add its public key to the Git host.
  - [ ] Forward an SSH agent from the host. The keys never enter the container, but the container can use every key loaded in that agent while it runs. Use a dedicated agent that holds only this key.
  - Git host (Mode 3): ___ (default `github.com`)

For Modes 2 and 3:

- [ ] **Read-only access (fetch and pull, no push).** This is enforced by the credential itself: a deploy key without write access, or a token with read-only contents permission. A script alone is not enough.

With Mode 2 or 3 an agent can push anything the credential allows. Use the narrowest scope you can (one repository), turn on branch protection on the server, and revoke the key or token if it leaks.

### A8. Agent skills

Skills are folders of instructions (each with a `SKILL.md`) that agents load when they are relevant. Every ticked skill set is installed for each ticked agent in A2 that supports skills.

- [x] **Matt Pocock's skills** (`mattpocock/skills`): engineering workflow skills such as `grill-me`, `to-prd`, `to-issues`, `triage`, `tdd` and `diagnose`, plus `setup-matt-pocock-skills`, which you run once per repository inside an agent.
  - [ ] Install only these skills (comma-separated, blank means all): ___
- [x] **Herdr skill**: teaches an agent that runs inside Herdr to list, read, split and drive other panes, and to wait for other agents.
- [ ] Other skills: ___ (a GitHub `owner/repo`, optionally with the skill names to take)

Skills are instructions that agents follow, so treat them like code you run. The implementer pins each set, and you should skim what was installed.

---

## Part B: Rules for the implementer

These rules are binding. They are the decisions made for this image.

### B1. Base image

- Use **`ubuntu:24.04`** (LTS), pinned by digest in the final build. It uses glibc, which .NET, Node native modules and Python wheels expect, and its `apt` repositories are large. Debian slim is an acceptable alternative. Do not use Alpine.
- Do **not** use a language-specific base (`mcr.microsoft.com/dotnet/sdk`, `node:22`, and so on). The image gets only the runtimes ticked in A2 and A3.
- `ubuntu:24.04` ships a default user `ubuntu` (UID 1000). Remove or rename it before creating the dev user, or the UID collides.
- Set a UTF-8 locale (`LANG=C.UTF-8` or generated `en_US.UTF-8`), `TZ`, `TERM=xterm-256color` and `COLORTERM=truecolor`. Without UTF-8, TUIs draw broken borders.

### B2. Package management

Three layers, one job each:

| Layer | Tool | Used for | Who runs it |
|---|---|---|---|
| System | `apt` | OS libraries and base CLI tools | Image build only (root) |
| Runtimes and tools | `mise` | Ticked runtimes and tools not in apt (lazygit, yazi) | Image build. At runtime only if the A6 option is ticked. |
| Project dependencies | npm, pip/uv, NuGet | Project packages | `dev` user |

- `mise` gives one install pattern for runtimes and standalone binaries, with exact version pinning, running entirely in user space. It also reads project files (`mise.toml`, `.tool-versions`, `.nvmrc`, `global.json`).
- Agent shells are non-interactive and do not read `.bashrc`. Put `~/.local/share/mise/shims` on `PATH` through a Dockerfile `ENV` line.
- Python comes from `apt` (`python3`, `python3-venv`, `python3-pip`, `pipx`). Ubuntu enforces PEP 668: use venvs or `uv`, never `--break-system-packages`.
- .NET through `mise` or Microsoft's `dotnet-install` script, with `libicu-dev`. Set `DOTNET_CLI_TELEMETRY_OPTOUT=1` and `DOTNET_NOLOGO=1` only when .NET is ticked.
- A runtime that is not selected must not be present in the image, and its environment variables must not be set.
- Every downloaded binary: version pinned through an `ARG`, checksum verified where one is published. No unpinned `curl | sh` in the Dockerfile.

### B3. Coding agents and Herdr

- Install each ticked agent as the `dev` user (B4). For npm agents use a global prefix inside the home directory (`~/.npm-global`, on `PATH`) or the `mise`-managed Node. For Aider use `pipx` or `uv tool install`.
- Pin each agent's version with its own build arg (`PI_VERSION`, `CLAUDE_CODE_VERSION`, `CODEX_VERSION`, and so on). **Disable self-updating** wherever the agent has such a setting, because a rebuild is how versions change. Look up the right setting in each agent's documentation.
- **Herdr** (single Rust binary, agent multiplexer, mouse-native, keeps sessions alive after you detach): install a pinned release binary from the project's GitHub releases, checksum verified, in `/usr/local/bin`. Alternative: `mise use -g herdr`. Disable or ignore Herdr's own update command. Its default prefix key is `ctrl+b`, so do not also install `tmux`.
- Run `herdr integration install <agent>` as `dev` for every ticked agent that Herdr supports, so Herdr can show its state. Check Herdr's documentation for the list of supported agents. Do this in the Dockerfile as `dev`, or on first start if it needs a writable home volume.

### B4. Users, sudo and privileges

- One non-root user, **`dev`**, with UID and GID from build args (`USER_UID`, `USER_GID`, default 1000), so files in the bind-mounted project keep the host user's ownership. Password locked (`passwd -l`).
- **No usable `sudo` for `dev`, and no second admin user with a password inside the container.** An in-container escalation path is a path the agent can reach.
- The human gets root from the host: `docker compose exec -u root dev bash`. Only someone with Docker access can do this.
- Do **not** install the real `sudo` package. If something pulls it in, remove its setuid bit (`chmod u-s`) or divert it with `dpkg-divert`, and make sure the shim comes first in `PATH`.

**`sudo` shim** at `/usr/local/bin/sudo` (root-owned, mode 0755). A prompt would not work, because agent tool calls usually run without a TTY. So the shim never reads stdin and never waits. It does three things:

1. Writes this explanation to **stderr** (the wording may be adjusted):
   ```
   sudo is disabled in this container.
   This is a development image. Its system packages are defined in the
   Dockerfile and are changed only by the human owner.
   Do NOT try to work around this (su, apt, dpkg, curl | sh as root, etc.).
   Instead, tell the user:
     1. What you wanted to run (exact command)
     2. Why it is needed
     3. Whether a user-space alternative exists
   The user will add it to the Dockerfile if appropriate.
   Prefer user-space installs first (npm i -g, uv tool install, a project venv).
   A new runtime or system package is a Dockerfile change.
   ```
2. Appends a line (timestamp, working directory, full command line) to `~/.local/state/sudo-requests.log`.
3. Exits with code 1.

- [x] Add wrappers for `apt`, `apt-get` and `dpkg` in `/usr/local/bin/` with the same message and logging.
- [ ] Add a `request-package` helper (`request-package <name> <reason>`) that appends to `~/dockerfile-requests.md`.

**Compose hardening:** `no-new-privileges:true`, `cap_drop: [ALL]`, `pids_limit`. Never `privileged`, never the Docker socket, never `network_mode: host`. Use `tini` as the entrypoint for process reaping.

### B5. Git policy

Behaviour depends on the mode ticked in A7. In every mode:

- `/workspace` includes `.git`, so commits made in the container appear in the host repository immediately.
- Identity comes from `GIT_USER_NAME` and `GIT_USER_EMAIL` in `.env`, passed through `compose.yaml` as `GIT_AUTHOR_*` and `GIT_COMMITTER_*`.
- Run `git config --global --add safe.directory /workspace` to avoid dubious-ownership errors.
- Credentials never go into the image, the Dockerfile or any committed file. Tokens come from `.env`, keys from a mount or a volume.
- Commits made in the container are unsigned. Re-sign on the host if signing is required.

**Mode 1: local only.** The container can read and commit. It cannot push, pull or fetch.

- No credentials of any kind: no SSH keys, no forwarded SSH agent, no tokens, no `gh auth`, no host credential helper. `~/.ssh` is absent or empty. Do not install `gh` or `openssh-client`.
- **Push guard:** set `GIT_TERMINAL_PROMPT=0`. In the system gitconfig, point `core.sshCommand` and `credential.helper` at small scripts that print a message to stderr and exit 1. The message: this container has no remote Git access; commit locally; the human pushes and pulls from the host; do not try to authenticate or work around this.

**Mode 2: GitHub CLI.** No push guard.

- Install `gh` (GitHub's official apt repository, or a pinned release binary) and run `gh auth setup-git` so Git uses it as the HTTPS credential helper.
- Token variant: pass `GH_TOKEN` through by name from `.env`. Never write its value into any file.
- Login variant: mount a `gh` volume at `~/.config/gh`. The README explains how to run `gh auth login` once (the device flow prints a code and a URL, so it needs no browser inside the container).

**Mode 3: SSH key.** No push guard.

- Install `openssh-client`. Create `~/.ssh` owned by `dev`, mode 700.
- Fill `known_hosts` at build time with the Git host's published host keys (for GitHub, from GitHub's documentation or its `meta` API), and set `StrictHostKeyChecking yes`. The keys come from the Git host's own published source, never from memory.
- Key file variant: bind-mount the host file read-only and point `IdentityFile` at it with `IdentitiesOnly yes`. SSH insists on mode 600 and correct ownership. If that fails on macOS or Windows, the entrypoint copies the key into `~/.ssh` with `chmod 600` on first start.
- Generated variant: mount an `ssh` volume at `~/.ssh`. The README explains how to run `ssh-keygen -t ed25519` and print the public key to add on the Git host.
- Agent variant: mount the agent socket and set `SSH_AUTH_SOCK` to its path inside the container. The README gives the socket location per OS (on Linux the host's `SSH_AUTH_SOCK`; Docker Desktop on macOS provides its own socket path) and recommends a dedicated agent.

**Read-only option (Modes 2 and 3).** If ticked, the README explains how to create the matching credential (a deploy key without write access, or a token with read-only contents permission), and says that this scope, not a script, is what blocks pushing.

**Remote URL type.** The remote URL lives in the host's `.git/config`. Do not change it. If the repository uses HTTPS but Mode 3 is chosen (or the other way round), add a `url.<base>.insteadOf` rewrite to the container's global gitconfig instead.

### B6. Lifecycle and persistence

- **Long-lived container, many shells.** The main process is a keep-alive (`tini -- sleep infinity`), not a shell. You enter with `docker compose exec`, run `herdr`, detach with `ctrl+b` then `q`, and re-attach later from another shell. The agents keep running while detached.
- State that must survive a rebuild lives in named volumes. Never mount one volume over the whole home directory: it would hide what the image installed.
- An empty named volume takes its ownership from the directory in the image. The Dockerfile must create every mount point as `dev` (`mkdir` and `chown`) before `USER dev`, or the volumes come up root-owned.
- Volumes, one per ticked item. The paths below are candidates, not facts: confirm each against the tool's documentation before using it.

| Volume | Mounted at | Needed when |
|---|---|---|
| `pi` | `~/.pi` | Pi ticked |
| `claude` | `~/.claude` (and `~/.claude.json` if it must persist) | Claude Code ticked |
| `codex` | `~/.codex` | Codex ticked |
| `gemini` | `~/.gemini` | Gemini CLI ticked |
| `opencode` | OpenCode's config and data directories | OpenCode ticked |
| `aider` | Aider's config and history locations | Aider ticked |
| `herdr-config`, `herdr-state` | Herdr's config and state directories | Always |
| `cache` | `~/.cache` | Always (pip, uv and tool caches) |
| `npm` | `~/.npm` | Any npm agent or Node project |
| `nuget` | `~/.nuget/packages` | .NET ticked |
| `state` | `~/.local/state` | Always (holds `sudo-requests.log`) |
| `gh` | `~/.config/gh` | Git Mode 2, login variant |
| `ssh` | `~/.ssh` | Git Mode 3, generated-key variant |
| `mise` | `~/.local/share/mise` | Only if the A6 runtime-install option is ticked |

**Sidecars (A6.1).** A ticked service is a separate compose service next to `dev`, with its own named volume for data. It is not part of the image and its volume is never mounted into `dev`; agents reach it over the compose network.

### B7. Terminal behaviour

- **No terminal emulator goes in the image.** Ghostty, foot, iTerm2 and similar run on the host. The container only runs the programs inside them.
- Install `ncurses-term` for extra terminfo entries (foot, kitty, alacritty, wezterm). Ghostty's `xterm-ghostty` may be missing from Ubuntu 24.04's terminfo, so `shell.sh` checks `infocmp $TERM` inside the container and falls back to `TERM=xterm-256color` if it is unknown. It always passes `COLORTERM`.
- Mouse works through `docker compose exec` if the host terminal supports mouse reporting. Mainstream terminals do.
- Clipboard from inside TUIs relies on OSC 52 in the host terminal. To select text natively, hold `Shift` (or `Option` in some macOS terminals). Herdr also has its own copy mode. Put this in the README.
- Host notes for the README:
  - **macOS:** Docker Desktop or OrbStack.
  - **Windows:** Docker Desktop with WSL2. Keep the project inside the WSL filesystem, because bind mounts from the Windows drive are slow. Run `shell.sh` from a WSL shell, or use the plain `docker compose exec` commands.
  - **Linux:** native Docker. Set `USER_UID` and `USER_GID` to your own (`id -u`, `id -g`).

### B8. Build rules

- Stock Dockerfile hygiene: BuildKit syntax, `--no-install-recommends`, `DEBIAN_FRONTEND=noninteractive` as a build-time `ARG` only, apt lists cleaned in the same layer, cache mounts for `apt` and npm, `LABEL` metadata. The Dockerfile must pass `hadolint` without ignored warnings, except where documented.
- Order layers by change frequency: system packages, then user and `mise`, then tool binaries, then agents and Herdr. Group related tools into a few layers.
- `WORKDIR /workspace`, `USER dev`, `ENTRYPOINT` through `tini` and a small `entrypoint.sh` that runs `install-skills` (only if A8 is ticked), then `exec`s the command, and `CMD` set to `sleep infinity`.

### B9. Commenting rules (Dockerfile, compose file, .env.example)

These files will be edited and trimmed for each project, so they must explain themselves.

- **Every package, tool and non-obvious setting gets a short comment saying why it is there.** Write the reason, not the name: say that ripgrep is for fast recursive code search, do not just write that it installs ripgrep.
- **Exempt:** packages whose name already says what they are (`git`, `curl`, `less`, `tzdata`). If a reader might ask *why*, comment it: `libicu` (.NET needs ICU), `tini`, `micro`, `yazi`, `fzf`, `ncdu`, `pkg-config`.
- **One package per line**, grouped by purpose under a group comment, so removing one is a one-line delete.
- Mark every group that came from an optional box with a tag such as `# [OPTIONAL: A4 file explorer]`, so it is easy to find and remove.
- Explain every workaround: symlinks, pinned versions, diverted binaries, `passwd -l`, the UID/GID args, each `ENV`, each security option.
- Start the Dockerfile with a header comment that records the choices made in Part A.

Expected style:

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

### B10. Skills (only if ticked in A8)

- Use the `skills` CLI as the `dev` user (`npx skills@latest add <owner/repo> --skill <name> -g -a <agent> -y`; **verify the current flags** in its documentation), so skills land in each ticked agent's own global skills directory. It supports agent names such as `claude-code`, `codex`, `opencode`, `gemini-cli`, `github-copilot` and `amp`. For a ticked agent it does not support (check Pi), copy the skill folders into that agent's documented skills directory. If an agent has no skills support (for example Aider), skip it and note that in the summary.
- **Matt Pocock's skills:** source `mattpocock/skills`, all skills unless a subset is given in A8. Always include `setup-matt-pocock-skills`, even in a subset. The README tells the human to run `/setup-matt-pocock-skills` once per repository inside the agent.
- **Herdr skill:** preferred source is the installed binary. `herdr --skill` prints the skill that matches the installed Herdr version and needs no network. Save it as `herdr/SKILL.md` in each agent's skills directory, and check that it has the frontmatter the agent needs. If it does not, use the alternative from Herdr's README: `npx skills add ogulcancelik/herdr --skill herdr -g` (the repository may now be published as `herdrdev/herdr`; verify which is current).
- **Pinning:** pin each source to a commit or tag if the CLI supports it, through a build arg (for example `MATTPOCOCK_SKILLS_REF`). If it does not, record the install date in the Dockerfile header and the README.
- **Persistence:** once an agent's volume exists (B6), it hides anything the image placed in that directory. So put the logic in `rootfs/usr/local/bin/install-skills` and run it twice: at build time, so the image works out of the box, and from the entrypoint at every start. The script is idempotent: it writes a stamp file `~/.local/state/skills.stamp` with the pinned refs and only reinstalls when the stamp differs or a skills directory is empty. If the start-up install fails (for example, no network), print a warning and continue. Never block container start.
- Clone over public HTTPS URLs only, with no credentials. In Git Mode 1 the push guard blocks SSH, so confirm the install works there.
- Never install a skill set that is not ticked in A8, and never put secrets in a skills directory.

---

## Part C: Files to produce

### C1. Layout

```
agentden/
  Dockerfile
  .dockerignore
  compose.yaml
  .env.example        # committed template; the real .env is never committed
  .gitignore          # contains .env
  README.md
  entrypoint.sh       # runs install-skills if A8 is ticked, then execs the command
  shell.sh            # docker compose exec -u dev dev bash -l, with the TERM fallback
  admin-shell.sh      # docker compose exec -u root dev bash
  rootfs/usr/local/bin/   # sudo, apt, apt-get, dpkg shims; git push-guard scripts (Mode 1 only); install-skills (if A8 is ticked)
```

The shims and scripts are real files copied into the image with `COPY --chmod`, not heredocs inside the Dockerfile. The README covers build, start, enter, admin access, how to add a package, and the host notes from B7.

### C2. .dockerignore

The build context must contain only what the Dockerfile copies. Otherwise a `workspace/` folder next to the Dockerfile, or a `.env` with secrets, would be sent to the build daemon.

```
# Send nothing by default; whitelist what the Dockerfile COPYs.
*
# Real files copied with COPY --chmod, so the ignore file must let them through.
!rootfs/
!rootfs/**
# The entrypoint lives at the context root, not under rootfs/.
!entrypoint.sh
```

### C3. compose.yaml

- **One service, `dev`**, built from the local Dockerfile, long-lived, entered with `docker compose exec`. No `command` that starts an app. Do not set `init: true` if `tini` is the entrypoint. Plus **one service per sidecar ticked in A6.1**, described below.
- **Names come from `COMPOSE_PROJECT_NAME`** (in `.env`). It prefixes container and volume names, so two projects never share volumes.
- **Identity from the environment.** `GIT_USER_NAME` and `GIT_USER_EMAIL` are required (`${VAR:?message}`) and mapped to the four Git author and committer variables.
- **Git remote access** follows the mode ticked in A7. Mode 1: no credentials, nothing extra. Mode 2: `GH_TOKEN` passed by name (token variant) or the `gh` volume (login variant). Mode 3: a read-only bind mount of `${SSH_KEY_PATH}` (key file variant), the `ssh` volume (generated variant), or the agent socket plus `SSH_AUTH_SOCK` (agent variant).
- **Only listed variables reach the container.** Compose reads `.env` for substitution, but the container sees just what `environment:` lists. API keys ticked in A5 are passed by name only (`- ANTHROPIC_API_KEY`).
- **Build args** for `USER_UID`, `USER_GID` and the version of every ticked runtime, agent and tool, each with a default.
- **Workspace bind mount:** `${WORKSPACE_DIR:?set WORKSPACE_DIR in .env}:/workspace`. Required, no default, so it can never silently mount an empty folder.
- **Named volumes** from the B6 table, only the ones that apply to the ticked items.
- **Sidecars** (A6.1): each ticked service uses its project's official image, pinned, with its data in a named volume, credentials from `.env` passed by name only, a healthcheck and `restart` per A6. It joins the same network as `dev`, so no port has to be published; if one is, bind it to `127.0.0.1` like A5. Never `privileged`, never host networking. Keep `no-new-privileges` and `pids_limit` where the image still starts, but do not force `cap_drop: [ALL]` on an entrypoint that needs to chown its data directory before dropping privileges (the Postgres image does).
- **Ports** ticked in A5, always bound to `127.0.0.1`. Apps inside must listen on `0.0.0.0`, not `localhost`. If two projects run at once, use variables, for example `127.0.0.1:${WEB_PORT:-3000}:3000`.
- **Hardening** from B4.
- **Options** ticked in A6 become real settings. Unticked ones may appear commented out with a one-line comment.

### C4. .env.example

One line per variable the compose file substitutes, each with a short comment saying what it is for. Values are placeholders or empty: the real `.env` is never committed.

- `COMPOSE_PROJECT_NAME`: prefixes container and volume names.
- `WORKSPACE_DIR`: absolute path of the project folder on the host.
- `GIT_USER_NAME`, `GIT_USER_EMAIL`: identity for commits made by agents.
- `USER_UID`, `USER_GID`: the host user's ids (`id -u`, `id -g`), so bind-mounted files keep the host's ownership.
- `TZ`: time zone inside the container.
- One pinned version per ticked runtime, agent and tool (for example `PI_VERSION`, `HERDR_VERSION`, `MATTPOCOCK_SKILLS_REF`), each matching a build arg in `compose.yaml`.
- The A7 credentials that apply (`GH_TOKEN` or `SSH_KEY_PATH`) and the A5 provider keys, named exactly as in `compose.yaml`, with empty values.
- Credentials for the A6.1 sidecars that need them (`POSTGRES_PASSWORD`, `MSSQL_SA_PASSWORD`, and so on), named exactly as in `compose.yaml`, with a placeholder value that must be changed.

### C5. Shape of compose.yaml

C3 is authoritative for every field, path and value. This only shows the arrangement, so nothing here can be copied as a fact.

```yaml
services:
  dev:
    build:
      context: .
      args:
        USER_UID: ...
        USER_GID: ...
        <one pinned version per ticked runtime, agent and tool>: ...
    image: ...
    container_name: ...
    hostname: dev
    working_dir: /workspace
    restart: <from A6>
    environment:
      TZ: ...
      COLORTERM: truecolor
      GIT_AUTHOR_NAME: ...
      GIT_AUTHOR_EMAIL: ...
      GIT_COMMITTER_NAME: ...
      GIT_COMMITTER_EMAIL: ...
      <A5 keys and A7 credentials, by name only>: ...
    volumes:
      - <WORKSPACE_DIR>:/workspace
      - <one volume per B6 row that applies, at that tool's documented path>
    security_opt: <from B4>
    cap_drop: <from B4>
    pids_limit: <from B4>
    ports: <from A5>

  # <one service per sidecar ticked in A6.1: image, environment, volume, healthcheck>

volumes:
  <one per B6 row that applies>
  # <one per A6.1 sidecar that stores data>
```


### C6. Daily use (goes into the generated README)

- Build and start: `docker compose build`, then `docker compose up -d`.
- Enter as `dev`: `./shell.sh`, then run `herdr`. Start each agent in its own pane.
- Enter as root for maintenance: `./admin-shell.sh`.
- Read what an agent asked for with `sudo`: `docker compose exec dev cat ~/.local/state/sudo-requests.log`.
- Stop: `docker compose down`. Volumes survive. `docker compose down -v` deletes them, including every agent's login, Herdr's sessions and the sidecars' data.
- Sidecars (A6.1): `docker compose up -d` starts them with `dev`. From inside `dev` they are reachable by service name, for example `db:5432`, `mssql:1433`, `redis:6379` and `mailpit:1025`. The README gives the connection string for each ticked service and, where a web UI exists, its `127.0.0.1` URL.
