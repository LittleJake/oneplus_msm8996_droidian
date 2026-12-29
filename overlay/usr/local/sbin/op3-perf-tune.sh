#!/bin/sh
write_if() {
    [ -w "$1" ] && printf '%s\n' "$2" > "$1" 2>/dev/null || true
}

# GPU (Adreno 530 / kgsl-3d0): switch from stuck msm-adreno-tz to simple_ondemand
write_if /sys/class/kgsl/kgsl-3d0/devfreq/governor simple_ondemand
write_if /sys/class/kgsl/kgsl-3d0/default_pwrlevel 4
write_if /sys/class/kgsl/kgsl-3d0/devfreq/polling_interval 10

# CPU little cluster (cpu0/1) interactive tunables
write_if /sys/devices/system/cpu/cpu0/cpufreq/interactive/hispeed_freq 1190400
write_if /sys/devices/system/cpu/cpu0/cpufreq/interactive/go_hispeed_load 75
write_if /sys/devices/system/cpu/cpu0/cpufreq/interactive/target_loads "75 1190400:80 1478400:85"
write_if /sys/devices/system/cpu/cpu0/cpufreq/interactive/above_hispeed_delay 19000

# CPU big cluster (cpu2/3) interactive tunables
write_if /sys/devices/system/cpu/cpu2/cpufreq/interactive/hispeed_freq 1478400
write_if /sys/devices/system/cpu/cpu2/cpufreq/interactive/go_hispeed_load 75
write_if /sys/devices/system/cpu/cpu2/cpufreq/interactive/target_loads "75 1478400:80 1824000:85 2150400:95"
write_if /sys/devices/system/cpu/cpu2/cpufreq/interactive/above_hispeed_delay "19000 1708800:39000"

# Touch input boost
write_if /sys/module/cpu_boost/parameters/input_boost_freq "0:1324800 1:0 2:1478400 3:0"
write_if /sys/module/cpu_boost/parameters/input_boost_ms 120

exit 0
