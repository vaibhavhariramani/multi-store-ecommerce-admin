#!/bin/sh
# Starts the emulators, seeds them and keeps them running until the container stops.
set -e
cd /demo
export SEED_IMAGE_BASE=http://localhost:8600/demo-images
exec firebase emulators:exec --ui --project demo-local-bazaar \
  'node seed/seed_emulator.mjs && echo "" && echo "Admin panel: http://localhost:8600/login  (owner@example.com / demo1234)" && echo "Emulator UI: http://localhost:4000" && tail -f /dev/null'
