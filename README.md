# Terraform AWS Replicated Secure S3 Buckets

This module creates two [Invicton-Labs/secure-s3-bucket/aws](https://registry.terraform.io/modules/Invicton-Labs/secure-s3-bucket/aws/latest) modules and a [Invicton-Labs/secure-s3-bucket-replication/aws](https://registry.terraform.io/modules/Invicton-Labs/secure-s3-bucket-replication/aws/latest) module to replicate between them.

It does **not** support:
- Replication between buckets in different accounts
- Directory Buckets, Table Buckets, Vector Buckets, or anything else other than General-Purpose Buckets
- CloudTrail logging from an account other than where the buckets are
