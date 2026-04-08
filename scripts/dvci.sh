# shellcheck disable=SC3043

# Build a devcontainer image


dvci() {
  local git_user="${git_user:-${GIT_USER:-edwardost}}"
  local git_repo="${git_repo:-https://github.com/eost-dev/dvc-images.git}"
  local base_registry="${base_registry:-${BASE_REGISTRY:-mcr.microsoft.com}}"
  local base_owner="${base_owner:-${BASE_OWNER:-devcontainers}}"
  local base_image="${base_image:-${BASE_IMAGE:-base}}"
  local base_tag="${base_tag:-${BASE_TAG:-noble}}"
  local registry="${registry:-${REGISTRY:-ghcr.io}}"
  local owner="${owner:-${OWNER:-eost-dev}}"
  local image="${image:-${IMAGE:-dvc-base}}"
  local tag="${tag:-${TAG:-1.0.0}}"

  local usage="dvci <config | build | publish | login>"

  [ ${#} -lt 1 ] && errorLog "dvci:" "usage:" "${usage}" && return 0

  local cmd="${1:-}"
  shift 1

  case "${cmd}" in
    "config" | "build" | "publish" | "login" )
      dvci_"${cmd}" "${@}"
      ;;
    "--help" | "-h")
      infoLog "dvci:" "usage:" "${usage}"
      return 0
      ;;
    *)
      errorLog "dvci:" "invalid command" "'${cmd}'" ":" "${usage}"
      return 1
      ;;
  esac
}


dvci_login() {
  registry_login "$@"
}


# Print the current configuration.
dvci_config() {
  infoLog "dvci_config:" "git_user=${git_user}"
  infoLog "dvci_config:" "git_repo=${git_repo}"
  infoLog "dvci_config:" "base_registry=${base_registry}"
  infoLog "dvci_config:" "base_owner=${base_owner}"
  infoLog "dvci_config:" "base_image=${base_image}"
  infoLog "dvci_config:" "base_tag=${base_tag}"
  infoLog "dvci_config:" "registry=${registry}"
  infoLog "dvci_config:" "owner=${owner}"
  infoLog "dvci_config:" "image=${image}"
  infoLog "dvci_config:" "tag=${tag}"
}

# Build the devcontainer image locally.
dvci_build() {
  infoLog "dvci_build:" "started"

  local git_repo="${git_repo:?git_repo shell variable is not defined}"
  local base_registry="${base_registry:-${BASE_REGISTRY:?base_registry shell variable is not set, and environment variable BASE_REGISTRY is not set}}"
  local base_owner="${base_owner:-${BASE_OWNER:?base_owner shell variable is not set, and environment variable BASE_OWNER is not set}}"
  local base_image="${base_image:-${BASE_IMAGE:?base_image shell variable is not set, and environment variable BASE_IMAGE is not set}}"
  local base_tag="${base_tag:-${BASE_TAG:?base_tag shell variable is not set, and environment variable BASE_TAG is not set}}"
  local registry="${registry:?registry shell variable is not defined}"
  local owner="${owner:?owner shell variable is not defined}"
  local image="${image:?image shell variable is not defined}"
  local tag="${tag:?tag shell variable is not defined}"

  local build_result
  build_result=$(BASE_REGISTRY="${base_registry}" BASE_OWNER="${base_owner}" BASE_IMAGE="${base_image}" BASE_TAG="${base_tag}" \
                   devcontainer build . --image-name "${image}:${tag}" "${@}")

  local new_image
  debugLog "dvci_build:" "build_result=${build_result}"
  new_image=$(jq -r -n --argjson result "${build_result}" '$result.imageName[0]')
  debugLog "dvci_build:" "new_image=${new_image}"

  # confirm the local docker image was built
  docker images "${new_image}" >&2

  # tag the local docker image with user friendly tag instead of devpod generated hashcode
  docker tag "${new_image}" "${image}:${tag}" >&2

  debugLog "dvci_build:" "finished"
  return 0
}

# Publish the devcontainer to a remote repository
dvci_publish() {
  infoLog "dvci_publish:" "started"

  local registry="${registry:?registry shell variable is not defined}"
  local owner="${owner:?owner shell variable is not defined}"
  local image="${image:?image shell variable is not defined}"
  local tag="${tag:?tag shell variable is not defined}"

  local remote_image="${registry}/${owner}/${image}:${tag}"

  # tag the local docker image for the remote registry
  docker tag "${image}:${tag}" "${remote_image}" >&2

  # confirm the new tag was built
  docker images --filter "reference=${remote_image}" >&2

  # push local docker image to the ghcr
  docker push "${remote_image}" >&2

  # confirm that the image was saved to the repo
  docker manifest inspect "${remote_image}" >&2

  infoLog "dvci_publish:" "finished"
}
