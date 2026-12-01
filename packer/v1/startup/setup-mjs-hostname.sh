# Copyright 2026 The MathWorks, Inc.

# startup/setup-mjs-hostname.sh: sourced by the user data script, after .env, so
# it inherits the metadata and deployment variables set there.
#
# Selects the hostnames the cluster advertises, based on CLIENT_CONNECTIVITY
# deployment option and the MATLAB release, and exports:
#   INTERNAL_HOSTNAME        - worker-to-worker communication (same on every node)
#   WORKER_EXTERNAL_HOSTNAME - how clients reach a worker
# The headnode's external hostname is not set here; the ARM template supplies it
# as HEADNODE_HOSTNAME.

# INTERNAL_HOSTNAME is computed identically for the headnode and workers.
case "${CLIENT_CONNECTIVITY}" in
    Public)
        # Workers reach each other by local hostname, resolvable in the VNET.
        INTERNAL_HOSTNAME="${LOCAL_HOSTNAME}"
        ;;
    Proxy)
        # Nodes communicate over the VNET using private IPs.
        INTERNAL_HOSTNAME="${PRIVATE_IPV4}"
        ;;
    Private)
        if [[ -n "${CUSTOM_DNS_SUFFIX}" ]]; then
            INTERNAL_HOSTNAME="${LOCAL_HOSTNAME}.${CUSTOM_DNS_SUFFIX}"
        elif [[ "${MATLAB_RELEASE}" > 'R2022b' ]]; then
            INTERNAL_HOSTNAME="${PRIVATE_IPV4}"
        else
            # Private IP hostnames are unsupported on R2022b and earlier.
            INTERNAL_HOSTNAME="${LOCAL_HOSTNAME}"
        fi
        ;;
    *)
        echo "ERROR: unsupported client connectivity mode: ${CLIENT_CONNECTIVITY}" >&2
        exit 1
        ;;
esac

# A worker's external hostname matches its internal hostname in every mode except
# public, where clients reach it over the internet via its deterministic Azure
# public FQDN (Azure DNS follows the instance's public IP).
if [[ "${CLIENT_CONNECTIVITY}" == "Public" && "${NODE_TYPE}" == "WORKER" ]]; then
    INSTANCE_ID="${RESOURCE_ID##*/}"
    WORKER_EXTERNAL_HOSTNAME="vm${INSTANCE_ID}.${DOMAIN_NAME_LABEL}.${LOCATION}.cloudapp.azure.com"
else
    WORKER_EXTERNAL_HOSTNAME="${INTERNAL_HOSTNAME}"
fi
