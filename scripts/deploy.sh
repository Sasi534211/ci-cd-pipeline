#!/usr/bin/env bash
# Build and provision the two-container infrastructure; collect evidence before cleanup.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p evidence

terraform version | tee evidence/terraform-version.txt
docker version | tee evidence/docker-version.txt
docker ps | tee evidence/docker-before.txt
docker build --tag pipeline-status:local . 2>&1 | tee evidence/docker-build.txt
export TF_VAR_app_image_id="$(docker image inspect pipeline-status:local --format '{{.Id}}')"
terraform -chdir=terraform init -input=false -no-color | tee evidence/terraform-init.txt
terraform -chdir=terraform fmt
terraform -chdir=terraform validate -no-color | tee evidence/terraform-validate.txt
terraform -chdir=terraform plan -input=false -no-color -out=deployment.tfplan | tee evidence/terraform-plan.txt
terraform -chdir=terraform apply -input=false -no-color deployment.tfplan | tee evidence/terraform-apply.txt
terraform -chdir=terraform output -no-color | tee evidence/terraform-output.txt
terraform -chdir=terraform state list | tee evidence/terraform-state.txt
bash scripts/verify.sh
# -detailed-exitcode returns 2 if Terraform detects any infrastructure changes.
terraform -chdir=terraform plan -input=false -no-color -detailed-exitcode | tee evidence/terraform-no-changes.txt
echo "Second Terraform plan returned 0 (no changes)."
echo "Run: terraform -chdir=terraform destroy -auto-approve -var app_image_id=$TF_VAR_app_image_id"
