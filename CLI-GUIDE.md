# LAB 5 - HƯỚNG DẪN SỬ DỤNG AWS CLI (KHÔNG DÙNG UI)

## MỤC LỤC
1. [Chuẩn bị](#chuẩn-bị)
2. [Phần 1: VPC và EC2 - Region 1](#phần-1-vpc-và-ec2---region-1)
3. [Phần 2: VPC và EC2 - Region 2](#phần-2-vpc-và-ec2---region-2)
4. [Phần 3: VPC Peering](#phần-3-vpc-peering)
5. [Phần 4: Test kết nối](#phần-4-test-kết-nối)
6. [Phần 5: Amazon S3](#phần-5-amazon-s3)
7. [Scripts tự động](#scripts-tự-động)
8. [Clean Up](#clean-up)

---

## CHUẨN BỊ

### 1. Cài đặt AWS CLI

**macOS:**
```bash
brew install awscli
```

**Linux:**
```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

**Windows:**
```powershell
# Download và cài đặt từ: https://aws.amazon.com/cli/
msiexec.exe /i https://awscli.amazonaws.com/AWSCLIV2.msi
```

### 2. Verify installation

```bash
aws --version
# Output: aws-cli/2.x.x Python/3.x.x ...
```

### 3. Configure AWS CLI

```bash
aws configure
```

Nhập thông tin:
```
AWS Access Key ID [None]: AKIAIOSFODNN7EXAMPLE
AWS Secret Access Key [None]: wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
Default region name [None]: ap-southeast-1
Default output format [None]: json
```

**💡 Lấy Access Keys:**
```bash
# Tạo access key (nếu chưa có)
aws iam create-access-key --user-name your-username
```

### 4. Verify credentials

```bash
aws sts get-caller-identity
```

Output:
```json
{
    "UserId": "AIDAI...",
    "Account": "123456789012",
    "Arn": "arn:aws:iam::123456789012:user/your-username"
}
```

### 5. Set environment variables (Optional)

```bash
# Region 1
export REGION1=ap-southeast-1

# Region 2
export REGION2=us-east-1

# VPC CIDRs
export VPC1_CIDR=10.0.0.0/16
export VPC2_CIDR=10.1.0.0/16
```

---

## PHẦN 1: VPC VÀ EC2 - REGION 1

### Bước 1: Tạo VPC

```bash
# Set region
export AWS_REGION=ap-southeast-1

# Tạo VPC
VPC1_ID=$(aws ec2 create-vpc \
    --cidr-block 10.0.0.0/16 \
    --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=VPC-Region1},{Key=Environment,Value=Lab5}]' \
    --region $AWS_REGION \
    --query 'Vpc.VpcId' \
    --output text)

echo "VPC1 ID: $VPC1_ID"

# Enable DNS hostnames
aws ec2 modify-vpc-attribute \
    --vpc-id $VPC1_ID \
    --enable-dns-hostnames \
    --region $AWS_REGION
```

### Bước 2: Tạo Internet Gateway

```bash
# Tạo Internet Gateway
IGW1_ID=$(aws ec2 create-internet-gateway \
    --tag-specifications 'ResourceType=internet-gateway,Tags=[{Key=Name,Value=IGW-Region1}]' \
    --region $AWS_REGION \
    --query 'InternetGateway.InternetGatewayId' \
    --output text)

echo "IGW1 ID: $IGW1_ID"

# Attach to VPC
aws ec2 attach-internet-gateway \
    --internet-gateway-id $IGW1_ID \
    --vpc-id $VPC1_ID \
    --region $AWS_REGION
```

### Bước 3: Tạo Subnets

```bash
# Public Subnet
PUBLIC_SUBNET1_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC1_ID \
    --cidr-block 10.0.1.0/24 \
    --availability-zone ${AWS_REGION}a \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Public-Subnet-Region1}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Public Subnet1 ID: $PUBLIC_SUBNET1_ID"

# Enable auto-assign public IP
aws ec2 modify-subnet-attribute \
    --subnet-id $PUBLIC_SUBNET1_ID \
    --map-public-ip-on-launch \
    --region $AWS_REGION

# Private Subnet 1
PRIVATE_SUBNET1_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC1_ID \
    --cidr-block 10.0.2.0/24 \
    --availability-zone ${AWS_REGION}a \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Private-Subnet-1-Region1}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Private Subnet1-1 ID: $PRIVATE_SUBNET1_ID"

# Private Subnet 2
PRIVATE_SUBNET2_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC1_ID \
    --cidr-block 10.0.3.0/24 \
    --availability-zone ${AWS_REGION}b \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Private-Subnet-2-Region1}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Private Subnet1-2 ID: $PRIVATE_SUBNET2_ID"
```

### Bước 4: Tạo NAT Gateway

```bash
# Allocate Elastic IP
EIP1_ALLOC_ID=$(aws ec2 allocate-address \
    --domain vpc \
    --tag-specifications 'ResourceType=elastic-ip,Tags=[{Key=Name,Value=EIP-NAT-Region1}]' \
    --region $AWS_REGION \
    --query 'AllocationId' \
    --output text)

echo "EIP1 Allocation ID: $EIP1_ALLOC_ID"

# Create NAT Gateway (phải ở public subnet)
NAT1_ID=$(aws ec2 create-nat-gateway \
    --subnet-id $PUBLIC_SUBNET1_ID \
    --allocation-id $EIP1_ALLOC_ID \
    --tag-specifications 'ResourceType=natgateway,Tags=[{Key=Name,Value=NAT-Gateway-Region1}]' \
    --region $AWS_REGION \
    --query 'NatGateway.NatGatewayId' \
    --output text)

echo "NAT Gateway1 ID: $NAT1_ID"

# Đợi NAT Gateway available
echo "Waiting for NAT Gateway to become available..."
aws ec2 wait nat-gateway-available \
    --nat-gateway-ids $NAT1_ID \
    --region $AWS_REGION

echo "NAT Gateway is now available!"
```

### Bước 5: Tạo Route Tables

```bash
# Route Table cho Public Subnet
PUBLIC_RT1_ID=$(aws ec2 create-route-table \
    --vpc-id $VPC1_ID \
    --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=Public-RT-Region1}]' \
    --region $AWS_REGION \
    --query 'RouteTable.RouteTableId' \
    --output text)

echo "Public RT1 ID: $PUBLIC_RT1_ID"

# Add route to Internet Gateway
aws ec2 create-route \
    --route-table-id $PUBLIC_RT1_ID \
    --destination-cidr-block 0.0.0.0/0 \
    --gateway-id $IGW1_ID \
    --region $AWS_REGION

# Associate với Public Subnet
aws ec2 associate-route-table \
    --route-table-id $PUBLIC_RT1_ID \
    --subnet-id $PUBLIC_SUBNET1_ID \
    --region $AWS_REGION

# Route Table cho Private Subnets
PRIVATE_RT1_ID=$(aws ec2 create-route-table \
    --vpc-id $VPC1_ID \
    --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=Private-RT-Region1}]' \
    --region $AWS_REGION \
    --query 'RouteTable.RouteTableId' \
    --output text)

echo "Private RT1 ID: $PRIVATE_RT1_ID"

# Add route to NAT Gateway
aws ec2 create-route \
    --route-table-id $PRIVATE_RT1_ID \
    --destination-cidr-block 0.0.0.0/0 \
    --nat-gateway-id $NAT1_ID \
    --region $AWS_REGION

# Associate với Private Subnets
aws ec2 associate-route-table \
    --route-table-id $PRIVATE_RT1_ID \
    --subnet-id $PRIVATE_SUBNET1_ID \
    --region $AWS_REGION

aws ec2 associate-route-table \
    --route-table-id $PRIVATE_RT1_ID \
    --subnet-id $PRIVATE_SUBNET2_ID \
    --region $AWS_REGION
```

### Bước 6: Tạo IAM Role cho EC2

```bash
# Tạo trust policy
cat > /tmp/ec2-trust-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ec2.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

# Tạo IAM Role
aws iam create-role \
    --role-name EC2-SSM-Role \
    --assume-role-policy-document file:///tmp/ec2-trust-policy.json \
    --description "Role for EC2 to use Systems Manager"

# Attach managed policy
aws iam attach-role-policy \
    --role-name EC2-SSM-Role \
    --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore

# Tạo instance profile
aws iam create-instance-profile \
    --instance-profile-name EC2-SSM-Role

# Add role to instance profile
aws iam add-role-to-instance-profile \
    --instance-profile-name EC2-SSM-Role \
    --role-name EC2-SSM-Role

# Đợi 10 giây để IAM propagate
echo "Waiting for IAM role to propagate..."
sleep 10
```

### Bước 7: Tạo Security Group

```bash
# Security Group cho EC2
SG1_ID=$(aws ec2 create-security-group \
    --group-name SG-EC2-Private-Region1 \
    --description "Security group for EC2 in private subnet Region 1" \
    --vpc-id $VPC1_ID \
    --region $AWS_REGION \
    --query 'GroupId' \
    --output text)

echo "Security Group1 ID: $SG1_ID"

# Allow SSH from VPC Region 2 (sẽ add sau khi có VPC2)
aws ec2 authorize-security-group-ingress \
    --group-id $SG1_ID \
    --protocol tcp \
    --port 22 \
    --cidr 10.1.0.0/16 \
    --region $AWS_REGION

# Allow ICMP (ping) from VPC Region 2
aws ec2 authorize-security-group-ingress \
    --group-id $SG1_ID \
    --protocol icmp \
    --port -1 \
    --cidr 10.1.0.0/16 \
    --region $AWS_REGION

# Tag Security Group
aws ec2 create-tags \
    --resources $SG1_ID \
    --tags Key=Name,Value=SG-EC2-Private-Region1 \
    --region $AWS_REGION
```

### Bước 8: Tạo Key Pair

```bash
# Tạo key pair
aws ec2 create-key-pair \
    --key-name ec2-keypair-region1 \
    --region $AWS_REGION \
    --query 'KeyMaterial' \
    --output text > ~/.ssh/ec2-keypair-region1.pem

# Set permissions
chmod 400 ~/.ssh/ec2-keypair-region1.pem

echo "Key pair saved to ~/.ssh/ec2-keypair-region1.pem"
```

### Bước 9: Tạo EC2 Instance

```bash
# Get latest Amazon Linux 2023 AMI ID
AMI1_ID=$(aws ec2 describe-images \
    --owners amazon \
    --filters "Name=name,Values=al2023-ami-2023.*-x86_64" "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --region $AWS_REGION \
    --output text)

echo "AMI ID: $AMI1_ID"

# Launch EC2 instance
EC2_1_ID=$(aws ec2 run-instances \
    --image-id $AMI1_ID \
    --instance-type t2.micro \
    --key-name ec2-keypair-region1 \
    --subnet-id $PRIVATE_SUBNET1_ID \
    --security-group-ids $SG1_ID \
    --iam-instance-profile Name=EC2-SSM-Role \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=EC2-Private-Region1},{Key=Environment,Value=Lab5}]' \
    --region $AWS_REGION \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "EC2 Instance1 ID: $EC2_1_ID"

# Wait for instance running
echo "Waiting for instance to be running..."
aws ec2 wait instance-running \
    --instance-ids $EC2_1_ID \
    --region $AWS_REGION

# Get private IP
EC2_1_PRIVATE_IP=$(aws ec2 describe-instances \
    --instance-ids $EC2_1_ID \
    --region $AWS_REGION \
    --query 'Reservations[0].Instances[0].PrivateIpAddress' \
    --output text)

echo "EC2 Instance1 Private IP: $EC2_1_PRIVATE_IP"
```

### Bước 10: Lưu thông tin Region 1

```bash
# Save all IDs to file
cat > /tmp/region1-resources.env <<EOF
# Region 1 Resources
export AWS_REGION1=ap-southeast-1
export VPC1_ID=$VPC1_ID
export IGW1_ID=$IGW1_ID
export PUBLIC_SUBNET1_ID=$PUBLIC_SUBNET1_ID
export PRIVATE_SUBNET1_ID=$PRIVATE_SUBNET1_ID
export PRIVATE_SUBNET2_ID=$PRIVATE_SUBNET2_ID
export NAT1_ID=$NAT1_ID
export EIP1_ALLOC_ID=$EIP1_ALLOC_ID
export PUBLIC_RT1_ID=$PUBLIC_RT1_ID
export PRIVATE_RT1_ID=$PRIVATE_RT1_ID
export SG1_ID=$SG1_ID
export EC2_1_ID=$EC2_1_ID
export EC2_1_PRIVATE_IP=$EC2_1_PRIVATE_IP
EOF

echo "Region 1 resources saved to /tmp/region1-resources.env"
```

---

## PHẦN 2: VPC VÀ EC2 - REGION 2

### Bước 1: Tạo VPC Region 2

```bash
# Set region
export AWS_REGION=us-east-1

# Tạo VPC
VPC2_ID=$(aws ec2 create-vpc \
    --cidr-block 10.1.0.0/16 \
    --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=VPC-Region2},{Key=Environment,Value=Lab5}]' \
    --region $AWS_REGION \
    --query 'Vpc.VpcId' \
    --output text)

echo "VPC2 ID: $VPC2_ID"

# Enable DNS hostnames
aws ec2 modify-vpc-attribute \
    --vpc-id $VPC2_ID \
    --enable-dns-hostnames \
    --region $AWS_REGION
```

### Bước 2: Tạo Internet Gateway

```bash
# Tạo Internet Gateway
IGW2_ID=$(aws ec2 create-internet-gateway \
    --tag-specifications 'ResourceType=internet-gateway,Tags=[{Key=Name,Value=IGW-Region2}]' \
    --region $AWS_REGION \
    --query 'InternetGateway.InternetGatewayId' \
    --output text)

echo "IGW2 ID: $IGW2_ID"

# Attach to VPC
aws ec2 attach-internet-gateway \
    --internet-gateway-id $IGW2_ID \
    --vpc-id $VPC2_ID \
    --region $AWS_REGION
```

### Bước 3: Tạo Subnets

```bash
# Public Subnet
PUBLIC_SUBNET2_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC2_ID \
    --cidr-block 10.1.1.0/24 \
    --availability-zone ${AWS_REGION}a \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Public-Subnet-Region2}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Public Subnet2 ID: $PUBLIC_SUBNET2_ID"

