#!/bin/sh
# One-time step: installs and enables the nginx reverse proxy
# (deploy/relay-nginx.conf) on the bb-relay VM, then issues its TLS
# certificate (see docs/DEVELOPMENT.md). Run from your own machine with
# gcloud access to battle-builders-3669; requires the allow-relay-https
# firewall rule (tcp:80,443) and the relay.battlebuilders.nl DNS record to
# already exist.
set -eu

PROJECT="battle-builders-3669"
ACCOUNT="oliver.kocsis@gmail.com"
ZONE="us-central1-a"
INSTANCE="bb-relay"

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

gcloud compute scp "$REPO_ROOT/deploy/relay-nginx.conf" "${INSTANCE}:/tmp/relay-nginx.conf" \
	--project="$PROJECT" --account="$ACCOUNT" --zone="$ZONE" --tunnel-through-iap

gcloud compute ssh "$INSTANCE" \
	--project="$PROJECT" --account="$ACCOUNT" --zone="$ZONE" --tunnel-through-iap \
	--command="
set -e
sudo mv /tmp/relay-nginx.conf /etc/nginx/sites-available/relay
sudo ln -sf /etc/nginx/sites-available/relay /etc/nginx/sites-enabled/relay
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl enable nginx
sudo systemctl restart nginx
sudo certbot --nginx -d relay.battlebuilders.nl --non-interactive --agree-tos -m oliver@engineeringtrainer.com --redirect
sudo systemctl status nginx --no-pager | head -5
"
