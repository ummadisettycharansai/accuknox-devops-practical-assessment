# Bash automation

Run on Linux with Bash 4+, GNU coreutils, procps, awk and curl. On Ubuntu use
`sudo apt-get install bash coreutils procps mawk curl`.

* [System monitor](system-health-monitor/) samples the local host.
* [Application checker](application-health-checker/) tests a single HTTP endpoint.

Both append to a file in the current directory and print to the terminal. Set
LOG_FILE to a writable absolute path for scheduled jobs. Exit 0 means healthy,
1 means warning or downtime and 2 indicates a configuration or execution error.
Use cron for repeated checks and logrotate for retention.
