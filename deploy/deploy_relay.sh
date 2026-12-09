#!/bin/sh
# Deploys the current git-tracked project to the bb-relay VM and
# (re)starts the multiplayer relay as a systemd service.
#
# Usage: deploy/deploy_relay.sh
#
# Requires gcloud authenticated as an account with access to the
# battle-builders-3669 project (see docs/DEVELOPMENT.md).

set -eu

PROJECT="battle-builders-3669"
ACCOUNT="oliver.kocsis@gmail.com"
ZONE="us-central1-a"
INSTANCE="bb-relay"
GODOT_VERSION="4.7.2"
GODOT_ZIP="Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip"
GODOT_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/${GODOT_ZIP}"

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCHIVE="/tmp/bb-relay-deploy.tar.gz"

echo "Packaging git-tracked files..."
(cd "$REPO_ROOT" && git ls-files -z --cached --others --exclude-standard | tar --null -T - -czf "$ARCHIVE")

echo "Copying to $INSTANCE..."
gcloud compute scp "$ARCHIVE" "${INSTANCE}:/tmp/bb-relay-deploy.tar.gz" \
	--project="$PROJECT" --account="$ACCOUNT" --zone="$ZONE" --tunnel-through-iap

echo "Installing and restarting the relay on $INSTANCE..."
gcloud compute ssh "$INSTANCE" \
	--project="$PROJECT" --account="$ACCOUNT" --zone="$ZONE" --tunnel-through-iap \
	--command="
set -eu

if ! command -v godot >/dev/null 2>&1; then
	echo 'Installing Godot ${GODOT_VERSION} headless...'
	sudo apt-get update -qq
	sudo apt-get install -y -qq unzip libfontconfig1
	curl -fsSL -o /tmp/godot.zip '${GODOT_URL}'
	sudo unzip -o /tmp/godot.zip -d /usr/local/bin
	sudo mv /usr/local/bin/Godot_v${GODOT_VERSION}-stable_linux.x86_64 /usr/local/bin/godot
	sudo chmod +x /usr/local/bin/godot
fi

if ! id bb-relay >/dev/null 2>&1; then
	sudo useradd --system --no-create-home --shell /usr/sbin/nologin bb-relay
fi

sudo mkdir -p /opt/battle-builders
sudo tar -xzf /tmp/bb-relay-deploy.tar.gz -C /opt/battle-builders
sudo chown -R bb-relay:bb-relay /opt/battle-builders
sudo -u bb-relay env HOME=/opt/battle-builders /usr/local/bin/godot --headless --path /opt/battle-builders --import

sudo cp /opt/battle-builders/deploy/bb-relay.service /etc/systemd/system/bb-relay.service
sudo systemctl daemon-reload
sudo systemctl enable bb-relay
sudo systemctl restart bb-relay
sleep 2
sudo systemctl status bb-relay --no-pager
"

echo "Done. Recent relay log:"
gcloud compute ssh "$INSTANCE" \
	--project="$PROJECT" --account="$ACCOUNT" --zone="$ZONE" --tunnel-through-iap \
	--command="sudo journalctl -u bb-relay -n 20 --no-pager"
