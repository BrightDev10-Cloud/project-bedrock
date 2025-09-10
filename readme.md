## 🚀 InnovateMart Project Bedrock: EKS App Deployment

### Overview

This guide provides instructions to deploy a sample retail app on the cloud using Amazon EKS and Terraform.

### Project Setup Checklist

✅ AWS Account (with administrator access)

✅ Install AWS CLI

✅ Install Terraform

✅ Install kubectl

✅ Git & GitHub Account

✅ Clone the app code

## Step 1: Get Your Tools Ready

- Download and install AWS CLI, Terraform, and kubectl on your computer.

- Create an account on GitHub.
- ![alt text](image.png)

## Step 2: Set Up AWS Credentials

- Log in to AWS Console and create a new IAM User for Terraform (with "AdministratorAccess" "S3 user/role has full read/write access to s3 backend bucket.").
- ![alt text](image-1.png)

- On your computer, open Terminal/Command Prompt and run:

- ```bash
  aws configure
  ```

- Enter your new IAM Access Key and Secret Key, and choose your AWS region (e.g., us-east-1).
- Default Output format (JSON)
- ![alt text](image-2.png)

## Step 3: Write Terraform Code (IaC)

### Create Terraform state bucket and dynamodb state lock table for remote state storage

- Create a folder `bootstrap-backend` outside the main project
  folder.
- Inside that "bootstrap-backend" folder create a main.tf file with the following content:
- ```bash

    terraform {
      required_providers {
        aws = {
          source  = "hashicorp/aws"
          version = "5.58.0"
        }
      }
    }

    provider "aws" {
      region = "us-east-1"
    }

    # A new S3 bucket resource without the 'versioning' argument
    resource "aws_s3_bucket" "tf_state" {
      bucket = "tf-state-abdulazeez"
    }

    # The new resource for S3 bucket versioning
    resource "aws_s3_bucket_versioning" "tf_state" {
      bucket = aws_s3_bucket.tf_state.id
      versioning_configuration {
        status = "Enabled"
      }
    }

    resource "aws_dynamodb_table" "tf_lock" {
      name           = "your-tf-state-lock-table"
      billing_mode   = "PAY_PER_REQUEST"
      hash_key       = "LockID"

      attribute {
        name = "LockID"
        type = "S"
      }
    }

  ```

  - Open Your Terminal CD into bootstrap-backend/ directory
  - Once inside the folder, type the following command:

  ```bash
      Terraform init
      Terraform plan
      Terraform apply
  ```

  ![alt text](image-4.png)

  - Take note of the names of the s3 bucket and the dynamodb table and update the provider.tf file in the main project folder (terraform/ directory) to bind the remote backend to our terraform project.

## Provision Infra with terraform

- In your project folder, create a terraform/ directory. Add these files:

- provider.tf: Configure your AWS provider.

- main.tf: Defines your VPC, subnets, and EKS cluster.

