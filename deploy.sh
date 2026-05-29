#!/bin/bash
set -e

INSTANCE_NAME="caddy-proxy"
ZONE="us-central1-a"
PROJECT_ID=$(gcloud config get-value project)

echo "Copying files to VM..."
gcloud compute scp --recurse ~/caddy-proxy/ \
  $INSTANCE_NAME:~/caddy-proxy \
  --zone=$ZONE \
  --project=$PROJECT_ID

echo "Starting Caddy..."
gcloud compute ssh $INSTANCE_NAME --zone=$ZONE --command="
  cd ~/caddy-proxy &&
  sudo docker-compose down 2>/dev/null || true &&
  sudo docker-compose up -d &&
  sudo docker-compose logs --tail=20
" --project=$PROJECT_ID

echo "Caddy deployed!"
