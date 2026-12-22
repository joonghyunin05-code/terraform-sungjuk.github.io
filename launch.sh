#!/usr/bin/env bash
# After completing the six tasks and preparing terraform.tfvars.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
python3 scripts/check.py
bash scripts/vault.sh
ansible-playbook -i tests/hosts.yml site.yml --syntax-check --ask-vault-pass
bash scripts/local.sh
sub=$(az account show --query id -o tsv)
[[ -n $sub && $sub == "${ARM_SUBSCRIPTION_ID:?select the subscription first}" ]]
terraform init -input=false
terraform validate
terraform plan -input=false -out=create.tfplan
terraform show -json create.tfplan | python3 scripts/plan.py create
terraform show create.tfplan
rg=$(terraform console <<<'local.group_name' | tr -d '"')
[[ $rg == rg-tfa-score-* && $(az group exists -n "$rg") == false ]]
echo "Subscription $sub / Group $rg"
read -rp "배포 비용과 계획을 확인한 후 그룹명을 입력하세요 > " confirm
[[ "$confirm" == "$rg" ]]
terraform apply create.tfplan
bash scripts/connect.sh
ansible-playbook site.yml --ask-vault-pass -e test_crud=true
