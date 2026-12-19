# SulbOS image. Phase 1: still nearly stock (base, health checks, single update path).
# See docs/SPEC.md section 6.1 and DECISIONS.md D-001.

# The base lives in one build argument so it can be swapped if Universal Blue retires it (D-001).
# Pinned to the Fedora 45 tag plus digest, checked on 18 Dec 2026. Renovate keeps the digest current.
ARG BASE_IMAGE="ghcr.io/ublue-os/kinoite-main:45@sha256:08cc3f3e053c2a045bb4da417708f555df7d22953d66d81ab329038aae274902"

# Build scripts and files, referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

# Our native components, compiled against the exact Plasma, KDE Frameworks and Qt
# of the base (spec 6.1). If they do not compile, the build fails and nothing ships.
FROM ${BASE_IMAGE} AS components
COPY components /src
RUN --mount=type=cache,dst=/var/cache \
    dnf5 install -y cmake extra-cmake-modules gcc-c++ \
        qt6-qtbase-devel qt6-qtdeclarative-devel \
        kf6-kcmutils-devel kf6-ki18n-devel kf6-kcoreaddons-devel && \
    cmake -S /src/updater -B /build/updater -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF && \
    cmake --build /build/updater -j"$(nproc)" && \
    DESTDIR=/out cmake --install /build/updater && \
    cmake -S /src/tabletinput -B /build/tabletinput -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release && \
    cmake --build /build/tabletinput -j"$(nproc)" && \
    DESTDIR=/out cmake --install /build/tabletinput

# KWin effect for rounded window corners on all four sides (spec 7.1, D-011), built against
# the base's exact KWin. If it stops compiling on a new Plasma, the build fails and nothing ships.
FROM ${BASE_IMAGE} AS effects
COPY build_files/rounded-corners.sh /rounded-corners.sh
RUN --mount=type=cache,dst=/var/cache /rounded-corners.sh

# Darkly widget style for frosted app sidebars (D-034), built against the base's exact Qt and KF6.
FROM ${BASE_IMAGE} AS style
COPY build_files/darkly.sh /darkly.sh
RUN --mount=type=cache,dst=/var/cache /darkly.sh

# Small, fail-loud patches to stock Plasma files (D-033): the phone-style lock screen layout.
FROM ${BASE_IMAGE} AS patches
COPY build_files/patches /patches
COPY build_files/patches.sh /patches.sh
RUN --mount=type=cache,dst=/var/cache /patches.sh

# Base icon theme from a pinned commit, Apple look-alikes removed (spec 7.7, D-011)
FROM ${BASE_IMAGE} AS icons
COPY build_files/icons.sh /icons.sh
RUN --mount=type=cache,dst=/var/cache \
    (command -v git >/dev/null || dnf5 install -y git-core) && /icons.sh

FROM ${BASE_IMAGE}

COPY --from=components /out/usr /usr
COPY --from=icons /out/usr /usr
COPY --from=effects /out/usr /usr
COPY --from=patches /out/usr /usr
COPY --from=style /out/usr /usr

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

# Verify the final image (spec section 12, gate 1)
RUN bootc container lint
