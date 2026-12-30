# syntax=docker/dockerfile:1.7

# ---------------------------------------------------------------------------
# CNCF Harbor 7-Component Hardened Multi-Arch Container Stack (Debian 13)
# Targets:
#   - core        -> dgcosenza/harbor-core
#   - portal      -> dgcosenza/harbor-portal
#   - jobservice  -> dgcosenza/harbor-jobservice
#   - registry    -> dgcosenza/harbor-registry
#   - registryctl -> dgcosenza/harbor-registryctl
#   - trivy       -> dgcosenza/harbor-trivy
#   - exporter    -> dgcosenza/harbor-exporter
#
# Maintainer: Daniel G. Cosenza from FNX Labs
# ---------------------------------------------------------------------------

ARG GO_BASE=golang:1.27.5-trixie@sha256:0927a69e8e51ee2a7c8a9eebd81faf0dc9b363f3192a7e84f8c9b41635565f3c
ARG NODE_BASE=node:24.24.0-trixie-slim@sha256:dba4ec110a0d6a2f5c030319586a231e634325e344b80577e25f9cbf303aa6f7
ARG DEBIAN_BASE=debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0

ARG HARBOR_VERSION=2.16.0
ARG DISTRIBUTION_TAG=v2.8.3-harbor.4
ARG SCANNER_TRIVY_VERSION=0.40.1
ARG TRIVY_VERSION=0.77.0
ARG TRIVY_SHA256_AMD64=c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6
ARG TRIVY_SHA256_ARM64=fd74c0251b136a68532f1cdbe38c3a52c2da1b4f11b0b81f643babfbc36ca595

ARG BUILD_DATE=""
ARG IMAGE_CREATED=""
ARG IMAGE_REVISION=""
ARG IMAGE_SOURCE="https://github.com/dgcosenza/harbor-docker"

# ---- Shared Builder 1: Harbor Go binaries (core, jobservice, registryctl, exporter) ----
FROM ${GO_BASE} AS harbor-go-builder

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG HARBOR_VERSION
ARG TARGETOS=linux
ARG TARGETARCH

WORKDIR /src

# hadolint ignore=DL3062
RUN set -eux; \
    git clone --depth 1 --branch "v${HARBOR_VERSION}" https://github.com/goharbor/harbor.git /src

WORKDIR /src/src

# hadolint ignore=DL3062
RUN set -eux; \
    GOBIN=/usr/local/bin go install github.com/go-swagger/go-swagger/cmd/swagger@v0.33.1; \
    swagger generate server \
        --template-dir=/src/tools/swagger/templates \
        --exclude-main \
        --additional-initialism=CVE \
        --additional-initialism=GC \
        --additional-initialism=OIDC \
        -f /src/api/v2.0/swagger.yaml \
        -A harbor \
        --target /src/src/server/v2.0; \
    go mod edit -replace=github.com/docker/distribution=github.com/distribution/distribution@v2.8.4-0.20260923142519-db037680f2ac+incompatible; \
    go get \
        golang.org/x/net@latest \
        golang.org/x/crypto@latest \
        golang.org/x/sys@latest \
        golang.org/x/oauth2@latest \
        github.com/Azure/go-ntlmssp@latest \
        github.com/klauspost/compress@latest \
        github.com/gorilla/csrf@latest \
        helm.sh/helm/v3@latest \
        go.opentelemetry.io/otel@latest \
        go.opentelemetry.io/otel/sdk@latest \
        go.opentelemetry.io/otel/sdk/metric@latest \
        go.opentelemetry.io/otel/metric@latest \
        go.opentelemetry.io/otel/trace@latest \
        go.opentelemetry.io/otel/log@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracehttp@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracegrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetricgrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetrichttp@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploggrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploghttp@latest \
        google.golang.org/grpc@latest; \
    go mod tidy; \
    go mod vendor; \
    find vendor -name reference_deprecated.go -exec sed -i 's/return reference\.SplitHostname(named)/return reference.Domain(named), reference.Path(named)/' {} +; \
    COMMIT="$(git -C /src rev-parse --short HEAD)"; \
    LDFLAGS="-s -w -X github.com/goharbor/harbor/src/pkg/version.ReleaseVersion=v${HARBOR_VERSION} -X github.com/goharbor/harbor/src/pkg/version.GitCommit=${COMMIT}"; \
    install -d /out/bin /out/core /out/notices; \
    CGO_ENABLED=0 GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" go build -mod=vendor -buildvcs=false -trimpath -ldflags="${LDFLAGS}" -o /out/bin/harbor_core ./core; \
    CGO_ENABLED=0 GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" go build -mod=vendor -buildvcs=false -trimpath -ldflags="${LDFLAGS}" -o /out/bin/harbor_jobservice ./jobservice; \
    CGO_ENABLED=0 GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" go build -mod=vendor -buildvcs=false -trimpath -ldflags="${LDFLAGS}" -o /out/bin/harbor_registryctl ./registryctl; \
    CGO_ENABLED=0 GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" go build -mod=vendor -buildvcs=false -trimpath -ldflags="${LDFLAGS}" -o /out/bin/harbor_exporter ./cmd/exporter; \
    cp -a /src/src/core/views /out/core/views; \
    cp -a /src/make/migrations /out/core/migrations; \
    cp -a /src/icons /out/core/icons; \
    install -m 0644 /src/LICENSE /out/notices/LICENSE

