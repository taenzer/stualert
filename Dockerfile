# ---- build stage ----
FROM node:26-alpine@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33 AS build
WORKDIR /app

RUN apk add --no-cache python3 make g++ linux-headers

# erst deps für caching
COPY package*.json ./
# falls du workspaces nutzt: zusätzlich die jeweiligen package.json kopieren
RUN npm ci

# dann source
COPY ./src ./src
COPY ./web ./web
COPY ./scripts ./scripts
COPY vite.config.ts ./
COPY tsconfig*.json ./

# build (client + server + copy)
RUN npm run build


# ---- runtime stage ----
FROM node:26-alpine@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33 AS runtime
WORKDIR /app
ENV NODE_ENV=production

RUN apk add --no-cache python3 make g++ linux-headers

# nur prod deps
COPY package*.json ./
RUN npm ci --omit=dev

# built output
COPY --from=build /app/dist ./dist

# Version (Release-Tag) und Build-Zeit (Unix-Sekunden), von der Pipeline gesetzt.
# Am Ende, damit sie den Layer-Cache nicht entwerten.
ARG APP_VERSION=dev
ARG BUILD_DATE=0
ENV APP_VERSION=${APP_VERSION} \
    BUILD_DATE=${BUILD_DATE}
LABEL org.opencontainers.image.title="stualert" \
      org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.source="https://github.com/taenzer/stualert" \
      com.centurylinklabs.watchtower.enable="true"

EXPOSE 3000

# Health-Check: alle 30s prüfen, 10s Timeout, 3 Versuche, 40s Start-Verzögerung
HEALTHCHECK --interval=30s --timeout=10s --retries=3 --start-period=10s \
  CMD wget --no-verbose --tries=1 --spider http://localhost:3000/health || exit 1


CMD ["dist/main.js"]
