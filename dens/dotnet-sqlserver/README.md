# agentden .NET and SQL Server den

A ready-made result of [`prompt.md`](https://github.com/skkdevcraft/agentden/blob/main/prompt.md): an agent sandbox for a .NET
project that needs a SQL Server database, with every file the prompt asks for.
Copy it, change Part A in `prompt.md` if you want something else, or edit the
files directly.

- **Agents:** Pi, with Herdr to run several at once.
- **Runtimes:** .NET 10 LTS (SDK 10.0.405, runtime and ASP.NET Core 10.0.16) plus
  `dotnet-ef` 10.0.16, Python 3 (system), Node 24 (for Pi).
- **Tools for you:** micro, nano, yazi, git, lazygit, delta, ripgrep, fd, fzf, bat,
  eza, jq, yq, tree, htop, ncdu, usql.
- **Dev service:** SQL Server 2025 (CU 11, Ubuntu 24.04), Developer edition, as the
  sidecar `mssql`; reachable at `mssql:1433`, no port published.
- **Git:** local commits only. No credentials, no push, no pull, no fetch.
- **Ports:** `127.0.0.1:8080`, `5000` and `5001`. API keys: none, agents log in
  themselves.

`prompt.md` in this folder is the filled form that produced everything here, so
the input and the output stay side by side. It is a plain Dockerfile and compose
file: read them, delete what you do not want, rebuild.

## Quick start

```bash
cp .env.example .env      # WORKSPACE_DIR, GIT_USER_NAME, GIT_USER_EMAIL, MSSQL_SA_PASSWORD
docker compose build
docker compose up -d      # starts mssql first, then dev once SQL Server answers
./shell.sh                # shell inside as dev
herdr                     # start Herdr, then Pi in a pane
```

`docker compose up -d` returns only after SQL Server is healthy, so the first
`dotnet ef database update` or connection an agent makes does not fail because
the engine is still starting. On a cold volume that takes 20-40 seconds.

Inside the container, `dotnet --version` prints `10.0.405`, `dotnet-ef --version`
prints `10.0.16`, and `usql --version` prints `0.21.6`. Pi is on `PATH`; log in
once with `/login`, and the credential is stored in `~/.pi` and survives rebuilds.

## .NET in this image

- **The SDK comes from mise**, which wraps Microsoft's own `dotnet-install`
  script, so the bits are Microsoft's and the version is pinned in `Dockerfile`
  and `.env`. It lands in `~/.local/share/mise/dotnet-root`, and the shims on
  `PATH` make
  `dotnet` work in agent shells that never read `.bashrc`. `DOTNET_ROOT` is set by
  mise for every command it runs; it is deliberately not baked into the image
  environment.
- **`libicu-dev` is installed** because .NET needs ICU: without it every app that
  formats a date or compares strings case-insensitively throws at startup.
- **Telemetry and the first-run banner are off** (`DOTNET_CLI_TELEMETRY_OPTOUT`,
  `DOTNET_NOLOGO`).
- **`dotnet-ef` is a global tool installed through mise**, so it is not written into
  a project's `.config/dotnet-tools.json` and does not appear in a diff. If a
  project does carry a tool manifest, `dotnet tool restore` works as usual; it
  installs into `~/.dotnet/tools`, which is not a volume.
- **NuGet packages are cached in the `nuget` volume** (`~/.nuget/packages`), so a
  rebuild and a `docker compose down` do not throw away every restored package.
- **Pin EF Core packages to 10.0.x.** `dotnet add package Microsoft.EntityFrameworkCore.SqlServer`
  asks NuGet for the newest release, which is 11.0.1 and targets `net11.0`; the
  restore then fails with `NU1202 ... not compatible with net10.0`. Add the
  version explicitly, and keep it in the same band as the runtime:

  ```bash
  dotnet add package Microsoft.EntityFrameworkCore.SqlServer --version 10.0.16
  dotnet add package Microsoft.EntityFrameworkCore.Design --version 10.0.16
  ```
- **Pinning the SDK in `global.json`:** the image has one SDK, 10.0.405. If a
  project pins a different patch level with `rollForward: disable`, .NET refuses
  to build. Either loosen the pin or bump `DOTNET_VERSION` and rebuild.
- **HTTPS dev certificates are not needed** inside the container: the app listens
  on plain HTTP on a published port, and the SQL Server sidecar uses a
  self-signed certificate that clients are told to trust (`TrustServerCertificate`
  / `-C`), not one from `dotnet dev-certs`.

### Running the app

The app must listen on `0.0.0.0`, not `localhost`, or the published port reaches
nothing:

```bash
dotnet run --urls http://0.0.0.0:8080     # then open http://127.0.0.1:8080
dotnet watch --urls http://0.0.0.0:8080
```

`dotnet run` with no arguments uses the project's `launchSettings.json`. The
compose file publishes 8080, 5000 and 5001 for that reason; if a project picks
some other port, add it under `ports:` in `compose.yaml`, still bound to
`127.0.0.1`.

## SQL Server beside the container

`mssql` is a separate Compose service: SQL Server 2025 (CU 11) on Ubuntu 24.04,
pinned by digest, Developer edition, with its data in the `mssql-data` volume.
Nothing SQL Server-related is installed in `dev`, and there is no Docker daemon
inside `dev`; agents reach the database over the compose network by service name.

Connection string from inside `dev` (Microsoft.Data.SqlClient encrypts by default
and the image's certificate is self-signed, so trust it):

```
Server=mssql,1433;Database=appdb;User Id=sa;Password=<MSSQL_SA_PASSWORD>;TrustServerCertificate=True
```

Keep the password out of committed files: user secrets, or an environment
variable that ASP.NET Core maps to the same key.

```bash
# inside dev, in the project folder, keeps it in ~/.microsoft/usersecrets
# (not a volume, so it is regenerated when the container is rebuilt)
dotnet user-secrets init
dotnet user-secrets set "ConnectionStrings:Default" \
  "Server=mssql,1433;Database=appdb;User Id=sa;Password=<password>;TrustServerCertificate=True"
```

Query it with `usql`, the client installed in the image:

```bash
usql "sqlserver://sa:${MSSQL_SA_PASSWORD}@mssql:1433?database=master" -c "SELECT @@VERSION"
usql "sqlserver://sa:${MSSQL_SA_PASSWORD}@mssql:1433?database=appdb"      # interactive
```

That `${MSSQL_SA_PASSWORD}` is your shell: paste the value from `.env`, and
percent-encode characters that are special in a URL (`@`, `:`, `/`, `?`).

`MSSQL_SA_PASSWORD` reaches the `mssql` container only, not `dev`: paste the
password from `.env`, or use the Microsoft tool inside the SQL Server container,
which reads it from its own environment:

```bash
docker compose exec mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -Q "SELECT @@VERSION"
```

Create the database the app expects, once:

```bash
docker compose exec mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C \
  -Q "IF DB_ID('appdb') IS NULL CREATE DATABASE appdb;"
```

Or let EF Core do it: `dotnet ef database update` creates the database named in
the connection string.

Notes:

- **The `sa` password must be strong.** At least 8 characters from at least three
  of: upper case, lower case, digits, symbols. SQL Server refuses to start with a
  weaker one, and the container log says so.
- **Memory:** SQL Server wants at least 2 GB. A Docker Desktop VM with 4 GB or more
  is advisable.
- **Apple Silicon and arm64 Linux hosts:** Microsoft publishes this image for
  x86-64 only and does not support emulation. `platform: linux/amd64` is what makes
  the pull succeed; whether the engine then starts depends on the emulation. Under
  QEMU user emulation (podman, buildah, arm64 Linux) SQL Server 2025 CU 11 exits
  with a segmentation fault in `launch_sqlservr.sh`, so on an arm64 host the
  reliable options are Docker Desktop with Rosetta emulation (works for some, still
  unsupported by Microsoft), a SQL Server reachable through `host.docker.internal`,
  or a PostgreSQL sidecar instead.
- **Reaching it from the host** (SSMS, Azure Data Studio, the VS Code MSSQL
  extension) needs a published port. Uncomment the `127.0.0.1:1433:1433` line in
  `compose.yaml`. Inside `dev`, always use `mssql`, never `localhost`.
- **Data:** in the `mssql-data` volume. `docker compose down` keeps it,
  `docker compose down -v` deletes it.

## Daily use

- **Enter:** `./shell.sh`, then `herdr`. Start each agent in its own pane.
- **Detach from Herdr:** `ctrl+b`, then `q`. Agents keep running; run `./shell.sh`
  and `herdr` again to re-attach.
- **Root shell, maintenance only:** `./admin-shell.sh`.
- **Stop:** `docker compose down`. Volumes survive.
- **Reset everything:** `docker compose down -v`. That deletes agent logins, Herdr
  sessions, package caches and the SQL Server data.
- **What an agent asked for:** `docker compose exec dev cat ~/.local/state/sudo-requests.log`.

## There is no sudo, on purpose

`dev` has no `sudo` and the real `sudo` package is not installed. `sudo`, `apt`,
`apt-get` and `dpkg` are shims in `/usr/local/bin` that print an explanation, log
the attempt to `~/.local/state/sudo-requests.log`, and exit 1. They never prompt,
because agent tool calls have no terminal. Their advice is written for this image:
a .NET tool is `dotnet tool install`, a system package is a Dockerfile change.

## Git

Mode 1: local only. Agents can read `/workspace` and commit; your commits appear
in the host repository immediately. There are no credentials anywhere, and two
guards make an accidental `push` explain itself instead of failing with an
authentication error:

- `core.sshCommand` points at `git-no-remote`
- `credential.helper` points at `git-no-credentials`

Commits are unsigned. Re-sign on the host if your repository requires it.

`/workspace` is a bind mount of `WORKSPACE_DIR` from `.env`, including `.git`.

## Skills

`~/.agents/skills` holds the skills installed at build time and refreshed at
every start by `rootfs/usr/local/bin/install-skills`:

- **Matt Pocock's skills** from `mattpocock/skills`, pinned by commit. After the
  first start, run `/setup-matt-pocock-skills` once inside the agent, in each
  repository where you want them.
- **The Herdr skill**, generated by `herdr --skill` from the installed binary.

They are merged by the `skills` CLI, whose version and pinned commit are build
args. Change either in `.env` and rebuild to update. Skills are instructions your
agents follow, so treat them like code you run: skim what was installed.

## Changing the setup

- **Add a tool or runtime:** edit the Dockerfile group tagged `[OPTIONAL: ...]`
  and run `docker compose build`. The native build toolchain (`build-essential`,
  `pkg-config`, `libssl-dev`, `zlib1g-dev`) is not installed: the .NET SDK ships
  its own compilers and the project has no native modules. Add it back if you take
  on native npm modules or Python C extensions.
- **Add a dev service** (PostgreSQL, Redis, Mailpit): tick it in A6.1 and run the
  prompt again, or copy the `mssql` service and volume blocks in `compose.yaml`.
- **Bump a version:** change the matching ARG default in the Dockerfile *and* the
  value in `.env` and `compose.yaml`, then rebuild. `dotnet` and `dotnet-ef` must
  move together within the same 10.0.x band. Checksums for mise, Herdr and usql
  are separate ARGs.
- **Bump SQL Server:** change the image digest in `compose.yaml`, following the
  two commands in the comment above it, then `docker compose pull mssql`.
- **Publish a port:** add it under `ports:` in `compose.yaml`, bound to
  `127.0.0.1`, and make the app listen on `0.0.0.0` rather than `localhost`.

## Host notes

- **macOS:** Docker Desktop or OrbStack. On Apple Silicon, SQL Server needs
  emulation; give the VM at least 4 GB, and see the note above if the engine does
  not start.
- **Windows:** Docker Desktop with the WSL2 backend. Keep the solution inside the
  WSL filesystem, because bind mounts from the Windows drive are slow (and MSBuild
  over a Windows bind mount is slower still), and run `shell.sh` from a WSL shell.
- **Linux:** native Docker. Set `USER_UID` and `USER_GID` in `.env` to `id -u`
  and `id -g`.

Run the container from a normal terminal. There is no terminal emulator inside:
mouse works if the host terminal supports mouse reporting, and to select text
natively hold `Shift` (or `Option` in some macOS terminals). Herdr has its own
copy mode.

## Files

| File | Purpose |
|---|---|
| `prompt.md` | The filled-in form that produced this folder. |
| `Dockerfile` | The image: base, packages, user, mise, .NET, usql, Pi, Herdr, guards. |
| `compose.yaml` | The `dev` service, the `mssql` sidecar, volumes, hardening. |
| `.env.example` | Every variable, with a comment. Copy to `.env`. |
| `entrypoint.sh` | Refreshes skills and the Herdr integration, then execs. |
| `shell.sh` | `docker compose exec -u dev`, with the TERM fallback. |
| `admin-shell.sh` | `docker compose exec -u root`. |
| `rootfs/usr/local/bin/` | sudo/apt/apt-get/dpkg refusals, the two Git guards, `install-skills`. |

## What was verified, and what was not

Checked against the projects' own documentation, registries and release metadata
on 2026-12-10:

- **.NET 10 is the current LTS** (released 2025-11-11, supported to 2028-11-14).
  SDK **10.0.405** carries .NET Runtime and ASP.NET Core **10.0.16**, the patches
  released on 2026-12-08. .NET 11 is STS, not LTS.
- **`mise install dotnet@10.0.405`** was run and `dotnet --version` printed
  `10.0.405`; **`mise use dotnet:dotnet-ef@10.0.16`** was run and `dotnet-ef
  --version` printed `10.0.16`. Both worked with `DOTNET_ROOT` unset, which is how
  the container starts — this is why the Dockerfile does not set it.
- **mise's .NET installer** wraps Microsoft's `dotnet-install` script and defaults
  to `~/.local/share/mise/dotnet-root`; `libicu-dev` is what it needs from apt.
- **usql 0.21.6**: the static tarball was downloaded and its published sha256
  matched; the binary runs, and the `sqlserver` scheme is present (it failed with
  `connection refused` against a closed port, not `unknown driver`). The tarball's
  binary is named `usql_static`, which is why the Dockerfile renames it. The
  **dynamic** build is the one a plain `mise install usql` would pick, and it links
  `unixodbc`, which this image does not have — hence the pinned static asset.
- **SQL Server 2025 CU 11 for Ubuntu 24.04** is `mcr.microsoft.com/mssql/server:2025-CU11-ubuntu-24.04`,
  digest `sha256:05644dad…dca9d9`, amd64 only, running as the `mssql` user, with
  `MSSQL_PID=Developer` as its own default. `sqlcmd` is at
  `/opt/mssql-tools18/bin/sqlcmd`; the older `/opt/mssql-tools/bin` path is gone.
  `MSSQL_SA_PASSWORD` needs 8+ characters from 3 of 4 categories.
- **Pi** is published as `@earendil-works/pi-coding-agent` (the name in
  `prompt.md` is the old one) and requires Node >= 22.19.
- **Herdr 0.9.5**, **mise 2026.12.6** and their release checksums, plus the
  `ubuntu:24.04` digest, are the same pins the `minimal` den uses.
- **`skills` CLI** flags (`add <owner/repo>@<commit> --skill '*' -g -a pi --copy -y`).
- **The image builds end to end**, run with rootless podman 5.x on arm64 as
  `podman build --build-arg USER_UID=$(id -u) --build-arg USER_GID=$(id -g) .`.
  Inside the built image: `dotnet --version` prints `10.0.405`, `dotnet-ef
  --version` `10.0.16`, `usql --version` `usql 0.21.6`, Node is `v24.24.0`, Pi
  `1.9.0`, Herdr `0.9.5`, micro `2.0.13`. `dotnet new webapi` plus EF Core 10.0.16
  restore and build cleanly, `dotnet run --urls http://0.0.0.0:8080` answers `200`,
  the entrypoint comes up as PID 1 under tini as `dev`, the `sudo` shim exits 1
  and logs, and the skills landed in `~/.agents/skills` with a stamp.
- **The npm step has no `--mount=type=cache`**, unlike `minimal`: a cache mount is
  created root-owned when the build runs rootless, even with `mode=1777`, so npm
  could not write to it. The cache is a temporary directory removed in the same
  layer instead.

Not verified, worth a look:

- **SQL Server itself has not been started next to `dev`.** Pulling the image and
  running the healthcheck needs an x86-64 host; under QEMU on the machine this was
  written on, the engine segfaults before accepting connections (see the Apple
  Silicon note). The healthcheck's flags (`-C`, `-b`, `-l 2`, `-o /dev/null`)
  follow Microsoft's own readiness examples, but `start_period: 20s` is a guess at
  a cold start on a busy machine; raise it if the first `up -d` gives up early.
- **`apt` package names** were checked against the Ubuntu 24.04 index. Versions
  are not pinned to exact builds, so hadolint reports DL3008; that is deliberate.
  It also reports DL3066, an info-level note about the named `dev` user, which is
  deliberate too. Nothing else, and `shellcheck` is clean on every script here.
- **`docker compose` itself was not run**: the compose file was validated with
  `yamllint` and the image with podman, not with Docker Compose.