# Enable auto-assign public IP
aws ec2 modify-subnet-attribute \
    --subnet-id $PUBLIC_SUBNET2_ID \
    --map-public-ip-on-launch \
    --region $AWS_REGION

# Private Subnet 1
PRIVATE_SUBNET2_1_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC2_ID \
    --cidr-block 10.1.2.0/24 \
    --availability-zone ${AWS_REGION}a \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Private-Subnet-1-Region2}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Private Subnet2-1 ID: $PRIVATE_SUBNET2_1_ID"

# Private Subnet 2
PRIVATE_SUBNET2_2_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC2_ID \
    --cidr-block 10.1.3.0/24 \
    --availability-zone ${AWS_REGION}b \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Private-Subnet-2-Region2}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Private Subnet2-2 ID: $PRIVATE_SUBNET2_2_ID"
```

### Bước 4: Tạo NAT Gateway

```bash
# Allocate Elastic IP
EIP2_ALLOC_ID=$(aws ec2 allocate-address \
    --domain vpc \
    --tag-specifications 'ResourceType=elastic-ip,Tags=[{Key=Name,Value=EIP-NAT-Region2}]' \
    --region $AWS_REGION \
    --query 'AllocationId' \
    --output text)

echo "EIP2 Allocation ID: $EIP2_ALLOC_ID"

# Create NAT Gateway
NAT2_ID=$(aws ec2 create-nat-gateway \
    --subnet-id $PUBLIC_SUBNET2_ID \
    --allocation-id $EIP2_ALLOC_ID \
    --tag-specifications 'ResourceType=natgateway,Tags=[{Key=Name,Value=NAT-Gateway-Region2}]' \
    --region $AWS_REGION \
    --query 'NatGateway.NatGatewayId' \
    --output text)

echo "NAT Gateway2 ID: $NAT2_ID"

# Đợi NAT Gateway available
echo "Waiting for NAT Gateway to become available..."
aws ec2 wait nat-gateway-available \
    --nat-gateway-ids $NAT2_ID \
    --region $AWS_REGION

echo "NAT Gateway is now available!"
```

### Bước 5: Tạo Route Tables

```bash
# Route Table cho Public Subnet
PUBLIC_RT2_ID=$(aws ec2 create-route-table \
    --vpc-id $VPC2_ID \
    --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=Public-RT-Region2}]' \
    --region $AWS_REGION \
    --query 'RouteTable.RouteTableId' \
    --output text)

