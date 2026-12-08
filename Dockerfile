# syntax=docker/dockerfile:1
#
# agentden — isolated, shell-first dev environment
# Preloaded with pi, herdr, skills, ranger, git, and more.
#
# Build:  docker build -t agentden:latest .
# Run:    docker run --rm -it -v "$PWD:/workspace" -w /workspace agentden:latest
#

FROM node:26-bookworm-slim

# Fail the build if any command in a pipe fails (e.g. a broken curl | sh).
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# ---- base packages (need root, so must come before USER switch) -------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        wget \
        git \
        openssh-client \
        gnupg \
        jq \
        less \
        micro \
        ripgrep \
        fd-find \
        unzip \
        tar \
        xz-utils \
        bash-completion \
        procps \
        python3 \
        python3-pip \
        ranger \
        sudo \
    && rm -rf /var/lib/apt/lists/*

# `fd` ships as `fdfind` on Debian; expose the expected name.
RUN ln -sf "$(command -v fdfind)" /usr/local/bin/fd

# Sanity check: pi needs Node >= 22.19, which the base image provides.
RUN node --version && npm --version

# Let the pre-existing `node` user use sudo if needed.
RUN echo "node ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/node \
    && chmod 0440 /etc/sudoers.d/node

# ---- shell quality of life (system-wide, must run as root) ------------------
RUN cat >/etc/profile.d/agentden.sh <<'EOF'
export PATH="$HOME/.local/bin:$HOME/.pi/agent/bin:$PATH"
export EDITOR="${EDITOR:-micro}"
export PAGER="${PAGER:-less}"
[ -f /etc/bash_completion ] && . /etc/bash_completion
EOF

# ---- switch to the existing non-root user ----------------------------------
USER node
WORKDIR /home/node
ENV PATH="/home/node/.local/bin:/home/node/.pi/agent/bin:${PATH}"

# ---- pi ---------------------------------------------------------------------
RUN curl -fsSL https://pi.dev/install.sh | sh \
    && find "$HOME/.pi" -name pi -type f -executable | grep -q . \
    || (echo "pi binary not found under ~/.pi — installer layout changed?" && exit 1)

# ---- herdr ------------------------------------------------------------------
RUN curl -fsSL https://herdr.dev/install.sh | sh

# ---- skills (Matt Pocock's skills for pi) -----------------------------------
RUN npx skills@latest add mattpocock/skills -a pi -y

# ---- herdr skill ------------------------------------------------------------
RUN npx skills@latest add herdrdev/herdr --skill herdr -a pi -y

# ---- Starship prompt --------------------------------------------------------
RUN curl -sS https://starship.rs/install.sh | sh -s -- -y

# ---- per-user shell config (runs as `node`) ---------------------------------
RUN echo '[ -f /etc/bash_completion ] && . /etc/bash_completion' >> ~/.bashrc \
    && echo 'eval "$(starship init bash)"' >> ~/.bashrc

# ---- workspace --------------------------------------------------------------
WORKDIR /workspace

# Drop into an interactive shell by default; pass `-it` when running.
CMD ["/bin/bash"]