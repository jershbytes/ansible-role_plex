#!/bin/sh
set -eu

baseline=/etc/ssh/sshd_config.baseline

expected="$(cat "$baseline")"
actual="$(/usr/sbin/sshd -T)"

if [ "$actual" != "$expected" ]; then
    echo "sshd configuration drift detected" >&2
    exit 1
fi