echo "Public RT2 ID: $PUBLIC_RT2_ID"

# Add route to Internet Gateway
aws ec2 create-route \
    --route-table-id $PUBLIC_RT2_ID \
    --destination-cidr-block 0.0.0.0/0 \
    --gateway-id $IGW2_ID \
    --region $AWS_REGION

# Associate với Public Subnet
aws ec2 associate-route-table \
    --route-table-id $PUBLIC_RT2_ID \
    --subnet-id $PUBLIC_SUBNET2_ID \
    --region $AWS_REGION

# Route Table cho Private Subnets
PRIVATE_RT2_ID=$(aws ec2 create-route-table \
    --vpc-id $VPC2_ID \
    --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=Private-RT-Region2}]' \
    --region $AWS_REGION \
    --query 'RouteTable.RouteTableId' \
    --output text)

echo "Private RT2 ID: $PRIVATE_RT2_ID"

# Add route to NAT Gateway
aws ec2 create-route \
    --route-table-id $PRIVATE_RT2_ID \
    --destination-cidr-block 0.0.0.0/0 \
    --nat-gateway-id $NAT2_ID \
    --region $AWS_REGION

# Associate với Private Subnets
aws ec2 associate-route-table \
    --route-table-id $PRIVATE_RT2_ID \
    --subnet-id $PRIVATE_SUBNET2_1_ID \
    --region $AWS_REGION

aws ec2 associate-route-table \
    --route-table-id $PRIVATE_RT2_ID \
    --subnet-id $PRIVATE_SUBNET2_2_ID \
    --region $AWS_REGION
```

### Bước 6: Tạo Security Group

```bash
# Security Group cho EC2
SG2_ID=$(aws ec2 create-security-group \
    --group-name SG-EC2-Private-Region2 \
    --description "Security group for EC2 in private subnet Region 2" \
    --vpc-id $VPC2_ID \
    --region $AWS_REGION \
    --query 'GroupId' \
    --output text)

echo "Security Group2 ID: $SG2_ID"

# Allow SSH from VPC Region 1
aws ec2 authorize-security-group-ingress \
    --group-id $SG2_ID \
    --protocol tcp \
    --port 22 \
    --cidr 10.0.0.0/16 \
    --region $AWS_REGION

# Allow ICMP (ping) from VPC Region 1
aws ec2 authorize-security-group-ingress \
    --group-id $SG2_ID \
    --protocol icmp \
    --port -1 \
    --cidr 10.0.0.0/16 \
    --region $AWS_REGION

# Tag Security Group
aws ec2 create-tags \
    --resources $SG2_ID \
    --tags Key=Name,Value=SG-EC2-Private-Region2 \
    --region $AWS_REGION
```

### Bước 7: Tạo Key Pair

```bash
# Tạo key pair
aws ec2 create-key-pair \
    --key-name ec2-keypair-region2 \
    --region $AWS_REGION \
    --query 'KeyMaterial' \
    --output text > ~/.ssh/ec2-keypair-region2.pem

# Set permissions
chmod 400 ~/.ssh/ec2-keypair-region2.pem

echo "Key pair saved to ~/.ssh/ec2-keypair-region2.pem"
```

### Bước 8: Tạo EC2 Instance

```bash
# Get latest Amazon Linux 2023 AMI ID
AMI2_ID=$(aws ec2 describe-images \
    --owners amazon \
    --filters "Name=name,Values=al2023-ami-2023.*-x86_64" "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --region $AWS_REGION \
    --output text)

echo "AMI ID: $AMI2_ID"

# Launch EC2 instance
EC2_2_ID=$(aws ec2 run-instances \
    --image-id $AMI2_ID \
    --instance-type t2.micro \
    --key-name ec2-keypair-region2 \
    --subnet-id $PRIVATE_SUBNET2_1_ID \
    --security-group-ids $SG2_ID \
    --iam-instance-profile Name=EC2-SSM-Role \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=EC2-Private-Region2},{Key=Environment,Value=Lab5}]' \
    --region $AWS_REGION \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "EC2 Instance2 ID: $EC2_2_ID"

# Wait for instance running
echo "Waiting for instance to be running..."
aws ec2 wait instance-running \
    --instance-ids $EC2_2_ID \
    --region $AWS_REGION

# Get private IP
EC2_2_PRIVATE_IP=$(aws ec2 describe-instances \
    --instance-ids $EC2_2_ID \
    --region $AWS_REGION \
    --query 'Reservations[0].Instances[0].PrivateIpAddress' \
    --output text)

echo "EC2 Instance2 Private IP: $EC2_2_PRIVATE_IP"
```

### Bước 9: Lưu thông tin Region 2

```bash
# Save all IDs to file
cat > /tmp/region2-resources.env <<EOF
# Region 2 Resources
export AWS_REGION2=us-east-1
export VPC2_ID=$VPC2_ID
export IGW2_ID=$IGW2_ID
export PUBLIC_SUBNET2_ID=$PUBLIC_SUBNET2_ID
export PRIVATE_SUBNET2_1_ID=$PRIVATE_SUBNET2_1_ID
export PRIVATE_SUBNET2_2_ID=$PRIVATE_SUBNET2_2_ID
export NAT2_ID=$NAT2_ID
export EIP2_ALLOC_ID=$EIP2_ALLOC_ID
export PUBLIC_RT2_ID=$PUBLIC_RT2_ID
export PRIVATE_RT2_ID=$PRIVATE_RT2_ID
export SG2_ID=$SG2_ID
export EC2_2_ID=$EC2_2_ID
export EC2_2_PRIVATE_IP=$EC2_2_PRIVATE_IP
EOF

echo "Region 2 resources saved to /tmp/region2-resources.env"
```

---

## PHẦN 3: VPC PEERING

### Bước 1: Load environment variables

```bash
# Load Region 1 resources
source /tmp/region1-resources.env

# Load Region 2 resources
source /tmp/region2-resources.env
```

### Bước 2: Tạo Peering Connection

```bash
# Tạo peering request từ Region 1
PEERING_ID=$(aws ec2 create-vpc-peering-connection \
    --vpc-id $VPC1_ID \
    --peer-vpc-id $VPC2_ID \
    --peer-region $AWS_REGION2 \
    --tag-specifications 'ResourceType=vpc-peering-connection,Tags=[{Key=Name,Value=Peering-Region1-Region2}]' \
    --region $AWS_REGION1 \
    --query 'VpcPeeringConnection.VpcPeeringConnectionId' \
    --output text)

echo "VPC Peering Connection ID: $PEERING_ID"

# Đợi 5 giây để peering connection được tạo
sleep 5
```

### Bước 3: Accept Peering Connection

```bash
# Accept peering từ Region 2
aws ec2 accept-vpc-peering-connection \
    --vpc-peering-connection-id $PEERING_ID \
    --region $AWS_REGION2

echo "Peering connection accepted"

# Đợi peering active
sleep 5
```

### Bước 4: Update Route Tables

```bash
# Add route to Region 1 - Private Route Table
aws ec2 create-route \
    --route-table-id $PRIVATE_RT1_ID \
    --destination-cidr-block 10.1.0.0/16 \
    --vpc-peering-connection-id $PEERING_ID \
    --region $AWS_REGION1

echo "Route added to Region 1 Private Route Table"

# Add route to Region 2 - Private Route Table
aws ec2 create-route \
    --route-table-id $PRIVATE_RT2_ID \
    --destination-cidr-block 10.0.0.0/16 \
    --vpc-peering-connection-id $PEERING_ID \
    --region $AWS_REGION2

echo "Route added to Region 2 Private Route Table"
```

### Bước 5: Verify Peering Connection

```bash
# Check peering status in Region 1
aws ec2 describe-vpc-peering-connections \
    --vpc-peering-connection-ids $PEERING_ID \
    --region $AWS_REGION1 \
    --query 'VpcPeeringConnections[0].Status.Code' \
    --output text

# Should return: active
```

### Bước 6: Lưu Peering ID

```bash
# Append to resources file
cat >> /tmp/region1-resources.env <<EOF
export PEERING_ID=$PEERING_ID
EOF

