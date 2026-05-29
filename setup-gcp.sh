#!/bin/bash
set -e

PROJECT_ID=$(gcloud config get-value project)
ZONE="us-central1-a"
INSTANCE_NAME="caddy-proxy"
MACHINE_TYPE="e2-micro"

echo "Project: $PROJECT_ID"
echo "Creating static IP..."
gcloud compute addresses create caddy-proxy-ip \
  --region=us-central1 \
  --project=$PROJECT_ID 2>/dev/null || echo "IP already exists"

STATIC_IP=$(gcloud compute addresses describe caddy-proxy-ip \
  --region=us-central1 \
  --format='get(address)')
echo "Static IP: $STATIC_IP"

echo "Creating firewall rules..."
gcloud compute firewall-rules create allow-http-https \
  --allow=tcp:80,tcp:443,udp:443 \
  --target-tags=caddy-proxy \
  --description="Allow HTTP/HTTPS for Caddy" \
  --project=$PROJECT_ID 2>/dev/null || echo "Firewall rule already exists"

echo "Creating VM..."
gcloud compute instances create $INSTANCE_NAME \
  --zone=$ZONE \
  --machine-type=$MACHINE_TYPE \
  --image-family=debian-12 \
  --image-project=debian-cloud \
  --tags=caddy-proxy \
  --address=$STATIC_IP \
  --boot-disk-size=10GB \
  --project=$PROJECT_ID

echo ""
echo "==================================="
echo "VM Created! Static IP: $STATIC_IP"
echo "==================================="
echo "ACTION REQUIRED: Update Cloudflare DNS"
echo "  apply.fusioncyber.co → A record → $STATIC_IP"
echo "==================================="

echo "Waiting 30 seconds for VM to boot..."
sleep 30

echo "Installing Docker on VM..."
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
  sudo apt-get update -q &&
  sudo apt-get install -y docker.io docker-compose &&
  sudo systemctl enable docker &&
  sudo systemctl start docker &&
  sudo usermod -aG docker \$USER
" --project=$PROJECT_ID

echo "Done! Run deploy.sh next."
