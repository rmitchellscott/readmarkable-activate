#!/bin/bash
# READMarkable Activation Code Generator
# Generates valid activation codes for the READMarkable KOReader Installer
#
# Usage: ./generate-activation.sh <machine_id> [duration_days] [version]
#
# The secret keys are extracted from the distributed binaries and are
# publicly available to anyone who downloads the installer.

set -e

KEYS_URL="https://raw.githubusercontent.com/rmitchellscott/readmarkable-activate/refs/heads/main/keys.json"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_KEYS_FILE="${SCRIPT_DIR}/keys.json"

fetch_keys() {
    if command -v curl &> /dev/null; then
        curl -fsSL "$KEYS_URL" 2>/dev/null
    elif command -v wget &> /dev/null; then
        wget -qO- "$KEYS_URL" 2>/dev/null
    else
        return 1
    fi
}

get_keys_json() {
    # Try remote first, fall back to local
    KEYS_JSON=$(fetch_keys)
    if [ -z "$KEYS_JSON" ]; then
        if [ -f "$LOCAL_KEYS_FILE" ]; then
            KEYS_JSON=$(cat "$LOCAL_KEYS_FILE")
        else
            echo "Error: Could not fetch keys from $KEYS_URL and no local keys.json found" >&2
            exit 1
        fi
    fi
    echo "$KEYS_JSON"
}

show_help() {
    cat << EOF
READMarkable Activation Code Generator

Usage: $(basename "$0") <machine_id> [duration_days] [version]

Arguments:
  machine_id      The machine ID shown in the installer's activation screen
  duration_days   License duration in days (default: 90)
  version         Installer version (default: from keys.json)

Examples:
  $(basename "$0") abc123def456
  $(basename "$0") abc123def456 365
  $(basename "$0") abc123def456 90 v26.01.18

Available versions:
EOF
    if command -v jq &> /dev/null; then
        KEYS_JSON=$(get_keys_json 2>/dev/null)
        if [ -n "$KEYS_JSON" ]; then
            echo "$KEYS_JSON" | jq -r '.versions | keys[]' | sed 's/^/  /'
        else
            echo "  (could not fetch versions)"
        fi
    else
        echo "  (install jq to list versions)"
    fi
}

if [ -z "$1" ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    show_help
    exit 0
fi

MACHINE_ID="$1"
DURATION_DAYS="${2:-90}"
VERSION="${3:-}"

# Load key from JSON
if ! command -v jq &> /dev/null; then
    echo "Error: jq is required. Install with: brew install jq" >&2
    exit 1
fi

KEYS_JSON=$(get_keys_json)

# Get version if not specified
if [ -z "$VERSION" ]; then
    VERSION=$(echo "$KEYS_JSON" | jq -r '.default_version')
fi

# Get secret key for version
SECRET_KEY=$(echo "$KEYS_JSON" | jq -r --arg v "$VERSION" '.versions[$v].key // empty')

if [ -z "$SECRET_KEY" ]; then
    echo "Error: Unknown version '$VERSION'" >&2
    echo "Available versions:" >&2
    echo "$KEYS_JSON" | jq -r '.versions | keys[]' | sed 's/^/  /' >&2
    exit 1
fi

# Generate activation code
TIMESTAMP=$(date +%s)
MESSAGE="${MACHINE_ID}:${TIMESTAMP}:${DURATION_DAYS}"

# HMAC-SHA256 signature
SIGNATURE=$(echo -n "$MESSAGE" | openssl dgst -sha256 -hmac "$SECRET_KEY" -binary | base64)

# Combine and base64 encode
ACTIVATION_DATA="${MESSAGE}:${SIGNATURE}"
ACTIVATION_CODE=$(echo -n "$ACTIVATION_DATA" | base64)

echo "Machine ID:      $MACHINE_ID"
echo "Duration:        $DURATION_DAYS days"
echo "Version:         $VERSION"
echo ""
echo "Activation Code:"
echo "$ACTIVATION_CODE"
