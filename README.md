# Pipeline Status Service

CIS 4930 — Terraform & Docker IaC and CI/CD Pipeline Integration

## Purpose

Option 1: Secure Web Application. Terraform provisions a bridge network containing exactly two Docker containers: a Flask status API and an Nginx reverse proxy. The private API has no published port. Nginx forwards requests to the API by container name and publishes only `127.0.0.1:8080`. Its configuration is bind-mounted read-only and adds security headers and a request ID.

This represents a common industry pattern: separate public-facing proxy and private application service, declarative infrastructure, and automated verification.

## Architecture

```text
HTTP client -> 127.0.0.1:8080 -> Nginx :80 -> Flask :5000
                                 |             |
                                 +--- custom --+
                                      network
```

## Deploy and test locally

Use a Bash-compatible terminal, Python 3, Terraform 1.6+, and a running Docker daemon using Linux containers. Docker Desktop users on Windows can use a Docker-enabled WSL distribution.

```sh
python3 -m pip install -r requirements.txt
python3 -m unittest discover -s tests -v
bash scripts/deploy.sh
```

The deployment script builds the app, initializes and validates Terraform, plans and applies, verifies both containers, tests the HTTP response and security headers, and checks that the second Terraform plan has no changes. Evidence is written to `evidence/`.

To clean up after collecting evidence:

```sh
export TF_VAR_app_image_id="$(docker image inspect pipeline-status:local --format '{{.Id}}')"
terraform -chdir=terraform destroy -auto-approve
docker ps
```

## CI/CD

Pushing to `main` automatically starts **CI/CD Docker Deployment** in GitHub Actions. The workflow installs dependencies, runs unit tests, builds an image, uses Terraform to deploy it with Nginx to the Docker daemon on the GitHub-hosted Ubuntu runner, checks the application and infrastructure, performs a no-change plan, and destroys the temporary resources.

The deployment uses the runner's own local Docker daemon. No AWS account or external deployment host is used. The service is available during the workflow and is cleaned up afterward, not hosted permanently.

Open the repository's **Actions** tab to inspect the completed workflow and download the **pipeline-verification** artifact for its genuine deployment and testing output.
