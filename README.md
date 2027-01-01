# Harbor for Debian 13 (trixie-slim)

[![Daily CI](https://github.com/dgcosenza/harbor-docker/actions/workflows/daily.yml/badge.svg)](https://github.com/dgcosenza/harbor-docker/actions/workflows/daily.yml)
[![OpenSSF Scorecard Workflow](https://github.com/dgcosenza/harbor-docker/actions/workflows/scorecard.yml/badge.svg)](https://github.com/dgcosenza/harbor-docker/actions/workflows/scorecard.yml)
[![Gitleaks Secret Scan](https://github.com/dgcosenza/harbor-docker/actions/workflows/gitleaks.yml/badge.svg)](https://github.com/dgcosenza/harbor-docker/actions/workflows/gitleaks.yml)
[![Public Content Check](https://github.com/dgcosenza/harbor-docker/actions/workflows/public-check.yml/badge.svg)](https://github.com/dgcosenza/harbor-docker/actions/workflows/public-check.yml)
[![Static Security](https://github.com/dgcosenza/harbor-docker/actions/workflows/static-security.yml/badge.svg)](https://github.com/dgcosenza/harbor-docker/actions/workflows/static-security.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/dgcosenza/harbor-docker/badge)](https://scorecard.dev/viewer/?uri=github.com/dgcosenza/harbor-docker)
[![OpenSSF Best Practices](https://www.bestpractices.dev/projects/18149/badge)](https://www.bestpractices.dev/projects/18149)

[![Trivy + Grype CVEs](https://img.shields.io/endpoint?url=https%3A%2F%2Fdgcosenza.github.io%2Fbadges%2Fharbor%2Fcves.json&logo=trivy&logoColor=white)](https://github.com/dgcosenza/harbor-docker/security/code-scanning)
[![Supply Chain: Cosign + SLSA L3 + SBOM](https://img.shields.io/endpoint?url=https%3A%2F%2Fdgcosenza.github.io%2Fbadges%2Fharbor%2Fsupply-chain.json)](https://github.com/dgcosenza/harbor-docker/attestations)
[![Rootless Runtime](https://img.shields.io/endpoint?url=https%3A%2F%2Fdgcosenza.github.io%2Fbadges%2Fharbor%2Frootless.json&logo=linux&logoColor=white)](https://github.com/dgcosenza/harbor-docker/blob/main/Dockerfile)
[![SBOM: SPDX + CycloneDX](https://img.shields.io/badge/SBOM-SPDX%20%2B%20CycloneDX-0A7BBB?logo=spdx&logoColor=white)](https://github.com/dgcosenza/harbor-docker/releases/latest)
[![Base OS](https://img.shields.io/badge/base-Debian%2013%20(trixie--slim)-A81D33?logo=debian&logoColor=white)](https://github.com/dgcosenza/harbor-docker/blob/main/Dockerfile)
[![Architectures](https://img.shields.io/badge/arch-amd64%20%7C%20arm64-007ec6?logo=linux&logoColor=white)](https://github.com/dgcosenza/harbor-docker#supported-architectures)
[![Healthcheck: CI Verified](https://img.shields.io/badge/healthcheck-CI%20verified-brightgreen?logo=docker&logoColor=white)](https://github.com/dgcosenza/harbor-docker#healthcheck)
[![Renovate Enabled](https://img.shields.io/badge/renovate-enabled-1A1F6C?logo=renovate&logoColor=white)](https://github.com/dgcosenza/harbor-docker/blob/main/renovate.json)
[![Dependabot Enabled](https://img.shields.io/badge/dependabot-enabled-025E8C?logo=dependabot&logoColor=white)](https://github.com/dgcosenza/harbor-docker/blob/main/.github/dependabot.yml)
[![Daily Rebuilds](https://img.shields.io/badge/rebuilds-daily-2088FF?logo=githubactions&logoColor=white)](https://github.com/dgcosenza/harbor-docker/actions/workflows/daily.yml)

[![Latest Release](https://img.shields.io/github/v/release/dgcosenza/harbor-docker?label=version&logo=github)](https://github.com/dgcosenza/harbor-docker/releases/latest)
[![Release Date](https://img.shields.io/github/release-date/dgcosenza/harbor-docker?label=released&logo=github)](https://github.com/dgcosenza/harbor-docker/releases/latest)
[![Last Commit](https://img.shields.io/github/last-commit/dgcosenza/harbor-docker?logo=github)](https://github.com/dgcosenza/harbor-docker/commits/main)
[![Docker Pulls](https://img.shields.io/docker/pulls/dgcosenza/harbor-core?logo=docker&logoColor=white)](https://hub.docker.com/r/dgcosenza/harbor-core)
[![Docker Image Size](https://img.shields.io/docker/image-size/dgcosenza/harbor-core/latest?logo=docker&logoColor=white)](https://hub.docker.com/r/dgcosenza/harbor-core)
[![Registries: Docker Hub + GHCR + GitLab](https://img.shields.io/badge/registries-Docker%20Hub%20%2B%20GHCR%20%2B%20GitLab-2496ED?logo=docker&logoColor=white)](https://github.com/dgcosenza/harbor-docker/pkgs/container/harbor-core)
[![Packaging License: MIT](https://img.shields.io/badge/packaging-MIT-blue?logo=opensourceinitiative&logoColor=white)](https://github.com/dgcosenza/harbor-docker/blob/main/LICENSE)
[![Upstream License](https://img.shields.io/badge/upstream-Apache--2.0-green?logo=opensourceinitiative&logoColor=white)](https://github.com/goharbor/harbor/blob/main/LICENSE)
[![GitHub Issues](https://img.shields.io/github/issues/dgcosenza/harbor-docker?logo=github)](https://github.com/dgcosenza/harbor-docker/issues)
[![FNX Labs Catalog](https://img.shields.io/badge/catalog-FNX%20Labs-0b1020?logo=githubpages&logoColor=white)](https://dgcosenza.github.io/)
[![Retention Policy](https://img.shields.io/endpoint?url=https%3A%2F%2Fdgcosenza.github.io%2Fbadges%2Fcatalog%2Fretention.json)](https://dgcosenza.github.io/#retention-policy)

> **What it is for (DevOps, Git & Tooling):** Enterprise CNCF cloud-native OCI container registry suite with RBAC, image replication, Trivy vulnerability scanning, web UI, and Prometheus metrics across 7 modular components.
>
> - **`harbor-core`:** Central Harbor REST API server handling authentication, RBAC, projects, webhooks, and token signing.
> - **`harbor-portal`:** Harbor web administration interface served by rootless NGINX for browsing repositories, users, and scan reports.
> - **`harbor-jobservice`:** Background worker pool executing Harbor replication, garbage collection, retention policies, and scheduled vulnerability scans.
> - **`harbor-registry`:** OCI Distribution registry engine storing and serving Docker images, Helm charts, and OCI artifacts.
> - **`harbor-registryctl`:** Management controller sidecar for Harbor Registry that coordinates garbage collection and storage configuration.
> - **`harbor-trivy`:** Harbor Trivy interrogation adapter that scans stored container images for OS and library CVEs and generates SBOMs.
> - **`harbor-exporter`:** Prometheus metrics exporter exposing Harbor project quotas, artifact counts, replication status, and registry health.

A source-built, multi-arch, rootless **Debian 13 (`trixie-slim`)** 7-image container suite of [CNCF Harbor](https://goharbor.io/) (`harbor-core`, `harbor-portal`, `harbor-jobservice`, `harbor-registry`, `harbor-registryctl`, `harbor-trivy`, `harbor-exporter`). Maintained by **Daniel G. Cosenza from FNX Labs**.

- **Docker Hub:** [`dgcosenza/harbor`](https://hub.docker.com/r/dgcosenza/harbor-core)
- **GitHub Container Registry (GHCR):** [`ghcr.io/dgcosenza/harbor`](https://github.com/dgcosenza/harbor-docker/pkgs/container/harbor-core) (identical signed multi-arch digest)
- **GitLab Container Registry:** [`registry.gitlab.com/dgcosenza/containers/harbor`](https://gitlab.com/dgcosenza/containers/container_registry) (identical signed digest)
- **Source Repository:** [`dgcosenza/harbor-docker`](https://github.com/dgcosenza/harbor-docker)
- **Upstream Application:** [`goharbor/harbor`](https://goharbor.io/) (`Apache-2.0`)

---

## Overview

`dgcosenza/harbor-docker` compiles all 7 CNCF Harbor runtime components natively from official upstream source repositories (`goharbor/harbor`, `goharbor/distribution`, `goharbor/harbor-scanner-trivy`) plus verified `aquasecurity/trivy` on **Debian 13 (`trixie-slim`)** for both `linux/amd64` and `linux/arm64`:

| Target | OCI Image | Role |
| --- | --- | --- |
| `core` | `dgcosenza/harbor-core` | Harbor Core API & token service (`:8080`) |
| `portal` | `dgcosenza/harbor-portal` | Angular web UI & Swagger UI served by rootless NGINX (`:8080`) |
| `jobservice` | `dgcosenza/harbor-jobservice` | Background replication, GC & scan worker (`:8080`) |
| `registry` | `dgcosenza/harbor-registry` | OCI Distribution container registry (`:5000`) |
| `registryctl` | `dgcosenza/harbor-registryctl` | Registry GC & storage controller (`:8080`) |
| `trivy` | `dgcosenza/harbor-trivy` | Harbor Trivy vulnerability scanner adapter (`:8080`) |
| `exporter` | `dgcosenza/harbor-exporter` | Prometheus metrics exporter (`:8001`) |

---

## Current Versions

<!-- versions:start -->
| Component | Resolved Version |
| --- | --- |
| Harbor | `2.16.0` |
| Targets | `core, portal, jobservice, registry, registryctl, trivy, exporter` |
| Trivy | `0.77.0` |
| Base OS | `Debian 13.8 (trixie-slim)` |
| Architectures | `linux/amd64, linux/arm64` |
| Compressed size (per arch) | `amd64: 61.9 MB, arm64: 59.6 MB` |
| Last verified build (UTC) | `2027-01-01` |
| Published multi-arch digest | `dgcosenza/harbor-core@sha256:65de501129173c0e2001c3d80553538e6add31abe08a8468f053ee2951c7e95b` |
| GHCR mirror | `ghcr.io/dgcosenza/harbor-core@sha256:65de501129173c0e2001c3d80553538e6add31abe08a8468f053ee2951c7e95b` |
| GitLab mirror | `registry.gitlab.com/dgcosenza/containers/harbor-core@sha256:65de501129173c0e2001c3d80553538e6add31abe08a8468f053ee2951c7e95b` |
| Supply chain | Cosign OIDC signed + SPDX & CycloneDX SBOM attestations + SLSA Build L3 provenance |
| Security gate (Trivy + Grype on SBOM) | **0 fixable findings of any severity** (22 upstream-unfixed) |

Currently tracked upstream-unfixed findings (no fix released): `CVE-2025-69720`, `CVE-2026-119373`, `CVE-2026-119374`, `CVE-2026-119379`, `CVE-2026-119586`, `CVE-2026-12064`, `CVE-2026-137717`, `CVE-2026-144713`, `CVE-2026-144715`, `CVE-2026-146838` (+12 more in CI artifacts).
<!-- versions:end -->

---

## Supported Tags & Tag Policy

Identical OCI digests are published to **Docker Hub** (`dgcosenza/harbor`), **GHCR** (`ghcr.io/dgcosenza/harbor`), and **GitLab Container Registry** (`registry.gitlab.com/dgcosenza/containers/harbor`), accompanied by an automated signed [GitHub Release](https://github.com/dgcosenza/harbor-docker/releases):

| Tag | Policy | Description |
| --- | --- | --- |
| `<version>-<YYYYMMDD>` (e.g. `2.15.5-20261214`) | **Immutable** | Date-stamped daily rebuild across all 7 images. |
| `sha-<short>` | **Immutable** | Packaging Git commit tag. |
| `<version>` (e.g. `2.15.5`) | Moving | Latest Debian 13 rebuild of that Harbor release. |
| `2` | Moving | Latest verified Harbor v2 stack. |
| `latest` | Moving | Latest verified Harbor stack. |

**Retention policy:** Floating/series tags (`latest`, version series) and GitHub Releases are kept indefinitely; current + 2 prior upstream versions are protected; daily `*-YYYYMMDD` snapshots are retained for **30 days** (min 14) and `sha-*` tags for **14 days** (min 7), pruned weekly on Sundays - see the [FNX Labs Retention & Cleanup Policy](https://dgcosenza.github.io/#retention-policy).

**Production pinning:** Pin by immutable digest:

```yaml
image: dgcosenza/harbor:2.15.5@sha256:<digest>
# or via GitHub Container Registry (identical digest):
image: ghcr.io/dgcosenza/harbor:2.15.5@sha256:<digest>
# or via GitLab Container Registry (identical digest):
image: registry.gitlab.com/dgcosenza/containers/harbor:2.15.5@sha256:<digest>
```

---

## Supported Architectures

| Architecture | Status | Verification |
| --- | --- | --- |
| `linux/amd64` | **Published & natively tested** | All 7 targets smoke-tested, Dive-gated (`>= 95%`), Trivy + Grype 0 fixable CVEs, Cosign-signed on x86_64 runners. |
| `linux/arm64` | **Published & natively tested** | All 7 targets smoke-tested, Dive-gated (`>= 95%`), Trivy + Grype 0 fixable CVEs, Cosign-signed on ARM64 runners. |

---

## Quick Start

See [`docker-compose.example.yml`](https://github.com/dgcosenza/harbor-docker/blob/main/docker-compose.example.yml) for wiring all 7 Harbor components with `dgcosenza/postgresql` and `dgcosenza/valkey`.

### Hardened Docker Compose

See [`docker-compose.example.yml`](https://github.com/dgcosenza/harbor-docker/blob/main/docker-compose.example.yml) for a hardened compose configuration.

---

## Configuration

### Published Images & Ports

All 7 images run rootless (`UID/GID 10000`) under `tini`, with identical signed digests mirrored to Docker Hub (`dgcosenza/harbor-<component>`), GHCR (`ghcr.io/dgcosenza/harbor-<component>`), and GitLab Container Registry (`registry.gitlab.com/dgcosenza/containers/harbor-<component>`).

---

## Healthcheck

Each of the 7 targets ships its own native upstream `HEALTHCHECK` (`/api/v2.0/ping`, `/`, `/api/v1/stats`, `/v2/`, `/api/health`, `/probe/healthy`, `/metrics`).

---

## Supply-Chain Verification

Every published digest across Docker Hub, GHCR, and GitLab Container Registry is keyless-signed with **Sigstore Cosign** (GitHub OIDC), attested with **SPDX** and **CycloneDX** SBOMs, and backed by **SLSA Build L3** provenance (`actions/attest-build-provenance`).

```bash
cosign verify \
  --certificate-identity-regexp="^https://github\.com/dgcosenza/harbor-docker/\.github/workflows/daily\.yml@refs/heads/main$" \
  --certificate-oidc-issuer="https://token.actions.githubusercontent.com" \
  ghcr.io/dgcosenza/harbor:latest

gh attestation verify oci://ghcr.io/dgcosenza/harbor:latest --owner dgcosenza
```

---

## Security

- **Preflight gates:** Every push and PR runs **Hadolint** (warning+), **ShellCheck**, **Zizmor**, **Gitleaks**, and **public-content/attribution/license** checks.
- **Zero fixable CVEs:** Every architecture must pass **Trivy** (`--ignore-unfixed`, all severities) and **Grype** on the Syft SPDX SBOM (`--only-fixed --fail-on negligible`) with **0 fixable findings**, plus a strict **Dive** efficiency gate (`>= 95%`, `<= 5%` wasted).
- **Cryptographic parity:** Pushed GHCR manifest `rootfs.diff_ids` are verified against the exact locally scanned image before signing and tag promotion.
- See [`SECURITY.md`](https://github.com/dgcosenza/harbor-docker/blob/main/SECURITY.md) for vulnerability reporting.

---

## Build Locally

```bash
git clone https://github.com/dgcosenza/harbor-docker.git
cd harbor-docker

docker buildx build \
  --platform linux/amd64 \
  --load \
  --build-arg IMAGE_CREATED="$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --build-arg IMAGE_REVISION="$(git rev-parse HEAD)" \
  -t dgcosenza/harbor:local \
  .

./tests/smoke.sh dgcosenza/harbor:local
```

---

## License

- **Packaging, Dockerfile, scripts, and CI workflows:** [MIT License](https://github.com/dgcosenza/harbor-docker/blob/main/LICENSE) - copyright **Daniel G. Cosenza from FNX Labs**.
- **Upstream application (Harbor):** `Apache-2.0` - see [`THIRD-PARTY-NOTICES.md`](https://github.com/dgcosenza/harbor-docker/blob/main/THIRD-PARTY-NOTICES.md) and [upstream license](https://github.com/goharbor/harbor/blob/main/LICENSE).
