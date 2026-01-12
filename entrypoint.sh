#!/bin/sh
set -e

# Install dependencies (Alpine)
# bash: required by run.sh/FXServer
# libatomic, libstdc++, gcompat: required for native extensions/FXServer binary compatibility on Alpine
apk add --no-cache ca-certificates curl xz git libatomic tzdata bash libstdc++ gcompat

# Download URL for the "Recommended" build (proot_linux)
ARTIFACTS_BASE_URL="https://runtime.fivem.net/artifacts/fivem/build_proot_linux/master"
LATEST_URL=$(curl -A "Mozilla/5.0" -s $ARTIFACTS_BASE_URL/ | grep "is-primary" | grep -o 'href="./[^"]*"' | cut -d'"' -f2 | sed "s|^\.|${ARTIFACTS_BASE_URL}|")

if [ -z "$LATEST_URL" ]; then
    echo "Could not determine latest artifact URL. Using fallback."
    LATEST_URL="$ARTIFACTS_BASE_URL/17000-e0ef7490f76a24505b8bac7065df2b7075e610ba/fx.tar.xz"
fi

echo "Artifact URL: $LATEST_URL"

if [ ! -f "$PWD/run.sh" ]; then
    echo "Downloading artifacts..."
    curl -o fx.tar.xz "$LATEST_URL"
    tar xf fx.tar.xz
    rm fx.tar.xz
else
    echo "Artifacts found. Skipping download."
fi

chmod +x run.sh

# --- Configuration Injection ---
# Find server.cfg recursively in the project folder
SERVER_CFG_PATH=$(find /txData/QboxProject -name server.cfg | head -n 1)

if [ -n "$SERVER_CFG_PATH" ]; then
    echo "Found config at: $SERVER_CFG_PATH"
    
    # Create template if it doesn't exist (Backup of the original logic)
    if [ ! -f "$SERVER_CFG_PATH.template" ]; then
        echo "Creating server.cfg template..."
        cp "$SERVER_CFG_PATH" "$SERVER_CFG_PATH.template"
    fi
    
    echo "Injecting secrets into server.cfg..."
    # Always restore from template to ensure clean state
    cp "$SERVER_CFG_PATH.template" "$SERVER_CFG_PATH"
    
    # Inject variables
    # Using | delimiter for sed to handle slashes in connection strings
    sed -i "s|\${LICENSE_KEY}|$LICENSE_KEY|g" "$SERVER_CFG_PATH"
    sed -i "s|\${DB_CONNECTION_STRING}|$DB_CONNECTION_STRING|g" "$SERVER_CFG_PATH"
else
    echo "Warning: server.cfg not found! Skipping injection."
fi
# -------------------------------

echo "Starting txAdmin..."
# We use environment variables (TXHOST_TXA_PORT, TXHOST_DATA_PATH) defined in docker-compose
exec ./run.sh