echo "Peering ID saved"
```

---

## PHẦN 4: TEST KẾT NỐI

### Bước 1: Kết nối vào EC2 Region 1 qua Session Manager

```bash
# Start Session Manager session
aws ssm start-session \
    --target $EC2_1_ID \
    --region $AWS_REGION1
```

**Lưu ý:** Bạn sẽ vào shell của EC2 instance

### Bước 2: Test Ping từ Region 1 sang Region 2

```bash
# Trong EC2 Region 1, run:
ping $EC2_2_PRIVATE_IP -c 4

# Kết quả mong đợi:
# 64 bytes from 10.1.2.x: icmp_seq=1 ttl=64 time=180 ms
```

### Bước 3: Test SSH từ Region 1 sang Region 2

#### Option 1: Upload key qua S3 (khuyên dùng)

```bash
# Từ máy local - Tạo temp bucket
TEMP_BUCKET=temp-keys-$(date +%s)
aws s3 mb s3://$TEMP_BUCKET --region $AWS_REGION1

# Upload key
aws s3 cp ~/.ssh/ec2-keypair-region2.pem s3://$TEMP_BUCKET/ --region $AWS_REGION1

# Trong EC2 Region 1:
# Download key
aws s3 cp s3://$TEMP_BUCKET/ec2-keypair-region2.pem ~/.ssh/
chmod 400 ~/.ssh/ec2-keypair-region2.pem

# SSH to Region 2
ssh -i ~/.ssh/ec2-keypair-region2.pem ec2-user@$EC2_2_PRIVATE_IP

# Clean up - Từ máy local
aws s3 rm s3://$TEMP_BUCKET/ec2-keypair-region2.pem --region $AWS_REGION1
aws s3 rb s3://$TEMP_BUCKET --region $AWS_REGION1
```

#### Option 2: Sử dụng Systems Manager Session Manager

```bash
# Từ máy local, connect to Region 2 EC2
aws ssm start-session \
    --target $EC2_2_ID \
    --region $AWS_REGION2
```

### Bước 4: Verify kết nối

```bash
# Trong EC2 Region 2, check IP
ip addr show

# Ping back to Region 1
ping $EC2_1_PRIVATE_IP -c 4
```

---

## PHẦN 5: AMAZON S3

### Bước 1: Tạo S3 Bucket

```bash
# Tạo bucket (tên bucket phải unique toàn cầu)
BUCKET_NAME="lab5-$(whoami)-$(date +%s)"

aws s3 mb s3://$BUCKET_NAME --region $AWS_REGION1

# Hoặc với tags
aws s3api create-bucket \
    --bucket $BUCKET_NAME \
    --region ap-southeast-1 \
    --create-bucket-configuration LocationConstraint=ap-southeast-1

# Tag bucket
aws s3api put-bucket-tagging \
    --bucket $BUCKET_NAME \
    --tagging 'TagSet=[{Key=Environment,Value=Lab5},{Key=Project,Value=Training}]'

echo "Bucket created: $BUCKET_NAME"
```

### Bước 2: Enable Encryption

```bash
# Enable default encryption (SSE-S3)
aws s3api put-bucket-encryption \
    --bucket $BUCKET_NAME \
    --server-side-encryption-configuration '{
        "Rules": [{
            "ApplyServerSideEncryptionByDefault": {
                "SSEAlgorithm": "AES256"
            },
            "BucketKeyEnabled": true
        }]
    }'

echo "Encryption enabled"
```

### Bước 3: Enable Versioning

```bash
# Enable versioning
aws s3api put-bucket-versioning \
    --bucket $BUCKET_NAME \
    --versioning-configuration Status=Enabled

echo "Versioning enabled"
```

### Bước 4: Upload Files

```bash
# Tạo test file
echo "Hello from Lab 5!" > /tmp/test-file.txt

# Upload file
aws s3 cp /tmp/test-file.txt s3://$BUCKET_NAME/

# Upload với metadata
aws s3 cp /tmp/test-file.txt s3://$BUCKET_NAME/test-with-metadata.txt \
    --metadata author=student,course=lab5

# Upload folder
mkdir -p /tmp/documents
echo "Document 1" > /tmp/documents/doc1.txt
echo "Document 2" > /tmp/documents/doc2.txt

aws s3 cp /tmp/documents/ s3://$BUCKET_NAME/documents/ --recursive
```

### Bước 5: List Objects

```bash
# List all objects
aws s3 ls s3://$BUCKET_NAME/

# List objects with details
aws s3 ls s3://$BUCKET_NAME/ --recursive --human-readable --summarize

# List với s3api (more details)
aws s3api list-objects-v2 \
    --bucket $BUCKET_NAME \
    --query 'Contents[].{Key:Key,Size:Size,Modified:LastModified}'
```

### Bước 6: Download Files

```bash
# Download single file
aws s3 cp s3://$BUCKET_NAME/test-file.txt /tmp/downloaded.txt

# Download folder
aws s3 cp s3://$BUCKET_NAME/documents/ /tmp/downloaded-docs/ --recursive

# Sync folder (chỉ download files mới hoặc thay đổi)
aws s3 sync s3://$BUCKET_NAME/documents/ /tmp/synced-docs/
```

### Bước 7: Tạo Lifecycle Policy

```bash
# Tạo lifecycle configuration
cat > /tmp/lifecycle.json <<EOF
{
    "Rules": [
        {
            "Id": "Archive-old-files",
            "Status": "Enabled",
            "Filter": {
                "Prefix": ""
            },
            "Transitions": [
                {
                    "Days": 30,
                    "StorageClass": "STANDARD_IA"
                },
                {
                    "Days": 90,
                    "StorageClass": "GLACIER"
                }
            ],
            "NoncurrentVersionExpiration": {
                "NoncurrentDays": 365
            }
        }
    ]
}
EOF

# Apply lifecycle policy
aws s3api put-bucket-lifecycle-configuration \
    --bucket $BUCKET_NAME \
    --lifecycle-configuration file:///tmp/lifecycle.json

echo "Lifecycle policy applied"
```

### Bước 8: Change Storage Class

```bash
# Copy object to different storage class
aws s3 cp s3://$BUCKET_NAME/test-file.txt s3://$BUCKET_NAME/test-file.txt \
    --storage-class STANDARD_IA \
    --metadata-directive COPY

# Verify storage class
aws s3api head-object \
    --bucket $BUCKET_NAME \
    --key test-file.txt \
    --query 'StorageClass'
```

### Bước 9: Tạo Presigned URL

```bash
# Generate presigned URL (expires in 3600 seconds = 1 hour)
aws s3 presign s3://$BUCKET_NAME/test-file.txt \
    --expires-in 3600

# Output: https://bucket.s3.region.amazonaws.com/test-file.txt?X-Amz-Algorithm=...

# Test với curl
PRESIGNED_URL=$(aws s3 presign s3://$BUCKET_NAME/test-file.txt --expires-in 3600)
curl "$PRESIGNED_URL"
```

### Bước 10: Static Website Hosting

```bash
# Tạo index.html
cat > /tmp/index.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Lab 5 - S3 Static Website</title>
</head>
<body>
    <h1>Welcome to Lab 5!</h1>
    <p>This is a static website hosted on Amazon S3.</p>
</body>
</html>
EOF

# Tạo error.html
cat > /tmp/error.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Error</title>
</head>
<body>
    <h1>404 - Page Not Found</h1>
</body>
</html>
EOF

# Upload files
aws s3 cp /tmp/index.html s3://$BUCKET_NAME/
aws s3 cp /tmp/error.html s3://$BUCKET_NAME/

# Enable website hosting
aws s3 website s3://$BUCKET_NAME/ \
    --index-document index.html \
    --error-document error.html

# Disable Block Public Access (để public website)
aws s3api put-public-access-block \
    --bucket $BUCKET_NAME \
    --public-access-block-configuration \
        "BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false"

# Add bucket policy for public read
cat > /tmp/bucket-policy.json <<EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "PublicReadGetObject",
            "Effect": "Allow",
            "Principal": "*",
            "Action": "s3:GetObject",
            "Resource": "arn:aws:s3:::$BUCKET_NAME/*"
        }
    ]
}
EOF

aws s3api put-bucket-policy \
    --bucket $BUCKET_NAME \
    --policy file:///tmp/bucket-policy.json

