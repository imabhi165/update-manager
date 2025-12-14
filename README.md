## Dockerized Software Update Manager 

This project is a complete, self-contained environment for learning and demonstrating how a Debian-style APT (Advanced Packaging Tool) repository works, how packages are indexed, and how client-side update managers fetch and verify new software versions.

It uses **Docker Volumes** for live synchronization and a simple shell script to manage the critical index generation process.

### Project Goals and Educational Value

  * **Understanding APT Structure:** Demonstrates the official `dists/testing/main/binary-all` structure required by Debian/Ubuntu.
  * **Live Repository Management:** Shows how to update a repository index (`Packages.gz` and `Release` file) without rebuilding the web server.
  * **Client Logic Simulation:** Provides a working example of a client update script that uses `curl` and `dpkg --compare-versions` for robust version checks.
  * **Docker Compose Networking:** Illustrates how containers communicate using service names (`http://repo-server`) on an internal network.

-----

## Project Architecture and Components

The system is defined using Docker Compose and consists of three core components:

1.  **`repo-server`:** The APT repository host (Nginx). It serves the packages and the critical index files (`Packages.gz`).
2.  **`client-tester`:** The client simulator. It fetches the index and compares versions.
3.  **Host Scripts:** Helper scripts on the host machine (`create_deb.sh`, `repo_update.sh`) that manage the entire process.

### Directory Structure

```
/Desktop/update-manager
├── apt-repo-server/                 # 1. Server Source (Built into repo-server image)
│   ├── dists/                       # ├── Synced via Volume: Where index files are stored
│   ├── Dockerfile                   # ├── Installs Nginx and dpkg-dev
│   ├── nginx.conf                   # ├── Configures Nginx to serve /var/www/html
│   └── pool/                        # └── Synced via Volume: Where all .deb files are placed
├── client-test/                     # 2. Client Source (Built into client-tester image)
│   ├── Dockerfile                   # ├── Installs curl/dpkg
│   └── update-test.sh               # └── The main update logic script
├── create_deb.sh                    # 3. Host Script: Creates new .deb packages
├── docker-compose.yml               # 4. Defines services, network, and Volume links
└── repo_update.sh                   # 5. Host Script: Triggers live index regeneration
```

-----

## Prerequisites

  * **Docker & Docker Compose** (Ensure both are installed and running)
  * **Bash/Shell Access** (For executing helper scripts)

## 🛠️ Setup and Installation

Navigate to the project's root directory (`update-manager/`) for all commands.

### Step 1: Initial Build and Server Startup

This step builds the containers and starts the persistent server service with the volume mounts active.

```bash
# 1. Build the necessary images 
docker compose build

# 2. Start the repo-server container persistently (-d)
docker compose up -d repo-server
```

**Verification:** Access the repository from your host machine to confirm Nginx is serving the directories: `http://localhost:8080`.

-----

## Testing the Live Update Cycle (Educational Focus)

The power of this setup lies in the live workflow. We will create a new package on the host, run the indexer, and observe the client instantly downloading the update.

### Step A: Create and Place the New Package

The client script (`update-test.sh`) is currently configured to assume a local version of `1.0.0`. We will create the new update package, `2.0.0`.

```bash
# Ensure execution permissions
chmod +x create_deb.sh repo_update.sh

# 1. Create the base version (for client's reference)
./create_deb.sh 1.0.0 

# 2. Create the new, higher version for the client to find
./create_deb.sh 2.0.0 
```

**What happened:** The `my-app-2.0.0.deb` file is written to `./apt-repo-server/pool/main/` on your **host machine**. Because of the Docker Volume configuration, this file is **immediately visible** inside the running `repo-server` container at `/var/www/html/pool/main/`.

### Step B: Refresh the Server Index (Index Generation Deep Dive)

Although the package file is present, the server's directory index (`Packages.gz`) is still listing the old files. We must run the official Debian tool, `dpkg-scanpackages`, inside the running container.

```bash
# This script executes dpkg-scanpackages inside the running container
./repo_update.sh 
```

**Expected Output:**

```
--- Updating Repository Index on repo-server ---
1. Scanning packages in pool/main...
2. Compressing Packages.gz...
3. Generating fresh Release file...
Repository index updated successfully!
```

**Technical Detail:** This script runs three critical commands inside the server container:

1.  **`dpkg-scanpackages`:** Scans all `.deb` files in `pool/main` and creates the plain text `Packages` file in the `dists` path.
2.  **`gzip`:** Compresses the `Packages` file into `Packages.gz` (mandatory for APT client downloads).
3.  **`sed/echo`:** Updates the `Date` header in the `dists/testing/Release` file, which is required by the APT protocol for cache validation.

### Step C: Run the Client Test

The client will now download the fresh `Packages.gz` index, find version `2.0.0`, and fetch the package.

```bash
docker compose run --rm client-tester
```

**Expected Client Output (Success):**

```
==========================================
Waiting 5 seconds for repo-server...
Client Test for my-app (v1.0.0)
==========================================
1. Fetching index from http://repo-server/dists/testing/main/binary-all/Packages.gz...
   Successfully downloaded and decompressed index.
2. Analyzing index to find latest version...
   Latest Available Version: 2.0.0
3. Comparing local (1.0.0) vs. remote (2.0.0)...
UPDATE REQUIRED! New version 2.0.0 available.
4. Downloading update from: http://repo-server/pool/main/my-app-2.0.0.deb
   Download successful! Simulating install...
5. Simulating installation...
   --- Installation simulation complete. ---
==========================================
```

## Script Deep Dive: `update-test.sh`

The client script performs the following core update manager logic:

1.  **Index Fetching:** Uses `curl -s` to quietly download the gzipped index from the structured path (`/dists/testing/.../Packages.gz`).
2.  **Decompression:** Pipes the data directly to `gunzip` for decompression.
3.  **Version Extraction:** Uses `grep` to find the `Package: my-app` block, then extracts the `Version:` line, and uses `sort -rV` to find the highest version number.
4.  **Version Comparison:** The key check is:
    ```bash
    if dpkg --compare-versions "$LATEST_VERSION" "gt" "$LOCAL_VERSION";
    ```
    This uses the native Debian tool `dpkg` to perform a robust version string comparison (e.g., correctly determining that `1.0.0-1` is newer than `1.0.0`).
5.  **Download:** If an update is required, it constructs the direct package URL using the version number and downloads the `.deb` file from the `/pool/` directory.

-----

## Cleanup

When testing is complete, use this command to stop and remove all containers, networks, and volumes:

```bash
docker compose down
```
