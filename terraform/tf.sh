#!/usr/bin/env bash
#
# Run Terraform in one of the roots under environments/.
#
#   ./tf.sh <root> <terraform args...>      e.g. ./tf.sh demo/gcp plan
#
# State is in an S3 bucket in the AWS account that holds Counsel's Terraform
# state, and the root's inputs are in Secrets Manager in the same account.
# Neither is named in this public repository: the script finds the bucket and
# its encryption key through your AWS profile and passes them to `init`, and
# exports the inputs as TF_VAR_*. Google credentials are your own: run
# `gcloud auth application-default login` first.
#
# Expects:
#   TF_STATE_PROFILE   AWS profile for the Terraform state account
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "usage: $0 <root> <terraform args...>" >&2
  exit 2
fi

root="$1"
shift

terraform_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root_dir="$terraform_dir/environments/$root"
secret_id="terraform/counsel-studio-example-apps/$root"

if [ ! -d "$root_dir" ]; then
  echo "No such root: environments/$root" >&2
  exit 2
fi

if [ -z "${TF_STATE_PROFILE:-}" ]; then
  echo "Set TF_STATE_PROFILE to your AWS profile for the Terraform state account." >&2
  exit 2
fi
state_profile="$TF_STATE_PROFILE"

# The Google provider would fail on every resource with an expired login, so
# check once here. Skipped when credentials are passed in the environment.
case "$1" in
  plan | apply | destroy | import | refresh)
    if [ -z "${GOOGLE_OAUTH_ACCESS_TOKEN:-}${GOOGLE_CREDENTIALS:-}${GOOGLE_APPLICATION_CREDENTIALS:-}" ] &&
      ! gcloud auth application-default print-access-token >/dev/null 2>&1; then
      echo "No valid Google credentials. Run: gcloud auth application-default login" >&2
      exit 1
    fi
    ;;
esac

secret_error="$(mktemp)"
trap 'rm -f "$secret_error"' EXIT

if ! inputs="$(aws secretsmanager get-secret-value \
  --profile "$state_profile" \
  --region us-east-1 \
  --secret-id "$secret_id" \
  --query SecretString \
  --output text 2>"$secret_error")"; then
  cat "$secret_error" >&2
  echo "Could not read the inputs at $secret_id with the AWS profile $state_profile." >&2
  exit 1
fi

while IFS= read -r name; do
  # Command substitution drops trailing newlines, so print a sentinel after the
  # value and strip it: an input must reach Terraform exactly as stored.
  value="$(jq -j --arg name "$name" '.[$name] | if type == "string" then . else tojson end' <<<"$inputs" && printf x)"
  value="${value%x}"
  export "TF_VAR_$name=$value"
done < <(jq -r 'keys[]' <<<"$inputs")

args=("$@")
if [ "${args[0]}" = "init" ]; then
  account_id="$(aws sts get-caller-identity --profile "$state_profile" --query Account --output text)"
  kms_key_arn="$(aws kms describe-key --profile "$state_profile" --region us-east-1 \
    --key-id alias/terraform-state --query KeyMetadata.Arn --output text)"
  args+=(
    "-backend-config=profile=$state_profile"
    "-backend-config=bucket=counsel-terraform-state-$account_id"
    "-backend-config=kms_key_id=$kms_key_arn"
  )
fi

exec terraform -chdir="$root_dir" "${args[@]}"
