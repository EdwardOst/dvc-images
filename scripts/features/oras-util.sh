#!/bin/sh
# shellcheck disable=SC3043

is_absolute_path() {
  local path_arg="${1:?path_arg required for is_absolute_path}"
  case "$path_arg" in
    /*)
        return 0
        ;;
  esac
  return 1
}

get_feature_version() {
    local feature_dir="${1:-${feature_dir:?feature_dir parameter required for get_feature_version}}"
    traceLog "get_feature_version:" "feature_dir='${feature_dir}'"

    jq -r '.version' "${feature_dir}/devcontainer-feature.json"
}

mk_temp_feature_file() {
    local entry_name="${1:-${entry_name:?entry_name parameter required for mk_temp_feature_file}}"
    local feature="${2:-${feature:?feature parameter required for mk_temp_feature_file}}"
    local feature_file_ptr="${3:-${feature_file_ptr:?feature_file_ptr parameter required for mk_temp_feature_file}}"

    local temp_dir="${TMPDIR:-/tmp}"
    local work_dir="${temp_dir}/${entry_name}/${feature}"
    traceLog "mk_temp_feature_file:" "temp_dir:" "${temp_dir}"
    traceLog "mk_temp_feature_file:" "work_dir:" "${work_dir}"
    mkdir -p "${work_dir}"
    traceLog "mk_temp_feature_file:" "${work_dir}/devcontainer-feature-${feature}.tgz"
    assign "${feature_file_ptr}" "${work_dir}/devcontainer-feature-${feature}.tgz"
}

generate_feature() {
    local feature_dir="${1:-${feature_dir:?feature_dir parameter required for generate_feature}}"
    local feature="${2:-${feature:?feature parameter required for generate_feature}}"
    local feature_file_ptr="${3:-${feature_file_ptr:?feature_file_ptr parameter required for generate_feature}}"
    traceLog "generate_feature:" "feature_dir='${feature_dir}'" "feature='${feature}'" "feature_file_ptr='${feature_file_ptr}'"

    mk_temp_feature_file "generate_feature" "${feature}" "${feature_file_ptr}"

    local _generate_feature_feature_file
    deref "${feature_file_ptr}" "_generate_feature_feature_file"
    traceLog "generate_feature:" "feature_file_ptr=${feature_file_ptr}->${_generate_feature_feature_file}"

    tar --format=posix --owner=0 --group=0 --numeric-owner -czhvf "${_generate_feature_feature_file}" -C "${feature_dir}" .

#    local working_dir="${feature_file%/*}"
#    traceLog "generate_feature:" "working_dir='${working_dir}'"
#    devcontainer features package -fo "${working_dir}" "${feature_dir}"
}

publish_feature() {
    local feature_file="${1:-${feature_file:?feature_file parameter required for publish_feature}}"
    local feature_dir="${2:-${feature_dir:?feature_dir parameter required for publish_feature}}"
    local registry="${3:-${registry:?registry parameter required for publish_feature}}"
    local namespace="${4:-${namespace:?namespace parameter required for publish_feature}}"
    local feature="${5:-${feature:?feature parameter required for publish_feature}}"
    local feature_version_ptr="${6:-}"

    traceLog "publish_feature:" "feature_file='${feature_file}'" "feature_dir='${feature_dir}'" "registry='${registry}'" "namespace='${namespace}'" "feature='${feature}'"

    local _publish_feature_feature_version=""
    _publish_feature_feature_version=$(get_feature_version "${feature_dir}")
    traceLog "publish_feature:" "feature_version=${_publish_feature_feature_version}"
    if ! is_whitespace "${feature_version_ptr}"; then
        assign "${feature_version_ptr}" "${_publish_feature_feature_version}"
    fi

    cp "${feature_file}" .
    local feature_tgz="${feature_file##*/}"
    printf "{}" > config.json
    oras push "${registry}/${namespace}/${feature}:${_publish_feature_feature_version}" \
      --config "config.json:application/vnd.devcontainers" \
      --annotation "com.github.package.type=devcontainer_feature" \
      --annotation "dev.containers.metadata=$(jq -c . "${feature_dir}/devcontainer-feature.json")" \
      "${feature_tgz}:application/vnd.devcontainers.layer.v1+tar"
    rm config.json

    traceLog "publish_feature:" "clean up:" "feature_file=${feature_file}"
    rm "${feature_tgz}"

    # conditionally create major, minor, and latest tags
    tag_feature "${registry}" "${namespace}" "${feature}" "${_publish_feature_feature_version}"

}

