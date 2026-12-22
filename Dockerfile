# --- frontend deps ---
FROM node:26-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci

# --- frontend build ---
FROM node:26-alpine AS build
ARG APP_VERSION=unknown
ARG GIT_SHA=unknown
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
ENV VITE_APP_VERSION=${APP_VERSION}
ENV VITE_GIT_SHA=${GIT_SHA}
RUN npm run build

# --- runtime: wshno/static-server (stdlib-only Go server on distroless, nonroot, no shell) ---
# static-server.json is the SPA fallback, the security headers and the /assets/ cache rule. Tag and
# digest pinned, so Dependabot (docker, weekly) opens a PR for each static-server release, which is
# also how distroless rebuilds with Debian security fixes arrive.
FROM ghcr.io/wshno/static-server/server:0.3.2@sha256:f87b290daa1c2e0af2c91a631da24608252d302a0be8bc5b40dc854958c7d54a AS runtime
COPY static-server.json /etc/static-server/config.json
COPY --from=build /app/dist /public
