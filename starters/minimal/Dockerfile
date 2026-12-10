# syntax=docker/dockerfile:1.7

# agentden — minimal starter
#
# Built from the filled-in prompt.md in this folder. The choices recorded there
# are:
#   A2  Pi, Herdr
#   A3  Python 3, native build toolchain (Node 24 is added because Pi needs it)
#   A4  micro, nano, yazi, git, lazygit, delta, ripgrep, fd, fzf, bat, eza,
#       jq, yq, tree, htop, ncdu and the usual CLI utilities
#   A5  no published ports, no API keys (agents use their own login flow)
#   A6  host.docker.internal, no restart policy, no resource limits
#   A7  Mode 1: local Git only, no remote access
#   A8  Matt Pocock's skills, the Herdr skill
#
# Ubuntu 24.04 LTS because Node native modules, Python wheels and .NET expect
# glibc, and its repositories carry every apt package below. Pinned by digest so
# a rebuild cannot silently pick up a new base image. To move to a newer digest:
#   docker pull ubuntu:24.04
#   docker image inspect --format '{{index .RepoDigests 0}}' ubuntu:24.04
FROM ubuntu:24.04@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391

# Build-time only. debconf must never prompt during the build; because it is an
# ARG and not an ENV, the running container does not inherit it.
ARG DEBIAN_FRONTEND=noninteractive

# Your UID and GID, so files the container writes into the bind-mounted project
# keep your ownership. docker compose passes them from .env (id -u, id -g).
ARG USER_UID=1000
ARG USER_GID=1000

# Pinned versions of everything not installed from apt. To upgrade a tool, bump
# the number here (and in .env, which is what docker compose passes in) and
# rebuild: no self-updater is left enabled inside the container.
ARG NODE_VERSION=24.24.0
ARG MISE_VERSION=2026.12.6
ARG LAZYGIT_VERSION=0.67.0
ARG YAZI_VERSION=26.9.1
ARG PI_VERSION=1.9.0
ARG HERDR_VERSION=0.9.5
ARG SKILLS_CLI_VERSION=1.10.1
ARG MATTPOCOCK_SKILLS_REF=de544d8daf3a6da0c6e55fee8b0c136bef0b1b8e

# Checksums of the two downloaded binaries, per architecture, taken from the
# digest GitHub publishes for each release asset. A swapped or truncated
# download fails the build instead of being installed. Refresh them together
# with the versions above.
ARG TARGETARCH
ARG MISE_SHA256_AMD64=073b574ef96a105ce36b0a7cfd714f5f2030b4da6639a5189e08cf95d32377a8
ARG MISE_SHA256_ARM64=b9feb492d97f0005cb26c6f3be4a7f217cd14937be6d3eae1214254e1cf2a8b6
ARG HERDR_SHA256_AMD64=14d9e8bc8b4a9e0118d77c32266f76d461f09b40342eb23752960bd89f59929d
ARG HERDR_SHA256_ARM64=17d7536f2da50859523680ef279dffcac8e4a235f4e46fe8da6c2ec44141897c

# LANG, LC_ALL: UTF-8. Without it TUIs (Herdr, yazi, micro) draw broken borders
#   and non-ASCII filenames get mangled.
# TZ: a real zone because tzdata is installed; overridable from .env.
# TERM, COLORTERM: sane defaults for a shell that arrives without them.
# EDITOR, VISUAL: micro won the editor box; nano stays installed as a fallback.
# GIT_TERMINAL_PROMPT: Git must fail instead of waiting for a password prompt
#   that an agent cannot answer.
# PI_SKIP_VERSION_CHECK: Pi must not look for a newer release on pi.dev; the
#   version is whatever this Dockerfile installed.
# PATH: mise shims first, so node, npm, pi, lazygit and yazi resolve in
#   non-interactive agent shells, which never read .bashrc.
# SKILLS_CLI_VERSION, MATTPOCOCK_SKILLS_REF: the same pins the build installed,
#   so the refresh at container start installs the same set instead of falling
#   back to a different default.
ENV LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    TZ=Etc/UTC \
    TERM=xterm-256color \
    COLORTERM=truecolor \
    EDITOR=micro \
    VISUAL=micro \
    GIT_TERMINAL_PROMPT=0 \
    PI_SKIP_VERSION_CHECK=1 \
    SKILLS_CLI_VERSION=${SKILLS_CLI_VERSION} \
    MATTPOCOCK_SKILLS_REF=${MATTPOCOCK_SKILLS_REF} \
    PATH=/home/dev/.local/share/mise/shims:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# --- system packages -------------------------------------------------------