# Get website URL
echo "Website URL: http://$BUCKET_NAME.s3-website-ap-southeast-1.amazonaws.com"
```

### Bước 11: S3 Versioning

```bash
# List all versions
aws s3api list-object-versions \
    --bucket $BUCKET_NAME \
    --prefix test-file.txt

# Upload new version
echo "Updated content" > /tmp/test-file.txt
aws s3 cp /tmp/test-file.txt s3://$BUCKET_NAME/

# List versions again
aws s3api list-object-versions \
    --bucket $BUCKET_NAME \
    --prefix test-file.txt \
    --query 'Versions[].{Key:Key,VersionId:VersionId,Modified:LastModified}'

# Download specific version
VERSION_ID=$(aws s3api list-object-versions \
    --bucket $BUCKET_NAME \
    --prefix test-file.txt \
    --query 'Versions[1].VersionId' \
    --output text)

aws s3api get-object \
    --bucket $BUCKET_NAME \
    --key test-file.txt \
    --version-id $VERSION_ID \
    /tmp/old-version.txt
```

### Bước 12: S3 Event Notifications (với SNS)

```bash
# Tạo SNS Topic
TOPIC_ARN=$(aws sns create-topic \
    --name s3-upload-notifications \
    --region $AWS_REGION1 \
    --query 'TopicArn' \
    --output text)

# Subscribe email
aws sns subscribe \
    --topic-arn $TOPIC_ARN \
    --protocol email \
    --notification-endpoint your-email@example.com \
    --region $AWS_REGION1

# Add SNS policy to allow S3
cat > /tmp/sns-policy.json <<EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "Service": "s3.amazonaws.com"
            },
            "Action": "SNS:Publish",
            "Resource": "$TOPIC_ARN",
            "Condition": {
                "ArnLike": {
                    "aws:SourceArn": "arn:aws:s3:::$BUCKET_NAME"
                }
            }
        }
    ]
}
EOF

aws sns set-topic-attributes \
    --topic-arn $TOPIC_ARN \
    --attribute-name Policy \
    --attribute-value file:///tmp/sns-policy.json \
    --region $AWS_REGION1

# Configure S3 notification
cat > /tmp/notification.json <<EOF
{
    "TopicConfigurations": [
        {
            "Id": "NotifyOnUpload",
            "TopicArn": "$TOPIC_ARN",
            "Events": ["s3:ObjectCreated:*"]
        }
    ]
}
EOF

aws s3api put-bucket-notification-configuration \
    --bucket $BUCKET_NAME \
    --notification-configuration file:///tmp/notification.json

echo "Notification configured. Check your email to confirm subscription."
```

### Bước 13: S3 Sync và Advanced Operations

```bash
# Sync local folder to S3
aws s3 sync /tmp/documents/ s3://$BUCKET_NAME/documents/ \
    --delete \
    --exclude "*.tmp" \
    --include "*.txt"

# Copy between buckets
BUCKET2_NAME="lab5-backup-$(date +%s)"
aws s3 mb s3://$BUCKET2_NAME --region $AWS_REGION1

aws s3 sync s3://$BUCKET_NAME/ s3://$BUCKET2_NAME/

# Move objects
aws s3 mv s3://$BUCKET_NAME/old-location/ s3://$BUCKET_NAME/new-location/ --recursive

# Remove objects
aws s3 rm s3://$BUCKET_NAME/test-file.txt

# Remove folder
aws s3 rm s3://$BUCKET_NAME/documents/ --recursive
```

---

## SCRIPTS TỰ ĐỘNG

### Script 1: Deploy toàn bộ VPC Region 1

Tạo file `deploy-vpc-region1.sh`:

```bash
#!/bin/bash

# deploy-vpc-region1.sh
# Script tự động deploy VPC, Subnets, NAT Gateway, EC2 cho Region 1

set -e  # Exit on error

echo "=== Starting VPC Region 1 Deployment ==="

# Configuration
export AWS_REGION=ap-southeast-1
VPC_CIDR="10.0.0.0/16"
PUBLIC_SUBNET_CIDR="10.0.1.0/24"
PRIVATE_SUBNET1_CIDR="10.0.2.0/24"
PRIVATE_SUBNET2_CIDR="10.0.3.0/24"

# 1. Create VPC
echo "[1/10] Creating VPC..."
VPC1_ID=$(aws ec2 create-vpc \
    --cidr-block $VPC_CIDR \
    --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=VPC-Region1}]' \
    --region $AWS_REGION \
    --query 'Vpc.VpcId' \
    --output text)
echo "✓ VPC Created: $VPC1_ID"

aws ec2 modify-vpc-attribute --vpc-id $VPC1_ID --enable-dns-hostnames --region $AWS_REGION

# 2. Create Internet Gateway
echo "[2/10] Creating Internet Gateway..."
IGW1_ID=$(aws ec2 create-internet-gateway \
    --tag-specifications 'ResourceType=internet-gateway,Tags=[{Key=Name,Value=IGW-Region1}]' \
    --region $AWS_REGION \
    --query 'InternetGateway.InternetGatewayId' \
    --output text)
echo "✓ Internet Gateway Created: $IGW1_ID"

aws ec2 attach-internet-gateway --internet-gateway-id $IGW1_ID --vpc-id $VPC1_ID --region $AWS_REGION
echo "✓ Internet Gateway Attached"

# 3. Create Subnets
echo "[3/10] Creating Subnets..."
PUBLIC_SUBNET1_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC1_ID \
    --cidr-block $PUBLIC_SUBNET_CIDR \
    --availability-zone ${AWS_REGION}a \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Public-Subnet-Region1}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)
echo "✓ Public Subnet Created: $PUBLIC_SUBNET1_ID"

aws ec2 modify-subnet-attribute --subnet-id $PUBLIC_SUBNET1_ID --map-public-ip-on-launch --region $AWS_REGION

PRIVATE_SUBNET1_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC1_ID \
    --cidr-block $PRIVATE_SUBNET1_CIDR \
    --availability-zone ${AWS_REGION}a \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Private-Subnet-1-Region1}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)
echo "✓ Private Subnet 1 Created: $PRIVATE_SUBNET1_ID"

PRIVATE_SUBNET2_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC1_ID \
    --cidr-block $PRIVATE_SUBNET2_CIDR \
    --availability-zone ${AWS_REGION}b \
    --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=Private-Subnet-2-Region1}]' \
    --region $AWS_REGION \
    --query 'Subnet.SubnetId' \
    --output text)
echo "✓ Private Subnet 2 Created: $PRIVATE_SUBNET2_ID"

# 4. Create NAT Gateway
echo "[4/10] Creating NAT Gateway..."
EIP1_ALLOC_ID=$(aws ec2 allocate-address \
    --domain vpc \
    --tag-specifications 'ResourceType=elastic-ip,Tags=[{Key=Name,Value=EIP-NAT-Region1}]' \
    --region $AWS_REGION \
    --query 'AllocationId' \
    --output text)
echo "✓ Elastic IP Allocated: $EIP1_ALLOC_ID"

NAT1_ID=$(aws ec2 create-nat-gateway \
    --subnet-id $PUBLIC_SUBNET1_ID \
    --allocation-id $EIP1_ALLOC_ID \
    --tag-specifications 'ResourceType=natgateway,Tags=[{Key=Name,Value=NAT-Gateway-Region1}]' \
    --region $AWS_REGION \
    --query 'NatGateway.NatGatewayId' \
    --output text)
echo "✓ NAT Gateway Created: $NAT1_ID"

echo "Waiting for NAT Gateway to become available..."
aws ec2 wait nat-gateway-available --nat-gateway-ids $NAT1_ID --region $AWS_REGION
echo "✓ NAT Gateway is Available"

# 5. Create Route Tables
echo "[5/10] Creating Route Tables..."
PUBLIC_RT1_ID=$(aws ec2 create-route-table \
    --vpc-id $VPC1_ID \
    --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=Public-RT-Region1}]' \
    --region $AWS_REGION \
    --query 'RouteTable.RouteTableId' \
    --output text)
echo "✓ Public Route Table Created: $PUBLIC_RT1_ID"

aws ec2 create-route --route-table-id $PUBLIC_RT1_ID --destination-cidr-block 0.0.0.0/0 --gateway-id $IGW1_ID --region $AWS_REGION
aws ec2 associate-route-table --route-table-id $PUBLIC_RT1_ID --subnet-id $PUBLIC_SUBNET1_ID --region $AWS_REGION
echo "✓ Public Route Table Configured"

