# github-ci-runner

Self-hosted GitHub Actions runners in Docker Compose, four per repository.
Each runner is a container of its own Debian image, as the user `runner` with no sudo,
no capabilities and no Docker socket.
A volume per runner keeps the runner, its registration, the work folder and the toolchains,
so builds stay warm across jobs and restarts.
The runners get a low CPU weight and a memory limit, so the server's other services come first.

## Add a repository

Only for private repositories, or ones that run no workflows from forks:
a pull request from a fork would run its code on this server.

1. Copy its env file from `projects/` to the top folder, such as `kidou-dev.env`.
   For a new repository, start from one there and set its packages.
2. In the copy, set `RUNNER_TOKEN` to a registration token:
   the repository's Settings, Actions, Runners, New self-hosted runner.
   The token lasts an hour; a runner uses each token once, so it may stay in the file.
   `RUNNER_MEMORY` is 8g per runner when empty: the four together at most 3/4 of the memory.
3. Start the runners:

   ```sh
   docker compose --env-file kidou-dev.env up -d --build
   ```

4. Check that they are online in Settings, Actions, Runners,
   then point the workflows at the label, as the repository's own docs say.

`*.env` files in the top folder stay out of git.

## Look after them

- Logs: `docker compose --env-file kidou-dev.env logs -f`.
- The runners update themselves inside their volumes.
- Monthly, for Debian's security updates:
  `git pull && docker compose --env-file kidou-dev.env build --pull && docker compose --env-file kidou-dev.env up -d`.
- A new package: add it to `RUNNER_PACKAGES` in the env file, then the command above.
- Remove a repository's runners and their volumes:
  `docker compose --env-file kidou-dev.env down -v`,
  then delete the runners in its Settings, Actions, Runners.
- Register the runners again (such as after GitHub deleted them for being offline 14 days):
  a new token in the env file, then `up -d`. The volumes stay.
- Fewer runners, such as on a small server: `up -d runner-1 runner-2 runner-3`.
  A build killed for memory shows as a job that stops with exit code 137:
  raise `RUNNER_MEMORY`, or lower `RUNNER_JOBS`.
- Disk: each runner keeps its build output and toolchains; `docker system df -v` shows the
  volumes. `down -v`, then `up -d` with a new token, starts them empty.
