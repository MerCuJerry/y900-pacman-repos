#!/usr/bin/env bash
set -euo pipefail

useradd -m builder
cp -a /source /home/builder/package
cd /home/builder/package
chown -R builder:builder .
runuser -u builder -- makepkg --printsrcinfo > /tmp/srcinfo

# Resolve Arch Linux ARM names and leave local runtime dependencies to clients.
mapfile -t dependencies < <(awk '
    $1 == "depends" && $3 == "y900-aon-cam" {next}
    $1 ~ /^(make|check)?depends(_aarch64)?$/ {
        print ($3 == "linux-headers" ? "linux-aarch64-headers" : $3)
    }
' /tmp/srcinfo)
pacman -Syu --needed --noconfirm "${dependencies[@]}" --disable-sandbox-filesystem
runuser -u builder -- env PKGEXT=.pkg.tar.zst makepkg --nodeps --noconfirm
cp -- *.pkg.tar.zst /output/
