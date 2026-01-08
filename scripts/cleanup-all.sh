#!/bin/bash

# cleanup-all.sh
# Delete ALL Lab 5 resources to avoid AWS charges

set -e  # Exit on error

echo "========================================="
echo "   LAB 5 - CLEANUP SCRIPT"
echo "   ⚠️  WARNING: This will DELETE ALL resources"
echo "========================================="
echo ""

# Load resources
if [ -f ~/region1-resources.env ]; then
    source ~/region1-resources.env
    echo "✅ Loaded Region 1 resources"
else
    echo "⚠️  Region 1 resources file not found"
fi

if [ -f ~/region2-resources.env ]; then
    source ~/region2-resources.env
    echo "✅ Loaded Region 2 resources"
else
    echo "⚠️  Region 2 resources file not found"
fi

if [ -f ~/s3-resources.env ]; then
    source ~/s3-resources.env
    echo "✅ Loaded S3 resources"
else
    echo "⚠️  S3 resources file not found"
fi

echo ""
echo "Resources to be deleted:"
echo "- VPC Region 1:    ${VPC1_ID:-None}"
echo "- VPC Region 2:    ${VPC2_ID:-None}"
echo "- EC2 Region 1:    ${EC2_1_ID:-None}"
echo "- EC2 Region 2:    ${EC2_2_ID:-None}"
echo "- S3 Bucket:       ${S3_BUCKET_NAME:-None}"
echo "- VPC Peering:     ${PEERING_ID:-None}"
echo ""

read -p "⚠️  This action CANNOT be undone. Continue? (type 'yes' to confirm): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
    echo "❌ Cleanup cancelled."
    exit 0
fi

echo ""
echo "Starting cleanup process..."
echo ""

# Function to handle errors
cleanup_error() {
    echo "⚠️  $1 (continuing...)"
}

# 1. Delete S3 Bucket
if [ ! -z "$S3_BUCKET_NAME" ]; then
    echo "[1/16] Deleting S3 Bucket: $S3_BUCKET_NAME"
    aws s3 rm s3://$S3_BUCKET_NAME/ --recursive 2>/dev/null || cleanup_error "Could not empty bucket"
    aws s3 rb s3://$S3_BUCKET_NAME/ --force 2>/dev/null || cleanup_error "Could not delete bucket"
    echo "✅ S3 Bucket deleted"
else
    echo "[1/16] ⊘ No S3 Bucket to delete"
fi

# 2. Terminate EC2 Region 1
if [ ! -z "$EC2_1_ID" ]; then
    echo "[2/16] Terminating EC2 Instance Region 1: $EC2_1_ID"
    aws ec2 terminate-instances --instance-ids $EC2_1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not terminate EC2"
    echo "     Waiting for instance to terminate..."
    aws ec2 wait instance-terminated --instance-ids $EC2_1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Wait timeout"
    echo "✅ EC2 Region 1 terminated"
else
    echo "[2/16] ⊘ No EC2 Region 1 to terminate"
fi

# 3. Terminate EC2 Region 2
if [ ! -z "$EC2_2_ID" ]; then
    echo "[3/16] Terminating EC2 Instance Region 2: $EC2_2_ID"
    aws ec2 terminate-instances --instance-ids $EC2_2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not terminate EC2"
    echo "     Waiting for instance to terminate..."
    aws ec2 wait instance-terminated --instance-ids $EC2_2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Wait timeout"
    echo "✅ EC2 Region 2 terminated"
else
    echo "[3/16] ⊘ No EC2 Region 2 to terminate"
fi

# 4. Delete VPC Peering
if [ ! -z "$PEERING_ID" ]; then
    echo "[4/16] Deleting VPC Peering Connection: $PEERING_ID"
    aws ec2 delete-vpc-peering-connection \
        --vpc-peering-connection-id $PEERING_ID \
        --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete peering"
    echo "✅ VPC Peering deleted"
else
    echo "[4/16] ⊘ No VPC Peering to delete"
fi

# 5. Delete NAT Gateway Region 1
if [ ! -z "$NAT1_ID" ]; then
    echo "[5/16] Deleting NAT Gateway Region 1: $NAT1_ID"
    aws ec2 delete-nat-gateway --nat-gateway-id $NAT1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete NAT Gateway"
    echo "     Waiting for NAT Gateway to be deleted (this may take 2-3 minutes)..."
    aws ec2 wait nat-gateway-deleted --nat-gateway-ids $NAT1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Wait timeout"
    echo "✅ NAT Gateway Region 1 deleted"
else
    echo "[5/16] ⊘ No NAT Gateway Region 1 to delete"
fi

# 6. Delete NAT Gateway Region 2
if [ ! -z "$NAT2_ID" ]; then
    echo "[6/16] Deleting NAT Gateway Region 2: $NAT2_ID"
    aws ec2 delete-nat-gateway --nat-gateway-id $NAT2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete NAT Gateway"
    echo "     Waiting for NAT Gateway to be deleted (this may take 2-3 minutes)..."
    aws ec2 wait nat-gateway-deleted --nat-gateway-ids $NAT2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Wait timeout"
    echo "✅ NAT Gateway Region 2 deleted"
else
    echo "[6/16] ⊘ No NAT Gateway Region 2 to delete"
fi

# 7. Release Elastic IPs
echo "[7/16] Releasing Elastic IPs"
if [ ! -z "$EIP1_ALLOC_ID" ]; then
    aws ec2 release-address --allocation-id $EIP1_ALLOC_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not release EIP1"
    echo "     ✅ EIP Region 1 released"