- variables.tf: For customizing input variables.
- Example main.tf:

  ```bash

        module "vpc" {
        source  = "terraform-aws-modules/vpc/aws"
        version = "5.5.0"
        name    = "bedrock-vpc"
        cidr    = var.vpc_cidr

        azs             = ["${var.region}a", "${var.region}b", "${var.region}c"]
        public_subnets  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
        private_subnets = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]

        enable_nat_gateway = true
        single_nat_gateway = true

        tags = {
            Terraform = "true"
            Environment = "dev"
        }
        }


        module "eks" {
        source  = "terraform-aws-modules/eks/aws"
        version = "20.31.0"
        cluster_name    = var.eks_cluster_name
        cluster_version = "1.29" # Specify preferred version

        cluster_endpoint_public_access = true
        enable_cluster_creator_admin_permissions = true

        vpc_id     = module.vpc.vpc_id
        subnet_ids = module.vpc.private_subnets

        eks_managed_node_groups = {
            default = {
            instance_types = ["t3.medium"]
            min_size       = 1
            max_size       = 3
            desired_size   = 2
            }
        }

        tags = {
            Environment = "dev"
            Terraform   = "true"
        }
        }

        # RDS for MySQL example
        resource "aws_db_subnet_group" "main" {
        name       = "bedrock-rds-subnet-group"
        subnet_ids = module.vpc.private_subnets
        }

        resource "aws_db_instance" "mysql" {
        allocated_storage    = 20
        engine               = "mysql"
        engine_version       = "8.0"
        instance_class       = "db.t3.micro"
        db_name              = "bedrockcatalog"
        username             = var.db_username
        password             = var.db_password
        db_subnet_group_name = aws_db_subnet_group.main.name
        vpc_security_group_ids = [module.vpc.default_security_group_id]
        skip_final_snapshot  = true
        }

        # DynamoDB table for carts
        resource "aws_dynamodb_table" "carts" {
        name         = "bedrock-carts"
        billing_mode = "PAY_PER_REQUEST"
        hash_key     = "cart_id"

        attribute {
            name = "cart_id"
            type = "S"
        }

        tags = {
            Name        = "bedrock-carts"
            Environment = "dev"
        }
        }
  ```

  - Sample provider.tf file:

  ```bash
      terraform {
        required_version = ">= 1.3"
        required_providers {
          aws = {
            source  = "hashicorp/aws"
            version = ">= 5.0"
          }
        }
        backend "s3" {
          bucket         = "tf-state-abdulazeez"
          key            = "project-bedrock/terraform.tfstate"
          region         = "us-east-1"
          dynamodb_table = "your-tf-state-lock-table"
          encrypt        = true
        }
      }

      provider "aws" {
        region = var.region
      }

  ```

- Edit variables (change region, etc.) as needed.

## Step 4: Run Terraform to Create AWS Infrastructure

- Open your terminal in the terraform/ folder, then run:

  ```bash
  terraform init
  terraform plan
  terraform apply
  ```

- ![alt text](image-3.png)
- ![alt text](image-5.png)

- Terraform will show you what it’s planning to build. Confirm (type yes) to create everything.

- After several minutes, Terraform finishes and shows your new EKS cluster details.

## Step 5: Deploy the Retail Store App

- Configure your local Kubernetes access:

```bash
aws eks update-kubeconfig --region us-east-1 --name bedrock-eks
kubectl get nodes   # Should show your cluster nodes!
```

- Go to the cloned sample app folder. Use the ready-made manifests:

```bash
kubectl apply -f manifests/
```

- Check services and pods:

```bash
kubectl get pods -A
kubectl get svc -A
```

- If everything is running, your app is live!.

### Step 6: Set Up Developer Read-Only Access

- In AWS Console IAM, create a new user for developers.

- Assign “AmazonEKS_ReadOnlyAccess” policy.

- Give developer these credentials privately (never in public code).

- In EKS, set up a Kubernetes "Role" for read-only and bind it to their IAM user.

```
Tip: Document instructions for developers in a doc or email (how to use their credentials and check cluster status)
```

### Step 7: Automate Everything with GitHub Actions

- In your GitHub repo, go to .github/workflows/ and create a file named terraform.yml.

- Example workflow:

```bash
name: 'Terraform CI/CD'
on:
  push:
    branches: [ main, feature/* ]
jobs:
  terraform:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout Repo
        uses: actions/checkout@v3
      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v2
      - name: Terraform Init/Plan
        run: terraform init && terraform plan
      - name: Terraform Apply
        if: github.ref == 'refs/heads/main'
        run: terraform apply -auto-approve
```

- Add your AWS credentials securely in GitHub “Actions Secrets”; never hard-code secrets.

- Now, any code changes can trigger infrastructure updates—automatically!

### Extra: Advanced Features

### Step 8: Create RDS (PostgreSQL/MySQL) in AWS RDS via AWS Console

- Go to AWS Console → RDS → 'Create database'.

- Select engine ("PostgreSQL" for orders, "MySQL" for catalog).

