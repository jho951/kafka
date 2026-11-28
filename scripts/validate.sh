#!/bin/sh
set -eu
ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
for SCRIPT in "$ROOT_DIR"/scripts/*.sh; do sh -n "$SCRIPT"; done
sh -n "$ROOT_DIR/deploy/ec2/deploy.sh"
"$ROOT_DIR/scripts/run.docker.sh" config dev
ENV_FILE="$ROOT_DIR/env.docker.prod.example" "$ROOT_DIR/scripts/run.docker.sh" config prod
docker compose --env-file "$ROOT_DIR/deploy/ec2/.env.production.example" -f "$ROOT_DIR/deploy/ec2/docker-compose.yml" config --quiet
ENV_FILE="$ROOT_DIR/deploy/ec2/.env.production.example" "$ROOT_DIR/deploy/ec2/deploy.sh" config
python3 - "$ROOT_DIR" <<'PY'
import json
import subprocess
import sys
from pathlib import Path

root = Path(sys.argv[1])
def config(env, files):
    command = ['docker', 'compose', '--env-file', str(root / env), '-p', 'kafka-service-prod']
    for name in files:
        command.extend(['-f', str(root / name)])
    return json.loads(subprocess.check_output(command + ['config', '--format', 'json']))

prod = config('env.docker.prod.example', ['docker/compose.yml', 'docker/prod/compose.yml'])
ec2 = config('deploy/ec2/.env.production.example', ['deploy/ec2/docker-compose.yml'])
assert prod == ec2, 'prod와 EC2 배포 설정이 일치하지 않습니다.'
assert prod['services']['kafka']['ports'][0]['host_ip'] == '10.0.1.10'
assert prod['services']['kafka']['environment']['KAFKA_AUTO_CREATE_TOPICS_ENABLE'] == 'false'
assert len(prod['services']['kafka']['ports']) == 1, 'controller listener는 host에 공개하지 않습니다.'
PY
echo "Shell 및 dev/prod/EC2 Compose 설정 검증 통과"
