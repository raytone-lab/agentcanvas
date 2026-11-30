# AgentCanvas is a static frontend. The development Pi and provider proxies
# are intentionally not included in the runtime image.
ARG NODE_VERSION=22-bookworm-slim
ARG NGINX_VERSION=1.27-alpine

FROM node:${NODE_VERSION} AS build
WORKDIR /app
ENV PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
COPY . .
RUN --mount=type=cache,id=agentcanvas-npm,target=/root/.npm \
    npm ci --no-audit --no-fund
ARG VITE_BASE_PATH=/site/agentcanvas/
RUN case "$VITE_BASE_PATH" in /site/agentcanvas/|/agentcanvas/) ;; *) echo "Unsupported VITE_BASE_PATH" >&2; exit 1;; esac \
    && npm run build \
    && mkdir -p "/out${VITE_BASE_PATH}" \
    && cp -a dist/. "/out${VITE_BASE_PATH}"

FROM nginx:${NGINX_VERSION} AS runtime
COPY --from=build /out/ /usr/share/nginx/html/
COPY nginx.conf /etc/nginx/conf.d/default.conf
RUN nginx -t
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
    CMD wget -qO- http://127.0.0.1/healthz >/dev/null || exit 1
