#!/bin/sh
# shellcheck disable=SC3043

is_valid_semantic_version() {
    local sem_version="${1:?sem_version parameter required by is_valid_semantic_version}"

    printf "%s" "${sem_version}" | grep -qE '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-((0|[1-9][0-9]*|[0-9]*[a-zA-Z-][0-9a-zA-Z-]*)(\.(0|[1-9][0-9]*|[0-9]*[a-zA-Z-][0-9a-zA-Z-]*))*))?(\+([0-9a-zA-Z-]+(\.[0-9a-zA-Z-]+)*))?$'
}

is_valid_prerelease_version() {
    local prerelease="${1:?prerelease parameter required by is_valid_prerelease}"

    printf "%s" "${prerelease}" | grep -qE '^((0|[1-9][0-9]*|[0-9]*[a-zA-Z-][0-9a-zA-Z-]*)(\.(0|[1-9][0-9]*|[0-9]*[a-zA-Z-][0-9a-zA-Z-]*))*)$'
}

semantic_version() {
    local sem_version="${1:?sem_version parameter required by semantic_version}"
    local version_var="${2:?version_var parameter required by semantic_version}"

    local major_version_var="${version_var}_major"
    local minor_version_var="${version_var}_minor"
    local patch_version_var="${version_var}_patch"
    local pre_version_var="${version_var}_pre"
    local build_version_var="${version_var}_build"

    local major_version="${sem_version%%.*}"
    assign "${major_version_var}" "${major_version}"

    local minor_version_segment="${sem_version#*.}"
    if [ "${minor_version_segment}" = "${sem_version}" ]; then
        assign "${minor_version_var}" ""
        assign "${patch_version_var}" ""
        return 0
    fi

    local minor_version="${minor_version_segment%%.*}"
    assign "${minor_version_var}" "${minor_version}"

    local patch_version_segment="${minor_version_segment#*.}"
    if [ "${patch_version_segment}" = "${minor_version_segment}" ]; then
        assign "${patch_version_var}" ""
        return 0
    fi
    local patch_version="${patch_version_segment%%-*}"
    patch_version="${patch_version%%+*}"
    assign "${patch_version_var}" "${patch_version}"

    local pre_version_segment="${patch_version_segment#*-}"
    local pre_version
    if [ "${pre_version_segment}" = "${patch_version_segment}" ]; then
        pre_version=""
    else
        pre_version="${pre_version_segment%%+*}"
    fi
    assign "${pre_version_var}" "${pre_version}"

    local build_version_segment="${pre_version_segment#*+}"
    local build_version
    if [ "${build_version_segment}" = "${pre_version_segment}" ]; then
        build_version=""
    else
        build_version="${build_version_segment}"
    fi
    assign "${build_version_var}" "${build_version}"

    return 0
}


# Returns: 0 (equal), 1 (v1 > v2), -1 (v2 > v1)
semantic_version_compare() {
    local result_var="${1:?parameter result_var required by semantic_version_compare}"
    local v1_major="${2:?parameter v1_major required by semantic_version_compare}"
    local v1_minor="${3:?parameter v1_minor required by semantic_version_compare}"
    local v1_patch="${4:?parameter v1_patch required by semantic_version_compare}"
    local v2_major="${5:?parameter v2_major required by semantic_version_compare}"
    local v2_minor="${6:?parameter v2_minor required by semantic_version_compare}"
    local v2_patch="${7:?parameter v2_patch required by semantic_version_compare}"

    # Compare Major
    if [ "$v1_major" -gt "$v2_major" ]; then assign "${result_var}" 1; return 0; fi
    if [ "$v2_major" -gt "$v1_major" ]; then assign "${result_var}" -1; return 0; fi

    # Compare Minor
    if [ "$v1_minor" -gt "$v2_minor" ]; then assign "${result_var}" 1; return 0; fi
    if [ "$v2_minor" -gt "$v1_minor" ]; then assign "${result_var}" -1; return 0; fi

    # Compare Patch
    if [ "$v1_patch" -gt "$v2_patch" ]; then assign "${result_var}" 1; return 0; fi
    if [ "$v2_patch" -gt "$v1_patch" ]; then assign "${result_var}" -1; return 0; fi

    assign "${result_var}" 0
    return 0
}
