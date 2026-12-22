#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3.12 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
ansible-galaxy collection install -r requirements.yml -p ./collections
ansible --version
ansible-galaxy collection list ansible.mysql
echo '현재 터미널에서 source .venv/bin/activate 실행'
