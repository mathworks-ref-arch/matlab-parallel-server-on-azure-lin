#!/usr/bin/env python3

# Copyright 2024-2026 The MathWorks, Inc.

from mwplatforminterfaces import CloudInterface
from mwplatforminterfaces import OSInterface

from datetime import datetime
import logging
from logging.handlers import RotatingFileHandler
import sys
import os
from typing import Optional

STATUS_SUCCESS = 0
STATUS_FAILED = 1

# File containing the resource name of the worker node
# Saved in the same directory as this script
SCRIPT_DIR = os.path.dirname(os.path.realpath(__file__))
VM_NAME_FILE = os.path.join(SCRIPT_DIR, 'vm_resource_name')

def read_vm_resource_name() -> Optional[str]:
    """Read VM resource name from cache file. If not found, f
    fetch from IMDS and cache it."""
    # Try reading from cache file
    try:
        with open(VM_NAME_FILE, 'r', encoding='utf-8') as f:
            name = f.read().strip()
            if name:
                return name
    except Exception as e:
        print(f'Failed to read VM resource name cache file: {e}')

    # Fetch from CloudInterface (via IMDS) if cache failed or empty
    name = CloudInterface.get_vm_resource_name()
    
    if name:
        # Cache the result
        try:
            with open(VM_NAME_FILE, 'w', encoding='utf-8') as f:
                f.write(name)
        except Exception as e:
            print(f'Failed to write VM resource name cache file: {e}')
        
        return name

    return None

def main() -> int:
    """Check Spot Instance status and handle interruption event.

    Returns:
        status (int): Status code of program.
                        0: Successful
                        1: Faced an issue
    """

    print('Retrieving spot instance interruption status ...')
    current_vm_name = read_vm_resource_name()
    if not current_vm_name:
        print('Cannot determine current VM resource name. '
              'Skipping eviction check.')
        return STATUS_SUCCESS

    print(f'Current VM resource name: {current_vm_name}')

    is_instance_marked_for_removal = \
        CloudInterface.is_spot_instance_marked_for_removal(current_vm_name)

    if not is_instance_marked_for_removal:
        print('No action needed, because the instance is not flagged '
              'by Azure for removal.')
        return STATUS_SUCCESS

    print('The instance is flagged by Azure for removal. Stopping workers ...')
    print('Connecting to cluster ...')
    os_interface = OSInterface()
    sw_success = os_interface.stop_workers_locally()

    if sw_success:
        print('Stopped workers successfully.')
        return STATUS_SUCCESS

    print('Failed to stop workers.')
    return STATUS_FAILED


if __name__ == '__main__':
    # Create logger
    logger = logging.getLogger('mw.spot_interruption')
    log_file = '/var/log/mathworks/spot_interruption.log'
    log_handler = RotatingFileHandler(log_file, maxBytes=1e6, backupCount=5)
    log_handler.terminator = ''
    logger.addHandler(log_handler)
    logger.setLevel(logging.INFO)
    sys.stdout.write, sys.stderr.write = logger.info, logger.warning

    print(f'## Starting: {datetime.now():%Y-%m-%d %H:%M:%S}')
    status = main()
    print(f'## Finished: {datetime.now():%Y-%m-%d %H:%M:%S}\n')

    sys.exit(status)
