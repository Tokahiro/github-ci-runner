#!/bin/bash
# Sets up a runner in its volume on the first start, then runs it. The volume keeps the runner,
# its registration, the work folder (checkouts, build output) and, with RUNNER_RUSTUP, rustup's
# toolchains.
set -euo pipefail
cd "$HOME"

[ -x runner/config.sh ] || cp -a /opt/actions-runner runner
if [ "${RUNNER_RUSTUP:-}" = true ] && [ ! -x .cargo/bin/rustup ]; then
  curl -fsSL https://sh.rustup.rs | sh -s -- -y -q --default-toolchain none --no-modify-path
fi

cd runner
if [ ! -f .runner ]; then
  if [ -z "${RUNNER_TOKEN:-}" ]; then
    echo 'Not registered: set RUNNER_TOKEN in the env file to a new registration token.' >&2
    exit 1
  fi
  # The token through the environment, not the command line.
  ACTIONS_RUNNER_INPUT_TOKEN=$RUNNER_TOKEN ./config.sh --unattended --replace \
    --url "https://github.com/$RUNNER_REPO" --name "$RUNNER_NAME" --labels "$RUNNER_LABEL" \
    --work _w
fi
unset RUNNER_TOKEN

# run.sh restarts the runner after an update. RUNNER_MANUALLY_TRAP_SIG makes it pass on the stop
# signal of `docker compose stop`.
export RUNNER_MANUALLY_TRAP_SIG=1
exec ./run.sh
