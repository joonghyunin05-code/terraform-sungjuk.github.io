#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cp model.tf "$d/"
cp tests/network.hcl "$d/network.tftest.hcl"
terraform -chdir="$d" init -backend=false -input=false
terraform -chdir="$d" test -no-color
