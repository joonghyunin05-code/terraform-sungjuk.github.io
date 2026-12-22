#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/inventory.py
rg=$(terraform output -raw resource_group)
[[ -n ${ARM_SUBSCRIPTION_ID:-} && $(az account show --query id -o tsv) == "$ARM_SUBSCRIPTION_ID" ]]
for h in web db; do
 echo "ubuntu-$h"
 az vm run-command invoke -g "$rg" -n "ubuntu-$h" --command-id RunShellScript --scripts 'for f in /etc/ssh/ssh_host_*_key.pub; do ssh-keygen -lf "$f"; done' --query 'value[0].message' -o tsv
 ssh -F .run/ssh.conf "score-$h" 'hostname; sudo -n true'
done
ansible-inventory --graph
ansible all -m ansible.builtin.ping
