FROM rockylinux:9

RUN dnf install -y systemd python3 dbus && dnf clean all

ENV container=docker
CMD ["/usr/sbin/init"]
