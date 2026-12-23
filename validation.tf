module "assert_same_account" {
  source        = "Invicton-Labs/assertion/null"
  version       = "~>0.3.0"
  condition     = data.aws_caller_identity.a.account_id == data.aws_caller_identity.b.account_id
  error_message = "Replication may only be configured with this module for two buckets in the same AWS account."
}

module "kms_key_arn_a_provided" {
  source  = "Invicton-Labs/input-provided/null"
  version = "~>0.2.0"
  input   = var.kms_key_arn_a
}
module "kms_key_arn_b_provided" {
  source  = "Invicton-Labs/input-provided/null"
  version = "~>0.2.0"
  input   = var.kms_key_arn_b
}

data "aws_kms_key" "bucket_a" {
  count    = module.kms_key_arn_a_provided.one_if_provided
  provider = aws.a
  // Must look up the key in its own region
  region = split(":", var.kms_key_arn_a)[3]
  key_id = var.kms_key_arn_a
}

locals {
  // Whether we need key A to be a multi-region key
  // If there was no key provided for bucket A, then no
  needs_multi_region_key = length(data.aws_kms_key.bucket_a) == 0 ? false : (
    // If the buckets are in the same region, then no
    local.region_a == local.region_b ? false : (
      // If a key was provided for bucket B, then no
      module.kms_key_arn_b_provided.provided ? false : (
        // If we're not creating a new key for bucket B, then yes, otherwise no
        !var.create_new_kms_key_b
      )
    )
  )
}

module "assert_kms_key_multi_region" {
  source  = "Invicton-Labs/assertion/null"
  version = "~>0.3.0"
  // If no key for bucket A is provided, no problem
  condition     = local.needs_multi_region_key ? data.aws_kms_key.bucket_a[0].multi_region : true
  error_message = "If the buckets are in different regions, a KMS key is provided for bucket A, and no key is provided or being created for bucket B, the key for bucket A must be multi-region."
}

module "assert_kms_key_a_is_primary" {
  source  = "Invicton-Labs/assertion/null"
  version = "~>0.3.0"
  // If we don't need to create a replica, no problem
  // Otherwise, ensure the key that was provided is the primary, not a replica itself
  condition     = local.needs_multi_region_key ? data.aws_kms_key.bucket_a[0].multi_region_configuration[0].primary_key[0].arn == data.aws_kms_key.bucket_a[0].arn : true
  error_message = "If the buckets are in different regions, a KMS key is provided for bucket A, and no key is provided or being created for bucket B, the key for bucket A must be a primary key (not a replica)."
}
