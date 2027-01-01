# Both stages pinned to Node 26.12.1, the 2026-10-21 security release (CVE-2026-106069 and others).
FROM node:26.15.1-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
RUN npm run build

FROM node:26.15.1-alpine
WORKDIR /app
ENV NODE_ENV=production PORT=8080 SHARE_DIR=/data/shares
COPY package.json package-lock.json ./
# apk upgrade picks up Alpine fixes before the base image is rebuilt. Nothing runs npm at
# runtime, and its bundled tar carries open CVEs, so it goes.
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund && npm cache clean --force \
 && apk upgrade --no-cache \
 && rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx /root/.npm
COPY server ./server
COPY --from=build /app/dist ./dist
RUN mkdir -p /data/shares /data/events && chown node:node /data/shares /data/events
USER node
VOLUME /data/shares /data/events
EXPOSE 8080
CMD ["node", "server/index.ts"]