# ---- Shared Builder 2: Distribution Registry binary ------------------------
FROM ${GO_BASE} AS registry-builder

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG DISTRIBUTION_TAG
ARG TARGETOS=linux
ARG TARGETARCH

WORKDIR /src

# hadolint ignore=DL3062
RUN set -eux; \
    git clone --depth 1 --branch "${DISTRIBUTION_TAG}" https://github.com/goharbor/distribution.git /src; \
    go get \
        golang.org/x/net@latest \
        golang.org/x/crypto@latest \
        golang.org/x/sys@latest \
        golang.org/x/oauth2@latest \
        github.com/miekg/dns@latest \
        google.golang.org/grpc@latest; \
    go mod tidy; \
    go mod vendor; \
    find vendor -name dns_challenge.go -exec sed -i 's/err == dns\.ErrTruncated/in != nil \&\& in.Truncated/' {} +; \
    install -d /out /out/notices; \
    CGO_ENABLED=0 GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" \
        go build -mod=vendor -buildvcs=false -trimpath -tags "include_oss include_gcs" -ldflags="-s -w" -o /out/registry ./cmd/registry; \
    install -m 0644 /src/LICENSE /out/notices/DISTRIBUTION-LICENSE

# ---- Shared Builder 3: Harbor Trivy Scanner Adapter + verified Trivy -------
FROM ${GO_BASE} AS trivy-builder

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG SCANNER_TRIVY_VERSION
ARG TRIVY_VERSION
ARG TRIVY_SHA256_AMD64
ARG TRIVY_SHA256_ARM64
ARG TARGETOS=linux
ARG TARGETARCH

WORKDIR /src

# hadolint ignore=DL3062
RUN set -eux; \
    git clone --depth 1 --branch "v${SCANNER_TRIVY_VERSION}" https://github.com/goharbor/harbor-scanner-trivy.git /src; \
    go get \
        golang.org/x/net@latest \
        golang.org/x/crypto@latest \
        golang.org/x/sys@latest \
        github.com/klauspost/compress@latest \
        github.com/sirupsen/logrus@latest \
        github.com/redis/go-redis/v9@latest \
        github.com/docker/distribution@latest \
        go.opentelemetry.io/otel@latest \
        go.opentelemetry.io/otel/sdk@latest \
        go.opentelemetry.io/otel/sdk/metric@latest \
        go.opentelemetry.io/otel/metric@latest \
        go.opentelemetry.io/otel/trace@latest \
        go.opentelemetry.io/otel/log@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracehttp@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracegrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetricgrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetrichttp@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploggrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploghttp@latest \
        google.golang.org/grpc@latest; \
    go mod tidy; \
    install -d /out /out/notices; \
    CGO_ENABLED=0 GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" \
        go build -buildvcs=false -trimpath -ldflags="-s -w -X main.version=${SCANNER_TRIVY_VERSION}" -o /out/scanner-trivy ./cmd/scanner-trivy; \
    install -m 0644 /src/LICENSE /out/notices/SCANNER-TRIVY-LICENSE

WORKDIR /src-trivy

