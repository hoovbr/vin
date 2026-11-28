#!/bin/bash
# Starts a local Redis server for the specs that exercise real connections.
# GitHub service containers only run on Linux runners, so both OSes install it.
set -euo pipefail

case "$(uname -s)" in
  Linux)
    sudo apt-get update
    sudo apt-get install -y redis-server
    sudo systemctl start redis-server
    ;;
  Darwin)
    brew install redis
    brew services start redis
    ;;
esac

for _ in $(seq 1 30); do
  if redis-cli ping > /dev/null 2>&1; then
    exit 0
  fi
  sleep 1
done

echo "Redis did not start in time" >&2
exit 1