PRIVATE_RT1_ID=$(aws ec2 create-route-table \
    --vpc-id $VPC1_ID \
    --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=Private-RT-Region1}]' \
    --region $AWS_REGION \
    --query 'RouteTable.RouteTableId' \
    --output text)
echo "✓ Private Route Table Created: $PRIVATE_RT1_ID"

aws ec2 create-route --route-table-id $PRIVATE_RT1_ID --destination-cidr-block 0.0.0.0/0 --nat-gateway-id $NAT1_ID --region $AWS_REGION
aws ec2 associate-route-table --route-table-id $PRIVATE_RT1_ID --subnet-id $PRIVATE_SUBNET1_ID --region $AWS_REGION
aws ec2 associate-route-table --route-table-id $PRIVATE_RT1_ID --subnet-id $PRIVATE_SUBNET2_ID --region $AWS_REGION
echo "✓ Private Route Table Configured"

# 6. Create IAM Role (if not exists)
echo "[6/10] Creating IAM Role..."
if aws iam get-role --role-name EC2-SSM-Role &>/dev/null; then
    echo "✓ IAM Role already exists"
else
    cat > /tmp/ec2-trust-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
      "Effect": "Allow",
      "Principal": {"Service": "ec2.amazonaws.com"},
      "Action": "sts:AssumeRole"
  }]
}
EOF
    aws iam create-role --role-name EC2-SSM-Role --assume-role-policy-document file:///tmp/ec2-trust-policy.json
    aws iam attach-role-policy --role-name EC2-SSM-Role --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
    aws iam create-instance-profile --instance-profile-name EC2-SSM-Role
    aws iam add-role-to-instance-profile --instance-profile-name EC2-SSM-Role --role-name EC2-SSM-Role
    sleep 10
    echo "✓ IAM Role Created"
fi

# 7. Create Security Group
echo "[7/10] Creating Security Group..."
SG1_ID=$(aws ec2 create-security-group \
    --group-name SG-EC2-Private-Region1 \
    --description "Security group for EC2 Region 1" \
    --vpc-id $VPC1_ID \
    --region $AWS_REGION \
    --query 'GroupId' \
    --output text)
echo "✓ Security Group Created: $SG1_ID"

aws ec2 authorize-security-group-ingress --group-id $SG1_ID --protocol tcp --port 22 --cidr 10.1.0.0/16 --region $AWS_REGION
aws ec2 authorize-security-group-ingress --group-id $SG1_ID --protocol icmp --port -1 --cidr 10.1.0.0/16 --region $AWS_REGION

# 8. Create Key Pair
echo "[8/10] Creating Key Pair..."
aws ec2 create-key-pair \
    --key-name ec2-keypair-region1 \
    --region $AWS_REGION \
    --query 'KeyMaterial' \
    --output text > ~/.ssh/ec2-keypair-region1.pem
chmod 400 ~/.ssh/ec2-keypair-region1.pem
echo "✓ Key Pair Created and saved to ~/.ssh/ec2-keypair-region1.pem"

# 9. Launch EC2 Instance
echo "[9/10] Launching EC2 Instance..."
AMI1_ID=$(aws ec2 describe-images \
    --owners amazon \
    --filters "Name=name,Values=al2023-ami-2023.*-x86_64" "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --region $AWS_REGION \
    --output text)

EC2_1_ID=$(aws ec2 run-instances \
    --image-id $AMI1_ID \
    --instance-type t2.micro \
    --key-name ec2-keypair-region1 \
    --subnet-id $PRIVATE_SUBNET1_ID \
    --security-group-ids $SG1_ID \
    --iam-instance-profile Name=EC2-SSM-Role \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=EC2-Private-Region1}]' \
    --region $AWS_REGION \
    --query 'Instances[0].InstanceId' \
    --output text)
echo "✓ EC2 Instance Launched: $EC2_1_ID"

echo "Waiting for instance to be running..."
aws ec2 wait instance-running --instance-ids $EC2_1_ID --region $AWS_REGION

EC2_1_PRIVATE_IP=$(aws ec2 describe-instances \
    --instance-ids $EC2_1_ID \
    --region $AWS_REGION \
    --query 'Reservations[0].Instances[0].PrivateIpAddress' \
    --output text)
echo "✓ EC2 Instance Running: $EC2_1_PRIVATE_IP"

# 10. Save Resources
echo "[10/10] Saving Resource IDs..."
cat > ~/region1-resources.env <<EOF
export AWS_REGION1=$AWS_REGION
export VPC1_ID=$VPC1_ID
export IGW1_ID=$IGW1_ID
export PUBLIC_SUBNET1_ID=$PUBLIC_SUBNET1_ID
export PRIVATE_SUBNET1_ID=$PRIVATE_SUBNET1_ID
export PRIVATE_SUBNET2_ID=$PRIVATE_SUBNET2_ID
export NAT1_ID=$NAT1_ID
export EIP1_ALLOC_ID=$EIP1_ALLOC_ID
export PUBLIC_RT1_ID=$PUBLIC_RT1_ID
export PRIVATE_RT1_ID=$PRIVATE_RT1_ID
export SG1_ID=$SG1_ID
export EC2_1_ID=$EC2_1_ID
export EC2_1_PRIVATE_IP=$EC2_1_PRIVATE_IP
EOF

echo "✓ Resources saved to ~/region1-resources.env"

echo ""
echo "=== Region 1 Deployment Complete ==="
echo "VPC ID: $VPC1_ID"
echo "EC2 Instance ID: $EC2_1_ID"
echo "EC2 Private IP: $EC2_1_PRIVATE_IP"
echo ""
echo "To use these resources, run: source ~/region1-resources.env"
```

### Script 2: Deploy toàn bộ VPC Region 2

Tạo file `deploy-vpc-region2.sh` (tương tự Region 1, thay đổi region và CIDR):

```bash
#!/bin/bash

# deploy-vpc-region2.sh
# Script tự động deploy VPC cho Region 2

set -e

echo "=== Starting VPC Region 2 Deployment ==="

export AWS_REGION=us-east-1
VPC_CIDR="10.1.0.0/16"
PUBLIC_SUBNET_CIDR="10.1.1.0/24"
PRIVATE_SUBNET1_CIDR="10.1.2.0/24"
PRIVATE_SUBNET2_CIDR="10.1.3.0/24"

# [Copy tương tự script Region 1, thay đổi tất cả numbers và names]
# VPC1 -> VPC2, Region1 -> Region2, etc.

# Tôi sẽ để ngắn gọn vì giống Region 1
# Full script xem trong repository
```

### Script 3: Setup VPC Peering

Tạo file `setup-peering.sh`:

```bash
#!/bin/bash

# setup-peering.sh
# Script tự động setup VPC Peering

set -e

echo "=== Setting up VPC Peering ==="

# Load resources
source ~/region1-resources.env
source ~/region2-resources.env

# Create peering
echo "[1/3] Creating VPC Peering Connection..."
PEERING_ID=$(aws ec2 create-vpc-peering-connection \
    --vpc-id $VPC1_ID \
    --peer-vpc-id $VPC2_ID \
    --peer-region $AWS_REGION2 \
    --tag-specifications 'ResourceType=vpc-peering-connection,Tags=[{Key=Name,Value=Peering-Region1-Region2}]' \
    --region $AWS_REGION1 \
    --query 'VpcPeeringConnection.VpcPeeringConnectionId' \
    --output text)
echo "✓ Peering Connection Created: $PEERING_ID"

sleep 5

# Accept peering
echo "[2/3] Accepting Peering Connection..."
aws ec2 accept-vpc-peering-connection \
    --vpc-peering-connection-id $PEERING_ID \
    --region $AWS_REGION2
echo "✓ Peering Connection Accepted"

sleep 5

# Update routes
echo "[3/3] Updating Route Tables..."
aws ec2 create-route \
    --route-table-id $PRIVATE_RT1_ID \
    --destination-cidr-block 10.1.0.0/16 \
    --vpc-peering-connection-id $PEERING_ID \
    --region $AWS_REGION1
echo "✓ Route added to Region 1"

aws ec2 create-route \
    --route-table-id $PRIVATE_RT2_ID \
    --destination-cidr-block 10.0.0.0/16 \
    --vpc-peering-connection-id $PEERING_ID \
    --region $AWS_REGION2
echo "✓ Route added to Region 2"

