BOLD="$(tput bold)"
GREY="$(tput setaf 0)"
RED="$(tput setaf 1)"
GREEN="$(tput setaf 2)"
YELLOW="$(tput setaf 3)"
BLUE="$(tput setaf 4)"
NO_COLOR="$(tput sgr0)"

info() {
    printf '%b\n' "${BOLD}${GREY}>${NO_COLOR} $*"
}

warn() {
    printf '%b\n' "${YELLOW}! $*${NO_COLOR}"
}

error() {
    printf '%b\n' "${RED}x $*${NO_COLOR}" >&2
}

success() {
    printf '%b\n' "${GREEN}✓${NO_COLOR} $*"
}

trim() {
    local str="$1"
    local max_length="$2"

    # Remove whitespace
    str=$(echo "${str}" | tr '\n' ' ' | sed 's/  */ /g')

    if [ ${#str} -gt ${max_length} ]; then
        printf "%.*s..." $(( max_length - 3 )) "${str}"
    else
        printf "%s" "${str}"
    fi
}

run() {
    local log_size=10
    local cmd_array=()

    if [ "$#" -eq 1 ]; then
        read -r -a cmd_array <<< "$1"
    else
        cmd_array=("$@")
    fi
    local cmd_str="${cmd_array[*]}"

    tput sc; tput civis
    trap 'tput cnorm' EXIT

    local logs=()
    local start_time=$(date +%s.%N)

    update_display() {
        local show_logs=${1:-true}
        local symbol=${2:-"→"}
        local color_symbol=${3:-${BLUE}}
        local color_text=${4:-${BLUE}}

        local frame
        local width=$(tput cols)
        local separator=$(eval "printf '─%.0s' {1..${width}}")

        local current_time=$(date +%s.%N)
        local elapsed=$(echo "${current_time} - ${start_time}" | bc)
        local timer_text=$(printf "${GREY}(%06.2fs)${NO_COLOR}" "${elapsed}")

        local cmd_trimmed=$(trim "${cmd_str}" $(( width - 12 )))
        local cmd_text=$(printf "${BOLD}${color_symbol}${symbol}${NO_COLOR} ${color_text}%s${NO_COLOR}" "$cmd_trimmed")

        local pad=$(printf '%*s' "$(( width - 11 - ${#cmd_trimmed} ))" '')

        frame=$(printf "%s%s%s" "${cmd_text}" "${pad}" "${timer_text}")"\n"

        if [ "${show_logs}" = true ]; then
            if [ ${#logs[@]} -gt 0 ]; then
                frame+=$(printf "${BOLD}${GREY}%s${NO_COLOR}" "${separator}")"\n"
            fi

            for log in "${logs[@]}"; do
                frame+=$(printf "${BOLD}${GREY}>${NO_COLOR} %s" "${log}")"\n"
            done

            if [ ${#logs[@]} -gt 0 ]; then
                frame+=$(printf "${BOLD}${GREY}%s${NO_COLOR}" "${separator}")"\n"
            fi
        fi

        tput rc; tput ed
        printf "%b" "${frame}"
    }

    coproc process { "${cmd_array[@]}" 2>&1; }
    local pid=$!
    local fd="${process[0]}"

    append_logs() {
        logs+=("$1")
        if [ "${#logs[@]}" -gt ${log_size} ]; then
            logs=("${logs[@]:1}")
        fi
    }

    while kill -0 "$pid" 2>/dev/null; do
        if read -r -t 0.005 -u "$fd" line 2>/dev/null; then
            append_logs "${line}"
        fi
        update_display
    done

    # Read any remaining output after the process exits
    while read -r -u "$fd" line 2>/dev/null; do
        append_logs "${line}"
        update_display
    done

    wait "${pid}"
    local exit_status=$?

    if [ $exit_status -eq 0 ]; then
        update_display false "✓" "${GREEN}" ${NO_COLOR}
    else
        update_display true "x" "${RED}" "${RED}"
    fi

    tput cnorm
    return $exit_status
}
