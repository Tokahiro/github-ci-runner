# One GitHub Actions runner. compose.yml starts three per project, from one image per project.
FROM debian:13-slim

# What most jobs need, plus the project's own packages (RUNNER_PACKAGES in its env file).
ARG PACKAGES=""
RUN apt-get update -q \
  && DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends \
    build-essential pkgconf git jq curl ca-certificates xz-utils unzip zstd gh $PACKAGES \
  && rm -rf /var/lib/apt/lists/*

# The latest runner, checked against the digest GitHub's API gives for it, with the libraries
# that its .NET needs. The entrypoint copies it into the volume, where it updates itself.
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
RUN mkdir /opt/actions-runner && cd /opt/actions-runner \
  && asset=$(curl -fsSL https://api.github.com/repos/actions/runner/releases/latest \
    | jq -e '.assets[] | select(.name | test("^actions-runner-linux-x64-[0-9.]+\\.tar\\.gz$"))') \
  && curl -fsSL -o runner.tar.gz "$(jq -r .browser_download_url <<< "$asset")" \
  && echo "$(jq -r '.digest | ltrimstr("sha256:")' <<< "$asset")  runner.tar.gz" | sha256sum -c - \
  && tar -xzf runner.tar.gz && rm runner.tar.gz \
  && apt-get update -q && ./bin/installdependencies.sh && rm -rf /var/lib/apt/lists/*

# No sudo: jobs install nothing on the machine; what they need goes into PACKAGES. The volume
# takes the home folder's owner from here.
RUN useradd --create-home --shell /bin/bash runner
COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
USER runner
WORKDIR /home/runner
ENV PATH=/home/runner/.cargo/bin:$PATH
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
