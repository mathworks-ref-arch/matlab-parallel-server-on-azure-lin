#!/usr/bin/env bash

# Copyright 2022-2026 The MathWorks, Inc.

PS4='+ [\d \t] '
set -ex

# NOTE: When the SOCKS5 proxy is enabled, the proxy VM downloads the cert and
# the parallelserverproxy tarball from this file share using SAS URLs. The
# share name, folder, and file names below must stay in sync with the
# proxyFileShareName / proxyCertPath / proxyBinaryPath variables in
# mjs-cluster-template.json (which are passed to the proxy deployment).
# If the file paths or the share name change, these changes must also be added
# to the mjs-cluster-template.json.
FILE_SHARE_NAME='shared'
FILE_SHARE_FOLDER='cluster'

# The proxy tarball is baked into the image at this path by install-dependencies.sh.
PROXY_TARBALL='/opt/mathworks/parallelserverproxy/parallelserverproxy-glnxa64.tar.gz'

if [[ ! -d "${SECURITY_ROOT}" ]]; then
    mkdir -p "${SECURITY_ROOT}"
    chmod 700 "${SECURITY_ROOT}"
fi

if [[ "${NODE_TYPE}" == 'HEADNODE' ]]; then
    # Endpoint to embed in the cluster profile that the MATLAB clients
    # use to connect to the cluster
    CLUSTER_ENDPOINT="${HEADNODE_HOSTNAME}"

    if [[ "${CLIENT_CONNECTIVITY}" == "Proxy" ]]; then
        # Clients reach the private cluster nodes through the proxy VM when
        # connectivity mode is 'Proxy', embed the endpoint in the cluster 
        # profile that tells the MATLAB client where to connect via SOCKS5
        CLUSTER_ENDPOINT="${PRIVATE_IPV4}?proxy=socks5s://${PROXY_HOSTNAME}:${PROXY_PORT}"
    fi

    echo "===Creating secret and profile==="
    PROFILE_FILE="/tmp/${JOB_MANAGER_NAME}.mlsettings"

    cd "${MATLAB_ROOT}/toolbox/parallel/bin"
    if [[ ! -f "${SECRET_FILE}" ]] || [[ ! -f "${CERT_FILE}" ]]; then
        ./createSharedSecret -file "${SECRET_FILE}"
        ./generateCertificate -secretfile "${SECRET_FILE}" -certfile "${CERT_FILE}"
    fi

    ./createProfile -name "${JOB_MANAGER_NAME}" -host "${CLUSTER_ENDPOINT}" -certfile "${CERT_FILE}" -outfile "${PROFILE_FILE}"

    echo "===Uploading files to File Share==="
    # Creating File share if we cannot find it in the storage account
    SHARE_EXISTS=$(az storage share exists --name "${FILE_SHARE_NAME}" --output tsv)
    if [[ "${SHARE_EXISTS}" == "False" ]]; then
        echo "Creating file share: ${FILE_SHARE_NAME}"
        SHARE_CREATED=$(az storage share create --name "${FILE_SHARE_NAME}" --quota 100 --output tsv)
        if [[ "${SHARE_CREATED}" == "False" ]]; then
            echo "Failed to create file share."
            exit 1
        fi
    else
        echo "Using existing file share: ${FILE_SHARE_NAME}"
    fi
    az storage directory create --share-name "${FILE_SHARE_NAME}" --name "${FILE_SHARE_FOLDER}"

    az storage file upload --share-name "${FILE_SHARE_NAME}" --path "${FILE_SHARE_FOLDER}" --source "${SECRET_FILE}"
    az storage file upload --share-name "${FILE_SHARE_NAME}" --path "${FILE_SHARE_FOLDER}" --source "${PROFILE_FILE}"
    az storage file upload --share-name "${FILE_SHARE_NAME}" --path "${FILE_SHARE_FOLDER}" --source "${CERT_FILE}"

    # When the SOCKS5 proxy is enabled, stage the Linux proxy tarball (baked into
    # the image during Packer build) on the file share so the proxy VM can
    # pull it via a short-lived SAS URL instead of reaching out to GitHub. This
    # keeps the proxy VM free of outbound internet dependencies in locked-down
    # networks.
    if [[ "${CLIENT_CONNECTIVITY}" == "Proxy" ]]; then
        if [[ -f "${PROXY_TARBALL}" ]]; then
            az storage file upload --share-name "${FILE_SHARE_NAME}" --path "${FILE_SHARE_FOLDER}" --source "${PROXY_TARBALL}"
        else
            echo "WARNING: proxy enabled but tarball not found at ${PROXY_TARBALL}; proxy VM will try downloading the binary from GitHub."
        fi
    fi

    # Upload default admin password if present
    if [[ -f "${MJS_ADMIN_PASSWORD_FILE}" ]]; then
        az storage file upload --share-name "${FILE_SHARE_NAME}" --path "${FILE_SHARE_FOLDER}" --source "${MJS_ADMIN_PASSWORD_FILE}"
    fi

else

    echo "===Retrieving secret from File Share==="
    # Wait for up to 10 minutes for the shared secret
    # to appear before giving up.
    TIMEOUT=600
    START=$(date -u +%s)
    until [[ $(az storage file exists --share-name "${FILE_SHARE_NAME}" --path "${FILE_SHARE_FOLDER}/secret" --output tsv) == "True" ]]; do
        sleep 1s
        if (($(date -u +%s) - START > TIMEOUT)); then
            echo "The shared secret was not found in ${STORAGE_NAME}/${FILE_SHARE_NAME}/${FILE_SHARE_FOLDER} within ${TIMEOUT} seconds."
            exit 1
        fi
    done

    az storage file download --share-name "${FILE_SHARE_NAME}" --path "${FILE_SHARE_FOLDER}/secret" --dest "${SECRET_FILE}"

fi
