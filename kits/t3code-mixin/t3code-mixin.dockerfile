# syntax=docker/dockerfile:1
FROM dhi.io/sbx-templates:shell AS build

ARG T3_VERSION
ARG TARGETARCH

USER root

RUN set -eux; \
  export DEBIAN_FRONTEND=noninteractive; \
  apt-get update; \
  apt-get install -y --no-install-recommends libatomic1; \
  rm -rf /var/lib/apt/lists/*

RUN <<'INSTALL'
set -eu
[ -n "${T3_VERSION:-}" ] || { echo "T3_VERSION must be set" >&2; exit 1; }
case "${TARGETARCH:-}" in
  amd64) t3_arch=x64 ;;
  arm64) t3_arch=arm64 ;;
  *) echo "t3 publishes no Linux release for TARGETARCH '${TARGETARCH:-}' (expected amd64 or arm64)" >&2; exit 1 ;;
esac

archive="t3-${T3_VERSION}-linux-${t3_arch}.tar.gz"
base_url="https://github.com/pingdotgg/t3code/releases/download/v${T3_VERSION}"

staging="$(mktemp -d)"
curl --proto '=https' --tlsv1.2 -fsSL -o "${staging}/SHA256SUMS" "${base_url}/SHA256SUMS"
curl --proto '=https' --tlsv1.2 -fsSL -o "${staging}/${archive}" "${base_url}/${archive}"
expected="$(awk -v f="${archive}" '$2 == f || $2 == "*" f { print $1 }' "${staging}/SHA256SUMS")"
[ -n "${expected}" ] || {
  echo "SHA256SUMS for v${T3_VERSION} has no line for ${archive}" >&2
  exit 1
}
echo "${expected}  ${staging}/${archive}" | sha256sum -c -
dir="/opt/t3code/runtime/versions/${T3_VERSION}"
mkdir -p "${dir}"
tar -xzf "${staging}/${archive}" -C "${dir}" --strip-components=1 --no-same-owner
rm -rf "${staging}"

reported="$("${dir}/t3" --version)"
echo "t3 --version: ${reported}"
[ "${reported}" = "t3 v${T3_VERSION}" ] || {
  echo "pin mismatch: descriptor says ${T3_VERSION}, binary reports '${reported}'" >&2
  exit 1
}
printf '%s\n' "${T3_VERSION}" > "${dir}/.install-complete"
INSTALL

RUN set -eux; \
  mkdir -p /out/opt; \
  cp -a /opt/t3code /out/opt/t3code; \
  chown -R 0:0 /out/opt; \
  chmod -R a+rX,go-w /out/opt

FROM scratch
COPY --from=build /out /
