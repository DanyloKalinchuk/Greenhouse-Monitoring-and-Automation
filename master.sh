#!/bin/bash

cd -- "$(dirname -- "${BASH_SOURCE[0]}")" || exit 1

set -a
source .env
set +a

pwd="${PWD}"
pids=("${DJANGO_PID}" "${SCADA_PID}")
debug=0

declare -A pid_names=(
    [$DJANGO_PID]="Django"
    [$SCADA_PID]="SCADA"
)

process_up(){
    [[ -f "$1" ]] && kill -0 "$(cat $1)" 2>/dev/null
}

all_up(){
    local err=0, pid

    for pid in $pids; do
        if ! process_up $pid; then
            {$err=1; break;}
        fi
    done

    return $err
}

install_libs(){
    if [[ ! -d "${LIBS_PATH}"]]; then
        mkdir "${LIBS_PATH}"
    fi

    cd "${LIBS_PATH}"

    wget "http://tmrh20.github.io/RF24Installer/RPi/install.sh"
    chmod +x install.sh
    ./install.sh

    cd $pwd

    if [[ ! -d "venv" ]]; then
        python -m venv venv
    fi

    source "venv/bin/activate"
    python -m pip install Django
}

status(){
    local pid state
    for pid in "${pids[@]}"; do
        if process_up "$pid"; then state="RUNNING"; else state="DOWN"; fi
        echo "${pid_names[$pid]} process: $state"
    done
}

setup_temp(){
    if [[ ! -d ${TEMP_DIR_PATH} ]]; then
        mkdir "${TEMP_DIR_PATH}"
    fi

    if [[ ! -d ${DJANGO_TEMP_DIR} ]]; then
        mkdir "${DJANGO_TEMP_DIR}"
    fi

    if [[ ! -f ${DJANGO_PID} ]]; then
        touch "${DJANGO_PID}"
    fi

    if [[ ! -f ${DJANGO_OUTPUT} ]]; then
        touch "${DJANGO_OUTPUT}"
    fi

    if [[ ! -d ${SCADA_TEMP_DIR} ]]; then
        mkdir "${SCADA_TEMP_DIR}"
    fi

    if [[ ! -f "${SCADA_PID}" ]]; then
        touch "${SCADA_PID}"
    fi
}

clear_temp(){
    if [[ -d "${TEMP_DIR_PATH}" ]]; then
        rm -rf "${TEMP_DIR_PATH}"
    fi
}

start(){
    if all_up; then
        echo "Master is already running"
        return
    fi

    echo "Starting..."

    if [[ $# > 0 ]]; then
        while (($# > 0)); do
            case "$1" in
                --debug | -d)
                    debug=1
                    export DEBUG
                ;;

                *)
                echo "Invalid Argument: $1"
                ;;
            esac

            shift
        done
    fi

    git pull || exit 1
    cmake --build ./build/ || exit 1

    if [[ -d ${TEMP_DIR_PATH} ]]; then
        clear_temp
    fi

    setup_temp

    if [[ ! -f ${TARGET_VALUES_PATH} ]]; then
        if [[ ! -d ${CONFIG_DIR_PATH} ]]; then
            mkdir ${CONFIG_DIR_PATH}
        fi

        touch ${TARGET_VALUES_PATH}
    fi

    if [[ ! -d ${LOGS_DIR_PATH} ]]; then
        mkdir ${LOGS_DIR_PATH}
    fi

    ./build/scada_process &
    echo $! > "${SCADA_PID}"
    sleep 1

    source venv/bin/activate
    nohup python src/master/web/greenhouse_web_app/manage.py runserver --noreload 0.0.0.0:8000 >> "${DJANGO_OUTPUT}" 2>&1 &
    echo $! > "${DJANGO_PID}"
    sleep 1

    if ! all_up; then
        clear_temp
        echo "Something went wrong while starting master"
        return
    fi

    for pid in $(pids[@]); do
        echo "$pid_names[$pid] pid: $(cat "$pid")"
    done

    echo "Done"
}

stop(){
    local error=0, pid, i

    for pid in "${pids[@]}"; do
        process_up "$pid" || continue

        kill "$(cat "$pid")"

        for ((i = 0; i < 50; i++)); do
            kill -0 "$(cat "$pid")" 2>/dev/null || break
            sleep 0.1
        done

        kill -0 "$pid" 2>/dev/null && error=1
    done
    
    clear_temp
    unset DEBUG

    if $error; then
        echo "Master stoped"
        return
    fi

    echo "Something went wrong while stopping master"
    status
}

print_django_output(){
    if process_up "${DJANGO_PID}"; then
        ehco "$(cat ${DJANGO_OUTPUT})"
    else
        status
    fi
}

show_top(){
    if $# > 0; then
        while $# > 0; do
            case "$1" in
                --django | -dj)
                    if process_up ${DJANGO_PID}; then
                        top -H $(cat ${DJANGO_PID})
                    else
                        echo "Django process is DOWN"
                    fi
                    ;;
                --scada | -sc)
                    if process_up ${SCADA_PID}; then
                        top -H $(cat ${SCADA_PID})
                    else 
                        echo "SCADA process is DOWN"
                    fi
                    ;;
                *)
                    echo "Unknown argument: $1"
                    ;;
            esac

            shift
        done
    else
        top -H $(cat $pids[@])
    fi
}

help(){
    echo <<'HELP'
help
    Use to see the commands description

install
    Installs external libraries

start
    Use to start master
    Parameters:
        --debug or -d to start master in debug mode

stop
    Use to stop master

status
    Use to see statuses of master's processes

top
    Use to display memory usage via top
    Parameters:
        --django or -dj to display memory usage of django server
        --scada or -sc to display memory usage of scada process
HELP
}

if [[$# > 0]]; then
    case "$1" in
        start)
            shift
            start $($#[@])
            ;;
        stop)
            stop
            ;;
        status)
            status
            ;;
        top)
            shift
            show_top $($#[@])
            ;;
        --help)
            help
            ;;
        *)
            echo "Invalid command: "$1""
            ;;
    esac

else
    echo "No command provided. Use --help to see available commands"
fi