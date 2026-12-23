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
  region   = local.region_a
  key_id   = var.kms_key_arn_a
}

module "assert_kms_key_multi_region" {
  source  = "Invicton-Labs/assertion/null"
  version = "~>0.3.0"
  // If no key for bucket A is provided, no problem
  condition = length(data.aws_kms_key.bucket_a) == 0 ? true : (
    // If they're in the same region, no problem
    local.region_a == local.region_b ? true : (
      // If a separate key was provided for bucket B, no problem
      module.kms_key_arn_b_provided.provided ? true : (
        // If a new key will be created for bucket B, no problem
        var.create_new_kms_key_b ? true : (
          // If the key for bucket A is multi-region, no problem, we can create a replica
          data.aws_kms_key.bucket_a[0].multi_region
        )
      )
    )
  )
  error_message = "If the buckets are in different regions, a KMS key is provided for bucket A, and no key is provided or being created for bucket B, the key for bucket A must be multi-region."
}
