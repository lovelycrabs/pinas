#!/bin/bash
set -e

if [ "$(id -u)" -ne 0 ]; then
    echo 'install fail!'
    echo "This script must be run as root." >&2
    exit 1
fi

cur_dir=$(cd "$(dirname "$0")" && pwd)
repo_root=$(cd "${cur_dir}/.." && pwd)
dts_dir="${repo_root}/overlays/rock4d"
overlays_dir="/boot/dtbo"
#i2c_dt_name="rk3576-i2c8-m1"
#spi_dt_name="rk3576-spi1-m0-cs0-spidev"

echo 'checking INA226 kernel driver....'
bash "${cur_dir}/install-driver.sh"
#echo ${cur_dir}
echo 'checking INA226 kernel driver end'

echo 'install dtbo'

shopt -s nullglob
env_files=(/boot/*Env.txt)
shopt -u nullglob
if [ "${#env_files[@]}" -gt 0 ] && [ -f /boot/boot.scr ]; then
    overlays_dir="/boot/overlay-user"
    mkdir -p "${overlays_dir}"
    dtc -@ -I dts -O dtb -o "${dts_dir}/pinas-sensors.dtbo" "${dts_dir}/pinas-sensors.dts"
    cp -f "${dts_dir}/pinas-sensors.dtbo" "${overlays_dir}/"
    for env_file in "${env_files[@]}"; do
        [ -f "${env_file}" ] || continue
        # Merge existing overlays and keep repeated installs idempotent.
        user_overlays=$(awk '
            /^user_overlays=/ {
                sub(/^user_overlays=/, "")
                sub(/\r$/, "")
                for (i = 1; i <= NF; i++) {
                    if (!seen[$i]++) overlays = overlays (overlays ? " " : "") $i
                }
            }
            END {
                if (!seen["pinas-sensors"]) overlays = overlays (overlays ? " " : "") "pinas-sensors"
                print overlays
            }
        ' "${env_file}")
        sed -i '/^user_overlays=/d' "${env_file}"
        printf '\nuser_overlays=%s\n' "${user_overlays}" >> "${env_file}"
    done
    bash "${cur_dir}/spi-rules.sh"
elif [ -d "${overlays_dir}" ]; then
#    if [ -f "${overlays_dir}/${spi_dt_name}.dtbo.disabled" ]; then
#        mv "${overlays_dir}/${spi_dt_name}.dtbo.disabled" "${overlays_dir}/${spi_dt_name}.dtbo"
#    fi
#    if [ -f "${overlays_dir}/${i2c_dt_name}.dtbo.disabled" ]; then
#        mv "${overlays_dir}/${i2c_dt_name}.dtbo.disabled" "${overlays_dir}/${i2c_dt_name}.dtbo"
#    fi

    dtc -@ -I dts -O dtb -o "${dts_dir}/pinas-sensors.dtbo" "${dts_dir}/pinas-sensors.dts"
    cp -f "${dts_dir}/pinas-sensors.dtbo" "${overlays_dir}/"
else
    echo 'board not support pinas sensors, please check your board type!' >&2
    exit 1
fi

echo 'install dtbo end'
