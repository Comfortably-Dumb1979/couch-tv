# couch-tv bridge on Unraid, for an LG TV (docs/UNRAID.md).
# The repo is mounted at /app; the image only carries Python, the bridge's packages and LG's ares tools.
FROM node:22-bookworm-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends python3 python3-venv openssh-client ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --uid 99 --gid 100 --no-create-home --home-dir /tmp/home couchtv
RUN npm install -g @webos-tools/cli@3.2.6
COPY bridge/requirements.txt /tmp/requirements.txt
RUN python3 -m venv /venv && /venv/bin/pip install --no-cache-dir -r /tmp/requirements.txt
WORKDIR /app
USER 99:100
ENTRYPOINT ["sh", "/app/examples/unraid/start.sh"]
