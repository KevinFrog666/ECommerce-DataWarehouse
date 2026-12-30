#!/bin/bash
set -eu
source "$(dirname "$0")/local-env.sh"
colima start dwcourse --activate=false --ssh-config=false --cpu 4 --memory 8 --disk 18 --vm-type vz --mount "$DW_ROOT:w"
"$DW_ROOT/scripts/preflight.sh"
