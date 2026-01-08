#!/bin/bash

# deploy-all.sh
# Master script - Deploy toàn bộ Lab 5 AWS Infrastructure

set -e  # Exit on error

echo "========================================="
echo "   LAB 5 - FULL DEPLOYMENT SCRIPT"
echo "   AWS VPC, EC2, S3 Automation"
echo "========================================="
echo ""

# Check AWS CLI
if ! command -v aws &> /dev/null; then
    echo "❌ AWS CLI not found. Please install it first."
    exit 1
fi

# Check credentials
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS credentials not configured. Run 'aws configure' first."
    exit 1
fi

echo "✅ AWS CLI configured"
echo ""

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REGION1="ap-southeast-1"
REGION2="us-east-1"

echo "Configuration:"
echo "- Region 1: $REGION1 (Singapore)"
echo "- Region 2: $REGION2 (N. Virginia)"
echo ""

read -p "Continue with deployment? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
    echo "Deployment cancelled."
    exit 0
fi

echo ""
echo "Starting deployment..."
echo ""

# Step 1: Deploy Region 1
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Step 1/5: Deploying VPC & EC2 in Region 1"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ -f "$SCRIPT_DIR/deploy-region1.sh" ]; then
    bash "$SCRIPT_DIR/deploy-region1.sh"
else
    echo "⚠️  deploy-region1.sh not found, skipping..."
fi

echo ""
echo "Waiting 30 seconds before deploying Region 2..."
sleep 30

# Step 2: Deploy Region 2
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Step 2/5: Deploying VPC & EC2 in Region 2"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ -f "$SCRIPT_DIR/deploy-region2.sh" ]; then
    bash "$SCRIPT_DIR/deploy-region2.sh"
else
    echo "⚠️  deploy-region2.sh not found, skipping..."
fi

echo ""
echo "Waiting 30 seconds before setting up peering..."
sleep 30

# Step 3: Setup Peering
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Step 3/5: Setting up VPC Peering"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ -f "$SCRIPT_DIR/setup-peering.sh" ]; then
    bash "$SCRIPT_DIR/setup-peering.sh"
else
    echo "⚠️  setup-peering.sh not found, skipping..."
fi

echo ""
echo "Waiting 10 seconds before deploying S3..."
sleep 10

# Step 4: Deploy S3
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Step 4/5: Deploying S3 Bucket"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ -f "$SCRIPT_DIR/deploy-s3.sh" ]; then
    bash "$SCRIPT_DIR/deploy-s3.sh"
else
    echo "⚠️  deploy-s3.sh not found, skipping..."
fi

# Step 5: Generate Summary
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Step 5/5: Generating Deployment Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Load all resources
if [ -f ~/region1-resources.env ]; then
    source ~/region1-resources.env
fi
if [ -f ~/region2-resources.env ]; then
    source ~/region2-resources.env
fi
if [ -f ~/s3-resources.env ]; then
    source ~/s3-resources.env
fi

# Generate summary
cat > ~/lab5-summary.txt <<EOF
========================================
LAB 5 - DEPLOYMENT SUMMARY
Generated: $(date)
========================================

REGION 1 (ap-southeast-1 - Singapore):
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
VPC ID:           ${VPC1_ID:-N/A}
Internet Gateway: ${IGW1_ID:-N/A}
NAT Gateway:      ${NAT1_ID:-N/A}
Public Subnet:    ${PUBLIC_SUBNET1_ID:-N/A}
Private Subnet 1: ${PRIVATE_SUBNET1_ID:-N/A}
Private Subnet 2: ${PRIVATE_SUBNET2_ID:-N/A}

EC2 Instance:     ${EC2_1_ID:-N/A}
Private IP:       ${EC2_1_PRIVATE_IP:-N/A}
Security Group:   ${SG1_ID:-N/A}
Key Pair:         ~/.ssh/ec2-keypair-region1.pem

REGION 2 (us-east-1 - N. Virginia):
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
VPC ID:           ${VPC2_ID:-N/A}
Internet Gateway: ${IGW2_ID:-N/A}
NAT Gateway:      ${NAT2_ID:-N/A}
Public Subnet:    ${PUBLIC_SUBNET2_ID:-N/A}
Private Subnet 1: ${PRIVATE_SUBNET2_1_ID:-N/A}
Private Subnet 2: ${PRIVATE_SUBNET2_2_ID:-N/A}

EC2 Instance:     ${EC2_2_ID:-N/A}
Private IP:       ${EC2_2_PRIVATE_IP:-N/A}
Security Group:   ${SG2_ID:-N/A}
Key Pair:         ~/.ssh/ec2-keypair-region2.pem

VPC PEERING:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Peering ID:       ${PEERING_ID:-N/A}
Status:           Active
Route 1→2:        10.1.0.0/16 → Peering
Route 2→1:        10.0.0.0/16 → Peering

S3 BUCKET:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Bucket Name:      ${S3_BUCKET_NAME:-N/A}
Region:           ap-southeast-1
Website URL:      ${S3_WEBSITE_URL:-N/A}
Encryption:       Enabled (SSE-S3)
Versioning:       Enabled

NEXT STEPS:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
1. Test connectivity between EC2 instances:
   aws ssm start-session --target ${EC2_1_ID:-INSTANCE_ID} --region ap-southeast-1

   # Inside EC2, ping Region 2:
   ping ${EC2_2_PRIVATE_IP:-10.1.2.x}

2. Test SSH from Region 1 to Region 2:
   ssh -i ~/.ssh/ec2-keypair-region2.pem ec2-user@${EC2_2_PRIVATE_IP:-10.1.2.x}

3. Access S3 static website:
   ${S3_WEBSITE_URL:-http://bucket-name.s3-website-ap-southeast-1.amazonaws.com}

4. List S3 objects:
   aws s3 ls s3://${S3_BUCKET_NAME:-bucket-name}/

5. When finished, clean up ALL resources:
   cd $(dirname $0)
   ./cleanup-all.sh

IMPORTANT NOTES:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
⚠️  NAT Gateways cost ~\$0.045/hour (~\$3-5/month if running 24/7)
⚠️  Remember to run cleanup-all.sh when done to avoid charges
⚠️  Free Tier: EC2 t2.micro (750h/month), S3 (5GB storage)

RESOURCE FILES:
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Region 1 resources: ~/region1-resources.env
Region 2 resources: ~/region2-resources.env
S3 resources:       ~/s3-resources.env
This summary:       ~/lab5-summary.txt

To reload environment variables:
source ~/region1-resources.env
source ~/region2-resources.env
source ~/s3-resources.env

========================================
EOF

echo ""
cat ~/lab5-summary.txt

echo ""
echo "========================================="
echo "   ✅ DEPLOYMENT COMPLETE!"
echo "========================================="
echo ""
echo "Summary saved to: ~/lab5-summary.txt"
echo ""
echo "Quick commands:"
echo "  View summary:  cat ~/lab5-summary.txt"
echo "  Connect EC2:   aws ssm start-session --target ${EC2_1_ID:-INSTANCE} --region ap-southeast-1"
echo "  Clean up:      cd $SCRIPT_DIR && ./cleanup-all.sh"
echo ""