# hadolint ignore=DL3062
RUN set -eux; \
    git clone --depth 1 --branch "v${TRIVY_VERSION}" https://github.com/aquasecurity/trivy.git /src-trivy; \
    go get \
        golang.org/x/net@latest \
        golang.org/x/crypto@latest \
        golang.org/x/sys@latest \
        go.opentelemetry.io/otel@latest \
        go.opentelemetry.io/otel/sdk@latest \
        go.opentelemetry.io/otel/sdk/metric@latest \
        go.opentelemetry.io/otel/metric@latest \
        go.opentelemetry.io/otel/trace@latest \
        go.opentelemetry.io/otel/log@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracehttp@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracegrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetricgrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetrichttp@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploggrpc@latest \
        go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploghttp@latest \
        google.golang.org/grpc@latest; \
    go mod tidy; \
    CGO_ENABLED=0 GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" \
        go build -buildvcs=false -trimpath -ldflags="-s -w -X github.com/aquasecurity/trivy/pkg/version/app.ver=${TRIVY_VERSION}" -o /out/trivy ./cmd/trivy; \
    install -m 0644 /src-trivy/LICENSE /out/notices/TRIVY-LICENSE

# ---- Shared Builder 4: Harbor Portal Angular UI + Swagger UI ---------------
FROM ${NODE_BASE} AS portal-builder

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG HARBOR_VERSION
ARG DEBIAN_FRONTEND=noninteractive

