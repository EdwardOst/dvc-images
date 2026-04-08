#!/bin/sh
# shellcheck disable=SC3043

is_root() {
    [ "$(id -u)" -eq 0 ]
}

do_sudo() {
    if is_root; then
        "$@"
    else
        sudo "$@"
    fi
}

user_exists() {
    local name="${1:?ERROR: user_exists: 'name' parameter required}"

    if is_number "${name}"; then
        if grep -q "^[^:]*:[^:]*:${name}:" /etc/passwd >/dev/null 2>&1; then
            return 0
        else
            return 1
        fi
    else
        if id "${name}" >/dev/null 2>&1; then
            return 0
        else
            return 1
        fi
    fi
}

user_id() {
    local user="${1:?ERROR: user_id: 'user' parameter required}"

    if uid=$(id -u "$user" 2>/dev/null); then
        printf "%s" "${uid}"
    else
        printf "%s" "-1"
    fi
}

create_user() {
    local name="${1:?ERROR: create_user: 'name' parameter required}"
    local grp="${2:?ERROR: create_user: 'grp' parameter required}"
    local uid="${3:-automatic}"

    if user_exists "${name}"; then
        errorLog "create_user:" "user '${name}' already exists"
        return 1
    fi

    if is_number "${uid}" && user_exists "${uid}"; then
        errorLog "create_user:" "user with uid '${uid}' already exists"
        return 1
    fi

    if ! group_exists "${grp}"; then
        errorLog "create_user: group '${grp}' does not exist"
        return 1
    fi

    if command -v useradd >/dev/null 2>&1; then
        if [ "${uid}" = "automatic" ]; then
            do_sudo useradd -m -g "${grp}" "${name}"
        else
            do_sudo useradd -u "${uid}" -m -g "${grp}" "${name}"
        fi
    else
        errorLog "create_user:" "no user creation utility found"
        return 1
    fi
}

external_groups() {
    # Extracts the 'group:' line and checks for non-standard sources
    grep '^group:' /etc/nsswitch.conf | awk -F: '{print $2}' 2>/dev/null | grep -qvE '^[[:space:]]*(files|compat|systemd)[[:space:]]*$'
}

group_exists() {
    local grp="${1:?ERROR: group_exists: 'grp' parameter required}"

    if is_number "${grp}"; then
        if grep -q "^[^:]*:[^:]*:${grp}:" /etc/group >/dev/null 2>&1; then
            return 0
        else
            return 1
        fi
    else
        if external_groups; then
            getent group "$grp" >/dev/null 2>&1 || grep "^$grp:" /etc/group >/dev/null 2>&1
        else
            grep "^$grp:" /etc/group >/dev/null 2>&1
        fi
    fi
}

create_group() {
    local grp="${1:?ERROR: create_group: 'grp' parameter required}"
    local gid="${2:-automatic}"

    if [ "${gid}" = "automatic" ]; then
        do_sudo groupadd "${grp}"
    else
        do_sudo groupadd -g "${gid}" "${grp}"
    fi
}

user_primary_group() {
    local name="${1:?ERROR: user_primary_group: 'name' parameter required}"

    printf "%s" "$(id -g "${name}")"
}

group_id() {
    local grp="${1:?ERROR: group_id: 'grp' parameter required}"

    printf "%s" "$(grep "^${grp}:" /etc/group | cut -d: -f3)"
}

add_to_sudo() {
    local name="${1:?ERROR: add_to_sudo: 'name' parameter required}"
    local target_users="${2:-}"

    debugLog target_users "add_to_sudo:" "target_users:" "${target_users}"
    if is_whitespace "${target_users}"; then
        local targets="ALL:ALL"
    else
        local targets="${target_users}"
    fi

    # Check for 'sudo' group (Debian/Ubuntu) or 'wheel' (Alpine/RH/BSD)
    for grp in sudo wheel; do
        if group_exists "${grp}"; then
            if command -v addgroup && do_sudo addgroup "$name" "$grp" 2>/dev/null; then
               traceLog "add_to_sudo:" "addgroup with user '${name}' and group '${grp}'"
               printf "%s   ALL=(%s) NOPASSWD: ALL\n" "${name}" "${targets}" > "/etc/sudoers.d/${name}"
               do_sudo chmod 0440 "/etc/sudoers.d/${name}"
               return 0
            fi
            if command -v usermod && do_sudo usermod -aG "$grp" "$name" 2>/dev/null; then
               traceLog "add_to_sudo:" "usermod with user '${name}' and group '${grp}'"
               printf "%s   ALL=(%s) NOPASSWD: ALL\n" "${name}" "${targets}" > "/etc/sudoers.d/${name}"
               do_sudo chmod 0440 "/etc/sudoers.d/${name}"
               return 0
            fi
            return 1
        fi
    done
    return 1
}

set_password() {
    local user="${1:?ERROR: set_password: 'user' parameter required}"
    local password="${2:?ERROR: set_password: 'password' parameter required}"

    printf "%s:%s" "${user}" "${password}" | do_sudo chpasswd
}
