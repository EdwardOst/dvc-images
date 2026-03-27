# syntax=docker/dockerfile:1
ARG base_image=mcr.microsoft.com/devcontainers/base
ARG base_tag=ubuntu
ARG user=claude
ARG umask=037

FROM ${base_image}:${base_tag} AS dev_base

  ARG user
  ARG umask

  ENV ENV=/etc/.shinit

  WORKDIR /root

  RUN --mount=type=secret,id=CLAUDE_PASSWORD,env=CLAUDE_PASSWORD \
  # create shinit common to both bash and dash non-login shells
    echo "umask ${umask}" > /etc/.shinit \
    && echo "source /etc/.shinit" >> /etc/bash.bashrc \
    \
  # add umask command to profile.d for login shells
    && echo "umask ${umask}" > /etc/profile.d/umask.sh \
  # add to login.defs for user home creation and PAM
    && sed "/^UMASK[[:space:]][[:space:]]*[0-9][0-9]*/s/[0-9][0-9]*/${umask}/" -i /etc/login.defs \
    \
  # add user to sudo group with no password required
    && useradd -m ${user} \
    && echo "${user}:${CLAUDE_PASSWORD}" | chpasswd \
    && usermod -a -G sudo ${user} \
    && echo "${user}   ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/${user}

  ONBUILD USER ${user}
  ONBUILD WORKDIR /home/${user}


FROM dev_base AS dev_claude

  ARG user

  USER ${user}
  WORKDIR /home/${user}

  # This script automatically detects your architecture and installs the binary
  RUN curl -fsSL https://claude.ai/install.sh | bash

  # By default, the installer places the binary in /home/vscode/.local/bin 
  # or /root/.local/bin depending on the user.
  ENV PATH="/home/${user}/.local/bin:${PATH}"

  CMD ["claude"]
