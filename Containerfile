# SulbOS image. Phase 1: still nearly stock (base, health checks, single update path).
# See docs/SPEC.md section 6.1 and DECISIONS.md D-001.

# The base lives in one build argument so it can be swapped if Universal Blue retires it (D-001).
# Pinned to the Fedora 45 tag plus digest, checked on 18 Dec 2026. Renovate keeps the digest current.
ARG BASE_IMAGE="ghcr.io/ublue-os/kinoite-main:45@sha256:08cc3f3e053c2a045bb4da417708f555df7d22953d66d81ab329038aae274902"

# Build scripts and files, referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

FROM ${BASE_IMAGE}

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

# Verify the final image (spec section 12, gate 1)
RUN bootc container lint