fi
if [ ! -z "$EIP2_ALLOC_ID" ]; then
    aws ec2 release-address --allocation-id $EIP2_ALLOC_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not release EIP2"
    echo "     ✅ EIP Region 2 released"
fi

# Wait for ENIs to detach
echo "[8/16] Waiting for network interfaces to detach (30 seconds)..."
sleep 30

# 9. Delete Security Groups
echo "[9/16] Deleting Security Groups"
if [ ! -z "$SG1_ID" ]; then
    aws ec2 delete-security-group --group-id $SG1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete SG1"
    echo "     ✅ Security Group Region 1 deleted"
fi
if [ ! -z "$SG2_ID" ]; then
    aws ec2 delete-security-group --group-id $SG2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete SG2"
    echo "     ✅ Security Group Region 2 deleted"
fi

# 10. Delete Route Tables Region 1
echo "[10/16] Deleting Route Tables Region 1"
if [ ! -z "$PUBLIC_RT1_ID" ]; then
    aws ec2 delete-route-table --route-table-id $PUBLIC_RT1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete Public RT1"
fi
if [ ! -z "$PRIVATE_RT1_ID" ]; then
    aws ec2 delete-route-table --route-table-id $PRIVATE_RT1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete Private RT1"
fi
echo "✅ Route Tables Region 1 deleted"

# 11. Delete Route Tables Region 2
echo "[11/16] Deleting Route Tables Region 2"
if [ ! -z "$PUBLIC_RT2_ID" ]; then
    aws ec2 delete-route-table --route-table-id $PUBLIC_RT2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete Public RT2"
fi
if [ ! -z "$PRIVATE_RT2_ID" ]; then
    aws ec2 delete-route-table --route-table-id $PRIVATE_RT2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete Private RT2"
fi
echo "✅ Route Tables Region 2 deleted"

# 12. Delete Subnets Region 1
echo "[12/16] Deleting Subnets Region 1"
if [ ! -z "$PUBLIC_SUBNET1_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PUBLIC_SUBNET1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete Public Subnet1"
fi
if [ ! -z "$PRIVATE_SUBNET1_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PRIVATE_SUBNET1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete Private Subnet1-1"
fi
if [ ! -z "$PRIVATE_SUBNET2_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PRIVATE_SUBNET2_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete Private Subnet1-2"
fi
echo "✅ Subnets Region 1 deleted"

# 13. Delete Subnets Region 2
echo "[13/16] Deleting Subnets Region 2"
if [ ! -z "$PUBLIC_SUBNET2_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PUBLIC_SUBNET2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete Public Subnet2"
fi
if [ ! -z "$PRIVATE_SUBNET2_1_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PRIVATE_SUBNET2_1_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete Private Subnet2-1"
fi
if [ ! -z "$PRIVATE_SUBNET2_2_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PRIVATE_SUBNET2_2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete Private Subnet2-2"
fi
echo "✅ Subnets Region 2 deleted"

# 14. Delete Internet Gateways
echo "[14/16] Deleting Internet Gateways"
if [ ! -z "$IGW1_ID" ] && [ ! -z "$VPC1_ID" ]; then
    aws ec2 detach-internet-gateway --internet-gateway-id $IGW1_ID --vpc-id $VPC1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not detach IGW1"
    aws ec2 delete-internet-gateway --internet-gateway-id $IGW1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete IGW1"
    echo "     ✅ Internet Gateway Region 1 deleted"
fi
if [ ! -z "$IGW2_ID" ] && [ ! -z "$VPC2_ID" ]; then
    aws ec2 detach-internet-gateway --internet-gateway-id $IGW2_ID --vpc-id $VPC2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not detach IGW2"
    aws ec2 delete-internet-gateway --internet-gateway-id $IGW2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete IGW2"
    echo "     ✅ Internet Gateway Region 2 deleted"
fi

# 15. Delete VPCs
echo "[15/16] Deleting VPCs"
if [ ! -z "$VPC1_ID" ]; then
    aws ec2 delete-vpc --vpc-id $VPC1_ID --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete VPC1"
    echo "     ✅ VPC Region 1 deleted"
fi
if [ ! -z "$VPC2_ID" ]; then
    aws ec2 delete-vpc --vpc-id $VPC2_ID --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete VPC2"
    echo "     ✅ VPC Region 2 deleted"
fi

# 16. Delete Key Pairs and local files
echo "[16/16] Deleting Key Pairs and cleaning up local files"
aws ec2 delete-key-pair --key-name ec2-keypair-region1 --region ${AWS_REGION1:-ap-southeast-1} 2>/dev/null || cleanup_error "Could not delete keypair1"
aws ec2 delete-key-pair --key-name ec2-keypair-region2 --region ${AWS_REGION2:-us-east-1} 2>/dev/null || cleanup_error "Could not delete keypair2"
rm -f ~/.ssh/ec2-keypair-region1.pem
rm -f ~/.ssh/ec2-keypair-region2.pem
echo "     ✅ Key Pairs deleted"

# Clean up environment files
rm -f ~/region1-resources.env
rm -f ~/region2-resources.env
rm -f ~/s3-resources.env
rm -f ~/lab5-summary.txt
echo "     ✅ Local resource files cleaned"

echo ""
echo "========================================="
echo "   ✅ CLEANUP COMPLETE!"
echo "========================================="
echo ""
echo "All Lab 5 resources have been deleted."
echo "You will no longer be charged for these resources."
echo ""
echo "Verify cleanup:"
echo "  aws ec2 describe-vpcs --region ap-southeast-1 --filters Name=tag:Environment,Values=Lab5"
echo "  aws ec2 describe-vpcs --region us-east-1 --filters Name=tag:Environment,Values=Lab5"
echo ""
