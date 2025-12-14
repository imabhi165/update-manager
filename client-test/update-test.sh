#!/bin/bash
REPO_URL="http://repo-server" 
DISTRIBUTION="testing"
COMPONENT="main"
PACKAGE_NAME="my-app"
LOCAL_VERSION="1.0.0" # Simulate current installed version

# Path to the gzipped index file in the structured repo
INDEX_PATH="/dists/${DISTRIBUTION}/${COMPONENT}/binary-all/Packages.gz"

TEMP_PACKAGES_FILE="/tmp/Packages"
TEMP_DOWNLOAD_DIR="/tmp/downloads"
mkdir -p "$TEMP_DOWNLOAD_DIR"

echo "=========================================="
echo "Waiting 5 seconds for repo-server..."
sleep 5 # Ensure server is fully initialized

echo "Client Test for ${PACKAGE_NAME} (v${LOCAL_VERSION})"
echo "=========================================="

# 1. Download and Decompress the Repository Index
echo "1. Fetching index from ${REPO_URL}${INDEX_PATH}..."
curl -s "${REPO_URL}${INDEX_PATH}" | gunzip > "$TEMP_PACKAGES_FILE"

if [ $? -ne 0 ] || [ ! -s "$TEMP_PACKAGES_FILE" ]; then
    echo "ERROR: Failed to reach server or received an empty file."
    exit 1
fi

# 2. Extract the Latest Version
LATEST_VERSION=$(grep -A 3 "Package: ${PACKAGE_NAME}" "$TEMP_PACKAGES_FILE" \
                 | grep "Version:" \
                 | awk '{print $2}' \
                 | sort -rV \
                 | head -n 1)

if [ -z "$LATEST_VERSION" ]; then
    echo "ERROR: Package '${PACKAGE_NAME}' not found in index."
    exit 1
fi

echo "   Latest Available Version: ${LATEST_VERSION}"

# 3. Compare Versions
if dpkg --compare-versions "$LATEST_VERSION" "gt" "$LOCAL_VERSION"; then
    echo "UPDATE REQUIRED! New version ${LATEST_VERSION} available."
    
    # 4. Construct Path (Packages are in the /pool directory)
    FILENAME="${PACKAGE_NAME}-${LATEST_VERSION}.deb"
    DOWNLOAD_URL="${REPO_URL}/pool/${COMPONENT}/${FILENAME}"
    
    echo "4. Downloading update from: ${DOWNLOAD_URL}"
    curl -o "$TEMP_DOWNLOAD_DIR/$FILENAME" "${DOWNLOAD_URL}"
    
    if [ $? -eq 0 ]; then
        echo "   Download successful! Simulating install..."
    else
        echo " ERROR: Failed to download the package file."
        exit 1
    fi
else
    echo "Local version is up-to-date or newer."
fi
