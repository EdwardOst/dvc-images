#!/bin/sh
# shellcheck disable=SC3043


errorLog() {
    printf "ERROR:" 1>&2
    printf " %s" "${*}" 1>&2
    printf "\n" 1>&2
}


warningLog() {
    if [ -n "${WARNING_LOG:-}" ] && [ ! "${WARNING_LOG}" = "false" ]; then
        printf "WARNING:" 1>&2
        printf " %s" "${*}" 1>&2
        printf "\n" 1>&2
    fi
}


infoLog() {
    if [ -n "${INFO_LOG:-}" ] && [ ! "${INFO_LOG}" = "false" ]; then
        printf "INFO:" 1>&2
        printf " %s" "${*}" 1>&2
        printf "\n" 1>&2
    fi
}


debugLog() {
    if [ -n "${DEBUG_LOG:-}" ] && [ ! "${DEBUG_LOG}" = "false" ]; then
        printf "DEBUG:" 1>&2
        printf " %s" "${*}" 1>&2
        printf "\n" 1>&2
    fi
}


traceLog() {
    if [ -n "${TRACE_LOG:-}" ] && [ ! "${TRACE_LOG}" = "false" ]; then
        printf "TRACE:" 1>&2
        printf " %s" "${*}" 1>&2
        printf "\n" 1>&2
    fi
}


die() {
    printf "FATAL: die:" 1>&2
    printf "  %s" "${*}" 1>&2
    printf "\n" 1>&2
    exit 111
}

try() {
    while [ -z "${1}" ]; do
        shift
    done
    [ "${#}" -lt 1 ] && die "empty try statement"

    ! "$@" && printf "FATAL: try: %s\n" "${*}" 1>&2 && exit 111

    return 0
}


# returns false if the variable indirectly named as the parameter is undeclared or undefined
# else returns true if the variable has been defined, including if it has been defined to be the empty string
defined() {
    local var="${1:?parameter 'var' is required by function 'load'}"
    eval '[ "${'"$1"'+default}" ]'
}


undefined() {
    local var="${1:?parameter 'var' is required by function 'undefined'}"
    if ! defined "${var}"; then
        return 0
    else
        return 1
    fi
}


# Variable names must begin with a letter or underscore.  Only allow letters, numbers, and underscores to prevent injection.
is_valid_var_name() {
    local name="${1:? name parameter required}"

    case "$name" in
        # reject if empty
        "") return 1 ;;

        # reject if it starts with a digit
        [0-9]*)
            echo "Error: Invalid variable name '%s' cannot start with a digit." "${name}" >&2
            return 1 ;;

        # reject if non-alpha-numeric character
        *[!a-zA-Z0-9_]*)
            printf "Error: Invalid variable name '%s'" "${name}." >&2
            return 1 ;;
    esac
    return 0
}


# define variable from stdin using file or here document in a posix compliant manner
define() { eval "$1=\$(cat)"; }


# assign value of second parameter to the variable referenced by first parameter
assign() {
    local target_ptr="${1:? target_ptr parameter required}"
    local value="${2? value parameter required}"
    traceLog "assign:" "target_ptr='${target_ptr}'" "value='${value}'"

    if ! is_valid_var_name "${target_ptr}"; then
        return 1
    fi
    # assign value using delayed expansion, the \$ prevents expansion before eval runs.
    # eval eventually executes: target=$value
    eval "${target_ptr}=\${value}"
}


deref() {
    local source_ptr="${1:? source_ptr parameter required}"
    local target_ptr="${2:? target_ptr parameter required}"
    traceLog "deref:" "source_ptr='${source_ptr}'" "target_ptr='${target_ptr}'"

    eval "${target_ptr}=\${$source_ptr}"
}

# iterate over stdin by applying a function to each line
# performs function chaining with variable arguments which are passed to the operator(s) with the currently processed line always being the first argument for all operators
# usage:" "forline <operator> <args...>" && exit 1
for_line() {
    local operator="${1:? operator parameter required}"
    shift

    local line
    while IFS='' read -r line || [ -n "${line}" ]; do
        "${operator}" "${line}" "${@}"
    done
}

is_root() {
    [ "$(id -u)" -eq 0 ]
}

# perform some command using sudo if not logged in as root
do_sudo() {
    if is_root; then
        "$@"
    else
        sudo "$@"
    fi
}