check_feature() {
    local registry="${1:-${registry:?registry parameter required for check_feature}}"
    local namespace="${2:-${namespace:?namespace parameter required for check_feature}}"
    local feature="${3:-${feature:?feature parameter required for check_feature}}"
    local feature_version="${4:-${feature_version:?feature_version parameter required for check_feature}}"
    traceLog "check_feature:" "registry='${registry}'" "namespace='${namespace}'" "feature='${feature}'" "feature_version='${feature_version}'"

    oras manifest fetch  "${registry}/${namespace}/${feature}:${feature_version}" --pretty
    oras manifest fetch "${registry}/${namespace}/${feature}:${feature_version}" | jq '.annotations["dev.containers.metadata"] | fromjson'
}

publish_all_features() {
    local repo_dir="${1:-${repo_dir:?repo_dir required parameter for publish_all_features}}"
    local registry="${2:-${registry:?registry required parameter for publish_all_features}}"
    local owner="${3:-${owner:?owner required parameter for publish_all_features}}"
    local repo="${4:-${repo:?repo required parameter for publish_all_features}}"
    traceLog "publish_all_features:" "repo_dir='${repo_dir}'" "owner='${owner}'" "repo='${repo}'"

    local namespace="${owner}/${repo}"

    # Iterate over each feature directory in src/
    first=true
    for feature_dir in "${repo_dir}"/src/*/; do
        if [ -f "${feature_dir}/devcontainer-feature.json" ]; then
            if ${first}; then
                first=false
            fi

            # strip trailing '/' and get last subdirectory
            tmp_remove_slash="${feature_dir%/}"
            feature="${tmp_remove_slash##*/}"

            debugLog "publish_all_features:" "processing feature '${feature}' from '${feature_dir}'"

            local feature_file=""
            traceLog "publish_all_features:" "generate_feature:" "'${feature_dir}'" "'${feature}'"
            generate_feature "${feature_dir}" "${feature}" "feature_file"

            local feature_version=""
            traceLog "publish_all_features:" "publish_feature:" "'${feature_file}'" "'${feature_dir}'" "'${registry}'" "'${namespace}'" "'${feature}'"
            publish_feature "${feature_file}" "${feature_dir}" "${registry}" "${namespace}" "${feature}" "feature_version"
        else
            warningLog "publish_all_features:" "skipping '${feature_dir}' because no 'devcontainer-feature.json' found."
        fi
    done
    debugLog "publish_all_features:" "done"

}