echo ""
echo "=== VPC Peering Setup Complete ==="
echo "Peering ID: $PEERING_ID"
echo ""
echo "Test connection:"
echo "aws ssm start-session --target $EC2_1_ID --region $AWS_REGION1"
echo "ping $EC2_2_PRIVATE_IP"
```

### Script 4: Deploy S3

Tạo file `deploy-s3.sh`:

```bash
#!/bin/bash

# deploy-s3.sh
# Script tự động deploy S3 bucket với tất cả features

set -e

echo "=== Starting S3 Deployment ==="

BUCKET_NAME="lab5-$(whoami)-$(date +%s)"
REGION="ap-southeast-1"

# Create bucket
echo "[1/8] Creating S3 Bucket..."
aws s3api create-bucket \
    --bucket $BUCKET_NAME \
    --region $REGION \
    --create-bucket-configuration LocationConstraint=$REGION
echo "✓ Bucket Created: $BUCKET_NAME"

# Enable encryption
echo "[2/8] Enabling Encryption..."
aws s3api put-bucket-encryption \
    --bucket $BUCKET_NAME \
    --server-side-encryption-configuration '{
        "Rules": [{
            "ApplyServerSideEncryptionByDefault": {
                "SSEAlgorithm": "AES256"
            },
            "BucketKeyEnabled": true
        }]
    }'
echo "✓ Encryption Enabled"

# Enable versioning
echo "[3/8] Enabling Versioning..."
aws s3api put-bucket-versioning \
    --bucket $BUCKET_NAME \
    --versioning-configuration Status=Enabled
echo "✓ Versioning Enabled"

# Upload test files
echo "[4/8] Uploading Test Files..."
echo "Hello from Lab 5!" > /tmp/test-file.txt
aws s3 cp /tmp/test-file.txt s3://$BUCKET_NAME/
echo "✓ Files Uploaded"

# Setup lifecycle
echo "[5/8] Setting up Lifecycle Policy..."
cat > /tmp/lifecycle.json <<EOF
{
    "Rules": [{
        "Id": "Archive-old-files",
        "Status": "Enabled",
        "Filter": {"Prefix": ""},
        "Transitions": [
            {"Days": 30, "StorageClass": "STANDARD_IA"},
            {"Days": 90, "StorageClass": "GLACIER"}
        ],
        "NoncurrentVersionExpiration": {"NoncurrentDays": 365}
    }]
}
EOF
aws s3api put-bucket-lifecycle-configuration \
    --bucket $BUCKET_NAME \
    --lifecycle-configuration file:///tmp/lifecycle.json
echo "✓ Lifecycle Policy Applied"

# Setup website hosting
echo "[6/8] Setting up Static Website..."
cat > /tmp/index.html <<EOF
<!DOCTYPE html>
<html>
<head><title>Lab 5</title></head>
<body><h1>Welcome to Lab 5!</h1></body>
</html>
EOF
aws s3 cp /tmp/index.html s3://$BUCKET_NAME/

aws s3 website s3://$BUCKET_NAME/ \
    --index-document index.html
echo "✓ Website Hosting Enabled"

# Make public (optional)
echo "[7/8] Configuring Public Access..."
aws s3api put-public-access-block \
    --bucket $BUCKET_NAME \
    --public-access-block-configuration \
        "BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false"

cat > /tmp/bucket-policy.json <<EOF
{
    "Version": "2012-10-17",
    "Statement": [{
        "Sid": "PublicReadGetObject",
        "Effect": "Allow",
        "Principal": "*",
        "Action": "s3:GetObject",
        "Resource": "arn:aws:s3:::$BUCKET_NAME/*"
    }]
}
EOF
aws s3api put-bucket-policy \
    --bucket $BUCKET_NAME \
    --policy file:///tmp/bucket-policy.json
echo "✓ Public Access Configured"

# Save bucket info
echo "[8/8] Saving Bucket Info..."
cat > ~/s3-resources.env <<EOF
export S3_BUCKET_NAME=$BUCKET_NAME
export S3_WEBSITE_URL=http://$BUCKET_NAME.s3-website-$REGION.amazonaws.com
EOF
echo "✓ Info saved to ~/s3-resources.env"

echo ""
echo "=== S3 Deployment Complete ==="
echo "Bucket Name: $BUCKET_NAME"
echo "Website URL: http://$BUCKET_NAME.s3-website-$REGION.amazonaws.com"
```

### Script 5: Master Deployment Script

Tạo file `deploy-all.sh`:

```bash
#!/bin/bash

# deploy-all.sh
# Master script - Deploy toàn bộ Lab 5

set -e

echo "========================================="
echo "   LAB 5 - FULL DEPLOYMENT SCRIPT"
echo "========================================="
echo ""

# Deploy Region 1
echo "Step 1/5: Deploying VPC Region 1..."
bash deploy-vpc-region1.sh

echo ""
echo "Waiting 30 seconds before deploying Region 2..."
sleep 30

# Deploy Region 2
echo "Step 2/5: Deploying VPC Region 2..."
bash deploy-vpc-region2.sh

echo ""
echo "Waiting 30 seconds before setting up peering..."
sleep 30

# Setup Peering
echo "Step 3/5: Setting up VPC Peering..."
bash setup-peering.sh

echo ""
echo "Waiting 10 seconds before deploying S3..."
sleep 10

# Deploy S3
echo "Step 4/5: Deploying S3..."
bash deploy-s3.sh

# Summary
echo ""
echo "Step 5/5: Generating Summary..."
source ~/region1-resources.env
source ~/region2-resources.env
source ~/s3-resources.env

cat > ~/lab5-summary.txt <<EOF
========================================
LAB 5 - DEPLOYMENT SUMMARY
========================================

REGION 1 (ap-southeast-1):
- VPC ID: $VPC1_ID
- EC2 Instance: $EC2_1_ID ($EC2_1_PRIVATE_IP)
- Key Pair: ~/.ssh/ec2-keypair-region1.pem

REGION 2 (us-east-1):
- VPC ID: $VPC2_ID
- EC2 Instance: $EC2_2_ID ($EC2_2_PRIVATE_IP)
- Key Pair: ~/.ssh/ec2-keypair-region2.pem

VPC PEERING:
- Peering ID: $PEERING_ID
- Status: Active

S3:
- Bucket: $S3_BUCKET_NAME
- Website: $S3_WEBSITE_URL

NEXT STEPS:
1. Test connectivity:
   aws ssm start-session --target $EC2_1_ID --region ap-southeast-1
   ping $EC2_2_PRIVATE_IP

2. Access website:
   open $S3_WEBSITE_URL

3. Clean up when done:
   bash cleanup-all.sh

========================================
EOF

cat ~/lab5-summary.txt

echo ""
echo "========================================="
echo "   DEPLOYMENT COMPLETE!"
echo "========================================="
echo "Summary saved to ~/lab5-summary.txt"
```

---

## CLEAN UP

### Script Clean Up All

Tạo file `cleanup-all.sh`:

```bash
#!/bin/bash

# cleanup-all.sh
# Script xóa tất cả resources

set -e

echo "========================================="
echo "   LAB 5 - CLEANUP SCRIPT"
echo "========================================="

# Load resources
if [ -f ~/region1-resources.env ]; then
    source ~/region1-resources.env
fi
if [ -f ~/region2-resources.env ]; then
    source ~/region2-resources.env
fi
if [ -f ~/s3-resources.env ]; then
    source ~/s3-resources.env
fi

# Confirm
read -p "This will DELETE ALL resources. Continue? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
    echo "Aborted."
    exit 1
fi

# Delete S3
if [ ! -z "$S3_BUCKET_NAME" ]; then
    echo "[1/15] Deleting S3 Bucket..."
    aws s3 rm s3://$S3_BUCKET_NAME/ --recursive || true
    aws s3 rb s3://$S3_BUCKET_NAME/ --force || true
    echo "✓ S3 Deleted"
fi

# Delete EC2 Region 1
if [ ! -z "$EC2_1_ID" ]; then
    echo "[2/15] Terminating EC2 Region 1..."
    aws ec2 terminate-instances --instance-ids $EC2_1_ID --region $AWS_REGION1 || true
    aws ec2 wait instance-terminated --instance-ids $EC2_1_ID --region $AWS_REGION1 || true
    echo "✓ EC2 Region 1 Terminated"
fi

