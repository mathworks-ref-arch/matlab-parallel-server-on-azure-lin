#!/usr/bin/env bash

# Copyright 2024-2026 The MathWorks, Inc.

# Exit on any failure
set -eou pipefail

# Run apt non-interactively (no prompts) for the whole script.
export DEBIAN_FRONTEND=noninteractive

# Configure apt retry and timeout behavior.
sudo tee /etc/apt/apt.conf.d/80-refarch-retries >/dev/null <<'APTCONF'
Acquire::Retries "2";
Acquire::http::Timeout "20";
Acquire::https::Timeout "20";
APT::Update::Error-Mode "any";
APTCONF

# Prefer the Azure mirror, fall back to archive.ubuntu.com automatically.
# https://manpages.ubuntu.com/manpages/noble/man1/apt-transport-mirror.1.html
sudo install -d -m 0755 /etc/apt/mirrors
printf '%s\tpriority:%s\n' \
  'http://azure.archive.ubuntu.com/ubuntu/' 1 \
  'http://archive.ubuntu.com/ubuntu/'       2 |
  sudo tee /etc/apt/mirrors/refarch-ubuntu.list >/dev/null

# Point Ubuntu sources at the mirror list (handles both source layouts).
ubuntu_source_files=(
  /etc/apt/sources.list
  /etc/apt/sources.list.d/*.sources
  /etc/apt/sources.list.d/*.list
)
for source_file in "${ubuntu_source_files[@]}"; do
  [[ -f "${source_file}" ]] || continue
  sudo sed -i -E \
    "s|https?://([[:alnum:].-]+\.)?archive\.ubuntu\.com/ubuntu/?|mirror+file:/etc/apt/mirrors/refarch-ubuntu.list|g" \
    "${source_file}"
done

# Initialise apt
sudo apt-get -y update
sudo apt-get -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" upgrade

# Ensure essential utilities are installed
sudo apt-get -y install gcc
sudo apt-get -y install wget
sudo apt-get -y install make

# Install Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Install jq
sudo apt-get install jq -y

# Install xq
# https://github.com/sibprogrammer/xq
curl -sSL https://bit.ly/install-xq | sudo bash

# Disable Open Source nVidia Nouveau driver, if present.
DISABLE_NOUVEAU_FILE="disable_nouveau_driver.conf"
MODPROBE_TREE="/etc/modprobe.d/"

echo blacklist amd76x_edac > /tmp/${DISABLE_NOUVEAU_FILE}
echo blacklist vga16fb >> /tmp/${DISABLE_NOUVEAU_FILE}
echo blacklist rivafb >> /tmp/${DISABLE_NOUVEAU_FILE}
echo blacklist nvidiafb >> /tmp/${DISABLE_NOUVEAU_FILE}
echo blacklist rivatv >> /tmp/${DISABLE_NOUVEAU_FILE}
echo blacklist nouveau >> /tmp/${DISABLE_NOUVEAU_FILE}
echo blacklist lbm-nouveau >> /tmp/${DISABLE_NOUVEAU_FILE}
echo options nouveau modeset=0  >> /tmp/${DISABLE_NOUVEAU_FILE}
echo alias nouveau off  >> /tmp/${DISABLE_NOUVEAU_FILE}
echo alias lbm-nouveau off  >> /tmp/${DISABLE_NOUVEAU_FILE}
sudo mv /tmp/${DISABLE_NOUVEAU_FILE} ${MODPROBE_TREE}/
sudo chown root:root  ${MODPROBE_TREE}/${DISABLE_NOUVEAU_FILE}
sudo chmod 755  ${MODPROBE_TREE}/${DISABLE_NOUVEAU_FILE}
sudo update-initramfs -u

# Install nvidia-driver
sudo apt-get -y install --no-install-recommends nvidia-driver-${NVIDIA_DRIVER_VERSION}-server

# Install the MATLAB Parallel Server proxy binary (R2026a and later).
# The proxy VM runs separately, but the base image is the only artifact we
# publish. So we bake the Linux proxy tarball into the image here; at deployment
# it is copied to cluster storage, from where the proxy VM fetches it. This keeps
# the proxy VM free of outbound internet dependencies in locked-down networks.
install_parallel_server_proxy() {
    if [[ -z "${PARALLELSERVERPROXY_DOWNLOAD_URL}" ]]; then
        echo "PARALLELSERVERPROXY_DOWNLOAD_URL is empty. Skipping install_parallel_server_proxy."
        return
    fi

    echo "Starting install_parallel_server_proxy..."

    install_dir="/opt/mathworks/parallelserverproxy"
    sudo mkdir -p "${install_dir}"

    tarball_path="${install_dir}/parallelserverproxy-glnxa64.tar.gz"
    sudo wget --no-verbose --tries=5 --retry-connrefused --waitretry=5 --timeout=60 \
        --output-document="${tarball_path}" "${PARALLELSERVERPROXY_DOWNLOAD_URL}"

    # Catch HTML error pages or truncated downloads before baking them into the image.
    if ! tar -tzf "${tarball_path}" > /dev/null; then
        echo "ERROR: ${tarball_path} downloaded from ${PARALLELSERVERPROXY_DOWNLOAD_URL} is not a valid tarball."
        exit 1
    fi

    echo "Done with install_parallel_server_proxy. Tarball at: ${tarball_path}"
}

if [[ "${RELEASE}" > 'R2025b' ]]; then
    install_parallel_server_proxy
fi

# Install cifs package for mounting the FileShare if it is missing.
# This is needed because of a recent bug in Azure's Ubuntu 22.04 which hopefully should get resolved in future.
# The issue details can be found here: https://learn.microsoft.com/en-us/answers/questions/1410701/linux-image-6-2-0-1016-azure-cifs-is-not-supported
# The requirement is to have the cifs package version match the current kernel version.
check_package_exists() {
    package_name=$1
    sudo apt-get update > /dev/null 2>&1
    apt-cache search "^${package_name}$" | grep -q "${package_name}"
    return $?
}

# Check if CIFS is installed
if ! modinfo cifs &> /dev/null; then
    # Get current kernel version
    kernel_version=$(uname -r)

    # Define the package name
    package_name="linux-modules-extra-${kernel_version}"

    # Check if the package exists
    if check_package_exists "$package_name"; then
        echo "Installing package: ${package_name}"
        sudo apt-get install -y "$package_name"
    else
        echo "Package ${package_name} not available."
        exit 1
    fi
else
    echo "CIFS module is already installed."
fi
