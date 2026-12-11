# agentden

**An isolated, shell-first dev environment in a Docker image — preloaded with harness, herdr, skills, git, and more.**

> Your agent gets a den: room to work without distractions.

`agentden` builds a disposable, sandboxed development container. `docker run` in, drop into a shell, and use `herdr` in the terminal without touching your host machine. Everything you need is already installed.

## How it works

Use prompt (`prompt.md`) that you fill in for your project and give to an LLM. The LLM writes a Dockerfile, a Compose file and the supporting files for exactly the agents, runtimes, skills and tools you chose, and nothing else.

The result is a container where you can start [Herdr](https://herdr.dev) (a terminal multiplexer for coding agents), run one or several coding agents (Pi, Claude Code, Codex, Gemini CLI and others) side by side, and review or edit files yourself with mouse-friendly tools. The agents work inside the container. Your host stays out of reach.

## Why a prompt and not an image

Different projects need different things: .NET for one, Node.js for another, one agent or three. A single image that has everything is big and gives agents more to touch than they need. A prompt lets you generate a small, specific image per project, and the generated files are plain, commented Dockerfile and Compose files that you can read and edit.

## What is in this folder

| File | Purpose |
|---|---|
| [`prompt.md`](https://github.com/skkdevcraft/agentden/blob/main/prompt.md) | The prompt. A form (Part A), rules for the LLM (Part B) and the list of files to produce (Part C). |
| `README.md` | This file. |
| [`dens/`](https://github.com/skkdevcraft/agentden/tree/main/dens) | Ready-made dens: results of the prompt, one folder per set of choices. [`dens/minimal`](https://github.com/skkdevcraft/agentden/tree/main/dens/minimal) is every default, built out in full; [`dens/dotnet-sqlserver`](https://github.com/skkdevcraft/agentden/tree/main/dens/dotnet-sqlserver) is a .NET 10 LTS project with a SQL Server sidecar. |

## What the prompt does

`prompt.md` has three parts:

- **Part A: Your choices.** A form made of checkboxes and blanks. You tick which agents, runtimes, tools, ports, keys, dev services, skills and Git access mode you want. This is the only part you normally edit.
- **Part B: Rules for the implementer.** The design decisions, written as instructions to the LLM. They cover the base image, package management, how agents are installed, the user and `sudo` behaviour, Git policy, volumes and dev services, terminal behaviour and how the files must be commented.
- **Part C: Files to produce.** The list of files the LLM must create, with what each must contain.

When you give the prompt to an LLM, it reads your form, asks about anything important you left blank, and produces the files.

If you would rather start from a worked example than from the form, copy a folder from [`dens/`](https://github.com/skkdevcraft/agentden/tree/main/dens): the filled-in prompt sits next to the files it produced.

## Quick start

1. **Copy `prompt.md`** for your project (for example next to the project, or into a scratch folder). Keep the original unchanged as your template.
2. **Fill in Part A.** Tick the boxes (`[x]`) and fill in the blanks (`___`). Boxes that are already ticked are suggested defaults. At minimum you need:
   - the project name and the path of the project folder on your host (A1),
   - the Git name and email agents should use for commits (A1),
   - the agents you want (A2),
   - the runtimes your project needs (A3).
3. **Give the whole file to an LLM** that can write files, or that can print them for you to save. Paste the contents, or attach the file, with a short message such as: `Follow the instructions in this document.` The prompt already tells the LLM how to behave, so no extra instructions are needed.
4. **Answer its questions.** If something important is blank or contradictory, it should ask before writing. It should also tell you what it verified in the official documentation (package names, install commands, config paths) and what it could not verify.
5. **Review the generated files.** The Dockerfile and Compose file are commented so that every non-trivial package and setting explains why it is there. Remove what you do not want.
6. **Start the container:**
   ```
   cp .env.example .env     # then edit .env: paths, Git identity, keys
   docker compose build
   docker compose up -d
   ./shell.sh               # opens a shell inside as the dev user
   herdr                    # inside the container: start Herdr, then your agents
   ```

## What you get

The LLM produces this layout (the exact contents depend on your choices):

```
agentden/
  Dockerfile
  .dockerignore
  compose.yaml
  .env.example
  .gitignore
  README.md
  entrypoint.sh
  shell.sh
  admin-shell.sh
  rootfs/usr/local/bin/    sudo shim, apt and dpkg wrappers, Git guard scripts, install-skills
```

The container has:

- Ubuntu 24.04 as the base, with only the runtimes you ticked.
- Your chosen agents, each at a pinned version with its self-updater turned off, and Herdr to run them side by side.
- Tools for you: `micro`, `yazi`, `lazygit`, `ripgrep`, `fzf` and the others you ticked. (`ranger` and `mc` are available as alternative file explorers in A4.)
- Agent skills, installed for every ticked agent that supports them: Matt Pocock's skills and the Herdr skill by default, plus any you add.
- A non-root `dev` user whose UID and GID match yours, so files in your project keep your ownership.
- Named volumes, so each agent's login and settings, Herdr's sessions and the package caches survive rebuilds.
- Optional dev services (A6.1): PostgreSQL, SQL Server, Redis and Mailpit run as separate Compose services beside `dev`, not in the image, and agents reach them by service name.
- Extras from A6: access to services on the host through `host.docker.internal`, a restart policy, memory and CPU limits, and a volume so an agent can install runtime versions in user space.

## Daily use

- **Start and enter:** `docker compose up -d` (this also starts any dev services), then `./shell.sh`, then `herdr`. Start each agent in its own pane.
- **Detach:** press `ctrl+b`, then `q`. The agents keep running. Run `./shell.sh` and `herdr` again to re-attach.
- **Root access for maintenance:** `./admin-shell.sh`. This only works from the host, through Docker.
- **Stop:** `docker compose down`. Volumes survive. `docker compose down -v` deletes them, including agent logins, Herdr sessions and dev-service data.

## Dev services beside the container (A6.1)

If you tick PostgreSQL, SQL Server, Redis or Mailpit in A6.1, the LLM adds one Compose service for each next to `dev`, in the same project and on the same network. Each uses the project's official image, pinned, with its data in its own named volume and its credentials passed from `.env` by name.

Nothing is installed in the `dev` image for them, and no Docker daemon runs inside the container. Agents reach each service by its Compose service name instead of `localhost`, for example `db:5432`, `mssql:1433`, `redis:6379` and `mailpit:1025`. Mailpit's web UI is published to `127.0.0.1`, like any port ticked in A5.

- **Ports:** sidecars need no entry in A5. Only a web UI you want to open from the host gets a published `127.0.0.1` port.
- **Data:** lives in the sidecar's own volume and is never mounted into `dev`. `docker compose down` keeps it; `docker compose down -v` deletes it.
- **Credentials:** names come from `.env` and never from the image. Change the placeholder passwords before the first start.

## How `sudo` works in the container

The `dev` user has no `sudo`. If an agent tries to use it, it gets a message explaining that this is a development image, that it must not try to work around the restriction, and that it should tell you what it wanted to run, why, and whether a user-space alternative exists. The attempt is also logged:

```
docker compose exec dev cat ~/.local/state/sudo-requests.log
```

Review that log from time to time. When a request is reasonable, add the package to the Dockerfile and rebuild. That keeps the image defined in one place and stops it drifting.

## Skills

Skills are folders of instructions (each with a `SKILL.md`) that agents load when they are relevant. In A8 you choose which sets to install:

- **Matt Pocock's skills** (`mattpocock/skills`), ticked by default. Engineering workflow skills such as `grill-me`, `to-prd`, `to-issues`, `triage`, `tdd` and `diagnose`. After the first start, run `/setup-matt-pocock-skills` once inside the agent, in each repository where you want to use them.
- **The Herdr skill**, ticked by default. It teaches an agent running inside Herdr how to inspect and drive the other panes and wait for other agents. It is generated from the installed Herdr binary (`herdr --skill`), so it always matches the Herdr version in the image.
- **Other skills**, if you add a GitHub `owner/repo` in A8.

They are installed with the `skills` CLI into each ticked agent's own skills folder. Because each agent's folder lives on a volume, the container checks at every start and reinstalls the skills if the pinned versions changed. If that check fails (for example, no network), it prints a warning and starts anyway.

Skills are instructions your agents will follow, so treat them like code you run. They are pinned to a version where the tooling allows it. Skim what was installed, especially skills from sources other than the two defaults.

## Git access

You choose one of three modes in A7. In every mode agents can read the repository and make commits.

| Mode | What agents can do | Credentials in the container |
|---|---|---|
| 1. Local only (default) | Commit. Cannot push, pull or fetch. You do that from the host. | None |
| 2. GitHub CLI | Push, pull and fetch over HTTPS | A fine-grained token, or a `gh` login kept in a volume |
| 3. SSH key | Push, pull and fetch over SSH | A dedicated key file, a generated key, or a forwarded SSH agent |

For modes 2 and 3 you can also tick **read-only access**. That is enforced by the credential itself (a deploy key without write access, or a read-only token), not by a script. Prefer a credential limited to one repository, and turn on branch protection on the server.

## What the isolation does and does not protect

**It protects:**

- Your host. Agents run inside the container as a non-root user, with no `sudo`, no Docker socket, no extra capabilities and `no-new-privileges`.
- Your other files. Only the project folder is mounted.
- Your Git remote, in the default mode. There are no credentials to use.
- The image. Agents cannot install system packages, and they are told to ask you instead.

**It does not protect:**

- The project folder itself. Agents can edit and delete anything in it. Commit often so you can undo.
- The network. The container has normal outbound internet access, which agents need for their LLM API. A prompt-injected agent could send data it can see to the internet. Anything inside the container is visible to the agent, including the API keys you pass in. Use keys with spending limits, and do not mount secrets that agents do not need.
- Anything a credential allows, in Git modes 2 and 3.

## Changing the setup later

- **Add or remove a tool or runtime:** edit the Dockerfile (the groups are tagged `[OPTIONAL: ...]`) and run `docker compose build`.
- **Add or remove a dev service:** tick it in A6.1 and run the prompt again, or copy the service and volume blocks from a generated `compose.yaml` into this one.
- **Start a new project:** copy the template `prompt.md` again, fill in a new Part A, and generate a new set of files. Use a different `COMPOSE_PROJECT_NAME`, so containers and volumes stay separate.
- **Change your choices:** update Part A, run the prompt again, and compare the new files with the old ones.

## Things to check yourself

- **Package names and install commands** for the agents are written from memory in the prompt. The LLM is told to verify them in the official documentation. Skim its report.
- **Paths of config and login folders** for each agent and for Herdr must be verified the same way. If a login does not survive a rebuild, the volume probably points at the wrong folder.
- **Skills installation**: the exact flags of the `skills` CLI, which agents it supports (Pi, for example, may need its skill folders copied by hand), and whether pinning to a commit is supported are verified by the LLM too.
- **Dev services:** image versions, healthchecks and credentials are picked by the LLM from each project's documentation. Check the pinned image, that the healthcheck reflects a working service, and that every password in `.env` has been changed.
- **Browser-based logins** may need a callback port. If a login fails, use an API key, or follow the agent's own instructions for headless login.

## Host notes

- **macOS:** Docker Desktop or OrbStack.
- **Windows:** Docker Desktop with the WSL2 backend. Keep the project inside the WSL filesystem, because bind mounts from the Windows drive are slow. Run `shell.sh` from a WSL shell.
- **Linux:** native Docker. Set `USER_UID` and `USER_GID` in `.env` to your own values (`id -u` and `id -g`).

Run the container from your normal terminal (Ghostty, foot, iTerm2, Windows Terminal and so on). No terminal emulator is installed in the container. `shell.sh` falls back to `TERM=xterm-256color` if the container does not know your terminal's name. Mouse support depends on your terminal. To select text natively, hold `Shift` (or `Option` in some macOS terminals). Herdr also has its own copy mode.

## Troubleshooting

- **`Permission denied` in the project folder or on a volume:** check `USER_UID` and `USER_GID` in `.env`. For volumes, the Dockerfile must create each mount point as the `dev` user. Volumes created by an earlier broken build stay root-owned, so remove them with `docker compose down -v` and start again.
- **Mouse or colours do not work:** check that your host terminal supports mouse reporting and truecolor, and that `TERM` and `COLORTERM` are passed through by `shell.sh`.
- **A dev server is not reachable from the host:** the app must listen on `0.0.0.0`, not `localhost`, and its port must be ticked in A5 so that it is published.
- **An agent cannot reach a dev service:** use the Compose service name and the container port (`db:5432`), not `localhost` and not a host-published port. Check `docker compose ps` for the service's health.
- **Agent keeps asking for `sudo`:** read the log (see above), add the package to the Dockerfile and rebuild.
