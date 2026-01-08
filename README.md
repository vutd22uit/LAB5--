# LAB 5 - AWS VPC, EC2 VÀ S3

## 🚀 QUICK START

### Tự động deploy bằng AWS CLI (Khuyên dùng!)

```bash
# Deploy toàn bộ lab trong 10-15 phút
cd scripts
chmod +x deploy-all.sh
./deploy-all.sh

# Clean up khi hoàn thành
./cleanup-all.sh
```

📖 **Chi tiết:** Xem [CLI-GUIDE.md](CLI-GUIDE.md) và [scripts/README.md](scripts/README.md)

---

## MỤC LỤC

### 🎯 Cách thực hiện
- **Option 1:** [Tự động bằng AWS CLI](#tự-động-bằng-aws-cli) ⚡ (Khuyên dùng)
- **Option 2:** [Thủ công qua AWS Console](#hướng-dẫn-chi-tiết-ui) (Dưới đây)

### 📚 Nội dung chi tiết
1. [Giới thiệu](#giới-thiệu)
2. [Yêu cầu chuẩn bị](#yêu-cầu-chuẩn-bị)
3. [Phần 1: VPC và EC2](#phần-1-vpc-và-ec2)
   - [Bước 1: Tạo VPC đầu tiên (Region 1)](#bước-1-tạo-vpc-đầu-tiên-region-1)
   - [Bước 2: Tạo VPC thứ hai (Region 2)](#bước-2-tạo-vpc-thứ-hai-region-2)
   - [Bước 3: Tạo IAM Role cho EC2](#bước-3-tạo-iam-role-cho-ec2)
   - [Bước 4: Tạo EC2 instances](#bước-4-tạo-ec2-instances)
   - [Bước 5: Tạo VPC Peering Connection](#bước-5-tạo-vpc-peering-connection)
   - [Bước 6: Test SSH giữa 2 EC2](#bước-6-test-ssh-giữa-2-ec2)
4. [Phần 2: Amazon S3](#phần-2-amazon-s3)
5. [Troubleshooting](#troubleshooting)
6. [Clean Up](#clean-up)

---

## TỰ ĐỘNG BẰNG AWS CLI

### ⚡ Deploy nhanh (10-15 phút)

Thay vì làm thủ công qua UI, bạn có thể tự động hóa toàn bộ với AWS CLI:

```bash
# 1. Configure AWS CLI
aws configure

# 2. Deploy toàn bộ
cd scripts
./deploy-all.sh

# 3. Sau khi hoàn thành, clean up
./cleanup-all.sh
```

### 📁 Files hướng dẫn

- **[CLI-GUIDE.md](CLI-GUIDE.md)** - Hướng dẫn chi tiết từng lệnh AWS CLI
- **[scripts/README.md](scripts/README.md)** - Hướng dẫn sử dụng scripts
- **[scripts/deploy-all.sh](scripts/deploy-all.sh)** - Script tự động deploy
- **[scripts/cleanup-all.sh](scripts/cleanup-all.sh)** - Script clean up

### 💡 Ưu điểm CLI

- ✅ Nhanh hơn (10-15 phút vs 2-3 giờ UI)
- ✅ Tự động hóa hoàn toàn
- ✅ Dễ reproduce và version control
- ✅ Phù hợp cho production
- ✅ Học được AWS CLI (quan trọng!)

---

## HƯỚNG DẪN CHI TIẾT (UI)

Nếu bạn muốn làm thủ công qua AWS Console để hiểu rõ từng bước:

---

## GIỚI THIỆU

Lab 5 giúp bạn thực hành với các dịch vụ AWS cốt lõi:
- **VPC (Virtual Private Cloud)**: Mạng ảo riêng biệt trong AWS
- **EC2 (Elastic Compute Cloud)**: Máy chủ ảo
- **S3 (Simple Storage Service)**: Dịch vụ lưu trữ đối tượng
- **VPC Peering**: Kết nối giữa các VPC
- **IAM (Identity and Access Management)**: Quản lý quyền truy cập

### Kiến trúc tổng quan

```
Region 1 (ap-southeast-1)          Region 2 (us-east-1)
┌─────────────────────────┐        ┌─────────────────────────┐
│ VPC 1: 10.0.0.0/16      │        │ VPC 2: 10.1.0.0/16      │
│                         │        │                         │
│ ┌─────────────────────┐ │        │ ┌─────────────────────┐ │
│ │ Public Subnet       │ │        │ │ Public Subnet       │ │
│ │ 10.0.1.0/24         │ │        │ │ 10.1.1.0/24         │ │
│ │ - Internet Gateway  │ │        │ │ - Internet Gateway  │ │
│ │ - NAT Gateway       │ │        │ │ - NAT Gateway       │ │
│ └─────────────────────┘ │        │ └─────────────────────┘ │
│                         │        │                         │
│ ┌─────────────────────┐ │        │ ┌─────────────────────┐ │
│ │ Private Subnet 1    │ │        │ │ Private Subnet 1    │ │
│ │ 10.0.2.0/24         │ │        │ │ 10.1.2.0/24         │ │
│ │ - EC2 Instance A    │◄├────────┤►│ - EC2 Instance B    │ │
│ └─────────────────────┘ │ Peering│ └─────────────────────┘ │
│                         │        │                         │
│ ┌─────────────────────┐ │        │ ┌─────────────────────┐ │
│ │ Private Subnet 2    │ │        │ │ Private Subnet 2    │ │
│ │ 10.0.3.0/24         │ │        │ │ 10.1.3.0/24         │ │
│ └─────────────────────┘ │        │ └─────────────────────┘ │
└─────────────────────────┘        └─────────────────────────┘
```

---

## YÊU CẦU CHUẨN BỊ

### 1. Tài khoản AWS
- Tài khoản AWS đã được kích hoạt
- Có quyền tạo VPC, EC2, S3, IAM Role
- Thẻ thanh toán đã được liên kết (dùng Free Tier để tránh phí)

### 2. Kiến thức cơ bản
- Hiểu biết về mạng (IP, subnet, routing)
- Biết cách sử dụng SSH
- Hiểu về cloud computing cơ bản

### 3. Tools cần thiết
- Trình duyệt web
- SSH client (Windows: PuTTY hoặc Windows Terminal, Mac/Linux: Terminal)

---

## PHẦN 1: VPC VÀ EC2

### BƯỚC 1: TẠO VPC ĐẦU TIÊN (REGION 1)

#### 1.1. Chọn Region
1. Đăng nhập vào AWS Console: https://console.aws.amazon.com
2. Ở góc trên bên phải, chọn **Region**: `ap-southeast-1` (Singapore)
   - Click vào tên region hiện tại
   - Chọn "Asia Pacific (Singapore) ap-southeast-1"

#### 1.2. Tạo VPC
1. Tìm kiếm "VPC" trong thanh tìm kiếm AWS Console
2. Click vào **VPC** để mở VPC Dashboard
3. Click **Create VPC**
4. Điền thông tin:
   ```
   Resources to create: VPC only
   Name tag: VPC-Region1
   IPv4 CIDR block: 10.0.0.0/16
   IPv6 CIDR block: No IPv6 CIDR block
   Tenancy: Default
   Tags:
     - Key: Name, Value: VPC-Region1
     - Key: Environment, Value: Lab5
   ```
5. Click **Create VPC**

**✅ Checkpoint**: Bạn sẽ thấy VPC ID (ví dụ: vpc-0123456789abcdef0)

#### 1.3. Tạo Internet Gateway
1. Trong VPC Dashboard, chọn **Internet Gateways** ở menu bên trái
2. Click **Create internet gateway**
3. Điền:
   ```
   Name tag: IGW-Region1
   ```
4. Click **Create internet gateway**
5. Sau khi tạo xong, click **Actions** → **Attach to VPC**
6. Chọn VPC: **VPC-Region1**
7. Click **Attach internet gateway**

**✅ Checkpoint**: Internet Gateway có trạng thái "Attached"

#### 1.4. Tạo Subnets

##### 1.4.1. Tạo Public Subnet
1. Chọn **Subnets** trong menu bên trái
2. Click **Create subnet**
3. Điền thông tin:
   ```
   VPC ID: VPC-Region1 (chọn từ dropdown)

   Subnet settings:
   Subnet name: Public-Subnet-Region1
   Availability Zone: ap-southeast-1a
   IPv4 CIDR block: 10.0.1.0/24
   ```
4. Click **Create subnet**

##### 1.4.2. Tạo Private Subnet 1
1. Click **Create subnet** lần nữa
2. Điền:
   ```
   VPC ID: VPC-Region1

   Subnet name: Private-Subnet-1-Region1
   Availability Zone: ap-southeast-1a
   IPv4 CIDR block: 10.0.2.0/24
   ```
3. Click **Create subnet**

##### 1.4.3. Tạo Private Subnet 2
1. Click **Create subnet** lần nữa
2. Điền:
   ```
   VPC ID: VPC-Region1

   Subnet name: Private-Subnet-2-Region1
   Availability Zone: ap-southeast-1b
   IPv4 CIDR block: 10.0.3.0/24
   ```
3. Click **Create subnet**

**✅ Checkpoint**: Bạn có 3 subnets trong VPC-Region1

#### 1.5. Cấu hình Public Subnet để auto-assign Public IP
1. Chọn **Public-Subnet-Region1**
2. Click **Actions** → **Edit subnet settings**
3. Check vào **Enable auto-assign public IPv4 address**
4. Click **Save**

#### 1.6. Tạo NAT Gateway
1. Trong VPC Dashboard, chọn **NAT Gateways**
2. Click **Create NAT gateway**
3. Điền:
   ```
   Name: NAT-Gateway-Region1
   Subnet: Public-Subnet-Region1 (NAT Gateway phải ở public subnet)
   Connectivity type: Public
   Elastic IP allocation ID: Click "Allocate Elastic IP" để tạo mới
   ```
4. Click **Create NAT gateway**
5. Đợi 2-3 phút cho NAT Gateway chuyển sang trạng thái "Available"

**💡 Giải thích**: NAT Gateway cho phép các EC2 trong private subnet truy cập Internet (outbound) mà không cần public IP.

**✅ Checkpoint**: NAT Gateway có trạng thái "Available"

#### 1.7. Cấu hình Route Tables

##### 1.7.1. Tạo Route Table cho Public Subnet
1. Chọn **Route Tables** trong menu bên trái
2. Click **Create route table**
3. Điền:
   ```
   Name: Public-RT-Region1
   VPC: VPC-Region1
   ```
4. Click **Create route table**
5. Sau khi tạo, chọn route table vừa tạo
6. Chọn tab **Routes** → Click **Edit routes**
7. Click **Add route**
8. Điền:
   ```
   Destination: 0.0.0.0/0
   Target: Internet Gateway → chọn IGW-Region1
   ```
9. Click **Save changes**
10. Chọn tab **Subnet associations** → Click **Edit subnet associations**
11. Check vào **Public-Subnet-Region1**
12. Click **Save associations**

##### 1.7.2. Tạo Route Table cho Private Subnets
1. Click **Create route table**
2. Điền:
   ```
   Name: Private-RT-Region1
   VPC: VPC-Region1
   ```
3. Click **Create route table**
4. Chọn route table vừa tạo
5. Chọn tab **Routes** → Click **Edit routes**
6. Click **Add route**
7. Điền:
   ```
   Destination: 0.0.0.0/0
   Target: NAT Gateway → chọn NAT-Gateway-Region1
   ```
8. Click **Save changes**
9. Chọn tab **Subnet associations** → Click **Edit subnet associations**
10. Check vào **Private-Subnet-1-Region1** và **Private-Subnet-2-Region1**
11. Click **Save associations**

**✅ Checkpoint**:
- Public subnet có route tới Internet Gateway
- Private subnets có route tới NAT Gateway

---

### BƯỚC 2: TẠO VPC THỨ HAI (REGION 2)

#### 2.1. Chuyển sang Region 2
1. Ở góc trên bên phải AWS Console, click vào region name
2. Chọn **US East (N. Virginia) us-east-1**

#### 2.2. Lặp lại các bước tương tự như Region 1

**📝 Lưu ý**: Thay đổi các giá trị sau:

| Thành phần | Region 1 (đã tạo) | Region 2 (cần tạo) |
|------------|-------------------|-------------------|
| VPC Name | VPC-Region1 | VPC-Region2 |
| VPC CIDR | 10.0.0.0/16 | 10.1.0.0/16 |
| IGW Name | IGW-Region1 | IGW-Region2 |
| Public Subnet Name | Public-Subnet-Region1 | Public-Subnet-Region2 |
| Public Subnet CIDR | 10.0.1.0/24 | 10.1.1.0/24 |
| Private Subnet 1 Name | Private-Subnet-1-Region1 | Private-Subnet-1-Region2 |
| Private Subnet 1 CIDR | 10.0.2.0/24 | 10.1.2.0/24 |
| Private Subnet 2 Name | Private-Subnet-2-Region1 | Private-Subnet-2-Region2 |
| Private Subnet 2 CIDR | 10.0.3.0/24 | 10.1.3.0/24 |
| NAT Gateway Name | NAT-Gateway-Region1 | NAT-Gateway-Region2 |
| Public RT Name | Public-RT-Region1 | Public-RT-Region2 |
| Private RT Name | Private-RT-Region1 | Private-RT-Region2 |
| Availability Zone | ap-southeast-1a, ap-southeast-1b | us-east-1a, us-east-1b |

#### 2.3. Checklist cho Region 2
- [ ] VPC-Region2 đã tạo với CIDR 10.1.0.0/16
- [ ] Internet Gateway đã attach vào VPC
- [ ] 3 subnets đã tạo (1 public, 2 private)
- [ ] Public subnet có auto-assign public IP
- [ ] NAT Gateway đã tạo và có trạng thái "Available"
- [ ] Public Route Table có route tới Internet Gateway
- [ ] Private Route Table có route tới NAT Gateway
- [ ] Subnets đã associate với đúng route tables

---

### BƯỚC 3: TẠO IAM ROLE CHO EC2

IAM Role cho phép EC2 instances truy cập vào AWS Systems Manager Session Manager để connect vào console mà không cần SSH key hoặc public IP.

#### 3.1. Tạo IAM Role
1. Trong AWS Console, tìm kiếm "IAM"
2. Click vào **IAM** để mở IAM Dashboard
3. Trong menu bên trái, chọn **Roles**
4. Click **Create role**

#### 3.2. Cấu hình Role
1. **Step 1: Select trusted entity**
   ```
   Trusted entity type: AWS service
   Use case: EC2
   ```
   Click **Next**

2. **Step 2: Add permissions**
   - Tìm kiếm: `AmazonSSMManagedInstanceCore`
   - Check vào policy **AmazonSSMManagedInstanceCore**
   - Click **Next**

3. **Step 3: Name, review, and create**
   ```
   Role name: EC2-SSM-Role
   Description: Role for EC2 to use Systems Manager Session Manager
   ```
   - Click **Create role**

**✅ Checkpoint**: Role "EC2-SSM-Role" đã được tạo

**💡 Giải thích**:
- **AmazonSSMManagedInstanceCore**: Policy cho phép EC2 giao tiếp với Systems Manager
- **Session Manager**: Cho phép connect vào EC2 qua browser mà không cần SSH key

---

### BƯỚC 4: TẠO EC2 INSTANCES

#### 4.1. Tạo Security Group cho EC2 trong Region 1

##### 4.1.1. Chuyển về Region 1
1. Chọn region **ap-southeast-1** (Singapore)

##### 4.1.2. Tạo Security Group
1. Trong VPC Dashboard, chọn **Security Groups**
2. Click **Create security group**
3. Điền:
   ```
   Security group name: SG-EC2-Private-Region1
   Description: Security group for EC2 in private subnet Region 1
   VPC: VPC-Region1

   Inbound rules:
   - Click "Add rule"
     Type: SSH
     Protocol: TCP
     Port range: 22
     Source: Custom → 10.1.0.0/16 (CIDR của VPC Region 2)
     Description: Allow SSH from VPC Region 2

   - Click "Add rule"
     Type: All ICMP - IPv4
     Protocol: ICMP
     Port range: All
     Source: Custom → 10.1.0.0/16
     Description: Allow ping from VPC Region 2

   Outbound rules:
   (Giữ nguyên rule mặc định: All traffic to 0.0.0.0/0)
   ```
4. Click **Create security group**

#### 4.2. Tạo EC2 Instance trong Region 1

1. Tìm kiếm "EC2" trong AWS Console
2. Click vào **EC2**
3. Click **Launch instances**
4. Điền thông tin:

   **Name and tags:**
   ```
   Name: EC2-Private-Region1
   ```

   **Application and OS Images (Amazon Machine Image):**
   ```
   Quick Start: Amazon Linux
   Amazon Machine Image (AMI): Amazon Linux 2023 AMI (Free tier eligible)
   Architecture: 64-bit (x86)
   ```

   **Instance type:**
   ```
   Instance type: t2.micro (Free tier eligible)
   ```

   **Key pair (login):**
   ```
   - Click "Create new key pair"
   Key pair name: ec2-keypair-region1
   Key pair type: RSA
   Private key file format: .pem (for Mac/Linux) hoặc .ppk (for Windows/PuTTY)
   - Click "Create key pair"
   - File sẽ tự động download, LƯU GIỮ FILE NÀY!
   ```

   **Network settings:**
   ```
   Click "Edit"

   VPC: VPC-Region1
   Subnet: Private-Subnet-1-Region1
   Auto-assign public IP: Disable
   Firewall (security groups): Select existing security group
   Security groups: SG-EC2-Private-Region1
   ```

   **Advanced details:**
   ```
   Scroll down to "IAM instance profile"
   IAM instance profile: EC2-SSM-Role
   ```

5. Click **Launch instance**
6. Đợi instance chuyển sang trạng thái "Running"

**✅ Checkpoint**: EC2 instance có:
- State: Running
- Status check: 2/2 checks passed (đợi 2-3 phút)
- Private IPv4: 10.0.2.x
- No public IP

#### 4.3. Tạo Security Group và EC2 cho Region 2

##### 4.3.1. Chuyển sang Region 2
1. Chọn region **us-east-1** (N. Virginia)

##### 4.3.2. Tạo Security Group
1. Trong VPC Dashboard, chọn **Security Groups**
2. Click **Create security group**
3. Điền:
   ```
   Security group name: SG-EC2-Private-Region2
   Description: Security group for EC2 in private subnet Region 2
   VPC: VPC-Region2

   Inbound rules:
   - Type: SSH
     Source: Custom → 10.0.0.0/16 (CIDR của VPC Region 1)
     Description: Allow SSH from VPC Region 1

   - Type: All ICMP - IPv4
     Source: Custom → 10.0.0.0/16
     Description: Allow ping from VPC Region 1
   ```
4. Click **Create security group**

##### 4.3.3. Tạo EC2 Instance
Lặp lại các bước tương tự như Region 1, với các giá trị:
```
Name: EC2-Private-Region2
Key pair: ec2-keypair-region2 (tạo mới và LƯU GIỮ)
VPC: VPC-Region2
Subnet: Private-Subnet-1-Region2
Security group: SG-EC2-Private-Region2
IAM instance profile: EC2-SSM-Role
```

**✅ Checkpoint**: Có 2 EC2 instances đang running:
- EC2-Private-Region1 trong 10.0.2.0/24
- EC2-Private-Region2 trong 10.1.2.0/24

---

### BƯỚC 5: TẠO VPC PEERING CONNECTION

VPC Peering cho phép 2 VPC giao tiếp với nhau như thể chúng trong cùng một mạng.

#### 5.1. Tạo Peering Connection

##### 5.1.1. Khởi tạo Peering Request
1. Chuyển về **Region 1** (ap-southeast-1)
2. Trong VPC Dashboard, chọn **Peering Connections**
3. Click **Create peering connection**
4. Điền:
   ```
   Name: Peering-Region1-Region2

   VPC (Requester):
   VPC ID: VPC-Region1

   Account: My account
   Region: Another region
   Region: US East (N. Virginia) [us-east-1]

   VPC (Accepter):
   VPC ID: <VPC-ID-của-Region2>
   ```

   **💡 Lấy VPC ID của Region 2:**
   - Mở tab mới
   - Chuyển sang Region 2
   - VPC Dashboard → Your VPCs
   - Copy VPC ID của VPC-Region2 (ví dụ: vpc-0xyz...)
   - Paste vào ô VPC ID (Accepter)

5. Click **Create peering connection**

**✅ Checkpoint**: Peering connection có Status: "Pending Acceptance"

##### 5.1.2. Accept Peering Request
1. Chuyển sang **Region 2** (us-east-1)
2. Trong VPC Dashboard, chọn **Peering Connections**
3. Bạn sẽ thấy peering connection với Status: "Pending Acceptance"
4. Chọn peering connection đó
5. Click **Actions** → **Accept request**
6. Click **Accept request** để confirm

**✅ Checkpoint**: Peering connection có Status: "Active"

#### 5.2. Cập nhật Route Tables

##### 5.2.1. Cập nhật Route Table trong Region 1
1. Chuyển về **Region 1**
2. VPC Dashboard → **Route Tables**
3. Chọn **Private-RT-Region1**
4. Tab **Routes** → Click **Edit routes**
5. Click **Add route**
6. Điền:
   ```
   Destination: 10.1.0.0/16 (CIDR của VPC Region 2)
   Target: Peering Connection → chọn Peering-Region1-Region2
   ```
7. Click **Save changes**

##### 5.2.2. Cập nhật Route Table trong Region 2
1. Chuyển sang **Region 2**
2. VPC Dashboard → **Route Tables**
3. Chọn **Private-RT-Region2**
4. Tab **Routes** → Click **Edit routes**
5. Click **Add route**
6. Điền:
   ```
   Destination: 10.0.0.0/16 (CIDR của VPC Region 1)
   Target: Peering Connection → chọn Peering-Region1-Region2
   ```
7. Click **Save changes**

**✅ Checkpoint**:
- Route table trong Region 1 có route tới 10.1.0.0/16 qua peering connection
- Route table trong Region 2 có route tới 10.0.0.0/16 qua peering connection

---

### BƯỚC 6: TEST SSH GIỮA 2 EC2

#### 6.1. Kết nối vào EC2 Instance đầu tiên qua Session Manager

##### 6.1.1. Kết nối vào EC2-Private-Region1
1. Chuyển về **Region 1**
2. EC2 Dashboard → **Instances**
3. Chọn **EC2-Private-Region1**
4. Click **Connect**
5. Chọn tab **Session Manager**
6. Click **Connect**

**💡 Nếu Session Manager không khả dụng:**
- Đợi 5-10 phút để SSM Agent kích hoạt
- Kiểm tra IAM Role đã attach vào instance
- Kiểm tra NAT Gateway đang hoạt động

**✅ Checkpoint**: Bạn thấy terminal shell của EC2

#### 6.2. Lấy Private IP của EC2 trong Region 2

1. Mở tab mới, chuyển sang **Region 2**
2. EC2 Dashboard → **Instances**
3. Chọn **EC2-Private-Region2**
4. Copy **Private IPv4 address** (ví dụ: 10.1.2.15)

#### 6.3. Test Ping giữa 2 EC2

1. Quay lại terminal của EC2-Private-Region1
2. Chạy lệnh ping:
   ```bash
   ping <private-ip-của-EC2-Region2>
   ```
   Ví dụ:
   ```bash
   ping 10.1.2.15
   ```

**✅ Kết quả mong đợi:**
```
PING 10.1.2.15 (10.1.2.15) 56(84) bytes of data.
64 bytes from 10.1.2.15: icmp_seq=1 ttl=64 time=180 ms
64 bytes from 10.1.2.15: icmp_seq=2 ttl=64 time=180 ms
```

Press **Ctrl+C** để dừng ping.

**❌ Nếu ping không thành công:**
- Kiểm tra Security Groups đã allow ICMP
- Kiểm tra Route Tables đã có route tới VPC kia
- Kiểm tra Peering Connection đang Active

#### 6.4. Test SSH từ Region 1 sang Region 2

##### 6.4.1. Upload SSH Key lên EC2-Private-Region1

**Cách 1: Sử dụng Session Manager (Khuyên dùng)**

1. Trong terminal của EC2-Private-Region1, tạo file key:
   ```bash
   vi ~/.ssh/ec2-keypair-region2.pem
   ```

2. Mở file `ec2-keypair-region2.pem` đã download trên máy local bằng text editor

3. Copy toàn bộ nội dung (từ `-----BEGIN RSA PRIVATE KEY-----` đến `-----END RSA PRIVATE KEY-----`)

4. Trong terminal EC2:
   - Press `i` để vào INSERT mode
   - Paste nội dung key (Right-click → Paste)
   - Press `Esc`
   - Gõ `:wq` và Enter để save

5. Phân quyền cho key:
   ```bash
   chmod 400 ~/.ssh/ec2-keypair-region2.pem
   ```

**Cách 2: Sử dụng S3 (Nếu cách 1 không work)**

1. Tạo S3 bucket tạm:
   ```bash
   # Trên máy local, upload key lên S3
   aws s3 mb s3://my-temp-keys-bucket-<random-number>
   aws s3 cp ec2-keypair-region2.pem s3://my-temp-keys-bucket-<random-number>/
   ```

2. Trong terminal EC2-Private-Region1:
   ```bash
   aws s3 cp s3://my-temp-keys-bucket-<random-number>/ec2-keypair-region2.pem ~/.ssh/
   chmod 400 ~/.ssh/ec2-keypair-region2.pem
   ```

3. Xóa bucket sau khi xong:
   ```bash
   aws s3 rm s3://my-temp-keys-bucket-<random-number>/ec2-keypair-region2.pem
   aws s3 rb s3://my-temp-keys-bucket-<random-number>
   ```

##### 6.4.2. SSH từ Region 1 sang Region 2

1. Trong terminal của EC2-Private-Region1, chạy:
   ```bash
   ssh -i ~/.ssh/ec2-keypair-region2.pem ec2-user@<private-ip-của-EC2-Region2>
   ```
   Ví dụ:
   ```bash
   ssh -i ~/.ssh/ec2-keypair-region2.pem ec2-user@10.1.2.15
   ```

2. Gõ `yes` khi được hỏi về fingerprint

**✅ Kết quả mong đợi:**
```
       __|  __|_  )
       _|  (     /   Amazon Linux 2023
      ___|\___|___|

[ec2-user@ip-10-1-2-15 ~]$
```

Bạn đã SSH thành công từ EC2 Region 1 sang EC2 Region 2!

##### 6.4.3. Verify kết nối

Kiểm tra hostname và IP:
```bash
hostname
ip addr show
```

**✅ Checkpoint**:
- Hostname khác với EC2 đầu tiên
- IP address là 10.1.2.x

##### 6.4.4. Test ngược lại (Optional)

1. Logout từ EC2-Region2:
   ```bash
   exit
   ```

2. Upload key của Region 1 lên EC2-Region2 (làm tương tự như trên)

3. SSH từ EC2-Region2 về EC2-Region1

---

## PHẦN 2: AMAZON S3

### Giới thiệu về S3

Amazon S3 (Simple Storage Service) là dịch vụ lưu trữ đối tượng (object storage) của AWS:
- **Object Storage**: Lưu trữ files (objects) trong buckets
- **Scalability**: Không giới hạn dung lượng
- **Durability**: 99.999999999% (11 nines)
- **Use cases**: Backup, static website hosting, data lake, CDN origin

### Khái niệm cơ bản

- **Bucket**: Container chứa objects (giống folder gốc)
- **Object**: File và metadata
- **Key**: Tên của object (path + filename)
- **Region**: Vị trí địa lý của bucket
- **Storage Class**: Loại lưu trữ (Standard, IA, Glacier, etc.)

---

### BƯỚC 1: TẠO S3 BUCKET

#### 1.1. Mở S3 Console
1. Tìm kiếm "S3" trong AWS Console
2. Click vào **S3**

#### 1.2. Tạo Bucket
1. Click **Create bucket**
2. Điền thông tin:

   **General configuration:**
   ```
   Bucket name: lab5-<your-name>-<random-number>
   Ví dụ: lab5-john-20240315

   ⚠️ Lưu ý:
   - Bucket name phải unique toàn cầu
   - Chỉ chứa chữ thường, số, dấu gạch ngang
   - Không có dấu cách hay ký tự đặc biệt
   ```

   **AWS Region:**
   ```
   Region: ap-southeast-1 (Singapore)
   hoặc us-east-1 (N. Virginia)
   ```

   **Object Ownership:**
   ```
   ACLs disabled (recommended)
   ```

   **Block Public Access settings:**
   ```
   ✅ Block all public access (GIỮ NGUYÊN - recommended)
   ```
   **💡 Giải thích**: Mặc định block public access để bảo mật

   **Bucket Versioning:**
   ```
   ○ Disable (có thể bật sau)
   ```

   **Tags:**
   ```
   Key: Environment
   Value: Lab5
   ```

   **Default encryption:**
   ```
   Server-side encryption: Enable
   Encryption type: Amazon S3 managed keys (SSE-S3)
   Bucket Key: Enable
   ```

3. Click **Create bucket**

**✅ Checkpoint**: Bucket xuất hiện trong danh sách với status "Accessible"

---

### BƯỚC 2: UPLOAD OBJECTS LÊN S3

#### 2.1. Tạo file test trên máy local

Tạo một file text đơn giản:
```
Tên file: test-file.txt
Nội dung: Hello from Lab 5!
```

#### 2.2. Upload file lên S3

1. Click vào bucket name để mở bucket
2. Click **Upload**
3. Click **Add files**
4. Chọn file `test-file.txt`
5. Có thể upload nhiều files cùng lúc
6. Scroll down, click **Upload**
7. Đợi upload hoàn tất
8. Click **Close**

**✅ Checkpoint**: File xuất hiện trong bucket với size và last modified time

#### 2.3. Tạo Folders (Prefixes)

1. Click **Create folder**
2. Folder name: `documents`
3. Click **Create folder**
4. Lặp lại để tạo thêm folders:
   - `images`
   - `videos`

**💡 Giải thích**: S3 không có folder thật sự, chỉ là prefixes trong object keys

---

### BƯỚC 3: QUẢN LÝ OBJECTS

#### 3.1. Xem Properties của Object

1. Click vào object name (test-file.txt)
2. Xem các thông tin:
   - **Object URL**: S3 URI và HTTPS URL
   - **Object ARN**: Amazon Resource Name
   - **Size**: Kích thước file
   - **Storage class**: Standard
   - **Encryption**: Enabled
   - **Metadata**: System và user-defined metadata

#### 3.2. Download Object

1. Chọn object (check vào checkbox)
2. Click **Download**
3. Hoặc click vào object → Click **Download**

#### 3.3. Copy Object

1. Chọn object
2. Click **Copy**
3. Chọn destination:
   ```
   Destination: s3://lab5-<your-name>-<number>/documents/
   ```
4. Click **Copy**

**✅ Checkpoint**: Object xuất hiện trong folder `documents`

#### 3.4. Rename/Move Object

**Lưu ý**: S3 không có rename trực tiếp, phải copy và delete:

1. Copy object với key mới (như bước 3.3)
2. Delete object cũ:
   - Chọn object
   - Click **Delete**
   - Gõ `permanently delete` để confirm
   - Click **Delete objects**

---

### BƯỚC 4: S3 STORAGE CLASSES

#### 4.1. Các loại Storage Classes

| Storage Class | Use Case | Durability | Availability | Cost |
|--------------|----------|------------|--------------|------|
| **S3 Standard** | Frequently accessed data | 11 nines | 99.99% | Highest storage |
| **S3 Standard-IA** | Infrequent access | 11 nines | 99.9% | Lower storage, retrieval fee |
| **S3 One Zone-IA** | Infrequent, recreatable | 11 nines | 99.5% | Lower cost, 1 AZ |
| **S3 Glacier Instant** | Archive, instant retrieval | 11 nines | 99.9% | Very low storage |
| **S3 Glacier Flexible** | Archive, min-hours retrieval | 11 nines | 99.99% | Very low, retrieval time |
| **S3 Glacier Deep Archive** | Long-term, 12h retrieval | 11 nines | 99.99% | Lowest |

#### 4.2. Thay đổi Storage Class

1. Select object
2. Click **Actions** → **Edit storage class**
3. Chọn storage class:
   ```
   ○ Standard-IA
   ```
4. Click **Save changes**

**💡 Khi nào dùng:**
- **Standard**: Files truy cập thường xuyên
- **Standard-IA**: Backups, disaster recovery
- **Glacier**: Long-term archives, compliance

---

### BƯỚC 5: S3 VERSIONING

Versioning giữ nhiều phiên bản của cùng một object.

#### 5.1. Enable Versioning

1. Trong bucket, click tab **Properties**
2. Scroll down đến **Bucket Versioning**
3. Click **Edit**
4. Chọn **Enable**
5. Click **Save changes**

#### 5.2. Test Versioning

1. Upload file `test-file.txt` lần 2 (nội dung khác)
2. Click vào object
3. Click tab **Versions**
4. Bạn sẽ thấy nhiều versions với Version ID khác nhau

#### 5.3. Restore Previous Version

1. Trong tab **Versions**, click vào version cũ
2. Click **Download** để download version đó
3. Hoặc click **Delete marker** trên version mới để restore version cũ

**💡 Giải thích**:
- Mỗi upload tạo version mới
- Delete chỉ tạo delete marker, không xóa thật
- Có thể restore bất kỳ version nào

---

### BƯỚC 6: S3 LIFECYCLE POLICIES

Tự động chuyển objects sang storage classes khác hoặc xóa sau một thời gian.

#### 6.1. Tạo Lifecycle Rule

1. Click tab **Management**
2. Scroll down đến **Lifecycle rules**
3. Click **Create lifecycle rule**
4. Điền:

   **Lifecycle rule configuration:**
   ```
   Lifecycle rule name: Archive-old-files

   Choose a rule scope:
   ☑️ Apply to all objects in the bucket

   ⚠️ Acknowledge: Check the box
   ```

   **Lifecycle rule actions:**
   ```
   ☑️ Transition current versions of objects between storage classes

   Transition current versions:
   - Days after object creation: 30
   - Storage class: Standard-IA

   - Add transition
   - Days after object creation: 90
   - Storage class: Glacier Flexible Retrieval
   ```

   **Optional: Expire objects:**
   ```
   ☑️ Permanently delete noncurrent versions of objects
   Days after objects become noncurrent: 365
   ```

5. Click **Create rule**

**✅ Checkpoint**: Lifecycle rule active

**💡 Giải thích**:
- Sau 30 ngày → Standard-IA (ít truy cập)
- Sau 90 ngày → Glacier (archive)
- Sau 365 ngày → Xóa versions cũ

---

### BƯỚC 7: S3 ACCESS CONTROL (Bỏ qua theo yêu cầu)

_Mục này được bỏ qua theo yêu cầu: "không làm mục 7"_

---

### BƯỚC 8: S3 STATIC WEBSITE HOSTING

Host một trang web tĩnh trên S3.

#### 8.1. Tạo HTML files

Tạo file `index.html`:
```html
<!DOCTYPE html>
<html>
<head>
    <title>Lab 5 - S3 Static Website</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            max-width: 800px;
            margin: 50px auto;
            padding: 20px;
            background: #f0f0f0;
        }
        h1 { color: #232F3E; }
        .container {
            background: white;
            padding: 30px;
            border-radius: 10px;
            box-shadow: 0 2px 5px rgba(0,0,0,0.1);
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Welcome to Lab 5!</h1>
        <p>This is a static website hosted on Amazon S3.</p>
        <p>Date: <script>document.write(new Date().toLocaleDateString());</script></p>
    </div>
</body>
</html>
```

Tạo file `error.html`:
```html
<!DOCTYPE html>
<html>
<head>
    <title>Error - Page Not Found</title>
</head>
<body>
    <h1>404 - Page Not Found</h1>
    <p>The page you're looking for doesn't exist.</p>
</body>
</html>
```

#### 8.2. Enable Static Website Hosting

1. Trong bucket, click tab **Properties**
2. Scroll xuống **Static website hosting**
3. Click **Edit**
4. Điền:
   ```
   Static website hosting: Enable
   Hosting type: Host a static website
   Index document: index.html
   Error document: error.html
   ```
5. Click **Save changes**
6. Copy **Bucket website endpoint** (ví dụ: http://lab5-john-20240315.s3-website-ap-southeast-1.amazonaws.com)

#### 8.3. Upload HTML files

1. Upload `index.html` và `error.html` vào bucket root
2. Make public (nếu cần):
   - Trong **Permissions** tab
   - Uncheck "Block all public access"
   - Add Bucket Policy:
   ```json
   {
       "Version": "2012-10-17",
       "Statement": [
           {
               "Sid": "PublicReadGetObject",
               "Effect": "Allow",
               "Principal": "*",
               "Action": "s3:GetObject",
               "Resource": "arn:aws:s3:::lab5-<your-name>-<number>/*"
           }
       ]
   }
   ```

#### 8.4. Test Website

1. Mở browser
2. Truy cập Bucket website endpoint
3. Bạn sẽ thấy trang web!

**✅ Checkpoint**: Website hiển thị trong browser

---

### BƯỚC 9: S3 PRESIGNED URLs

Tạo URL tạm thời để chia sẻ private objects.

#### 9.1. Tạo Presigned URL qua Console

1. Chọn object trong bucket
2. Click **Actions** → **Share with a presigned URL**
3. Chọn thời gian hết hạn:
   ```
   Time interval: 5 Minutes (hoặc 1 Hours, 12 Hours, 1 Week)
   ```
4. Click **Create presigned URL**
5. Click **Copy** để copy URL

#### 9.2. Test Presigned URL

1. Paste URL vào browser
2. File sẽ download hoặc hiển thị
3. Đợi URL hết hạn và thử lại → Sẽ báo lỗi AccessDenied

**💡 Use case**:
- Chia sẻ files tạm thời
- Download links trong email
- Upload forms

---

### BƯỚC 10: S3 REPLICATION (Optional)

Tự động replicate objects sang bucket khác (cross-region hoặc same-region).

#### 10.1. Prerequisites
- Enable versioning trên cả 2 buckets (source và destination)
- Tạo IAM role cho replication

#### 10.2. Setup Replication

1. Trong source bucket, tab **Management**
2. Scroll to **Replication rules**
3. Click **Create replication rule**
4. Điền:
   ```
   Replication rule name: Replicate-to-Region2
   Status: Enabled

   Source bucket:
   ☑️ Apply to all objects

   Destination:
   ○ Choose a bucket in this account
   Bucket name: Browse và chọn destination bucket

   IAM role: Create new role (auto-generate)

   Replication options:
   ☑️ Replicate objects encrypted with AWS KMS
   ☑️ Replication Time Control (RTC) - optional, có phí
   ```
5. Click **Save**

**✅ Test**: Upload file mới → Kiểm tra destination bucket

---

### BƯỚC 11: S3 EVENT NOTIFICATIONS (Optional)

Trigger actions khi có events trong bucket.

#### 11.1. Supported Events
- **s3:ObjectCreated:*** : File uploaded
- **s3:ObjectRemoved:*** : File deleted
- **s3:ObjectRestore:*** : Glacier restore completed

#### 11.2. Destinations
- **SNS Topic**: Gửi notification
- **SQS Queue**: Queue message
- **Lambda Function**: Execute code

#### 11.3. Setup SNS Notification

1. Tạo SNS Topic:
   - Service: SNS
   - Create topic
   - Name: s3-upload-notification
   - Create subscription: Email

2. Configure S3 Event:
   - Bucket → Properties → Event notifications
   - Create event notification
   - Name: notify-on-upload
   - Event types: ☑️ All object create events
   - Destination: SNS topic → chọn topic

3. Test: Upload file → Nhận email notification

---

### BƯỚC 12: S3 CLI VÀ AWS SDK (Advanced)

#### 12.1. Cài đặt AWS CLI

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
Download từ: https://aws.amazon.com/cli/

#### 12.2. Configure AWS CLI

```bash
aws configure
```

Nhập:
```
AWS Access Key ID: <your-access-key>
AWS Secret Access Key: <your-secret-key>
Default region name: ap-southeast-1
Default output format: json
```

**💡 Lấy Access Keys:**
- IAM Console → Users → Your user
- Security credentials tab
- Create access key

#### 12.3. S3 CLI Commands

**List buckets:**
```bash
aws s3 ls
```

**List objects in bucket:**
```bash
aws s3 ls s3://lab5-<your-name>-<number>/
```

**Upload file:**
```bash
aws s3 cp test-file.txt s3://lab5-<your-name>-<number>/
```

**Download file:**
```bash
aws s3 cp s3://lab5-<your-name>-<number>/test-file.txt ./downloaded.txt
```

**Sync folder:**
```bash
aws s3 sync ./local-folder s3://lab5-<your-name>-<number>/remote-folder/
```

**Delete object:**
```bash
aws s3 rm s3://lab5-<your-name>-<number>/test-file.txt
```

**Delete bucket (empty first):**
```bash
aws s3 rb s3://lab5-<your-name>-<number>/ --force
```

#### 12.4. S3 Advanced CLI

**Presigned URL via CLI:**
```bash
aws s3 presign s3://lab5-<your-name>-<number>/test-file.txt --expires-in 3600
```

**Copy between buckets:**
```bash
aws s3 cp s3://source-bucket/file.txt s3://dest-bucket/file.txt
```

**Multipart upload (large files):**
```bash
aws s3 cp large-file.zip s3://bucket/ --storage-class GLACIER
```

---

### BƯỚC 13: S3 BEST PRACTICES

#### 13.1. Security
- ✅ Enable encryption (SSE-S3, SSE-KMS)
- ✅ Block public access mặc định
- ✅ Use IAM roles, không hardcode credentials
- ✅ Enable MFA Delete cho versioned buckets
- ✅ Use VPC Endpoints cho private access
- ✅ Enable CloudTrail logging
- ✅ Regular audit với Access Analyzer

#### 13.2. Performance
- ✅ Use prefixes để distribute load
  ```
  mybucket/2024/01/file1.txt
  mybucket/2024/02/file2.txt
  ```
- ✅ Use multipart upload cho files > 100MB
- ✅ Enable Transfer Acceleration cho cross-region uploads
- ✅ Use CloudFront CDN cho static content
- ✅ Use byte-range fetches cho partial downloads

#### 13.3. Cost Optimization
- ✅ Use appropriate storage classes
- ✅ Enable lifecycle policies
- ✅ Delete incomplete multipart uploads
- ✅ Use S3 Intelligent-Tiering
- ✅ Compress files trước khi upload
- ✅ Monitor với Cost Explorer
- ✅ Use S3 Analytics để optimize storage class

#### 13.4. Naming Conventions
```
Environment/Department/Project/Type/Date/Filename
lab5/engineering/webapp/images/2024-03-15/logo.png
```

---

## TROUBLESHOOTING

### VPC và Networking Issues

#### Issue 1: EC2 không thể connect qua Session Manager

**Triệu chứng:**
- Tab Session Manager không available
- Lỗi: "We weren't able to connect to your instance"

**Giải pháp:**
1. Kiểm tra IAM Role:
   ```
   EC2 Console → Instance → Actions → Security → Modify IAM role
   Đảm bảo EC2-SSM-Role đã được attach
   ```

2. Kiểm tra SSM Agent:
   - Đợi 5-10 phút sau khi launch instance
   - SSM Agent cần kết nối về AWS Systems Manager endpoint

3. Kiểm tra Network:
   - Private subnet phải có route tới NAT Gateway
   - NAT Gateway phải ở public subnet
   - Public subnet phải có route tới Internet Gateway
   - Security group phải allow outbound traffic

4. Verify SSM endpoint connectivity:
   ```bash
   # Nếu connect được vào EC2 bằng cách khác
   curl https://ssm.ap-southeast-1.amazonaws.com
   ```

#### Issue 2: Ping giữa 2 EC2 không thành công

**Triệu chứng:**
- `ping` timeout
- "Destination Host Unreachable"

**Giải pháp:**
1. Kiểm tra Security Groups:
   ```
   Region 1: SG-EC2-Private-Region1
   Inbound: Allow ICMP from 10.1.0.0/16

   Region 2: SG-EC2-Private-Region2
   Inbound: Allow ICMP from 10.0.0.0/16
   ```

2. Kiểm tra VPC Peering:
   ```
   VPC Dashboard → Peering Connections
   Status: Active
   ```

3. Kiểm tra Route Tables:
   ```
   Region 1 - Private-RT-Region1:
   Destination: 10.1.0.0/16 → Peering Connection

   Region 2 - Private-RT-Region2:
   Destination: 10.0.0.0/16 → Peering Connection
   ```

4. Verify routes:
   ```bash
   # Trong EC2
   ip route show
   # Phải có route tới VPC kia
   ```

#### Issue 3: SSH connection refused

**Triệu chứng:**
- `ssh: connect to host 10.1.2.15 port 22: Connection refused`
- `Permission denied (publickey)`

**Giải pháp:**
1. Kiểm tra SSH key permissions:
   ```bash
   ls -la ~/.ssh/ec2-keypair-region2.pem
   # Phải là: -r-------- (400)

   chmod 400 ~/.ssh/ec2-keypair-region2.pem
   ```

2. Kiểm tra Security Group:
   ```
   Inbound: Allow SSH (port 22) from source VPC CIDR
   ```

3. Verify đúng username:
   ```bash
   # Amazon Linux 2023/2
   ssh -i key.pem ec2-user@<ip>

   # Ubuntu
   ssh -i key.pem ubuntu@<ip>

   # RHEL
   ssh -i key.pem ec2-user@<ip>
   ```

4. Verbose mode để debug:
   ```bash
   ssh -vvv -i ~/.ssh/ec2-keypair-region2.pem ec2-user@10.1.2.15
   ```

#### Issue 4: NAT Gateway không hoạt động

**Triệu chứng:**
- Private EC2 không thể connect ra Internet
- `yum update` hoặc `apt update` timeout

**Giải pháp:**
1. Verify NAT Gateway:
   ```
   VPC Dashboard → NAT Gateways
   State: Available
   Đảm bảo có Elastic IP
   ```

2. Kiểm tra NAT Gateway location:
   - NAT Gateway PHẢI ở Public Subnet
   - Public Subnet PHẢI có route tới Internet Gateway

3. Kiểm tra Route Table:
   ```
   Private-RT:
   0.0.0.0/0 → NAT Gateway (nat-xxxxx)

   Public-RT:
   0.0.0.0/0 → Internet Gateway (igw-xxxxx)
   ```

4. Test connectivity từ private EC2:
   ```bash
   ping 8.8.8.8
   curl https://www.google.com
   ```

### S3 Issues

#### Issue 5: Access Denied khi truy cập S3 bucket

**Triệu chứng:**
- "Access Denied" khi upload/download
- "403 Forbidden" error

**Giải pháp:**
1. Kiểm tra Bucket Policy:
   ```
   Permissions tab → Bucket Policy
   Đảm bảo policy cho phép actions cần thiết
   ```

2. Kiểm tra IAM permissions:
   ```
   User/Role phải có:
   - s3:ListBucket
   - s3:GetObject
   - s3:PutObject
   ```

3. Kiểm tra Block Public Access:
   ```
   Nếu cần public access:
   Permissions → Block Public Access → Edit → Uncheck
   ```

4. Verify object ownership:
   ```
   Bucket Policy:
   "Principal": "*"  hoặc  "AWS": "arn:aws:iam::account:user/username"
   ```

#### Issue 6: Static website không hiển thị

**Triệu chứng:**
- 403 Forbidden
- 404 Not Found
- Website không load

**Giải pháp:**
1. Verify Static Website Hosting enabled:
   ```
   Properties → Static website hosting
   Status: Enabled
   Index document: index.html
   ```

2. Kiểm tra Public Access:
   ```
   Unblock public access
   Add bucket policy cho GetObject
   ```

3. Verify index.html ở đúng location:
   ```
   Bucket root (không trong subfolder)
   ```

4. Check object permissions:
   ```
   Object → Permissions → Access control list
   Everyone (public access): Read
   ```

5. Use correct endpoint:
   ```
   ✅ http://bucket-name.s3-website-region.amazonaws.com
   ❌ https://s3.region.amazonaws.com/bucket-name (S3 endpoint, không phải website)
   ```

#### Issue 7: Presigned URL không hoạt động

**Triệu chứng:**
- "Request has expired"
- "Access Denied"

**Giải pháp:**
1. Check expiration time:
   ```
   Presigned URLs có thời gian hết hạn
   Tạo URL mới nếu đã expire
   ```

2. Verify AWS credentials:
   ```
   Credentials dùng để tạo presigned URL phải còn valid
   ```

3. Check system time:
   ```
   Clock skew có thể cause issues
   Đồng bộ thời gian máy với NTP server
   ```

4. Object phải tồn tại:
   ```
   Verify object vẫn còn trong bucket
   ```

---

## CLEAN UP

**⚠️ QUAN TRỌNG**: Xóa tất cả resources để tránh bị tính phí!

### Checklist Clean Up

#### 1. Xóa EC2 Instances
- [ ] Region 1: Terminate EC2-Private-Region1
- [ ] Region 2: Terminate EC2-Private-Region2
- [ ] Đợi instances ở trạng thái "Terminated"

```
EC2 Console → Instances → Select instance → Instance state → Terminate instance
```

#### 2. Xóa VPC Peering Connection
- [ ] Region 1 hoặc Region 2: Delete peering connection

```
VPC Dashboard → Peering Connections → Select → Actions → Delete peering connection
```

#### 3. Xóa NAT Gateways
- [ ] Region 1: Delete NAT-Gateway-Region1
- [ ] Region 2: Delete NAT-Gateway-Region2
- [ ] Đợi 5 phút để NAT Gateway delete hoàn toàn

```
VPC Dashboard → NAT Gateways → Select → Actions → Delete NAT gateway
```

#### 4. Release Elastic IPs
- [ ] Region 1: Release EIP used by NAT Gateway
- [ ] Region 2: Release EIP used by NAT Gateway

```
EC2 Console → Elastic IPs → Select → Actions → Release Elastic IP addresses
```

#### 5. Xóa VPC (tự động xóa các thành phần)
- [ ] Region 1: Delete VPC-Region1
- [ ] Region 2: Delete VPC-Region2

```
VPC Dashboard → Your VPCs → Select VPC → Actions → Delete VPC
(Sẽ tự động xóa: Subnets, Route Tables, Internet Gateways, Security Groups)
```

**💡 Lưu ý**: Nếu VPC không thể delete:
1. Verify tất cả EC2 instances đã terminated
2. Verify NAT Gateways đã deleted
3. Verify không có network interfaces còn sót lại
   ```
   VPC Dashboard → Network Interfaces → Delete các ENI orphaned
   ```

#### 6. Xóa S3 Buckets
- [ ] Empty bucket trước
- [ ] Delete bucket

```
S3 Console → Select bucket → Empty → Delete
```

**Commands:**
```bash
# Empty bucket
aws s3 rm s3://lab5-<your-name>-<number>/ --recursive

# Delete bucket
aws s3 rb s3://lab5-<your-name>-<number>/
```

#### 7. Xóa IAM Role (Optional)
- [ ] Delete EC2-SSM-Role nếu không dùng nữa

```
IAM Console → Roles → Select EC2-SSM-Role → Delete
```

#### 8. Xóa Key Pairs
- [ ] Region 1: Delete ec2-keypair-region1
- [ ] Region 2: Delete ec2-keypair-region2

```
EC2 Console → Key Pairs → Select → Actions → Delete
```

#### 9. Verify Clean Up
```bash
# Check no running instances
aws ec2 describe-instances --query 'Reservations[*].Instances[*].[InstanceId,State.Name]'

# Check no NAT Gateways
aws ec2 describe-nat-gateways --query 'NatGateways[*].[NatGatewayId,State]'

# Check no Elastic IPs
aws ec2 describe-addresses

# Check S3 buckets
aws s3 ls
```

---

## TÀI LIỆU THAM KHẢO

### AWS Documentation
- [Amazon VPC User Guide](https://docs.aws.amazon.com/vpc/)
- [Amazon EC2 User Guide](https://docs.aws.amazon.com/ec2/)
- [Amazon S3 User Guide](https://docs.aws.amazon.com/s3/)
- [IAM User Guide](https://docs.aws.amazon.com/iam/)
- [VPC Peering Guide](https://docs.aws.amazon.com/vpc/latest/peering/)

### AWS CLI Reference
- [AWS CLI Command Reference](https://docs.aws.amazon.com/cli/)
- [S3 CLI Commands](https://docs.aws.amazon.com/cli/latest/reference/s3/)
- [EC2 CLI Commands](https://docs.aws.amazon.com/cli/latest/reference/ec2/)

### Pricing
- [AWS Pricing Calculator](https://calculator.aws/)
- [VPC Pricing](https://aws.amazon.com/vpc/pricing/)
- [EC2 Pricing](https://aws.amazon.com/ec2/pricing/)
- [S3 Pricing](https://aws.amazon.com/s3/pricing/)

### Free Tier
- [AWS Free Tier](https://aws.amazon.com/free/)
  - EC2: 750 hours/month t2.micro (12 months)
  - S3: 5GB storage, 20,000 GET requests, 2,000 PUT requests (12 months)
  - VPC: Free (chỉ trả NAT Gateway và Elastic IP)

---

## CÂU HỎI THƯỜNG GẶP (FAQ)

### Q1: Có bị tính phí không?

**A**:
- **Free Tier**: Hầu hết services trong lab này nằm trong Free Tier
- **Chi phí có thể phát sinh**:
  - NAT Gateway: ~$0.045/hour + data transfer (~$3-5/month nếu để chạy 24/7)
  - Elastic IP không attach: $0.005/hour
  - Data transfer giữa regions: $0.02/GB
- **Lời khuyên**: Clean up ngay sau khi hoàn thành lab

### Q2: Làm sao để kiểm tra chi phí hiện tại?

**A**:
```
AWS Console → Billing Dashboard → Bills
Xem charges theo services và regions
```

Set up billing alerts:
```
Billing → Billing preferences → Check "Receive Billing Alerts"
CloudWatch → Alarms → Create alarm → Billing → Total Estimated Charge
```

### Q3: VPC Peering có giới hạn gì?

**A**:
- Không transitive: Nếu VPC A peer VPC B, VPC B peer VPC C → VPC A KHÔNG thể connect VPC C
- CIDR không được overlap
- Max 125 peering connections per VPC
- Không support edge-to-edge routing (qua VPN, Direct Connect)

### Q4: Sự khác biệt giữa Security Group và NACL?

**A**:
| Feature | Security Group | NACL |
|---------|---------------|------|
| Level | Instance (ENI) | Subnet |
| Rules | Allow only | Allow + Deny |
| Stateful | Yes (return traffic auto allowed) | No (must explicit allow) |
| Rule evaluation | All rules | Rules in order (number) |
| Default | Deny all inbound | Allow all |

### Q5: Khi nào dùng S3 Standard vs Glacier?

**A**:
- **S3 Standard**:
  - Frequent access (daily)
  - Low latency requirement
  - Website assets, active data

- **S3 Standard-IA**:
  - Infrequent access (monthly)
  - Backups, disaster recovery

- **S3 Glacier**:
  - Archive (yearly or less)
  - Compliance, long-term storage
  - Can tolerate retrieval time (minutes to hours)

- **S3 Intelligent-Tiering**:
  - Unknown or changing access patterns
  - Automatic cost optimization

### Q6: EC2 trong private subnet có thể truy cập Internet không?

**A**:
- **Outbound**: CÓ, qua NAT Gateway
- **Inbound**: KHÔNG, không có public IP

Use cases:
- Software updates: `yum update`, `apt update`
- Download packages
- API calls to AWS services
- KHÔNG thể làm web server public (cần Application Load Balancer)

### Q7: Session Manager vs SSH, cái nào tốt hơn?

**A**:
| Feature | Session Manager | SSH |
|---------|----------------|-----|
| Security | ✅ Không cần SSH key, inbound port | ❌ Cần protect key, mở port 22 |
| Audit | ✅ CloudTrail logging | ❌ Cần config thêm |
| Access | ✅ Qua IAM | ❌ Qua key files |
| Network | ✅ Không cần public IP/bastion | ❌ Cần public IP hoặc bastion |
| Port forwarding | ✅ Support | ✅ Support |

**Khuyên dùng**: Session Manager cho production

### Q8: Cách tối ưu chi phí cho Lab này?

**A**:
1. **Stop instances khi không dùng**:
   ```
   Stop instance (không terminate) giữ EBS, không tính tiền EC2
   ```

2. **Delete NAT Gateway**:
   ```
   NAT Gateway đắt nhất (~$3-5/month)
   Delete khi không dùng, recreate khi cần
   ```

3. **Release Elastic IPs**:
   ```
   EIP không attach bị tính phí $0.005/hour
   ```

4. **Use VPC Endpoints**:
   ```
   Free alternative cho private subnet access AWS services
   Không cần NAT Gateway cho S3, DynamoDB
   ```

5. **S3 Lifecycle Policies**:
   ```
   Auto-transition to cheaper storage classes
   ```

---

## KẾT LUẬN

Chúc mừng bạn đã hoàn thành Lab 5! 🎉

### Những gì bạn đã học:

#### VPC & Networking
- ✅ Tạo VPC với multi-tier architecture (public/private subnets)
- ✅ Cấu hình Internet Gateway và NAT Gateway
- ✅ Routing tables và subnet associations
- ✅ VPC Peering giữa regions
- ✅ Security Groups và network security

#### EC2
- ✅ Launch EC2 instances trong private subnets
- ✅ IAM Roles cho EC2
- ✅ Session Manager (Systems Manager)
- ✅ SSH giữa instances across VPCs

#### S3
- ✅ Bucket management và object operations
- ✅ Storage classes và lifecycle policies
- ✅ Versioning và replication
- ✅ Static website hosting
- ✅ Presigned URLs
- ✅ Security và access control

### Next Steps

1. **Explore more AWS services**:
   - RDS (Relational Database)
   - Lambda (Serverless)
   - CloudFormation (Infrastructure as Code)
   - ELB (Load Balancers)

2. **Practice advanced scenarios**:
   - Multi-tier applications
   - Hybrid cloud architectures
   - Disaster recovery setups
   - Auto Scaling

3. **Certifications**:
   - AWS Certified Cloud Practitioner
   - AWS Certified Solutions Architect Associate

### Important Reminders

⚠️ **CLEAN UP RESOURCES** để tránh charges!

📚 **Keep learning** và hands-on practice

🔒 **Security first** - luôn follow best practices

💰 **Monitor costs** với Billing Alerts

---

**Happy Cloud Computing! ☁️**

**Lab 5 - AWS Services Practice**
**Version**: 1.0
**Last Updated**: 2024
