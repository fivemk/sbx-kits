# Vite+ mixin

This v3 mixin installs the pinned Vite+ CLI into `/home/agent/.local/share/vite-plus`
in a build stage, then copies that tree into the overlay.
The tree is owned by uid 1000 (`agent`) so the agent can update Vite+
and its managed Node.js/package-manager installations. A `/usr/local/bin/vp`
symlink exposes the CLI on the normal system path.

The Dockerfile implements the install flow directly: it resolves the
platform-specific CLI package from npm, checks the supported provenance
metadata, verifies the SHA-512 archive integrity, checks that the downloaded
CLI supports self-setup, runs that setup, and copies the resulting tree into
the overlay. The descriptor's install hook runs `vp env setup` as `agent` to
refresh shims in the agent-writable `VP_HOME`.

