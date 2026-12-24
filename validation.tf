module "assert_same_account" {
  source        = "Invicton-Labs/assertion/null"
  version       = "~>0.3.0"
  condition     = data.aws_caller_identity.a.account_id == data.aws_caller_identity.b.account_id
  error_message = "Replication may only be configured with this module for two buckets in the same AWS account."
}

module "assert_unique_ids" {
  source        = "Invicton-Labs/assertion/null"
  version       = "~>0.3.0"
  condition     = module.bucket_a.preconstructed_bucket_id != module.bucket_b.preconstructed_bucket_id
  error_message = "Your configuration parameters will result in both buckets having identical names."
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

data "aws_kms_key" "bucket_b" {
  count    = module.kms_key_arn_b_provided.one_if_provided
  provider = aws.b
  // Must look up the key in its own region
  region = split(":", var.kms_key_arn_b)[3]
  key_id = var.kms_key_arn_b
}

locals {
  // Whether we need key A to be a multi-region key
  needs_multi_region_key = (
    // If we're trying to create a replica for B
    var.create_replica_kms_key_b &&
    // And no key was provided specifically for B
    !module.kms_key_arn_b_provided.provided &&
    // And a key was provided for A (not a new one being created)
    module.kms_key_arn_a_provided.provided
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
  condition     = local.needs_multi_region_key ? try(data.aws_kms_key.bucket_a[0].multi_region_configuration[0].primary_key[0].arn == data.aws_kms_key.bucket_a[0].arn, false) : true
  error_message = "If the buckets are in different regions, a KMS key is provided for bucket A, and no key is provided or being created for bucket B, the key for bucket A must be a primary key (not a replica)."
}

// Ensure that we're not trying to create a replica in B of a non-customer-managed key in A
module "assert_no_b_replica_without_a_key" {
  source  = "Invicton-Labs/assertion/null"
  version = "~>0.3.0"
  // If we're not trying to create a replica in B, no problem
  condition = !var.create_replica_kms_key_b ? true : (
    // If we're specifying a source key for B, ensure it's customer-managed
    length(data.aws_kms_key.bucket_b) > 0 ? (
      // 
      data.aws_kms_key.bucket_b[0].key_manager == "CUSTOMER"
      ) : (
      // No key is being specified for B, which means we're using something from A
      // If A is getting a new key, that's fine, it will be customer-managed by definition
      var.create_new_kms_key_a ? true : (
        // Otherwise, ensure that the key for A is customer-managed
        length(data.aws_kms_key.bucket_a) == 0 ? false : (
          data.aws_kms_key.bucket_a[0].key_manager == "CUSTOMER"
        )
      )
    )
  )
  error_message = "If `create_replica_kms_key_b` is true, the source key must be customer-managed."
}
