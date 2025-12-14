#!/bin/bash

# Define constants based on your setup
REPO_CONTAINER="repo-server"
DIST="testing"
COMP="main"
WEB_ROOT="/var/www/html"

echo "--- Updating Repository Index on ${REPO_CONTAINER} ---"

# 1. Check if the container is running
if ! docker compose ps --filter "name=${REPO_CONTAINER}" | grep -q "Up"; then
    echo "Error: The 'repo-server' container is not running. Start it first: docker compose up -d repo-server"
    exit 1
fi

# 2. Run dpkg-scanpackages inside the container
echo "1. Scanning packages in pool/${COMP}..."
docker compose exec $REPO_CONTAINER sh -c "\
    mkdir -p ${WEB_ROOT}/dists/${DIST}/${COMP}/binary-all && \
    dpkg-scanpackages ${WEB_ROOT}/pool/${COMP} /dev/null > ${WEB_ROOT}/dists/${DIST}/${COMP}/binary-all/Packages"

# 3. Compress the Packages file
echo "2. Compressing Packages.gz..."
docker compose exec $REPO_CONTAINER sh -c "\
    gzip -9 < ${WEB_ROOT}/dists/${DIST}/${COMP}/binary-all/Packages > ${WEB_ROOT}/dists/${DIST}/${COMP}/binary-all/Packages.gz"

# 4. Generate the Release file with a fresh date
echo "3. Generating fresh Release file..."
docker compose exec $REPO_CONTAINER sh -c "\
    echo \"Origin: Local Update Manager\" > ${WEB_ROOT}/dists/${DIST}/Release && \
    echo \"Label: testing\" >> ${WEB_ROOT}/dists/${DIST}/Release && \
    echo \"Suite: testing\" >> ${WEB_ROOT}/dists/${DIST}/Release && \
    echo \"Components: main\" >> ${WEB_ROOT}/dists/${DIST}/Release && \
    echo \"Architectures: all\" >> ${WEB_ROOT}/dists/${DIST}/Release && \
    echo \"Date: \$(date -R)\" >> ${WEB_ROOT}/dists/${DIST}/Release"

echo "Repository index updated successfully!"
