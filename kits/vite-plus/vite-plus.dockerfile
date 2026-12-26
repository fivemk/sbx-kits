# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

ARG TARGETARCH
ARG VP_VERSION

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates coreutils curl jq tar \
  && rm -rf /var/lib/apt/lists/*

RUN <<'INSTALL'
sh -eu
[ -n "${VP_VERSION:-}" ] || { echo "VP_VERSION must be set" >&2; exit 1; }
case "$TARGETARCH" in
  amd64) platform_suffix=linux-x64-gnu ;;
  arm64) platform_suffix=linux-arm64-gnu ;;
  *) echo "Unsupported target architecture: ${TARGETARCH:-unset}" >&2; exit 1 ;;
esac
package_name="@voidzero-dev/vite-plus-cli-${platform_suffix}"
encoded_package_name=$(printf '%s' "$package_name" | sed 's|/|%2F|')
registry="https://registry.npmjs.org"
release_metadata=$(curl -fsSL "$registry/vite-plus/$VP_VERSION")
printf '%s' "$release_metadata" | jq -e --arg version "$VP_VERSION" '.version == $version' >/dev/null
cli_metadata=$(curl -fsSL "$registry/$encoded_package_name/$VP_VERSION")
predicate_type=$(printf '%s' "$cli_metadata" | jq -er '.dist.attestations.provenance.predicateType')
case "$predicate_type" in
  https://slsa.dev/provenance/v1|https://slsa.dev/provenance/v0.2) ;;
  *) echo "Unsupported or missing npm provenance for $package_name@$VP_VERSION" >&2; exit 1 ;;
esac
tarball_url=$(printf '%s' "$cli_metadata" | jq -er '.dist.tarball | select(startswith("https://registry.npmjs.org/"))')
integrity=$(printf '%s' "$cli_metadata" | jq -er '.dist.integrity | select(test("^sha512-[A-Za-z0-9+/]{85}[AQgw]==$"))')
staging=$(mktemp -d)
curl -fsSL --proto '=https' --tlsv1.2 "$tarball_url" -o "$staging/cli.tgz"
printf '%s' "${integrity#sha512-}" | base64 -d > "$staging/expected.bin"
od -An -v -tx1 "$staging/expected.bin" > "$staging/expected.raw"
tr -d ' \n' < "$staging/expected.raw" > "$staging/expected.hex"
expected=$(cat "$staging/expected.hex")
sha512sum "$staging/cli.tgz" > "$staging/archive.sha512"
actual=$(awk '{print $1}' "$staging/archive.sha512")
[ "$actual" = "$expected" ] || { echo "Vite+ CLI archive integrity mismatch" >&2; exit 1; }
tar -xzf "$staging/cli.tgz" --strip-components=1 -C "$staging"
export HOME=/home/agent
VP_SELF_SETUP_SHELL=sh VP_NODE_MANAGER=yes VP_PM_MANAGER=yes "$staging/vp"
/home/agent/.local/share/vite-plus/bin/vp --version | grep -F "$VP_VERSION" >/dev/null
rm -rf "${staging}"
INSTALL

RUN set -eu; \
  mkdir -p /out/home/agent/.local/share /out/home/agent/.local/state /out/home/agent/.local/bin; \
  mkdir -p /out/home/agent/.cache /out/home/agent/.config; \
  cp -a /home/agent/.local/share/vite-plus /out/home/agent/.local/share/vite-plus; \
  cp -a /home/agent/.local/state/vite-plus /out/home/agent/.local/state/vite-plus; \
  cp -a /home/agent/.cache/vite-plus /out/home/agent/.cache/vite-plus; \
  cp -a /home/agent/.config/vite-plus /out/home/agent/.config/vite-plus; \
  chown -R 1000:1000 /out/home/agent

# RUN mkdir -p /out/etc/profile.d && ln -s /home/agent/.config/vite-plus/env /out/etc/profile.d/vite-plus-env.sh

FROM scratch
COPY --from=build /out/ /
