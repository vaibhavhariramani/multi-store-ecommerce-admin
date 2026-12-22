# syntax=docker/dockerfile:1
#
# Self-contained demo of the admin panel: the Flutter web build plus the
# Firebase Emulator Suite (Auth, Firestore with this repo's security rules,
# Hosting) seeded with a Jaipur marketplace and a shop owner. Nothing in this
# image talks to a real Firebase project.
#
#   docker run --rm -p 8600:8600 -p 9099:9099 -p 8080:8080 -p 4000:4000 \
#     ghcr.io/vaibhavhariramani/multi-store-ecommerce-admin
#
# Then open http://localhost:8600/login and sign in as owner@example.com / demo1234.

# flutter_dashboard 2.0.1 pins the admin panel to Flutter 3.29.x.
ARG FLUTTER_VERSION=3.29.2

# ---- 1. Build the Flutter web app in emulator mode -------------------------
FROM buildpack-deps:trixie AS build
ARG FLUTTER_VERSION
RUN git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics --enable-web && flutter precache --web

WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
# The demo never uses real Firebase config; always build against the placeholder.
RUN cp tool/ci/firebase_options_stub.dart lib/firebase_options.dart \
 && flutter build web --release --no-web-resources-cdn --dart-define=USE_EMULATOR=true

# ---- 2. Emulators + seed + the built app ------------------------------------
# The Firestore emulator needs Java 21; the Firebase CLI needs Node.js.
FROM node:26-trixie-slim AS node
FROM eclipse-temurin:25-jre-noble
# Node 25 links against libatomic, which the slim JRE image lacks.
RUN apt-get update \
 && apt-get install -y --no-install-recommends libatomic1 \
 && rm -rf /var/lib/apt/lists/*
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx
RUN npm install -g firebase-tools@15 \
 && firebase setup:emulators:firestore \
 && firebase setup:emulators:ui

WORKDIR /demo
COPY tool/seed/package.json tool/seed/package-lock.json tool/seed/seed_emulator.mjs seed/
RUN cd seed && npm ci --omit=dev --no-audit --no-fund
COPY docker/firebase.json docker/start.sh firestore.rules firestore.indexes.json ./
COPY --from=build /app/build/web ./public
COPY tool/seed/images ./public/demo-images

LABEL org.opencontainers.image.title="Local Bazaar admin panel (demo)" \
      org.opencontainers.image.description="Flutter web admin for a multi-store marketplace with a seeded Firebase emulator backend" \
      org.opencontainers.image.source="https://github.com/vaibhavhariramani/multi-store-ecommerce-admin" \
      org.opencontainers.image.licenses="MIT"

EXPOSE 8600 9099 8080 4000
CMD ["sh", "./start.sh"]