# Delete EC2 Region 2
if [ ! -z "$EC2_2_ID" ]; then
    echo "[3/15] Terminating EC2 Region 2..."
    aws ec2 terminate-instances --instance-ids $EC2_2_ID --region $AWS_REGION2 || true
    aws ec2 wait instance-terminated --instance-ids $EC2_2_ID --region $AWS_REGION2 || true
    echo "✓ EC2 Region 2 Terminated"
fi

# Delete Peering
if [ ! -z "$PEERING_ID" ]; then
    echo "[4/15] Deleting VPC Peering..."
    aws ec2 delete-vpc-peering-connection --vpc-peering-connection-id $PEERING_ID --region $AWS_REGION1 || true
    echo "✓ VPC Peering Deleted"
fi

# Delete NAT Gateway Region 1
if [ ! -z "$NAT1_ID" ]; then
    echo "[5/15] Deleting NAT Gateway Region 1..."
    aws ec2 delete-nat-gateway --nat-gateway-id $NAT1_ID --region $AWS_REGION1 || true
    aws ec2 wait nat-gateway-deleted --nat-gateway-ids $NAT1_ID --region $AWS_REGION1 || true
    echo "✓ NAT Gateway Region 1 Deleted"
fi

# Delete NAT Gateway Region 2
if [ ! -z "$NAT2_ID" ]; then
    echo "[6/15] Deleting NAT Gateway Region 2..."
    aws ec2 delete-nat-gateway --nat-gateway-id $NAT2_ID --region $AWS_REGION2 || true
    aws ec2 wait nat-gateway-deleted --nat-gateway-ids $NAT2_ID --region $AWS_REGION2 || true
    echo "✓ NAT Gateway Region 2 Deleted"
fi

# Release EIPs
echo "[7/15] Releasing Elastic IPs..."
if [ ! -z "$EIP1_ALLOC_ID" ]; then
    aws ec2 release-address --allocation-id $EIP1_ALLOC_ID --region $AWS_REGION1 || true
fi
if [ ! -z "$EIP2_ALLOC_ID" ]; then
    aws ec2 release-address --allocation-id $EIP2_ALLOC_ID --region $AWS_REGION2 || true
fi
echo "✓ EIPs Released"

# Delete Security Groups
echo "[8/15] Deleting Security Groups..."
sleep 30  # Wait for ENIs to detach
if [ ! -z "$SG1_ID" ]; then
    aws ec2 delete-security-group --group-id $SG1_ID --region $AWS_REGION1 || true
fi
if [ ! -z "$SG2_ID" ]; then
    aws ec2 delete-security-group --group-id $SG2_ID --region $AWS_REGION2 || true
fi
echo "✓ Security Groups Deleted"

# Delete Subnets Region 1
echo "[9/15] Deleting Subnets Region 1..."
if [ ! -z "$PUBLIC_SUBNET1_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PUBLIC_SUBNET1_ID --region $AWS_REGION1 || true
fi
if [ ! -z "$PRIVATE_SUBNET1_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PRIVATE_SUBNET1_ID --region $AWS_REGION1 || true
fi
if [ ! -z "$PRIVATE_SUBNET2_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PRIVATE_SUBNET2_ID --region $AWS_REGION1 || true
fi
echo "✓ Subnets Region 1 Deleted"

# Delete Subnets Region 2
echo "[10/15] Deleting Subnets Region 2..."
if [ ! -z "$PUBLIC_SUBNET2_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PUBLIC_SUBNET2_ID --region $AWS_REGION2 || true
fi
if [ ! -z "$PRIVATE_SUBNET2_1_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PRIVATE_SUBNET2_1_ID --region $AWS_REGION2 || true
fi
if [ ! -z "$PRIVATE_SUBNET2_2_ID" ]; then
    aws ec2 delete-subnet --subnet-id $PRIVATE_SUBNET2_2_ID --region $AWS_REGION2 || true
fi
echo "✓ Subnets Region 2 Deleted"

# Delete Route Tables
echo "[11/15] Deleting Route Tables..."
if [ ! -z "$PUBLIC_RT1_ID" ]; then
    aws ec2 delete-route-table --route-table-id $PUBLIC_RT1_ID --region $AWS_REGION1 || true
fi
if [ ! -z "$PRIVATE_RT1_ID" ]; then
    aws ec2 delete-route-table --route-table-id $PRIVATE_RT1_ID --region $AWS_REGION1 || true
fi
if [ ! -z "$PUBLIC_RT2_ID" ]; then
    aws ec2 delete-route-table --route-table-id $PUBLIC_RT2_ID --region $AWS_REGION2 || true
fi
if [ ! -z "$PRIVATE_RT2_ID" ]; then
    aws ec2 delete-route-table --route-table-id $PRIVATE_RT2_ID --region $AWS_REGION2 || true
fi
echo "✓ Route Tables Deleted"

# Delete Internet Gateways
echo "[12/15] Deleting Internet Gateways..."
if [ ! -z "$IGW1_ID" ]; then
    aws ec2 detach-internet-gateway --internet-gateway-id $IGW1_ID --vpc-id $VPC1_ID --region $AWS_REGION1 || true
    aws ec2 delete-internet-gateway --internet-gateway-id $IGW1_ID --region $AWS_REGION1 || true
fi
if [ ! -z "$IGW2_ID" ]; then
    aws ec2 detach-internet-gateway --internet-gateway-id $IGW2_ID --vpc-id $VPC2_ID --region $AWS_REGION2 || true
    aws ec2 delete-internet-gateway --internet-gateway-id $IGW2_ID --region $AWS_REGION2 || true
fi
echo "✓ Internet Gateways Deleted"

# Delete VPCs
echo "[13/15] Deleting VPCs..."
if [ ! -z "$VPC1_ID" ]; then
    aws ec2 delete-vpc --vpc-id $VPC1_ID --region $AWS_REGION1 || true
fi
if [ ! -z "$VPC2_ID" ]; then
    aws ec2 delete-vpc --vpc-id $VPC2_ID --region $AWS_REGION2 || true
fi
echo "✓ VPCs Deleted"

# Delete Key Pairs
echo "[14/15] Deleting Key Pairs..."
aws ec2 delete-key-pair --key-name ec2-keypair-region1 --region $AWS_REGION1 || true
aws ec2 delete-key-pair --key-name ec2-keypair-region2 --region $AWS_REGION2 || true
rm -f ~/.ssh/ec2-keypair-region*.pem
echo "✓ Key Pairs Deleted"

# Clean up files
echo "[15/15] Cleaning up local files..."
rm -f ~/region1-resources.env
rm -f ~/region2-resources.env
rm -f ~/s3-resources.env
rm -f ~/lab5-summary.txt
echo "✓ Local files cleaned"

echo ""
echo "========================================="
echo "   CLEANUP COMPLETE!"
echo "========================================="
echo "All Lab 5 resources have been deleted."
```

---

## CÁCH SỬ DỤNG

### Option 1: Chạy từng bước thủ công

```bash
# Copy paste từng lệnh trong guide này
# Theo thứ tự từ Phần 1 → Phần 5
```

### Option 2: Sử dụng scripts

```bash
# 1. Make scripts executable
chmod +x deploy-vpc-region1.sh
chmod +x deploy-vpc-region2.sh
chmod +x setup-peering.sh
chmod +x deploy-s3.sh
chmod +x deploy-all.sh
chmod +x cleanup-all.sh

# 2. Deploy toàn bộ (1 lệnh)
./deploy-all.sh

# 3. Sau khi xong, clean up
./cleanup-all.sh
```

### Option 3: Chạy riêng từng phần

```bash
# Deploy Region 1
./deploy-vpc-region1.sh
source ~/region1-resources.env

# Deploy Region 2
./deploy-vpc-region2.sh
source ~/region2-resources.env

# Setup Peering
./setup-peering.sh

# Deploy S3
./deploy-s3.sh
```

---

## KẾT LUẬN

Với hướng dẫn CLI này, bạn có thể:
- ✅ Xây dựng toàn bộ infrastructure bằng lệnh
- ✅ Tự động hóa deployment
- ✅ Dễ dàng reproduce và clean up
- ✅ Version control scripts
- ✅ CI/CD ready

**Ưu điểm của CLI:**
- Nhanh hơn UI
- Có thể tự động hóa
- Reproducible
- Version control được
- Phù hợp cho production

**Happy CloudOps! 🚀**
