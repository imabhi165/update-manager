# Dockerized APT Repository and Update-Check Demo

A hands-on project for exploring how a Debian-style APT repository is laid out, how package metadata is generated, and how a client can discover and download a newer `.deb` package.

The demo uses Docker Compose, Nginx, Bash, and Debian packaging tools. It is intended for learning and experimentation, not as a production software-update service.

## What the demo does

1. Builds a sample `.deb` package with a version supplied on the command line.
2. Publishes package files through an Nginx container.
3. Generates the repository's `Packages` and `Packages.gz` indexes using `dpkg-scanpackages`.
4. Creates a simple `Release` metadata file.
5. Runs a client script that downloads the index, compares the available version with a simulated local version using `dpkg --compare-versions`, and downloads the newer package when one is available.

> The client currently downloads the package and prints a simulated-install message. It does not install the package.

## Architecture

```mermaid
flowchart LR
    A[create_deb.sh] -->|Builds .deb| B[Host package pool]
    B <-->|Bind mount| C[Nginx repository container]
    D[repo_update.sh] -->|Runs dpkg-scanpackages and gzip| C
    E[Client tester container] -->|Fetches Packages.gz| C
    E -->|Compares versions and downloads .deb| F[Temporary download directory]
```

- **repo-server:** Debian-based container running Nginx and `dpkg-dev`. It serves the `pool` and `dists` directories.
- **client-tester:** Temporary container that runs the update-check script.
- **Host scripts:** `create_deb.sh` builds a sample package; `repo_update.sh` regenerates repository metadata.

## Repository layout

```text
.
├── apt-repo-server/
│   ├── Dockerfile
│   ├── nginx.conf
│   ├── dists/
│   └── pool/
├── client-test/
│   ├── Dockerfile
│   └── update-test.sh
├── create_deb.sh
├── docker-compose.yml
└── repo_update.sh
```

## Prerequisites

- Linux, macOS, or Windows with WSL2
- Docker Engine and the Docker Compose plugin
- Bash and permission to run Docker commands

## Run the demo

Run these commands from the repository root.

### 1. Build the containers and start the repository server

```bash
docker compose build
docker compose up -d repo-server
```

The repository is served on port `8080` of the host:

```text
http://localhost:8080
```

### 2. Create two package versions

```bash
chmod +x create_deb.sh repo_update.sh
./create_deb.sh 1.0.0
./create_deb.sh 2.0.0
```

The script creates a small sample application package and places the resulting `.deb` files in `apt-repo-server/pool/main/`.

### 3. Regenerate the repository index

```bash
./repo_update.sh
```

The script runs the following operations inside the repository container:

- `dpkg-scanpackages` scans the package pool and writes the `Packages` index.
- `gzip` creates the compressed `Packages.gz` index.
- The script writes a basic `Release` file with repository metadata and a current date.

### 4. Run the client update check

```bash
docker compose run --rm client-tester
```

The client waits briefly for the repository server, downloads and decompresses `Packages.gz`, finds the latest version of `my-app`, and compares it with the example local version `1.0.0`. Since the repository contains `2.0.0`, the script reports that an update is available and downloads the corresponding package into its temporary download directory.

### 5. Stop the containers

```bash
docker compose down
```

## Important implementation details

### Package creation

`create_deb.sh` creates the package control file and a small executable under the package staging directory, then uses `dpkg-deb --build` to produce the `.deb` archive.

### Repository metadata

APT clients use repository metadata to discover packages and versions. In this demo, `repo_update.sh` generates the `Packages` index from the package pool and compresses it. It also writes a minimal `Release` file.

### Client-side version check

The client script:

1. Downloads `dists/testing/main/binary-all/Packages.gz`.
2. Decompresses the index.
3. Extracts the version listed for `my-app`.
4. Uses `dpkg --compare-versions` to compare it with the simulated local version.
5. Downloads the matching `.deb` file when the repository version is newer.

## Limitations and security notes

This repository is a simplified learning demo. It is not a secure or production-ready APT repository:

- The generated repository metadata and packages are not cryptographically signed or verified.
- The example serves files over plain HTTP.
- The client downloads a package but does not install it or verify its integrity/signature.
- The client uses a fixed example local version rather than querying the installed package database.
- The repository configuration is intentionally minimal and does not implement access control, rollback, staged rollout, or release management.

Do not use this setup to distribute software to real devices without implementing repository signing, client-side signature verification, secure transport, package integrity checks, robust error handling, and a tested installation/rollback process.

## Possible extensions

- Sign repository metadata with an APT-compatible GPG key and verify it on the client.
- Read the installed package version from the system package database.
- Add download integrity checks and explicit installation/rollback handling.
- Add automated tests for missing indexes, unavailable servers, and version edge cases.
