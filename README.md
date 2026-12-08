# agentden

**An isolated, shell-first dev environment in a Docker image — preloaded with pi, herdr, skills, ranger, git, and more.**

`agentden` builds a disposable, sandboxed development container. `docker run` in, drop into a shell, and use `herdr` in the terminal without touching your host machine. Everything you need is already installed.

---

## Why

Agent and terminal tooling is powerful but invasive: it wants shell access, writes config to your home directory, and installs packages globally. `agentden` gives you a clean, reproducible environment you can throw away and rebuild at will — no host pollution, no "works on my machine."

- **Isolated** — everything lives inside the container.
- **Shell-first** — no IDE required; enter a shell and work.
- **Preloaded** — pi, herdr, skills, ranger, git, and friends are already there.
- **Non-root** — runs as the unprivileged `node` user (with `sudo` available when needed).
- **Disposable** — delete the container and start fresh anytime.

---

## What's inside

| Tool | What it's for | Link |
|------|---------------|------|
| **pi** | Agent CLI with a skills system | https://pi.dev |
| **herdr** | Terminal agent multiplexer — the workflow this image is built around | https://herdr.dev |
| **skills** | Skill manager for pi (Matt Pocock's skill collection preinstalled) | https://github.com/mattpocock/skills |
| **herdr skill** | Agent skill that lets pi drive herdr | https://github.com/herdrdev/herdr |
| **ranger** | Terminal file manager (Vim-style keys, mouse-friendly) | https://ranger.github.io |
| **git** | Version control | https://git-scm.com |
| **micro** | Modern, mouse-friendly terminal editor (default `$EDITOR`) | https://micro-editor.github.io |
| **starship** | Fast, informative shell prompt (folder + git branch/status) | https://starship.rs |
| **ripgrep / fd / jq** | Everyday CLI utilities | — |

Base image: `node:22-bookworm-slim` (Debian 12 slim with Node.js 22 preinstalled)

---

## Quick start

### Build

With plain Docker:

```bash
git clone https://github.com/<you>/agentden.git
cd agentden
docker build -t agentden:latest .
```

Or with Docker Compose (builds the same image from `docker-compose.yml`):

```bash
docker compose build
```

### Run

**Plain Docker:**

```bash
docker run --rm -it \
  -v "$PWD:/workspace" \
  -w /workspace \
  agentden:latest
```

**Docker Compose** (equivalent, uses the settings in `docker-compose.yml`):

```bash
docker compose run --rm agentden
```

Either way you'll land in a shell inside the container as the `node` user, with all tools on `PATH`. From there:

```bash
herdr        # start herdr in the terminal
pi           # start pi; mattpocock/skills are already available
git status   # git works out of the box
micro file   # mouse-friendly editor
starship     # prompt already shows folder + git branch/status
```

### With a persistent home (optional)

`docker-compose.yml` already declares an `agentden-home` volume mounted at
`/home/node`, so with Compose persistence is on by default. To do the same
with plain Docker:

```bash
docker run --rm -it \
  -v "$PWD:/workspace" \
  -v agentden-home:/home/node \
  -w /workspace \
  agentden:latest
```

To start clean with Compose, remove the volume:

```bash
docker compose down -v
```

---

## Usage patterns

**Mount your project and work in it**
```bash
# Docker
docker run --rm -it -v "$PWD:/workspace" -w /workspace agentden:latest

# Compose
docker compose run --rm agentden
```

**Throwaway scratch environment**
```bash
# Docker (no volume mounts)
docker run --rm -it agentden:latest

# Compose (still uses the project mount + home volume from the compose file)
docker compose run --rm agentden
```

**Run a single command**
```bash
# Docker
docker run --rm -v "$PWD:/workspace" -w /workspace agentden:latest git log --oneline -5

# Compose
docker compose run --rm agentden git log --oneline -5
```

**Get a root shell for debugging**
```bash
# Docker
docker run --rm -it --user root agentden:latest

# Compose
docker compose run --rm --user root agentden
```

**Pass through git identity**
```bash
# Docker
docker run --rm -it \
  -v "$PWD:/workspace" \
  -e GIT_AUTHOR_NAME="Your Name" \
  -e GIT_AUTHOR_EMAIL="you@example.com" \
  -w /workspace \
  agentden:latest

# Compose — set the env vars in docker-compose.yml (they're stubbed there),
# or override per-invocation:
docker compose run --rm \
  -e GIT_AUTHOR_NAME="Your Name" \
  -e GIT_AUTHOR_EMAIL="you@example.com" \
  agentden
```

**Open a second shell into a running Compose container**
```bash
docker compose exec agentden bash
```

> **Note:** `herdr`'s agent skill only activates when the agent runs inside a herdr-managed pane (it checks `HERDR_ENV=1`). Outside herdr it's visible but inert — that's expected.

---

## Docker Compose

The repo ships a `docker-compose.yml` that mirrors the recommended `docker run`
flags: non-root `node` user, `/workspace` mount, TTY, and a persistent
`/home/node` volume.

| Compose command | What it does |
|-----------------|--------------|
| `docker compose build` | Build the image from the local `Dockerfile` |
| `docker compose run --rm agentden` | Interactive shell (ephemeral container) |
| `docker compose run --rm agentden <cmd>` | One-off command |
| `docker compose up -d agentden` | Start a long-lived container in the background |
| `docker compose exec agentden bash` | Shell into the running container |
| `docker compose down` | Stop and remove the container (keeps the volume) |
| `docker compose down -v` | Also remove the `agentden-home` volume (fresh start) |

If you don't want persistence, delete the `agentden-home` volume line from the
service and the top-level `volumes:` block in `docker-compose.yml`.

---

## Customization

- **Add tools** — extend the `Dockerfile`; keep additions near the relevant tool section.
- **Use a different user** — the image runs as the existing `node` user (UID/GID 1000). To use your own UID, replace the `USER node` block with a `useradd` block and build with `--build-arg USER_ID=$(id -u) --build-arg GROUP_ID=$(id -g)`.
- **Persist config** — the Compose file already mounts a named volume over `/home/node`; with plain Docker, add `-v agentden-home:/home/node`.
- **Prompt style** — drop a `starship.toml` into `~/.config/` inside the container (or mount it) to tweak colors, symbols, and modules.
- **Pin versions** — set build args in the `Dockerfile` if the installers expose them.

Build with custom args:

```bash
# Docker
docker build -t agentden:latest --build-arg SOME_VERSION=x.y.z .

# Compose (pass build args from the CLI)
docker compose build --build-arg SOME_VERSION=x.y.z
```

---

## Requirements

- Docker (Engine 20.10+ recommended)
- Docker Compose v2 (bundled with Docker Desktop; `docker compose` — note the space)
- A terminal that supports interactive sessions (`-it`)

---

## Troubleshooting

**`pi: command not found` / `herdr: command not found`**
The user-level bin directories must be on `PATH`. The image sets
`/home/node/.local/bin:/home/node/.pi/agent/bin` via both `ENV` and
`/etc/profile.d/agentden.sh`, so this should not happen — but if you mount
over `/home/node` and shadow the installed binaries, it will. Check with:

```bash
which pi herdr
echo $PATH
```

**A skill doesn't appear in pi**
Skills are loaded at pi startup. Restart pi. If it still doesn't appear:

```bash
find /home/node -name "SKILL.md" -path "*<skillname>*"
```

If the file is missing, reinstall with an explicit pi target:

```bash
npx skills add herdrdev/herdr --skill herdr -a pi
```

As a fallback, copy the skill straight into pi's skill directory:

```bash
mkdir -p /home/node/.pi/agent/skills/herdr
curl -fsSL https://raw.githubusercontent.com/herdrdev/herdr/master/skills/herdr/SKILL.md \
  -o /home/node/.pi/agent/skills/herdr/SKILL.md
```

**Prompt icons render as boxes**
Install a Nerd Font on the host terminal, or disable icons in `starship.toml`.

**Permission errors writing into `/workspace`**
On Linux, bind-mounted host files keep their host UID/GID, which may not
match `node` (1000). Either rebuild with matching UID/GID (see Customization)
or use `sudo` inside the container.

**`docker compose` command not found**
You're on the legacy Compose v1 (`docker-compose` with a hyphen). Install
Docker Compose v2 (bundled with Docker Desktop) or use `docker-compose` with
the hyphen — the commands above work with either, just adjust the binary name.

---

## Project layout

```
.
├── Dockerfile          # image definition
├── docker-compose.yml  # Compose wrapper (build + run presets)
├── .dockerignore
├── LICENSE
├── README.md
└── ...
```

---

## Contributing

Issues and PRs welcome. Please keep the image lean and the tool list intentional — `agentden` is meant to be a focused, shell-first environment, not a kitchen sink.

1. Fork and branch.
2. Make your change; verify with a clean `docker build` (or `docker compose build`) and `docker run` / `docker compose run`.
3. Open a PR describing what changed and why.

---

## License

MIT — see `LICENSE`.