# Security policy

Maintainer: Daniel G. Cosenza from FNX Labs.

## Supported versions

Only the `latest` and newest `<version>` tags are supported. The image is rebuilt daily from `debian:trixie-slim` with a full `apt-get upgrade` and the latest verified upstream Harbor release.

## Reporting a vulnerability

Open a private security advisory at
<https://github.com/dgcosenza/harbor-docker/security/advisories/new>. Please do not open a public issue for an undisclosed vulnerability.

## What this repository covers

This repository owns the packaging layer: the Dockerfile, entrypoint, healthcheck, smoke tests, CI workflow, and published tags. Vulnerabilities in Harbor itself should also be reported upstream via <https://github.com/goharbor/harbor/security>.

## Scanning and gates

* **Trivy:** the build fails on any fixable vulnerability of **any severity** across OS packages and libraries. Full reports are attached as 90-day artifacts and SARIF results are uploaded to GitHub code scanning.
* **Grype:** runs as a blocking gate (`--only-fixed --fail-on negligible`, all severities) against the Syft SPDX SBOM, with reports archived for 90 days.
* **SBOM & Provenance:** SPDX and CycloneDX SBOMs are generated with Syft, attested with keyless Cosign OIDC, and backed by SLSA Build Level 3 provenance.
* **Least-privilege runtime:** runs as `harbor` / `scanner` (`10000:10000`) across all 7 OCI images.

## Hardening recommendations

* Pin all 7 Harbor component images by immutable `@sha256:<digest>`.
* Pair with `dgcosenza/postgresql` and `dgcosenza/valkey` on an isolated internal network behind TLS termination.
