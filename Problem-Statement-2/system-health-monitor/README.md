# Linux system health

Run from this directory with Bash, awk, procps and coreutils installed.

```bash
./health_monitor.sh
CPU_LIMIT=70 RAM_LIMIT=85 DISK_LIMIT=90 DISK_PATH=/home PROCESS_LIMIT=400 ./health_monitor.sh
PROCESS_LIMIT=0 LOG_FILE=/tmp/monitor-demo.log ./health_monitor.sh
```

CPU is the busy fraction across all cores over one second, excluding idle and
I/O wait. Memory uses MemAvailable. Disk uses df for DISK_PATH (default /).
Processes counts all visible PIDs, including sleeping processes. Defaults are
80 percent for each resource and 500 processes. A value strictly above its
limit prints WARNING. The last command forces a warning.

Timestamped samples append to health_monitor.log. Exit codes are 0 for normal,
1 for any warning and 2 for invalid settings, missing utilities or collection errors.
