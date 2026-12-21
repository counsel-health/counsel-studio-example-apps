terraform {
  # The bucket and its encryption key are not named here, because this
  # repository is public. terraform/tf.sh passes them to `init`.
  backend "s3" {
    key          = "counsel-studio-example-apps/demo/gcp/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }

  required_version = "1.14.3"
}
