#!/bin/sh
# Entry point for the luzcast container.
#   serve [--offline]     run the pipeline once, then serve site/ on $PORT (default)
#   forecast [--offline]  run the pipeline once and exit (batch job / scheduled task)
#   test                  run the pytest suite
#   anything else         executed as a command (e.g. `sh` for debugging)
set -e

mode="${1:-serve}"
[ "$#" -gt 0 ] && shift

case "$mode" in
  forecast)
    exec python -m luzcast "$@"
    ;;
  serve)
    # If the download fails, keep serving the last forecast instead of not starting at all.
    python -m luzcast "$@" || echo "[luzcast] pipeline failed, serving the last available forecast" >&2
    exec python -m http.server "${PORT:-8000}" --directory site
    ;;
  test)
    exec python -m pytest -q "$@"
    ;;
  *)
    exec "$mode" "$@"
    ;;
esac
