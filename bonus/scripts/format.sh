BOLD="$(tput bold)"
GREY="$(tput setaf 0)"
RED="$(tput setaf 1)"
GREEN="$(tput setaf 2)"
YELLOW="$(tput setaf 3)"
BLUE="$(tput setaf 4)"
MAGENTA="$(tput setaf 5)"
CYAN="$(tput setaf 6)"
WHITE="$(tput setaf 7)"
NO_COLOR="$(tput sgr0)"

info() {
    printf '%b\n' "${BOLD}${GREY}$(echo -e '\u00BB')${NO_COLOR} $*"
}

warn() {
    printf '%b\n' "${BOLD}${YELLOW}$(echo -e '\u26A0')${NO_COLOR} ${YELLOW}$*"
}

important() {
    printf '%b\n' "${BOLD}${MAGENTA}$(echo -e '\u2139')${NO_COLOR} ${MAGENTA}$*"
}

error() {
    printf '%b\n' "${BOLD}${RED}$(echo -e '\u0078')${NO_COLOR} ${RED}$*" >&2
}

success() {
    printf '%b\n' "${BOLD}${GREEN}$(echo -e '\u2713')${NO_COLOR} $*"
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

    tput civis; tput rmam
    trap 'tput cnorm' EXIT
    trap 'tput smam' EXIT

    local logs=()
    local start_time=$(date +%s.%N)
    local frame_height=0
    local frame_updated_at=$(date +%s.%N)

    update_display() {
        local show_logs=${1:-true}
        local color_symbol=${2:-${CYAN}}
        local color_text=${3:-${CYAN}}
        local symbol_title=${4:-"$(echo -e '\u2192')"}
        local symbol_log=${4:-"$(echo -e '\u00BB')"}

        local frame
        local width=$(tput cols)
        local separator=$(eval "printf '─%.0s' {1..${width}}")

        local current_time=$(date +%s.%N)
        local elapsed=$(echo "${current_time} - ${start_time}" | bc)
        local timer_format=$(printf "(%02.1fs)" "${elapsed}")
        local timer_text=$(printf "${GREY}%s${NO_COLOR}" "${timer_format}")

        local cmd_trimmed=$(trim "${cmd_str}" $(( width - ${#timer_format} - 3 )))
        local cmd_text=$(printf "${BOLD}${color_symbol}${symbol_title}${NO_COLOR} ${color_text}%s${NO_COLOR}" "$cmd_trimmed")

        local pad=$(printf '%*s' "$(( width - ${#cmd_trimmed} - ${#timer_format} - 2 ))" '')

        frame=$(printf "%s%s%s" "${cmd_text}" "${pad}" "${timer_text}")"\n"

        if [ "${show_logs}" = true ]; then
            if [ ${#logs[@]} -gt 0 ]; then
                frame+=$(printf "${BOLD}${GREY}%s${NO_COLOR}" "${separator}")"\n"
            fi

            for log in "${logs[@]}"; do
                local log_trimmed=$(trim "${log}" $(( width - 2 )))
                frame+=$(printf "${BOLD}${GREY}${symbol_log}${NO_COLOR} %s" "${log_trimmed}")"\n"
            done

            if [ ${#logs[@]} -gt 0 ]; then
                frame+=$(printf "${BOLD}${GREY}%s${NO_COLOR}" "${separator}")"\n"
            fi
        fi

        if (( frame_height > 0 )); then
            tput cuu ${frame_height}; tput ed
        fi

        printf "%b" "${frame}"
        frame_height=$(printf "%b" "$frame" | wc -l)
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
        if read -r -t 0.01 -u "$fd" line 2>/dev/null; then
            append_logs "${line}"
        fi

        local now=$(date +%s.%N)
        local elapsed=$(echo "${now} - ${frame_updated_at}" | bc)

        if (( $(echo "${elapsed} >= 0.05" | bc -l) )); then
            update_display
            frame_updated_at=${now}
        fi
    done

    # Read any remaining output after the process exits
    while read -r -u "$fd" line 2>/dev/null; do
        append_logs "${line}"
        update_display
    done

    wait "${pid}"
    local exit_status=$?

    if [ $exit_status -eq 0 ]; then
        update_display false "${GREEN}" ${NO_COLOR} $(echo -e '\u2713')
    else
        update_display true "${RED}" "${RED}" $(echo -e '\u0078')
    fi

    tput cnorm; tput smam
    return $exit_status
}
