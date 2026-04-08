#!/bin/sh
# shellcheck disable=SC3043

is_number() {
    local str="${1:?ERROR: is_number: 'str' paremeter required}"
    [ "${#}" -ne 1 ] && printf "ERROR: is_number: requires one argument, invalid number of arguments '%s'\n" "${#}" 1>&2 && return 1

    case "$str" in
        ''|*[!0-9]*) return 1 ;;
        *)           return 0 ;;
    esac
}

is_whitespace() {
    local str="${1?ERROR: is_whitespace: 'str' paremeter required}"

    case "$str" in
        *[![:space:]]*)
            return 1
            ;;
        *)
            return 0
            ;;
    esac
}

trim() {
    local var_name="${1:?ERROR: trim: 'var_name' parameter required}"
    [ "${#}" -ne 1 ] && printf "ERROR: trim: requires one argument, invalid number of arguments '%s'\n" "${#}" 1>&2 && return 1

    local var_value
    eval "var_value=\"\$${var_name}\""

    # remove leading whitespace characters
    var_value="${var_value#"${var_value%%[![:space:]]*}"}"
    # remove trailing whitespace characters
    var_value="${var_value%"${var_value##*[![:space:]]}"}"

    assign "${var_name}" "${var_value}"
}


lowercase() {
    local var_name="${1:?ERROR: lowercase: 'var_name' parameter required}"
    [ "${#}" -ne 1 ] && printf "ERROR: lowercase: requires one argument, invalid number of arguments '%s'\n" "${#}" 1>&2 && return 1

    local var_value
    eval "var_value=\"\$${var_name}\""

    local lower_cased
    printf '%s\n' "$var_value" | tr '[:upper:]' '[:lower:]' | define lower_cased

    assign "${var_name}" "${lower_cased}"
}


contains() {
    local astring="${1:?ERROR: contains: 'astring' parameter required}"
    local substring="${2:?ERROR: containers: 'substring' parameter required}"
    [ "${#}" -ne 2 ] && printf "ERROR: contains: requires two arguments, invalid number of arguments '%s'\n" "${#}" 1>&2 && return 1

    local result="${astring##"*${substring}*"}"
    [ -n "${astring}" ] || [ -z "${substring}" ] && [ -z "${result}" ] && return 0 || return 1
}


begins_with() {
    local base_string="${1:?ERROR: begins_with: 'base_string' parameter required}"
    local prefix="${2:?ERROR: begins_with: 'prefix' parameter required}"
    [ "${#}" -ne 2 ] && printf "ERROR: begins_with: requires two arguments, invalid number of arguments '%s'\n" "${#}" 1>&2 && return 1

    if [ "${base_string#"${prefix}"}" != "${base_string}" ]; then
        return 0
    else
        return 1
    fi
}

