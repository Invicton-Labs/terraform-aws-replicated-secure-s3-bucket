locals {
  assertion_checks = [
    module.assert_same_account,
    module.assert_kms_key_multi_region,
    module.assert_kms_key_a_is_primary,
    module.assert_no_b_replica_without_a_key,
    module.assert_unique_ids,
  ]
}

module "bucket_a" {
  # source  = "Invicton-Labs/secure-s3-bucket/aws"
  # version = "~>0.4.0"
  source = "../terraform-aws-secure-s3-bucket"
  providers = {
    aws = aws.a
  }
  // This is just a fancy way of preventing anything from being created
  // until all of the checks are done, without preventing the predetermined bucket ARN/ID
  // from being returned.
  force_destroy          = local.assertion_checks == null ? null : var.force_destroy_a
  region                 = local.region_a
  use_reserved_namespace = var.use_reserved_namespace_a
  // Versioning always required for replication
  versioned                     = true
  name                          = var.name_a
  mfa_delete_enabled            = var.mfa_delete_enabled_a
  mfa_delete_serial_number      = var.mfa_delete_serial_number_a
  mfa_delete_token_code         = var.mfa_delete_token_code_a
  bucket_policy_json_documents  = concat(var.bucket_policy_json_documents_a, var.bucket_policy_json_documents_both)
  kms_key_arn                   = var.kms_key_arn_a
  create_new_kms_key            = var.create_new_kms_key_a
  create_replica_kms_key        = var.create_replica_kms_key_a
  kms_key_policy_json_documents = concat(var.kms_key_policy_json_documents_a, var.kms_key_policy_json_documents_both)
  enable_transfer_acceleration  = var.enable_transfer_acceleration_a
  block_public_acls             = var.block_public_acls_a
  block_public_policy           = var.block_public_policy_a
  ignore_public_acls            = var.ignore_public_acls_a
  restrict_public_buckets       = var.restrict_public_buckets_a
  object_ownership              = var.object_ownership_a
  append_region_suffix          = var.append_region_suffix_a
  object_lock_config            = var.object_lock_config_a
  encryption_algorithm          = var.encryption_algorithm
  cors_rules                    = var.cors_rules_a
  cloudtrails                   = var.cloudtrails_a
  enable_shield_drt_access      = var.enable_shield_drt_access_a
  tags_s3_bucket                = var.tags_s3_bucket_a
}

module "bucket_b" {
  # source  = "Invicton-Labs/secure-s3-bucket/aws"
  # version = "~>0.4.0"
  source = "../terraform-aws-secure-s3-bucket"
  providers = {
    aws = aws.b
  }
  // This is just a fancy way of preventing anything from being created
  // until all of the checks are done, without preventing the predetermined bucket ARN/ID
  // from being returned.
  force_destroy = local.assertion_checks == null ? null : local.var_force_destroy_b
  region        = local.region_b
  // This is just a fancy way of preventing anything from being created
  // until all of the checks are done, without preventing the predetermined bucket ARN/ID
  // from being returned.
  use_reserved_namespace = local.var_use_reserved_namespace_b
  // Versioning always required for replication
  versioned                     = true
  name                          = local.var_name_b
  encryption_algorithm          = var.encryption_algorithm
  mfa_delete_enabled            = local.var_mfa_delete_enabled_b
  mfa_delete_serial_number      = local.var_mfa_delete_serial_number_b
  mfa_delete_token_code         = local.var_mfa_delete_token_code_b
  bucket_policy_json_documents  = concat(var.bucket_policy_json_documents_b, var.bucket_policy_json_documents_both)
  kms_key_arn                   = local.b_kms_key_arn
  create_new_kms_key            = var.create_new_kms_key_b
  create_replica_kms_key        = var.create_replica_kms_key_b
  kms_key_policy_json_documents = concat(var.kms_key_policy_json_documents_b, var.kms_key_policy_json_documents_both)
  enable_transfer_acceleration  = local.var_enable_transfer_acceleration_b
  block_public_acls             = local.var_block_public_acls_b
  block_public_policy           = local.var_block_public_policy_b
  ignore_public_acls            = local.var_ignore_public_acls_b
  restrict_public_buckets       = local.var_restrict_public_buckets_b
  object_ownership              = local.var_object_ownership_b
  append_region_suffix          = local.var_append_region_suffix_b
  object_lock_config            = local.var_object_lock_config_b
  cors_rules                    = local.var_cors_rules_b
  cloudtrails                   = var.cloudtrails_b
  enable_shield_drt_access      = local.var_enable_shield_drt_access_b
  tags_s3_bucket                = var.tags_s3_bucket_b
}

module "replication" {
  # source  = "Invicton-Labs/secure-s3-bucket-replication/aws"
  # version = "~>0.2.3"
  source = "../terraform-aws-secure-s3-bucket-replication"
  providers = {
    aws.a = aws.a
    aws.b = aws.b
  }
  depends_on = [
    module.bucket_a.complete,
    module.bucket_b.complete,
  ]
  bucket_a_module      = module.bucket_a
  bucket_b_module      = module.bucket_b
  replicate_a_to_b     = var.replicate_a_to_b
  replicate_b_to_a     = var.replicate_b_to_a
  a_to_b_rules         = var.a_to_b_rules
  b_to_a_rules         = var.b_to_a_rules
  tags_iam_role_a_to_b = var.tags_iam_role_a_to_b
  tags_iam_role_b_to_a = var.tags_iam_role_b_to_a
}
