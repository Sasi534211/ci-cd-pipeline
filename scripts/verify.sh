#!/usr/bin/env bash
# Verify the deployed topology and actual HTTP communication.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p evidence

docker ps --filter network=pipeline-status-network | tee evidence/docker-ps.txt
docker network inspect pipeline-status-network --format '{{range .Containers}}{{println .Name}}{{end}}' | tee evidence/docker-network.txt
docker inspect pipeline-status-app --format '{{json .HostConfig.PortBindings}}' | tee evidence/app-ports.json
docker inspect pipeline-status-proxy --format '{{json .HostConfig.PortBindings}}' | tee evidence/proxy-ports.json
docker inspect pipeline-status-proxy --format '{{json .Mounts}}' | tee evidence/proxy-mounts.json
docker exec pipeline-status-proxy nginx -t 2>&1 | tee evidence/nginx-config.txt

URL=$(terraform -chdir=terraform output -raw application_url)
curl --fail --silent --show-error --retry 10 --retry-all-errors --retry-delay 1 \
  --dump-header evidence/health-headers.txt "$URL/health" | tee evidence/health-response.json
echo
curl --fail --silent --show-error "$URL/" | tee evidence/home-response.json
echo
docker exec pipeline-status-proxy wget -qO- http://pipeline-status-app:5000/health | tee evidence/container-communication.json
echo
cat evidence/health-headers.txt

python3 - <<'PY' | tee evidence/runtime-result.txt
import json
from pathlib import Path

evidence = Path("evidence")
def read_json(name):
    return json.loads((evidence / name).read_text())

members = set((evidence / "docker-network.txt").read_text().split())
assert members == {"pipeline-status-app", "pipeline-status-proxy"}, members
assert not read_json("app-ports.json"), "Flask must have no published host port"
proxy_ports = read_json("proxy-ports.json")
assert proxy_ports["80/tcp"] == [{"HostIp": "127.0.0.1", "HostPort": "8080"}], proxy_ports
mounts = read_json("proxy-mounts.json")
assert any(m["Type"] == "bind" and m["Destination"] == "/etc/nginx/conf.d/default.conf"
           and not m["RW"] for m in mounts), mounts
expected = {"status": "healthy", "service": "pipeline-status"}
assert read_json("health-response.json") == expected
assert read_json("container-communication.json") == expected
assert read_json("home-response.json")["message"] == "CI/CD pipeline deployed successfully"
headers = (evidence / "health-headers.txt").read_text().lower()
assert "x-content-type-options: nosniff" in headers
assert "x-frame-options: deny" in headers
assert "referrer-policy: no-referrer" in headers
assert "x-request-id:" in headers
print("PASS: exactly two containers share the custom network")
print("PASS: Flask is private; only Nginx exposes 127.0.0.1:8080")
print("PASS: Nginx uses a read-only bind-mounted configuration")
print("PASS: proxy-to-Flask HTTP communication works by container name")
print("PASS: both application endpoints and four security headers verified")
PY
