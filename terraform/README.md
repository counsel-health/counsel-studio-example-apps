# Terraform

Terraform manages the GCP infra for the demo apps. Nothing runs it automatically: no workflow plans or applies, so every change is planned and applied from a laptop with `terraform/tf.sh`.

| Root | What it manages |
| --- | --- |
| `environments/demo/gcp` | The demo apps' GCP project |

## What Terraform owns

- The 2 Cloud Run services, their public access, and their custom domains.
- The `embedded-demo` Artifact Registry repository.
- The GitHub Actions deploy account, its roles, and the Workload Identity pool.
- The Doppler sync account.

Terraform does not own these items:

- The container image of each service. The CD workflows set the image, and Terraform ignores image changes.
- The `doppler-gsm-sync*` secrets. Doppler writes them.
- The PR preview services. `pr-preview.yml` creates and deletes them.

## Change the infra

Edit the `services` variable in `environments/demo/gcp/variables.tf` to change CPU, memory, instance limits, concurrency, or secrets.

1. Open a PR. `ci-terraform.yml` checks the format and validates the config.
2. Run `./tf.sh demo/gcp plan` on the branch and read the plan. Do not paste it into the PR: see [Public logs](#public-logs).
3. Merge the PR.
4. Pull `main`, run the plan again, and run `./tf.sh demo/gcp apply` if the plan is the one you reviewed.

Apply from `main` only. State has one copy, so an apply from a branch that lacks someone else's merged change would undo that change. `tf.sh` refuses `apply`, `destroy` and `import` unless the checkout is clean and on the latest `main`. Set `TF_APPLY_FROM_BRANCH=1` to override it on purpose.

## Run Terraform locally

Terraform runs as you, so you need access to the GCP project, and to the AWS account that holds Counsel's Terraform state. That account has the S3 bucket with the state and a Secrets Manager secret with the root's inputs.

You need the Terraform version in `.terraform-version`, `jq`, the AWS CLI and `gcloud`. Sign in to both clouds, and set `TF_STATE_PROFILE` to your AWS profile for the state account:

```bash
export TF_STATE_PROFILE=<your profile>
aws sso login --profile "$TF_STATE_PROFILE"
gcloud auth application-default login
```

Run every command through `tf.sh`, with the root as the first argument:

```bash
cd terraform
./tf.sh demo/gcp init
./tf.sh demo/gcp plan
./tf.sh demo/gcp apply
```

`tf.sh` refuses to run while a `terraform.tfvars` or `*.auto.tfvars` file is in the root's directory, because Terraform would use it in place of the stored inputs.

In a checkout that was initialised against Terraform Cloud, run `./tf.sh demo/gcp init -reconfigure` once. Do not use `-migrate-state`: it offers to copy the old Terraform Cloud state over the state in S3.

If a plan fails with a 403 that mentions a quota project, run `gcloud auth application-default set-quota-project <project id>`.

To save a plan, name the file `*.tfplan`, which Git ignores. A plan file holds live values and must not be committed.

`tf.sh` does two things that plain `terraform` cannot:

- On `init`, it looks up the state bucket and its encryption key through your AWS profile. This repository is public, so `terraform.tf` does not name them.
- On every command, it reads the secret `terraform/counsel-studio-example-apps/<root>` and exports each key as a `TF_VAR_*` variable. The secret is a JSON object keyed by variable name. For `demo/gcp` it holds `gcp_project_id`.

## Public logs

This repository and its Actions logs are public. A plan prints live env values and account emails. No workflow in this repository runs a plan or an apply, and none holds credentials for the state. Keep plan output out of PRs, issues and workflow logs.
