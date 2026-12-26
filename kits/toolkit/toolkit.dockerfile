# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN <<'INSTALL'
set -eu
mkdir -p /out
rm -f /var/cache/apt/archives/*.deb
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get --download-only install -y --no-install-recommends ffmpeg imagemagick
for package in /var/cache/apt/archives/*.deb; do
  [ -f "$package" ] || continue
  dpkg-deb -x "$package" /out
done
rm -f /out/usr/bin/X11
find /out/usr/share/doc -type l -delete

for library_dir in /out/usr/lib/*-linux-gnu; do
  [ -d "$library_dir" ] || continue
  [ -e "$library_dir/blas/libblas.so.3" ] && ln -sfn blas/libblas.so.3 "$library_dir/libblas.so.3"
  [ -e "$library_dir/lapack/liblapack.so.3" ] && ln -sfn lapack/liblapack.so.3 "$library_dir/liblapack.so.3"
done

for command in animate compare composite conjure convert display identify import magick magick-script montage mogrify stream; do
  target="/out/usr/bin/${command}-im7.q16"
  if [ -x "$target" ]; then
    ln -sfn "${command}-im7.q16" "/out/usr/bin/$command"
  fi
done

rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb
INSTALL

RUN apt-get update; \
  apt-get install -y --no-install-recommends curl ca-certificates; \
  rm -rf /var/lib/apt/lists/*

ARG OH_MY_BASH_COMMIT=94c2977eda06f230aafa9628fcd869123f01896b
RUN <<'OMB'
set -eu
staging=$(mktemp -d)
mkdir -p "$staging/oh-my-bash" /out/usr/share
curl -fsSL "https://codeload.github.com/ohmybash/oh-my-bash/tar.gz/${OH_MY_BASH_COMMIT}" -o "$staging/omb.tgz"
tar -xzf "$staging/omb.tgz" --strip-components=1 -C "$staging/oh-my-bash"
cp -a "$staging/oh-my-bash" /out/usr/share
sed -e "s|^export OSH=.*|export OSH='/usr/share/oh-my-bash'|" \
  -e 's|^#\? *OSH_THEME=.*|OSH_THEME="absimple"|' \
  -e 's|^#\? *DISABLE_AUTO_UPDATE=.*|DISABLE_AUTO_UPDATE="true"\nDISABLE_UPDATE_PROMPT="true"|' \
  "$staging/oh-my-bash/templates/bashrc.osh-template" > /out/usr/share/oh-my-bash/bashrc
chown -R 0:0 /out/usr/share/oh-my-bash
rm -rf "${staging}"
OMB

FROM scratch
COPY --from=build /out /
