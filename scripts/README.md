# Lab 5 - AWS CLI Scripts

Thư mục này chứa các scripts tự động để deploy và clean up toàn bộ infrastructure cho Lab 5.

## 📋 Danh sách Scripts

| Script | Mô tả |
|--------|-------|
| `deploy-all.sh` | **Master script** - Deploy toàn bộ infrastructure (VPC, EC2, S3, Peering) |
| `cleanup-all.sh` | Xóa toàn bộ resources để tránh phí |

## 🚀 Cách sử dụng

### Prerequisites

1. **Cài đặt AWS CLI:**
```bash
# macOS
brew install awscli

# Linux
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Windows
# Download từ: https://aws.amazon.com/cli/
```

2. **Configure AWS credentials:**
```bash
aws configure
```

Nhập:
- AWS Access Key ID
- AWS Secret Access Key
- Default region: `ap-southeast-1`
- Output format: `json`

3. **Verify:**
```bash
aws sts get-caller-identity
```

### Deployment

#### Option 1: Deploy toàn bộ (Khuyên dùng)

```bash
# Make script executable
chmod +x deploy-all.sh

# Run deployment
./deploy-all.sh
```

Script sẽ tự động:
- ✅ Tạo VPC, subnets, NAT Gateway, IGW ở Region 1 (ap-southeast-1)
- ✅ Tạo VPC, subnets, NAT Gateway, IGW ở Region 2 (us-east-1)
- ✅ Tạo EC2 instances trong private subnets
- ✅ Setup VPC Peering giữa 2 regions
- ✅ Tạo S3 bucket với versioning, encryption, website hosting
- ✅ Generate summary report

**Thời gian dự kiến:** 10-15 phút

#### Option 2: Deploy từng phần

Nếu bạn muốn control từng bước, tham khảo `CLI-GUIDE.md` trong thư mục gốc.

### Clean Up

**⚠️ QUAN TRỌNG:** Chạy cleanup khi hoàn thành lab để tránh bị tính phí!

```bash
# Make script executable
chmod +x cleanup-all.sh

# Run cleanup
./cleanup-all.sh
```

Script sẽ xóa:
- EC2 instances
- NAT Gateways (đắt nhất!)
- Elastic IPs
- VPC Peering
- Security Groups
- Subnets
- Route Tables
- Internet Gateways
- VPCs
- S3 Buckets
- Key Pairs

## 📊 Output Files

Sau khi deploy, các files sau sẽ được tạo:

| File | Mô tả |
|------|-------|
| `~/region1-resources.env` | Resource IDs cho Region 1 |
| `~/region2-resources.env` | Resource IDs cho Region 2 |
| `~/s3-resources.env` | S3 bucket information |
| `~/lab5-summary.txt` | Summary report với tất cả thông tin |

### Sử dụng environment files

```bash
# Load resources
source ~/region1-resources.env
source ~/region2-resources.env
source ~/s3-resources.env

# Bây giờ có thể dùng variables
echo $VPC1_ID
echo $EC2_1_ID
echo $S3_BUCKET_NAME
```

## 🧪 Testing

### Test 1: Ping giữa 2 EC2

```bash
# Connect to EC2 Region 1
source ~/region1-resources.env
aws ssm start-session --target $EC2_1_ID --region ap-southeast-1

# Inside EC2, ping Region 2
source ~/region2-resources.env
ping $EC2_2_PRIVATE_IP
```

### Test 2: SSH giữa 2 EC2

```bash
# In EC2 Region 1 terminal
ssh -i ~/.ssh/ec2-keypair-region2.pem ec2-user@<EC2_2_PRIVATE_IP>
```

### Test 3: S3 Website

```bash
source ~/s3-resources.env
curl $S3_WEBSITE_URL

# Hoặc mở trong browser
open $S3_WEBSITE_URL  # macOS
xdg-open $S3_WEBSITE_URL  # Linux
```

## 💰 Cost Estimation

| Service | Free Tier | Sau Free Tier |
|---------|-----------|---------------|
| EC2 t2.micro | 750h/month (12 months) | ~$0.012/hour |
| NAT Gateway | ❌ Không free | ~$0.045/hour + data |
| Elastic IP (attached) | Free | Free |
| S3 Storage | 5GB (12 months) | ~$0.023/GB/month |
| Data Transfer | 1GB | Varies |

**Tổng ước tính nếu chạy 24/7:**
- Trong Free Tier: ~$3-5/month (NAT Gateways)
- Ngoài Free Tier: ~$10-15/month

**💡 Tiết kiệm chi phí:**
- Chỉ chạy khi cần
- Nhớ cleanup sau khi xong
- NAT Gateway chiếm phần lớn chi phí

## 🔍 Troubleshooting

### Script fails với "AWS CLI not found"

```bash
# Verify installation
which aws
aws --version

# If not installed, install AWS CLI
```

### Script fails với "credentials not configured"

```bash
# Configure credentials
aws configure

# Verify
aws sts get-caller-identity
```

### Cleanup script không xóa được VPC

```bash
# Check for remaining dependencies
aws ec2 describe-vpcs --vpc-ids $VPC1_ID --region ap-southeast-1

# Manually delete network interfaces if needed
aws ec2 describe-network-interfaces \
    --filters Name=vpc-id,Values=$VPC1_ID \
    --region ap-southeast-1
```

### NAT Gateway takes too long to delete

Bình thường! NAT Gateway mất 2-5 phút để delete. Script sẽ tự đợi.

## 📚 Tài liệu tham khảo

- [AWS CLI Command Reference](https://docs.aws.amazon.com/cli/)
- [VPC User Guide](https://docs.aws.amazon.com/vpc/)
- [EC2 User Guide](https://docs.aws.amazon.com/ec2/)
- [S3 User Guide](https://docs.aws.amazon.com/s3/)
- [CLI-GUIDE.md](../CLI-GUIDE.md) - Hướng dẫn chi tiết từng lệnh

## ⚠️ Lưu ý quan trọng

1. **Luôn chạy cleanup sau khi xong** để tránh phí
2. **NAT Gateway** là resource đắt nhất (~$3-5/month nếu để 24/7)
3. **Elastic IPs** không attach sẽ bị tính phí ($0.005/hour)
4. **Free Tier** chỉ có trong 12 tháng đầu
5. **Backup keys** (.pem files) trước khi cleanup
6. **Check AWS Billing Dashboard** thường xuyên

## 📞 Support

Nếu gặp vấn đề:
1. Check file `CLI-GUIDE.md` để hiểu từng bước
2. Xem phần Troubleshooting trong `README.md` chính
3. Check AWS CloudWatch Logs
4. Verify IAM permissions

## 🎯 Next Steps

Sau khi hoàn thành lab:
1. ✅ Chạy `cleanup-all.sh`
2. ✅ Verify tất cả resources đã xóa
3. ✅ Check AWS Billing Dashboard
4. ✅ Explore thêm AWS services khác!

---

**Happy CloudOps! ☁️**
