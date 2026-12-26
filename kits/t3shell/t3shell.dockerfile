# syntax=docker/dockerfile:1
FROM dhi.io/sbx-templates:shell-docker

USER root

RUN <<'INSTALL'
set -eux
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
  fzf bat \
  libatomic1 libnspr4 xdg-utils \
  at-spi2-common libasound2-data libasound2t64 \
  libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 \
  libdbus-1-3 libdrm-amdgpu1 libdrm-common libdrm-intel1 libdrm2 \
  libgbm1 libglib2.0-0t64 libllvm19 libnss3 libpciaccess0 \
  libsensors-config libsensors5 libwayland-server0 libx11-6 \
  libx11-data libx11-xcb1 libxau6 libxcb-dri3-0 libxcb-present0 \
  libxcb-randr0 libxcb-sync1 libxcb-xfixes0 libxcb1 libxcomposite1 \
  libxdamage1 libxdmcp6 libxext6 libxfixes3 libxi6 libxkbcommon0 \
  libxrandr2 libxrender1 libxshmfence1 libz3-4 mesa-libgallium xkb-data \
  libfontconfig1 libfreetype6 libpng16-16t64 \
  fontconfig-config fontconfig fonts-liberation
rm -rf /var/lib/apt/lists/*
INSTALL

RUN cat >> /etc/sandbox-persistent.sh <<'EOF'

alias bat='batcat'
EOF

RUN ldconfig

RUN usermod -s /usr/bin/bash agent
USER 1000

ENV SHELL=/usr/bin/bash
ENV PAGER=less
ENV BROWSER=xdg-open
ENV T3CODE_BROWSER_DEPS=true
ENV DO_NOT_TRACK=1
ENV DISABLE_TELEMETRY=1
ENV GH_TELEMETRY=false

WORKDIR /home/agent/workspace
ENTRYPOINT ["bash"]
CMD ["-l"]
