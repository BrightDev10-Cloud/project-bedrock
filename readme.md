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

### Step 1: Get Your Tools Ready

- Download and install AWS CLI, Terraform, and kubectl on your computer.

- Create an account on GitHub.

### Step 2: Set Up AWS Credentials

- Log in to AWS Console and create a new IAM User for Terraform (with "AdministratorAccess").

- On your computer, open Terminal/Command Prompt and run:
- `bash
  aws configure
`
- Enter your new IAM Access Key and Secret Key, and choose your AWS region (e.g., us-east-1).

### Step 3: Write Terraform Code (IaC)

- In your project folder, create a terraform/ directory. Add these files:

- provider.tf: Configure your AWS provider.

- main.tf: Defines your VPC, subnets, and EKS cluster.

- variables.tf: For customizing input variables.
- Example:

  ```bash
            provider "aws" {
            region = "us-east-1"
            }
            module "vpc" {
            source = "terraform-aws-modules/vpc/aws"
            name = "bedrock-vpc"
            cidr = "10.0.0.0/16" # ...
            }

            module "eks" {
            source          = "terraform-aws-modules/eks/aws"
            cluster_name    = "bedrock-eks"
            # ...
            }

  ```

- Edit variables (change region, etc.) as needed.

### Step 4: Run Terraform to Create AWS Infrastructure

- Open your terminal in the terraform/ folder, then run:

```bash
terraform init
terraform plan
terraform apply
```

- Terraform will show you what it’s planning to build. Confirm (type yes) to create everything.

- After several minutes, Terraform finishes and shows your new EKS cluster details.

### Step 5: Deploy the Retail Store App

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
