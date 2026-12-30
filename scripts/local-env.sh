export DW_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
export PATH="$DW_ROOT/.local/bin:$PATH"
export DOCKER_CONFIG="$DW_ROOT/.local/docker"
export DOCKER_HOST="unix://$HOME/.colima/dwcourse/docker.sock"
unset DOCKER_CONTEXT
