#!/bin/bash
PACKAGE_NAME="my-app"
MAINTAINER="Update Manager Tester <test@example.com>"
ARCH="all" 
OUTPUT_DIR="apt-repo-server/pool/main"

if [ -z "$1" ]; then
    echo "Usage: $0 <VERSION_NUMBER>"
    exit 1
fi

VERSION="$1"
TEMP_DIR="${PACKAGE_NAME}-${VERSION}"

echo "--- Building ${PACKAGE_NAME} v${VERSION} ---"

# 1. Setup directories
rm -rf "$TEMP_DIR"
mkdir -p "$TEMP_DIR/DEBIAN"
mkdir -p "$TEMP_DIR/usr/bin"
mkdir -p "$OUTPUT_DIR"

# 2. Create control file
cat > "$TEMP_DIR/DEBIAN/control" << EOF
Package: ${PACKAGE_NAME}
Version: ${VERSION}
Architecture: ${ARCH}
Maintainer: ${MAINTAINER}
Description: Simple update testing app version ${VERSION}.
EOF

# 3. Create dummy executable
echo '#!/bin/bash' > "$TEMP_DIR/usr/bin/${PACKAGE_NAME}"
echo "echo \"Hello, I am ${PACKAGE_NAME} version ${VERSION}\"" >> "$TEMP_DIR/usr/bin/${PACKAGE_NAME}"
chmod +x "$TEMP_DIR/usr/bin/${PACKAGE_NAME}"

# 4. Build and move the .deb
dpkg-deb --build "$TEMP_DIR" > /dev/null
mv "${TEMP_DIR}.deb" "$OUTPUT_DIR/${PACKAGE_NAME}-${VERSION}.deb"

# 5. Cleanup
rm -rf "$TEMP_DIR"
echo "SUCCESS: ${PACKAGE_NAME}-${VERSION}.deb saved to ${OUTPUT_DIR}/"
