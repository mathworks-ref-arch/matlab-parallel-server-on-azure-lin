#!/usr/bin/env bash

# Copyright 2022-2026 The MathWorks, Inc.

PS4='+ [\d \t] '
set -ex

if [[ -n ${MATLAB_ROOT} ]]; then
    if ${MATLAB_ROOT}/bin/glnxa64/MATLABStartupAccelerator 64 ${MATLAB_ROOT} /usr/local/etc/msa/msa.ini /var/log/msa.log; then
        echo 'Warm up done.'
    else
        echo 'WARNING: MATLAB warm-up failed. Continuing without it.'
    fi
fi

# assigne latest timestamp to toolbox cache to ensure it is picked up by MATLAB
touch "${MATLAB_ROOT}/toolbox/local/toolbox_cache-glnxa64.xml"