- Set DB name, username, password, and choose the same VPC as your EKS cluster.

- Set Public access: No (for security).

- Under Connectivity: Add a security group rule that allows inbound traffic from your EKS nodes (find node group's security group in EKS, allow DB traffic [5432 for PostgreSQL, 3306 for MySQL]).

- Create the database and make note of the endpoint, username, password.

```
Tip: For automated deployments, see AWS ACK or Terraform modules to manage RDS directly from code
```

### Step 9: Create DynamoDB Table in AWS

- Go to AWS Console → DynamoDB → 'Create table'.

- Enter table name (e.g., retail-carts), set primary key, and create table.

- For programmatic creation, use Terraform's aws_dynamodb_table resource.

### Step 10: Configure App to Use Managed Databases

- In your app's Kubernetes manifests, update the environment variables / configmaps / secrets for each microservice to use the RDS and DynamoDB endpoints.

- For orders and catalog services, use RDS connection strings, username, and password (use Kubernetes Secrets, not plaintext).

- For carts, use the DynamoDB table name and AWS region.

- Example for PostgreSQL:

```bash
apiVersion: v1
kind: Secret
metadata:
  name: orders-db-secret
type: Opaque
stringData:
  DATABASE_URL: "postgresql://username:password@rds-endpoint.amazonaws.com:5432/yourdb"

```

- Update your deployment manifest for the service to use the secret as an environment variable.

### External Load Balancer, Domain & SSL

### Step 11: Install AWS Load Balancer Controller

- Tag your subnets (use AWS CLI or Console) for proper load balancer discovery :

- Public subnets: kubernetes.io/role/elb=1

- Private subnets (for internal BAL): kubernetes.io/role/internal-elb=1

- Install the AWS Load Balancer Controller in your EKS cluster using Helm:

```bash
helm repo add eks https://aws.github.io/eks-charts
helm repo update
kubectl create namespace kube-system
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=<your-cluster> \
  --set serviceAccount.create=false \
  --set serviceAccount.name=aws-load-balancer-controller
```

- Verify controller is running:

```bash
kubectl get deployment -n kube-system aws-load-balancer-controller

```

### Step 12: Add Ingress & Expose App Publicly

- Define a Kubernetes Ingress manifest, annotated for the ALB:

```bash
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: retail-ui-ingress
  annotations:
    alb.ingress.kubernetes.io/scheme: internet-facing
    kubernetes.io/ingress.class: alb
spec:
  rules:
    - http:
        paths:
        - path: /
          pathType: Prefix
          backend:
            service:
              name: retail-ui
              port:
                number: 80
```

- Apply the manifest:

```bash
kubectl apply -f retail-ui-ingress.yaml
```

- After a few minutes, get the ALB hostname:

```bash
kubectl get ingress
# Note the ADDRESS (ALB DNS) column value
```

### Step 13: Register Domain & Use Route 53

- Buy/register a domain (e.g., AWS Route 53, Namecheap, or Freenom for free domains).

- In AWS Route 53, create a hosted zone for your domain.

- Add an A record (alias) targeting your ALB's DNS name (from previous step).

### Step 14: Enable HTTPS with ACM

- Go to AWS ACM (Certificate Manager), request a public certificate for your domain (e.g., myshop.com).

- Validate the domain (typically by adding a CNAME to Route 53 as instructed).

- Once the certificate is "Issued", update the Ingress:

```bash
metadata:
  annotations:
    alb.ingress.kubernetes.io/certificate-arn: <ACM-certificate-arn>
    alb.ingress.kubernetes.io/listen-ports: '[{"HTTP":80,"HTTPS":443}]'
```

- Update your DNS if needed, and now your app is securely accessible by HTTPS!

### Congrats!

You have now successfully deployed an application on aws eks using terraform.
Extra features:
Managed cloud-native databases (RDS, DynamoDB) for reliability and scaling,

Production-grade external load balancer for public access,

Domain name and HTTPS for secure user experience.

```

```

```

```
