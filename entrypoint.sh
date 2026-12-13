#!/bin/bash
# Sets up a runner in its volume on the first start, then runs it. The volume keeps the runner,
# its registration, the work folder (checkouts, build output) and, with RUNNER_RUSTUP, rustup's
# toolchains.
set -euo pipefail
cd "$HOME"

if [ ! -d runner ]; then
  rm -rf runner.new
  cp -a /opt/actions-runner runner.new
  mv runner.new runner
fi
if [ "${RUNNER_RUSTUP:-}" = true ] && [ ! -x .cargo/bin/rustup ]; then
  curl -fsSL https://sh.rustup.rs | sh -s -- -y -q --default-toolchain none --no-modify-path
fi

cd runner
# A token this runner has not used yet registers it anew, such as after GitHub deleted it for
# being offline 14 days. The used token stays only as a hash.
used=$(printf %s "${RUNNER_TOKEN:-}" | sha256sum | cut -d' ' -f1)
if [ -n "${RUNNER_TOKEN:-}" ] && [ "$used" != "$(cat .token-used 2>/dev/null)" ]; then
  rm -f .runner .credentials .credentials_rsaparams
  # The token through the environment, not the command line.
  ACTIONS_RUNNER_INPUT_TOKEN=$RUNNER_TOKEN ./config.sh --unattended --replace \
    --url "https://github.com/$RUNNER_REPO" --name "$RUNNER_NAME" --labels "$RUNNER_LABEL" \
    --work _w
  echo "$used" > .token-used
elif [ ! -f .runner ]; then
  echo 'Not registered: set RUNNER_TOKEN in the env file to a new registration token.' >&2
  exit 1
fi
unset RUNNER_TOKEN
if [ -n "${RUNNER_JOBS:-}" ]; then export CARGO_BUILD_JOBS=$RUNNER_JOBS; fi

# run.sh restarts the runner after an update. RUNNER_MANUALLY_TRAP_SIG makes it pass on the stop
# signal of `docker compose stop`.
export RUNNER_MANUALLY_TRAP_SIG=1
exec ./run.sh