generate_collection() {
    local repo_dir="${1:-${repo_dir:?repo_dir required parameter for generate_collection}}"
    local owner="${2:-${owner:?owner required parameter for generate_collection}}"
    local repo="${3:-${repo:?repo required parameter for generate_collection}}"
    local collection_file="${4:-${collection_file:?collection_file parameter required for generate_collection}}"
    traceLog "generate_collection:" "repo_dir='${repo_dir}'" "owner='${owner}'" "repo='${repo}'" "collection_file='${collection_file}'"

    local collection_tmp
    collection_tmp="$(mktemp "${collection_file}.XXXX")"
    traceLog "generate_collection:" "collection_tmp:" "${collection_tmp}"

    # Initialize the JSON structure
    printf "{\"sourceInformation\": {\"source\": \"oci\", \"owner\": \"%s\", \"repo\": \"%s\" }, \"features\": [\n" "${owner}" "${repo}" > "${collection_tmp}"

    # Iterate over each feature directory in src/
    first=true
    for feature_dir in "${repo_dir}"/src/*/; do
        if [ -f "${feature_dir}/devcontainer-feature.json" ]; then
            debugLog "generate_collection:" "processing ${feature_dir}"
            if ${first}; then
                first=false
            else
                printf ",\n" >> "${collection_tmp}"
            fi
            # Extract metadata from the feature definition
            jq -c . "${feature_dir}/devcontainer-feature.json" >> "${collection_tmp}"
        else
            warningLog "generate_collection:" "skipping '${feature_dir}' because no 'devcontainer-feature.json' found."
        fi
    done
    printf "]}" >> "${collection_tmp}"
    traceLog "generate_collection:" "pretty printing..."
    jq . "${collection_tmp}" > "${collection_file}"
    rm "${collection_tmp}"
    debugLog "generate_collection:" "Collection file '${collection_file}' generated."
}

publish_collection() {
    local collection_file="${1:-${collection_file:?collection_file parameter required for publish_collection}}"
    local registry="${2:-${registry:?registry parameter required for publish_collection}}"
    local owner="${3:-${owner:?owner required parameter for publish_collection}}"
    local repo="${4:-${repo:?repo required parameter for publish_collection}}"
    traceLog "publish_collection:" "collection_file='${collection_file}'" "registry='${registry}'" "owner='${owner}'" "repo='${repo}'"

    oras push "${registry}/${owner}/${repo}:latest" \
      --config /dev/null:application/vnd.devcontainers \
      "./${collection_file}:application/vnd.devcontainers.collection.layer.v1+json"

    traceLog "publish_collcetion:" "clean up:" "collection_file=${collection_file}"
    rm "${collection_file}"
}

publish_all() {
    local dvc_dir="${1:-${dvc_dir:?dvc_dir parameter required for publish_all}}"
    local registry="${2:-${registry:?registry parameter required for publish_all}}"
    local owner="${3:-${owner:?owner required parameter for publish_all}}"
    local repo="${4:-${repo:?repo required parameter for publish_all}}"

    debugLog "publish_all:" "publishing all features from '${dvc_dir}' to '${registry}/${owner}/${repo}'"
    publish_all_features "${dvc_dir}" "${registry}" "${owner}" "${repo}"

    local dvc_collection="devcontainer-collection.json"
    traceLog "publish_all:" "generating collection of '${dvc_dir}'"
    generate_collection "${dvc_dir}" "${owner}" "${repo}" "${dvc_collection}"

    traceLog "publish_all:" "publishing collection of '${dvc_dir}' to '${registry}/${owner}/${repo}'"
    publish_collection "${dvc_collection}" "${registry}" "${owner}" "${repo}"
}

tag_if_greatest() {
    local feature_major="${1:?feature_major parameter required by tag_if_greatest}"
    local feature_minor="${2:?feature_minor parameter required by tag_if_greatest}"
    local feature_patch="${3:?feature_patch parameter required by tag_if_greatest}"
    local last_version="${4:?last_version parameter required by tag_if_greatest}"
    local tag="${5:?tag parameter required by tag_if_greatest}"

    local last_major=""
    local last_minor=""
    local last_patch=""
    # shellcheck disable=SC2034
    local last_pre=""
    # shellcheck disable=SC2034
    local last_build=""

    semantic_version "${last_version}" "last"

    local result=""
    semantic_version_compare "result" "${feature_major}" "${feature_minor}" "${feature_patch}" "${last_major}" "${last_minor}" "${last_patch}"
    if [ "${result}" -ge 0 ]; then
        oras tag "${registry}/${namespace}/${feature}:${feature_version}" "${tag}"
    fi
}


tag_feature_get_last() {
    local line="${1?line parameter required}"
    local last_var="${2:?last_var parameter required by get_last}"
    shift 2

    assign "${last_var}" "${line}"
    if [ $# -gt 0 ]; then
        local cmd="${1}"
        shift
        "${cmd}" "${line}" "${@}"
    fi
}


tag_feature_filter() {
    local line="${1?line parameter required for filter}"
    local prefix="${2:?prefix required for filter}"
    shift 2

    if [ $# -gt 0 ]; then
        local cmd="${1}"
        shift
        if begins_with "${line}" "${prefix}"; then
            "${cmd}" "${line}" "$@"
        fi
    fi
}


tag_feature() {
    local registry="${1:-${registry:?registry parameter required for tag_feature}}"
    local namespace="${2:-${namespace:?namespace parameter required for tag_feature}}"
    local feature="${3:-${feature:?feature parameter required for tag_feature}}"
    local feature_version="${4:-${feature:?feature_version parameter required for tag_feature}}"
    traceLog "tag_feature:" "registry='${registry}'" "namespace='${namespace}'" "feature='${feature}'" "feature_version='${feature_version}'"

    local feature_major=""
    local feature_minor=""
    local feature_patch=""
    # shellcheck disable=SC2034
    local feature_pre=""
    # shellcheck disable=SC2034
    local feature_build=""
    semantic_version "${feature_version}" "feature"

    # get all semantic version tags, filter out non-semantic version tags including latest
    tags=$(oras repo tags "${registry}/${namespace}/${feature}" | grep "[0-9].*" | sort)

    # tag with minor version if most recent patch of minor version
    for_line tag_feature_filter "${feature_major}.${feature_minor}" tag_feature_get_last "last_version" <<EOF
${tags}
EOF
    traceLog "tag_feature:" "last_version=${last_version}"
    tag_if_greatest "${feature_major}" "${feature_minor}" "${feature_patch}" "${last_version}" "${feature_major}.${feature_minor}"

    # tag with major version if most recent minor version of major_version
    for_line tag_feature_filter "${feature_major}" tag_feature_get_last "last_version" <<EOF
${tags}
EOF
    traceLog "tag_feature:" "last_version=${last_version}"
    tag_if_greatest "${feature_major}" "${feature_minor}" "${feature_patch}" "${last_version}" "${feature_major}"

    # tag with latest if most recent version
    for_line tag_feature_get_last "last_version" <<EOF
${tags}
EOF
    traceLog "tag_feature:" "last_version=${last_version}"
    tag_if_greatest "${feature_major}" "${feature_minor}" "${feature_patch}" "${last_version}" "latest"

}