WORKDIR /build_dir

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates git python3; \
    rm -rf /var/lib/apt/lists/*; \
    git clone --depth 1 --branch "v${HARBOR_VERSION}" https://github.com/goharbor/harbor.git /harbor-src; \
    cp -a /harbor-src/src/portal/. /build_dir/; \
    cp /harbor-src/api/v2.0/swagger.yaml /build_dir/swagger.yaml; \
    NODE_OPTIONS="--max_old_space_size=4096" npm ci --ignore-scripts --no-optional --no-audit --no-fund --loglevel=error; \
    NODE_OPTIONS="--max_old_space_size=4096" npm run postinstall; \
    npm run generate-build-timestamp; \
    node --max_old_space_size=4096 node_modules/@angular/cli/bin/ng build --configuration production; \
    node -e "const yaml=require('js-yaml'), fs=require('fs'); fs.writeFileSync('/build_dir/dist/swagger.json', JSON.stringify(yaml.load(fs.readFileSync('/build_dir/swagger.yaml','utf8'))));"; \
    install -d /out/html /out/notices; \
    cp -a /build_dir/dist/. /out/html/; \
    install -m 0644 /harbor-src/LICENSE /out/notices/LICENSE

# ---- Shared Debian 13 runtime base for Go services -------------------------
FROM ${DEBIAN_BASE} AS harbor-os-base

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG DEBIAN_FRONTEND=noninteractive
ARG BUILD_DATE

RUN set -eux; \
    : "${BUILD_DATE}"; \
    apt-get update; \
    apt-get -y --no-install-recommends upgrade; \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        tini \
        tzdata; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*; \
    groupadd --gid 10000 harbor; \
    useradd --uid 10000 --gid 10000 --home-dir /harbor --create-home --shell /usr/sbin/nologin harbor

# ============================================================================
# TARGET 1: harbor-core
# ============================================================================
FROM harbor-os-base AS core-root
COPY --from=harbor-go-builder --chown=harbor:harbor /out/bin/harbor_core /harbor/harbor_core
COPY --from=harbor-go-builder --chown=harbor:harbor /out/core/views /harbor/views
COPY --from=harbor-go-builder --chown=harbor:harbor /out/core/migrations /harbor/migrations
COPY --from=harbor-go-builder --chown=harbor:harbor /out/core/icons /harbor/icons
COPY --from=harbor-go-builder /out/notices/ /usr/share/doc/harbor-notices/

FROM scratch AS core
ARG HARBOR_VERSION
ARG IMAGE_CREATED
ARG IMAGE_REVISION
ARG IMAGE_SOURCE
# hadolint ignore=DL3067
COPY --from=core-root / /
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin TZ=Etc/UTC
WORKDIR /harbor
EXPOSE 8080/tcp 8443/tcp
USER harbor
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD ["sh", "-c", "curl -fsS -o /dev/null http://127.0.0.1:8080/api/v2.0/ping || curl -kfsS -o /dev/null https://127.0.0.1:8443/api/v2.0/ping"]
ENTRYPOINT ["/usr/bin/tini", "--", "/harbor/harbor_core"]
LABEL org.opencontainers.image.title="Harbor Core (Debian 13)" \
      org.opencontainers.image.description="Hardened multi-arch CNCF Harbor Core API server on Debian 13 (trixie-slim), maintained by Daniel G. Cosenza from FNX Labs." \
      org.opencontainers.image.url="https://hub.docker.com/r/dgcosenza/harbor-core" \
      org.opencontainers.image.source="${IMAGE_SOURCE}" \
      org.opencontainers.image.version="${HARBOR_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      org.opencontainers.image.licenses="Apache-2.0 AND MIT" \
      org.opencontainers.image.vendor="Daniel G. Cosenza from FNX Labs" \
      org.opencontainers.image.authors="Daniel G. Cosenza from FNX Labs"

# ============================================================================
# TARGET 2: harbor-portal
# ============================================================================
FROM ${DEBIAN_BASE} AS portal-root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG BUILD_DATE
RUN set -eux; \
    : "${BUILD_DATE}"; \
    apt-get update; \
    apt-get -y --no-install-recommends upgrade; \
    apt-get install -y --no-install-recommends ca-certificates curl nginx-light tini tzdata; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*; \
    groupadd --gid 10000 harbor; \
    useradd --uid 10000 --gid 10000 --home-dir /var/cache/nginx --no-create-home --shell /usr/sbin/nologin harbor; \
    install -d -o harbor -g harbor -m 0750 /var/cache/nginx /var/log/nginx /var/lib/nginx /tmp/nginx /run/nginx
COPY --from=portal-builder /out/html/ /usr/share/nginx/html/
COPY --from=portal-builder /out/notices/ /usr/share/doc/harbor-notices/
COPY portal-nginx.conf /etc/nginx/nginx.conf
RUN /usr/sbin/nginx -t -c /etc/nginx/nginx.conf

FROM scratch AS portal
ARG HARBOR_VERSION
ARG IMAGE_CREATED
ARG IMAGE_REVISION
ARG IMAGE_SOURCE
# hadolint ignore=DL3067
COPY --from=portal-root / /
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin TZ=Etc/UTC
EXPOSE 8080/tcp
USER harbor
STOPSIGNAL SIGQUIT
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["curl", "-fsS", "-o", "/dev/null", "http://127.0.0.1:8080/"]
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/sbin/nginx"]
CMD ["-c", "/etc/nginx/nginx.conf", "-g", "daemon off;"]
LABEL org.opencontainers.image.title="Harbor Portal (Debian 13)" \
      org.opencontainers.image.description="Hardened rootless multi-arch CNCF Harbor Portal Angular web UI served by NGINX on Debian 13 (trixie-slim), maintained by Daniel G. Cosenza from FNX Labs." \
      org.opencontainers.image.url="https://hub.docker.com/r/dgcosenza/harbor-portal" \
      org.opencontainers.image.source="${IMAGE_SOURCE}" \
      org.opencontainers.image.version="${HARBOR_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      org.opencontainers.image.licenses="Apache-2.0 AND MIT" \
      org.opencontainers.image.vendor="Daniel G. Cosenza from FNX Labs" \
      org.opencontainers.image.authors="Daniel G. Cosenza from FNX Labs"

# ============================================================================
# TARGET 3: harbor-jobservice
# ============================================================================
FROM harbor-os-base AS jobservice-root
RUN install -d -o harbor -g harbor -m 0750 /var/log/jobs
COPY --from=harbor-go-builder --chown=harbor:harbor /out/bin/harbor_jobservice /harbor/harbor_jobservice
COPY --from=harbor-go-builder /out/notices/ /usr/share/doc/harbor-notices/

FROM scratch AS jobservice
ARG HARBOR_VERSION
ARG IMAGE_CREATED
ARG IMAGE_REVISION
ARG IMAGE_SOURCE
# hadolint ignore=DL3067
COPY --from=jobservice-root / /
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin TZ=Etc/UTC
WORKDIR /harbor
VOLUME ["/var/log/jobs"]
EXPOSE 8080/tcp 8443/tcp
USER harbor
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD ["sh", "-c", "curl -fsS -o /dev/null http://127.0.0.1:8080/api/v1/stats || curl -kfsS -o /dev/null https://127.0.0.1:8443/api/v1/stats"]
ENTRYPOINT ["/usr/bin/tini", "--", "/harbor/harbor_jobservice"]
CMD ["-c", "/etc/jobservice/config.yml"]
LABEL org.opencontainers.image.title="Harbor Jobservice (Debian 13)" \
      org.opencontainers.image.description="Hardened multi-arch CNCF Harbor Jobservice background worker on Debian 13 (trixie-slim), maintained by Daniel G. Cosenza from FNX Labs." \
      org.opencontainers.image.url="https://hub.docker.com/r/dgcosenza/harbor-jobservice" \
      org.opencontainers.image.source="${IMAGE_SOURCE}" \
      org.opencontainers.image.version="${HARBOR_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      org.opencontainers.image.licenses="Apache-2.0 AND MIT" \
      org.opencontainers.image.vendor="Daniel G. Cosenza from FNX Labs" \
      org.opencontainers.image.authors="Daniel G. Cosenza from FNX Labs"

# ============================================================================
# TARGET 4: harbor-registry
# ============================================================================
FROM harbor-os-base AS registry-root
RUN install -d -o harbor -g harbor -m 0750 /storage /etc/registry
COPY --from=registry-builder --chown=harbor:harbor /out/registry /usr/bin/registry_DO_NOT_USE_GC
COPY --from=registry-builder /out/notices/ /usr/share/doc/harbor-notices/
COPY registry-default.yml /etc/registry/config.yml

FROM scratch AS registry
ARG HARBOR_VERSION
ARG IMAGE_CREATED
ARG IMAGE_REVISION
ARG IMAGE_SOURCE
# hadolint ignore=DL3067
COPY --from=registry-root / /
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin TZ=Etc/UTC
VOLUME ["/storage"]
EXPOSE 5000/tcp 5443/tcp
USER harbor
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["sh", "-c", "curl -fsS -o /dev/null http://127.0.0.1:5000/v2/ || curl -kfsS -o /dev/null https://127.0.0.1:5443/v2/"]
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/bin/registry_DO_NOT_USE_GC"]
CMD ["serve", "/etc/registry/config.yml"]
LABEL org.opencontainers.image.title="Harbor Registry (Debian 13)" \
      org.opencontainers.image.description="Hardened multi-arch CNCF Harbor OCI Distribution Registry on Debian 13 (trixie-slim), maintained by Daniel G. Cosenza from FNX Labs." \
      org.opencontainers.image.url="https://hub.docker.com/r/dgcosenza/harbor-registry" \
      org.opencontainers.image.source="${IMAGE_SOURCE}" \
      org.opencontainers.image.version="${HARBOR_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      org.opencontainers.image.licenses="Apache-2.0 AND MIT" \
      org.opencontainers.image.vendor="Daniel G. Cosenza from FNX Labs" \
      org.opencontainers.image.authors="Daniel G. Cosenza from FNX Labs"

# ============================================================================
# TARGET 5: harbor-registryctl
# ============================================================================
FROM harbor-os-base AS registryctl-root
RUN install -d -o harbor -g harbor -m 0750 /var/lib/registry /etc/registryctl
COPY --from=harbor-go-builder --chown=harbor:harbor /out/bin/harbor_registryctl /harbor/harbor_registryctl
COPY --from=registry-builder --chown=harbor:harbor /out/registry /usr/bin/registry_DO_NOT_USE_GC
COPY --from=harbor-go-builder /out/notices/ /usr/share/doc/harbor-notices/

FROM scratch AS registryctl
ARG HARBOR_VERSION
ARG IMAGE_CREATED
ARG IMAGE_REVISION
ARG IMAGE_SOURCE
# hadolint ignore=DL3067
COPY --from=registryctl-root / /
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin TZ=Etc/UTC
WORKDIR /harbor
VOLUME ["/var/lib/registry"]
EXPOSE 8080/tcp 8443/tcp
USER harbor
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD ["sh", "-c", "curl -fsS -o /dev/null http://127.0.0.1:8080/api/health || curl -kfsS -o /dev/null https://127.0.0.1:8443/api/health"]
ENTRYPOINT ["/usr/bin/tini", "--", "/harbor/harbor_registryctl"]
CMD ["-c", "/etc/registryctl/config.yml"]
LABEL org.opencontainers.image.title="Harbor Registryctl (Debian 13)" \
      org.opencontainers.image.description="Hardened multi-arch CNCF Harbor Registry Controller on Debian 13 (trixie-slim), maintained by Daniel G. Cosenza from FNX Labs." \
      org.opencontainers.image.url="https://hub.docker.com/r/dgcosenza/harbor-registryctl" \
      org.opencontainers.image.source="${IMAGE_SOURCE}" \
      org.opencontainers.image.version="${HARBOR_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      org.opencontainers.image.licenses="Apache-2.0 AND MIT" \
      org.opencontainers.image.vendor="Daniel G. Cosenza from FNX Labs" \
      org.opencontainers.image.authors="Daniel G. Cosenza from FNX Labs"

# ============================================================================
# TARGET 6: harbor-trivy
# ============================================================================
FROM ${DEBIAN_BASE} AS trivy-root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG BUILD_DATE
RUN set -eux; \
    : "${BUILD_DATE}"; \
    apt-get update; \
    apt-get -y --no-install-recommends upgrade; \
    apt-get install -y --no-install-recommends ca-certificates curl tini tzdata; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*; \
    groupadd --gid 10000 scanner; \
    useradd --uid 10000 --gid 10000 --home-dir /home/scanner --create-home --shell /usr/sbin/nologin scanner; \
    install -d -o scanner -g scanner -m 0750 /home/scanner/bin /home/scanner/.cache/trivy /home/scanner/.cache/reports
COPY --from=trivy-builder --chown=scanner:scanner /out/scanner-trivy /home/scanner/bin/scanner-trivy
COPY --from=trivy-builder --chown=scanner:scanner /out/trivy /usr/local/bin/trivy
COPY --from=trivy-builder /out/notices/ /usr/share/doc/harbor-notices/
RUN /usr/local/bin/trivy --version

FROM scratch AS trivy
ARG HARBOR_VERSION
ARG TRIVY_VERSION
ARG IMAGE_CREATED
ARG IMAGE_REVISION
ARG IMAGE_SOURCE
# hadolint ignore=DL3067
COPY --from=trivy-root / /
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    TZ=Etc/UTC \
    HOME=/home/scanner \
    TRIVY_VERSION=${TRIVY_VERSION}
WORKDIR /home/scanner
VOLUME ["/home/scanner/.cache/trivy", "/home/scanner/.cache/reports"]
EXPOSE 8080/tcp 8443/tcp
USER scanner
HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD ["sh", "-c", "curl -fsS -o /dev/null http://127.0.0.1:8080/probe/healthy || curl -kfsS -o /dev/null https://127.0.0.1:8443/probe/healthy"]
ENTRYPOINT ["/usr/bin/tini", "--", "/home/scanner/bin/scanner-trivy"]
LABEL org.opencontainers.image.title="Harbor Trivy Adapter (Debian 13)" \
      org.opencontainers.image.description="Hardened multi-arch CNCF Harbor Trivy vulnerability scanner adapter on Debian 13 (trixie-slim), maintained by Daniel G. Cosenza from FNX Labs." \
      org.opencontainers.image.url="https://hub.docker.com/r/dgcosenza/harbor-trivy" \
      org.opencontainers.image.source="${IMAGE_SOURCE}" \
      org.opencontainers.image.version="${HARBOR_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      org.opencontainers.image.licenses="Apache-2.0 AND MIT" \
      org.opencontainers.image.vendor="Daniel G. Cosenza from FNX Labs" \
      org.opencontainers.image.authors="Daniel G. Cosenza from FNX Labs"

# ============================================================================
# TARGET 7: harbor-exporter
# ============================================================================
FROM harbor-os-base AS exporter-root
COPY --from=harbor-go-builder --chown=harbor:harbor /out/bin/harbor_exporter /harbor/harbor_exporter
COPY --from=harbor-go-builder /out/notices/ /usr/share/doc/harbor-notices/

FROM scratch AS exporter
ARG HARBOR_VERSION
ARG IMAGE_CREATED
ARG IMAGE_REVISION
ARG IMAGE_SOURCE
# hadolint ignore=DL3067
COPY --from=exporter-root / /
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin TZ=Etc/UTC
WORKDIR /harbor
EXPOSE 8001/tcp
USER harbor
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD ["curl", "-fsS", "-o", "/dev/null", "http://127.0.0.1:8001/metrics"]
ENTRYPOINT ["/usr/bin/tini", "--", "/harbor/harbor_exporter"]
LABEL org.opencontainers.image.title="Harbor Exporter (Debian 13)" \
      org.opencontainers.image.description="Hardened multi-arch CNCF Harbor Prometheus metrics exporter on Debian 13 (trixie-slim), maintained by Daniel G. Cosenza from FNX Labs." \
      org.opencontainers.image.url="https://hub.docker.com/r/dgcosenza/harbor-exporter" \
      org.opencontainers.image.source="${IMAGE_SOURCE}" \
      org.opencontainers.image.version="${HARBOR_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      org.opencontainers.image.licenses="Apache-2.0 AND MIT" \
      org.opencontainers.image.vendor="Daniel G. Cosenza from FNX Labs" \
      org.opencontainers.image.authors="Daniel G. Cosenza from FNX Labs"
