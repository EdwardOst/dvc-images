# shellcheck disable=SC3043

# Log into docker if necessary
registry_login() {
  debugLog "registry_login:" "started"

  local registry="${1:-${registry:?registry parameter is not set and registry shell variable is not defined}}"
  local user="${2:-${user:?user is not set and user shell variable is not defined}}"

  # Throw an error if GH_TOKEN environment variable is not set.
  if printenv GH_TOKEN >/dev/null; then
    debugLog "registry_login:" "GH_TOKEN is set and exported."
  else
    errorLog "registry_login:" "GH_TOKEN is not set or not exported."
    return 1
  fi

  printf "%s" "${GH_TOKEN}" | docker login "github.com" -u "${user}" --password-stdin

  debugLog "registry_login:" "finished"
}
