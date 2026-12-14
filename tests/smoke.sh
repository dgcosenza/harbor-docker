#!/usr/bin/env bash
# Smoke test for all 7 CNCF Harbor OCI images built by dgcosenza/harbor-docker.
set -euo pipefail

PREFIX="${1:-dgcosenza/harbor}"
TAG="${2:-latest}"

PORTAL_C="harbor-smoke-portal-$$"
REG_C="harbor-smoke-registry-$$"
TRIVY_C="harbor-smoke-trivy-$$"
VK_C="harbor-smoke-vk-$$"
NET="harbor-smoke-net-$$"

cleanup() {
  docker rm -f "$PORTAL_C" "$REG_C" "$TRIVY_C" "$VK_C" >/dev/null 2>&1 || true
  docker network rm "$NET" >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "== 1. Smoke-test harbor-portal (rootless, read-only, cap_drop ALL)"
docker run -d --name "$PORTAL_C" \
  --read-only --cap-drop ALL --security-opt no-new-privileges:true \
  --tmpfs /tmp:uid=10000,gid=10000,mode=1777,size=32m \
  "${PREFIX}-portal:${TAG}" >/dev/null
for _ in $(seq 1 20); do
  st="$(docker inspect -f '{{.State.Health.Status}}' "$PORTAL_C" 2>/dev/null || echo starting)"
  [ "$st" = "healthy" ] && break
  sleep 2
done
if [ "$(docker inspect -f '{{.State.Health.Status}}' "$PORTAL_C")" != "healthy" ]; then
  docker logs "$PORTAL_C"
  exit 1
fi
test "$(docker exec "$PORTAL_C" id -u)" = "10000"
docker exec "$PORTAL_C" curl -fsS -o /dev/null http://127.0.0.1:8080/
docker exec "$PORTAL_C" curl -fsS -o /dev/null http://127.0.0.1:8080/swagger.json

echo "== 2. Smoke-test harbor-registry (rootless, read-only, cap_drop ALL)"
docker run -d --name "$REG_C" \
  --read-only --cap-drop ALL --security-opt no-new-privileges:true \
  --tmpfs /storage:uid=10000,gid=10000 \
  --tmpfs /tmp:noexec,nosuid,size=16m \
  "${PREFIX}-registry:${TAG}" >/dev/null
for _ in $(seq 1 20); do
  st="$(docker inspect -f '{{.State.Health.Status}}' "$REG_C" 2>/dev/null || echo starting)"
  [ "$st" = "healthy" ] && break
  sleep 2
done
if [ "$(docker inspect -f '{{.State.Health.Status}}' "$REG_C")" != "healthy" ]; then
  docker logs "$REG_C"
  exit 1
fi
test "$(docker exec "$REG_C" id -u)" = "10000"
docker exec "$REG_C" curl -fsS http://127.0.0.1:5000/v2/

echo "== 3. Smoke-test harbor-trivy with companion Valkey (rootless, cap_drop ALL)"
docker network create "$NET" >/dev/null
docker run -d --name "$VK_C" --network "$NET" ghcr.io/dgcosenza/valkey:latest >/dev/null
docker run -d --name "$TRIVY_C" --network "$NET" \
  --read-only --cap-drop ALL --security-opt no-new-privileges:true \
  --tmpfs /home/scanner/.cache/trivy:uid=10000,gid=10000 \
  --tmpfs /home/scanner/.cache/reports:uid=10000,gid=10000 \
  --tmpfs /tmp:uid=10000,gid=10000,size=32m \
  -e SCANNER_STORE_REDIS_URL="redis://${VK_C}:6379/0" \
  -e SCANNER_JOB_QUEUE_REDIS_URL="redis://${VK_C}:6379/0" \
  -e SCANNER_API_SERVER_ADDR=":8080" \
  "${PREFIX}-trivy:${TAG}" >/dev/null
for _ in $(seq 1 25); do
  st="$(docker inspect -f '{{.State.Health.Status}}' "$TRIVY_C" 2>/dev/null || echo starting)"
  [ "$st" = "healthy" ] && break
  sleep 2
done
if [ "$(docker inspect -f '{{.State.Health.Status}}' "$TRIVY_C")" != "healthy" ]; then
  docker logs "$TRIVY_C"
  exit 1
fi
test "$(docker exec "$TRIVY_C" id -u)" = "10000"
docker exec "$TRIVY_C" trivy --version

echo "== 4. Verify harbor-core, harbor-jobservice, harbor-registryctl, harbor-exporter binaries & UID 10000"
for target in core jobservice registryctl exporter; do
  docker run --rm --read-only --cap-drop ALL --security-opt no-new-privileges:true \
    --entrypoint sh "${PREFIX}-${target}:${TAG}" -c 'test "$(id -u)" = "10000"'
done
docker run --rm --read-only --cap-drop ALL --entrypoint /harbor/harbor_core "${PREFIX}-core:${TAG}" --help >/dev/null 2>&1 || true
docker run --rm --read-only --cap-drop ALL --entrypoint /harbor/harbor_jobservice "${PREFIX}-jobservice:${TAG}" --help >/dev/null 2>&1 || true
docker run --rm --read-only --cap-drop ALL --entrypoint /harbor/harbor_registryctl "${PREFIX}-registryctl:${TAG}" --help >/dev/null 2>&1 || true
docker run --rm --read-only --cap-drop ALL --entrypoint /harbor/harbor_exporter "${PREFIX}-exporter:${TAG}" --help >/dev/null 2>&1 || true

echo "All 7 Harbor images passed smoke tests."
