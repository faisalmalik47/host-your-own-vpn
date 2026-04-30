#!/bin/bash
# AWS WireGuard VPN Automated Setup Script
# Automatically provisions a free-tier t2.micro server with a Static IP on AWS.
set -e

echo " Starting AWS infrastructure setup for WireGuard VPN..."

VPC_ID=$(aws ec2 describe-vpcs --filters "Name=isDefault,Values=true" --query "Vpcs[0].VpcId" --output text)
AMI_ID=$(aws ec2 describe-images --owners 099720109477 --filters "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" "Name=state,Values=available" --query "sort_by(Images, &CreationDate)[-1].ImageId" --output text)
INSTANCE_TYPE="t2.micro"
KEY_NAME="my-vpn-key"
SG_NAME="WireGuard-VPN-SG"
KEY_PATH="$HOME/.ssh/my-vpn-key.pem"

if [ -z "$VPC_ID" ] || [ "$VPC_ID" == "None" ]; then
    echo "Error: Could not find a default VPC. Please ensure your AWS CLI is configured correctly."
    exit 1
fi

echo "Using Default VPC: $VPC_ID"
echo "Using latest Ubuntu 24.04 AMI: $AMI_ID"

# 1. Create Key Pair
if [ ! -f "$KEY_PATH" ]; then
    echo "Creating SSH Key Pair '$KEY_NAME'..."
    mkdir -p "$HOME/.ssh"
    aws ec2 create-key-pair --key-name "$KEY_NAME" --query "KeyMaterial" --output text > "$KEY_PATH"
    chmod 400 "$KEY_PATH"
    echo "SSH key saved to $KEY_PATH"
else
    echo "SSH key '$KEY_PATH' already exists. Skipping creation."
fi

# 2. Create Security Group
echo "Checking for existing Security Group '$SG_NAME'..."
SG_ID=$(aws ec2 describe-security-groups --group-names "$SG_NAME" --query "SecurityGroups[0].GroupId" --output text 2>/dev/null || echo "")

if [ -z "$SG_ID" ]; then
    echo "Creating Security Group '$SG_NAME'..."
    SG_ID=$(aws ec2 create-security-group --group-name "$SG_NAME" --description "Security group for WireGuard VPN Server" --vpc-id "$VPC_ID" --query "GroupId" --output text)
    
    echo "Adding rules to Security Group ($SG_ID)..."
    # Allow SSH
    aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 22 --cidr 0.0.0.0/0
    # Allow WireGuard UDP
    aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol udp --port 51820 --cidr 0.0.0.0/0
else
    echo "Security Group '$SG_NAME' already exists ($SG_ID)."
fi

# 3. Launch EC2 Instance
echo "💻 Launching EC2 Instance (Ubuntu 24.04, $INSTANCE_TYPE)..."
INSTANCE_ID=$(aws ec2 run-instances \
    --image-id "$AMI_ID" \
    --count 1 \
    --instance-type "$INSTANCE_TYPE" \
    --key-name "$KEY_NAME" \
    --security-group-ids "$SG_ID" \
    --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=My-WireGuard-VPN}]" \
    --query "Instances[0].InstanceId" \
    --output text)

echo "Instance '$INSTANCE_ID' is launching. Waiting for it to boot up..."
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"

# 4. Allocate and Associate Elastic IP (Static IP)
echo "Allocating a permanent Elastic IP..."
EIP_ALLOC=$(aws ec2 allocate-address --domain vpc --query "AllocationId" --output text)
EIP_ADDR=$(aws ec2 describe-addresses --allocation-ids $EIP_ALLOC --query "Addresses[0].PublicIp" --output text)

echo "Attaching Elastic IP ($EIP_ADDR) to the server..."
aws ec2 associate-address --instance-id "$INSTANCE_ID" --allocation-id "$EIP_ALLOC" > /dev/null

echo "========================================="
echo "SUCCESS! Your VPN Server is running."
echo "========================================="
echo "Instance ID: $INSTANCE_ID"
echo "Static IP:   $EIP_ADDR"
echo ""
echo "Next step: Connect to your server via SSH and install WireGuard."
echo "Wait ~60 seconds for the server to finish booting, then run:"
echo ""
echo "ssh -o StrictHostKeyChecking=no -i $KEY_PATH ubuntu@$EIP_ADDR"
echo "========================================="
