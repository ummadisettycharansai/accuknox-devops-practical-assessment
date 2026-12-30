# HTTP application health

Run from this directory on Linux with Bash, coreutils and curl.

```bash
./app_checker.sh https://example.com
TIMEOUT=3 LOG_FILE=/tmp/wise.log ./app_checker.sh http://localhost:4499
./app_checker.sh http://127.0.0.1:1
```

A completed GET with HTTP 2xx is UP (exit 0). Redirects are reported directly.
Other responses and transport failures are DOWN (exit 1). Invalid configuration,
missing dependencies and log failures return 2. TIMEOUT is a positive whole
number of seconds for the entire request, default 10. TLS verification stays on.

app_checker.log records local time, status, HTTP code and curl exit code.
000 means no HTTP response. Common curl failures include 6 for DNS, 7 for
connection failure and 28 for timeout. Avoid URLs containing secrets.
