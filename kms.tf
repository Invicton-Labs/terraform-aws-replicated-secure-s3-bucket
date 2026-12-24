locals {
  // This is the key that was either used by / created for Bucket A, or that bucket A created a replica from.
  a_primary_kms_key_arn = var.create_replica_kms_key_a ? var.kms_key_arn_a : module.bucket_a.kms_key_arn

  // This is the region of the key that was either used by / created for Bucket A, or that bucket A created a replica from.
  a_primary_kms_key_region = local.a_primary_kms_key_arn != null ? split(":", local.a_primary_kms_key_arn)[3] : null

  // The key to use for bucket B
  // If a new new key is being created, don't specify a key
  b_kms_key_arn = var.create_new_kms_key_b ? null : (
    // Otherwise, if a key was explicitly provided for bucket B, use that
    module.kms_key_arn_b_provided.provided ? var.kms_key_arn_b : (
      // Otherwise, if we explicitly want a replica, use the primary key that A used or replicated a key from
      var.create_replica_kms_key_b ? local.a_primary_kms_key_arn : (
        // Otherwise, do not provide a key (use the AWS default "alias/aws/s3" key)
        null
      )
    )
  )
}
