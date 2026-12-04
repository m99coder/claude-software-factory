# syntax=docker/dockerfile:1
ARG BASE=docker.io/sbx/claude:latest
ARG NODE_VERSION=24

FROM node:${NODE_VERSION}-trixie-slim AS node

FROM ${BASE}
ARG PNPM_VERSION=10.33.0

USER root
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
	&& ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
	&& npm install --global --no-fund --no-audit "pnpm@${PNPM_VERSION}" \
	&& npm cache clean --force \
	&& node --version && pnpm --version
USER agent
# Keeps pnpm's store out of the work tree, which sits on another filesystem than the home.
ENV npm_config_store_dir=/home/agent/.local/share/pnpm/store