# One package per line, grouped by purpose, so trimming the image is a one-line
# delete. Groups that came from an optional box in prompt.md carry that box in
# the comment.
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends \
    # --- always: downloading and verifying things ---
    # TLS certificates for every download below and for agents calling APIs
    ca-certificates \
    curl \
    wget \
    # verifies apt repository signatures
    gnupg \
    # --- always: a usable shell environment ---
    git \
    # pager for git, less(1) for everything else
    less \
    # identify an unknown file instead of guessing at its type
    file \
    # ps, free, uptime: what you and agents reach for when something hangs
    procps \
    # archives: skill installs, Node releases, release assets
    unzip \
    zip \
    xz-utils \
    # man pages and tab completion; agents read man pages too
    man-db \
    bash-completion \
    # UTF-8 locale data and the time zones TZ selects from
    locales \
    tzdata \
    # terminfo entries for foot, kitty, alacritty and wezterm, so those
    # terminals are not degraded to plain xterm inside the container
    ncurses-term \
    # process reaper as PID 1; agents spawn children that must be reaped
    tini \
    # --- [OPTIONAL: A3 native build toolchain] ---
    # compilers and headers for native npm modules and Python wheels
    build-essential \
    pkg-config \
    # TLS and zlib headers those modules link against
    libssl-dev \
    zlib1g-dev \
    # --- [OPTIONAL: A3 Python 3] ---
    python3 \
    # project packages must live in a venv (Ubuntu enforces PEP 668)
    python3-venv \
    python3-pip \
    # isolated CLI tools without touching the system Python
    pipx \
    # --- [OPTIONAL: A4 editors] ---
    # mouse support and familiar shortcuts; EDITOR and VISUAL point here
    micro \
    # the safe fallback when micro will not start
    nano \
    # --- [OPTIONAL: A4 Git] ---
    # syntax-highlighted diffs, wired in as the git pager below
    git-delta \
    # --- [OPTIONAL: A4 search, view, navigate] ---
    # fast recursive search; the tool agents use most
    ripgrep \
    # friendlier find; Ubuntu installs the binary as `fdfind`, symlinked below
    fd-find \
    # fuzzy finder behind history search and yazi's jumping
    fzf \
    # cat with syntax highlighting; Ubuntu installs it as `batcat`, linked below
    bat \
    # ls with icons, sizes and a tree view
    eza \
    # JSON on the command line, for API responses and logs
    jq \
    # YAML the same way (Ubuntu ships the jq-wrapper build of yq)
    yq \
    # quick directory overview
    tree \
    htop \
    # where the disk went, with a TUI
    ncdu \
    && rm -rf /var/lib/apt/lists/*

# Ubuntu renames two binaries that everyone types by their upstream name. The
# symlinks go into /usr/local/bin and are explained here because a reader will
# otherwise wonder what `fdfind` is. Neither package is trimmed without them.
RUN ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && ln -s /usr/bin/batcat /usr/local/bin/bat

# --- the dev user ----------------------------------------------------------
# Ubuntu's base image ships an `ubuntu` user on UID/GID 1000, which would
# collide with the dev user. Remove it, then create `dev` with your ids.
# The password is locked: there is no password login and no working sudo.
# The real `sudo` package is never installed; if something pulls it in, its
# setuid bit is removed so it cannot be used even by accident.
RUN set -eux; \
    userdel --remove ubuntu 2>/dev/null || true; \
    groupdel ubuntu 2>/dev/null || true; \
    # If a group on this GID survived the removal, rename it instead of failing.
    existing_group="$(getent group "${USER_GID}" || true)"; \
    existing_group="${existing_group%%:*}"; \
    if [ -n "${existing_group}" ]; then \
        groupmod --new-name dev "${existing_group}"; \
    else \
        groupadd --gid "${USER_GID}" dev; \
    fi; \
    useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash dev; \
    passwd --lock dev; \
    if [ -e /usr/bin/sudo ]; then chmod u-s /usr/bin/sudo; fi; \
    # The project folder; docker compose mounts your project over it.
    install -d -o dev -g dev /workspace; \
    # Mount points for the named volumes in compose.yaml. An empty volume
    # inherits ownership from the directory in the image, so each one has to
    # exist and belong to dev, or a fresh volume comes up root-owned and
    # nothing can write to it.
    install -d -o dev -g dev \
        /home/dev/.cache \
        /home/dev/.npm \
        /home/dev/.config \
        /home/dev/.config/herdr \
        /home/dev/.local \
        /home/dev/.local/state \
        /home/dev/.local/state/herdr \
        /home/dev/.pi \
        /home/dev/.pi/agent \
        /home/dev/.pi/agent/extensions \
        /home/dev/.agents

# --- mise, the tool installer ----------------------------------------------
# One installer for runtimes and standalone binaries, with exact version
# pinning, working entirely in user space: one pattern instead of five. It is
# installed system-wide here; the tools it installs belong to `dev` and live
# under ~/.local/share/mise.
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) mise_arch=x64; mise_sha="${MISE_SHA256_AMD64}" ;; \
      arm64) mise_arch=arm64; mise_sha="${MISE_SHA256_ARM64}" ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fsSLo /tmp/mise.tar.gz \
        "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/mise-v${MISE_VERSION}-linux-${mise_arch}.tar.gz"; \
    printf '%s  %s\n' "${mise_sha}" /tmp/mise.tar.gz >/tmp/mise.sha256; \
    sha256sum -c /tmp/mise.sha256; \
    tar -xzf /tmp/mise.tar.gz -C /tmp; \
    install -m 0755 /tmp/mise/bin/mise /usr/local/bin/mise; \
    rm -rf /tmp/mise /tmp/mise.tar.gz /tmp/mise.sha256; \
    mise --version

USER dev

# --- runtimes and tools through mise --------------------------------------
# HOME is passed explicitly: a build step as a non-root user must not depend on
# the builder having set it.
# Node 24 is not optional in practice: Pi is an npm package and needs at least
# 22.19. Python comes from apt, so no Python here.
# lazygit and yazi are not in Ubuntu's repositories, so mise installs their
# pinned release binaries.
RUN set -eux; \
    export HOME=/home/dev; \
    export MISE_YES=1; \
    mise use --global \
        "node@${NODE_VERSION}" \
        "lazygit@${LAZYGIT_VERSION}" \
        "yazi@${YAZI_VERSION}"; \
    mise reshim; \
    node --version

# --- coding agent: Pi ------------------------------------------------------
# Installed as dev, so nothing in the agent's directory needs root. Pi's
# self-update is not a package feature here: the version moves by editing the
# ARG above and rebuilding. `--ignore-scripts` matches Pi's own documented
# container install and the package has no install scripts.
# `npm --global` installs into the mise-managed Node, so the shim directory on
# PATH is enough; no separate global prefix is needed.
RUN --mount=type=cache,target=/tmp/npm-cache,mode=1777 \
    set -eux; \
    export HOME=/home/dev; \
    export npm_config_cache=/tmp/npm-cache; \
    npm install --global --ignore-scripts \
        "@earendil-works/pi-coding-agent@${PI_VERSION}"; \
    mise reshim; \
    pi --version

USER root

# --- Herdr, the pane multiplexer -------------------------------------------
# A single Rust binary from GitHub releases, checksum verified, installed by
# root because it is not something an agent should be able to replace. Herdr is
# what runs several agents side by side and keeps their sessions alive while you
# are detached. Its default prefix key is ctrl+b, which is why tmux is
# deliberately not installed.
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) herdr_arch=x86_64; herdr_sha="${HERDR_SHA256_AMD64}" ;; \
      arm64) herdr_arch=aarch64; herdr_sha="${HERDR_SHA256_ARM64}" ;; \
      *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fsSLo /tmp/herdr \
        "https://github.com/herdrdev/herdr/releases/download/v${HERDR_VERSION}/herdr-linux-${herdr_arch}"; \
    printf '%s  %s\n' "${herdr_sha}" /tmp/herdr >/tmp/herdr.sha256; \
    sha256sum -c /tmp/herdr.sha256; \
    install -m 0755 /tmp/herdr /usr/local/bin/herdr; \
    rm -f /tmp/herdr /tmp/herdr.sha256; \
    herdr --version

# --- git policy: local commits only (Mode 1) -------------------------------
# The container may read the project and commit, but not push, pull or fetch,
# and it holds no credentials of any kind. The two guards turn a blocked
# operation into an explanation instead of an authentication error an agent
# would try to solve:
#   core.sshCommand    a script that explains the rule and exits 1
#   credential.helper  a script that refuses to hand out a credential
# safe.directory: the bind-mounted project may be owned by another uid, which
# git otherwise rejects as dubious ownership.
# delta: the pager, so diffs are readable inside the container.
RUN git config --system --add safe.directory /workspace \
    && git config --system core.sshCommand /usr/local/bin/git-no-remote \
    && git config --system credential.helper /usr/local/bin/git-no-credentials \
    && git config --system core.pager delta \
    && git config --system interactive.diffFilter "delta --color-only" \
    && git config --system delta.navigate true

# --- guards, shims and start-up scripts -----------------------------------
# Real files copied in, not heredocs, so they can be read, reviewed and edited
# on their own: sudo/apt/apt-get/dpkg refusals, the two Git guards, the skills
# installer and the entrypoint.
# /usr/local/bin comes before /usr/bin on PATH, so these name-shadows win.
COPY --chmod=0755 rootfs/usr/local/bin/ /usr/local/bin/
COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh

USER dev

# --- agent skills and the Herdr integration -------------------------------
# Both are installed here so the image is complete on first start, and again
# from the entrypoint, because ~/.pi and ~/.local/state are volumes that hide
# whatever the image put there, and because the Herdr skill has to match the
# Herdr binary that is actually installed.
# install-skills never fails the build: without a network it warns and returns 0.
RUN set -eu; \
    export HOME=/home/dev; \
    herdr integration install pi; \
    /usr/local/bin/install-skills

# --- start-up --------------------------------------------------------------
WORKDIR /workspace
# tini is PID 1; do not also set init: true in compose.yaml. The entrypoint
# refreshes skills and the Herdr integration, then execs the command, which is
# a keep-alive: there is no app here, you enter with docker compose exec.
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
CMD ["sleep", "infinity"]
