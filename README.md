# aws-terraform-lab

AWS infrastructure built with **Terraform**, with a **secure-by-default** baseline: private networking, no SSH, least-privilege IAM, encryption at rest and in transit, and secrets kept out of code.

Three independent root modules:

| Module | What it builds |
|---|---|
| `/` (root) | VPC, NAT, EC2 app server (SSM access), S3 bucket, PostgreSQL RDS |
| `serverless-lab/` | Event-driven pipeline: SNS → SQS → Lambda, with a dead-letter queue |
| `ecr-lab/` | Container registry with scan on push, immutable tags and a lifecycle policy |

## Architecture

```mermaid
flowchart LR
  subgraph AWS["AWS · eu-central-1"]
    subgraph VPC["VPC 10.0.0.0/16"]
      subgraph PUB["Public subnet · 1a"]
        NAT["NAT Gateway"]
      end
      subgraph PRIV["Private subnets · 1a + 1b"]
        EC2["EC2 app server<br/>IMDSv2 · encrypted disk<br/>no public IP"]
        RDS[("RDS PostgreSQL<br/>encrypted · TLS enforced<br/>not public")]
      end
      S3GW["S3 gateway endpoint"]
    end
    IGW["Internet Gateway"]
    SSM["Systems Manager<br/>Session Manager"]
    SM["Secrets Manager<br/>DB password"]
    S3[("S3 bucket<br/>SSE-KMS · versioning<br/>TLS-only policy")]
  end

  Admin(["Engineer"]) -- "aws ssm start-session<br/>(no SSH, no open ports)" --> SSM --> EC2
  EC2 -- "TCP 5432<br/>SG → SG rule only" --> RDS
  EC2 -- "GetSecretValue<br/>(this secret only)" --> SM
  EC2 --> S3GW --> S3
  EC2 -- "outbound updates" --> NAT --> IGW
```

```mermaid
flowchart LR
  P(["Producer"]) --> SNS["SNS topic<br/>lab-order-placed"]
  SNS -- "raw message delivery" --> Q["SQS queue<br/>visibility 60s"]
  Q -- "event source mapping" --> L["Lambda<br/>python3.12"]
  Q -. "after 2 failed attempts" .-> DLQ["SQS DLQ<br/>14-day retention"]
  DLQ -. "redrive after the fix" .-> Q
  L --> CW["CloudWatch Logs"]
```

## Security decisions

| Area | Decision | Why |
|---|---|---|
| **Access** | EC2 reachable only through **SSM Session Manager** | No SSH keys to manage, no inbound ports, every session is logged |
| **Network** | App and database in **private subnets**, no public IPs | Nothing is reachable from the internet; outbound only through NAT |
| **Database** | RDS security group allows **port 5432 from the app security group only** | Access follows the workload, not an IP range |
| **Secrets** | `manage_master_user_password = true` | RDS generates the password in **Secrets Manager**; it never appears in code or variables |
| **IAM** | EC2 role can read **one secret ARN only**; a separate `ReadOnlyAuditor` role | Least privilege, separation of duties |
| **Instance** | **IMDSv2 required**, hop limit 1, encrypted root volume | Blocks SSRF-style credential theft and access from containers |
| **S3** | **SSE-KMS** with Bucket Keys, versioning, **Block Public Access**, bucket policy that **denies non-HTTPS** requests | Encryption at rest and in transit, no accidental public exposure |
| **S3 lifecycle** | `logs/` → Glacier Deep Archive after 30 days, deleted after 7 years; `tmp/` deleted after 3 days; incomplete uploads aborted | Cost control and retention as code |
| **Messaging** | SQS queue policy allows `SendMessage` **only from this SNS topic** (`aws:SourceArn`) | No other service or account can write to the queue |
| **Registry** | ECR **scan on push**, **immutable tags**, keep last 5 images | Known CVEs are visible on push; a tag always points to the same image |
| **State** | `*.tfstate`, `*.tfvars`, plan files and build artifacts are git-ignored | State can contain secrets and must never be committed |

## Repository layout

```
providers.tf, versions.tf    provider and version constraints
network.tf                   VPC, subnets, IGW, NAT, route tables, S3 gateway endpoint
security.tf                  app security group
iam.tf                       ReadOnlyAuditor role, EC2 role + instance profile for SSM
compute.tf                   EC2 app server (Amazon Linux 2023)
s3.tf                        bucket, encryption, versioning, public access block, lifecycle, policy
rds.tf                       DB subnet group, DB security group, PostgreSQL, secret-read policy
outputs.tf                   db_address, db_secret_arn, app_instance_id
serverless-lab/              SNS, SQS + DLQ, Lambda (handler.py), event source mapping
ecr-lab/                     ECR repository and lifecycle policy
```

## Usage

Requires Terraform ≥ 1.15 and AWS credentials for an account you own.

```bash
terraform init
terraform plan -out=tfplan
terraform apply tfplan

# connect to the app server, without SSH
aws ssm start-session --target "$(terraform output -raw app_instance_id)"

# clean up (NAT Gateway and RDS cost money while running)
terraform destroy
```

Each sub-lab is its own root module: run the same commands inside `serverless-lab/` or `ecr-lab/`.

## What I would add next

- Remote state in S3 with locking, instead of local state
- RDS Multi-AZ and deletion protection for anything beyond a lab
- CI on pull requests: `terraform fmt -check`, `validate`, `plan`, and a security scan (tfsec / Checkov)
- Customer managed KMS keys where key policy control is needed
