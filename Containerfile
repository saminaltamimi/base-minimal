# This starts from the default base image, which we reuse as a "builder" image.
FROM quay.io/centos-bootc/centos-bootc:stream10 as builder
# Generate the minimal root filesystem
RUN /usr/libexec/bootc-base-imagectl build-rootfs --manifest=minimal /target-rootfs

# Now start building our image here, inheriting that minimal base.
FROM scratch
COPY --from=builder /target-rootfs/ /
COPY /etc/default/ /etc/default/
COPY /usr/lib/systemd/system/ /usr/lib/systemd/system/
RUN <<EORUN
set -xeuo pipefail
# Install EPEL and Tailscale repositories, then install required packages
dnf config-manager --add-repo https://pkgs.tailscale.com/stable/centos/10/tailscale.repo && \
dnf -y install polkit NetworkManager podman tailscale && \
dnf clean all
ln -s ../tailscaled.service /usr/lib/systemd/system/default.target.wants
ln -s ../tailscale-up.service /usr/lib/systemd/system/multi-user.target.wants
ln -s ../set-hostname-runonce.service /usr/lib/systemd/system/multi-user.target.wants
rm /var/{log,cache,lib}/* -rf
bootc container lint
EORUN
LABEL containers.bootc 1
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
