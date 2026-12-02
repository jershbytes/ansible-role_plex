# Plex Ansible role

Installs Plex Media Server from the official Plex RPM repository on
Enterprise Linux systems. The role declares support for EL 8, 9, and 10;
the included Molecule scenario tests Rocky Linux 9.

## What the role does

- Updates all installed packages to their latest available versions.
- Configures `/etc/yum.repos.d/plex.repo` with package and repository
  signature verification enabled.
- Installs the Plex package if it is not already installed.
- Enables the Plex firewalld service in the runtime and permanent configuration.
- Starts and enables the Plex systemd service when the package installation
  task changes. If the package is already installed, the role does not
  otherwise ensure that the service is running or enabled.
- Optionally hardens SSH when `plex_ssh_hardening` is enabled: installs
  `/etc/ssh/sshd_config.d/00-hardening.conf`, enforces key-only authentication
  with root login disabled and a group allowlist, disables unused forwarding
  features, and can restrict SSH in firewalld to configured source networks.
  It also makes journald storage persistent and enables a daily `sshd`
  configuration drift check against a recorded baseline.
- Optionally protects SSH with fail2ban when `plex_ssh_fail2ban` is enabled:
  installs fail2ban from EPEL with a systemd-backed `sshd` jail using
  escalating ban times.
- Optionally enables security-only automatic updates when
  `plex_dnf_automatic` is enabled.

## Requirements

- An EL 8, 9, or 10 host with DNF, systemd, and Python available.
- Privilege escalation for package, repository, service, and firewall changes.
- A running firewalld instance, its Python bindings (`python3-firewall` on
  Rocky Linux 9), and the configured firewalld service definition.
- Network access to the configured OS repositories, `repo.plex.tv`, and
  `downloads.plex.tv`.
- Ansible and the `ansible.posix` collection on the controller. Role metadata
  declares Ansible 2.9 as the minimum; the included tests use Ansible 15.
- To enable `plex_ssh_hardening`, an administrative user with an authorized
  SSH key and every group listed in `plex_ssh_allowed_groups` must already
  exist. The default group is `wheel`, and root SSH login is disabled, so the
  admin must be able to escalate with sudo. The role verifies the groups exist
  but cannot verify key access; enabling passwordless SSH login without a
  working key locks you out.
- To enable `plex_ssh_fail2ban`, network access to the EPEL repository.

No other Ansible roles are required.

## Role variables

These defaults are defined in `defaults/main.yml`:

| Variable | Default | Description |
| --- | --- | --- |
| `plex_pkg_name` | `plexmediaserver` | Package to install. |
| `plex_svc_name` | `{{ plex_pkg_name }}` | Service started and enabled by the handler. |
| `firewalld_svc_name` | `plex` | Existing firewalld service to enable. |
| `plex_pkg_state` | `latest` | Defined but currently unused; the Plex package task uses `present`. |
| `plex_ssh_hardening` | `false` | Enables the SSH hardening tasks. |
| `plex_ssh_allowed_groups` | `[wheel]` | Groups allowed to log in via SSH (`AllowGroups`). Listed groups must already exist. |
| `plex_ssh_allowed_cidrs` | `[]` | Source networks allowed to reach SSH in the firewalld default zone. When set, the blanket `ssh` service is removed from that zone. |
| `plex_ssh_password_authentication` | `false` | Allows password authentication. `false` also sets `AuthenticationMethods publickey`. |
| `plex_ssh_permit_root_login` | `no` | Value for `PermitRootLogin`. |
| `plex_ssh_allow_tcp_forwarding` | `false` | Allows TCP forwarding. Enable it when SSHFS or SSH tunnels are in use. |
| `plex_ssh_fail2ban` | `false` | Installs and configures a fail2ban `sshd` jail. Independent of `plex_ssh_hardening`. |
| `plex_ssh_fail2ban_maxretry` | `3` | Failed attempts allowed within `findtime` before an address is banned. |
| `plex_ssh_fail2ban_findtime` | `10m` | Window in which failed attempts are counted. |
| `plex_ssh_fail2ban_bantime` | `1h` | Duration of a ban. |
| `plex_ssh_fail2ban_bantime_max` | `1w` | Upper bound for escalating ban times. |
| `plex_ssh_fail2ban_ignoreips` | `[]` | Addresses or networks fail2ban never bans. |
| `plex_dnf_automatic` | `false` | Installs dnf-automatic for security-only updates. |

The host-wide update task runs independently of `plex_pkg_state`.

## Example playbook

Place this role in `roles/plex` alongside the playbook, then run
`ansible-playbook -i inventory.yml playbook.yml`:

```yaml
---
- name: Install Plex Media Server
  hosts: plex_servers
  become: true
  roles:
    - role: plex
      vars:
        firewalld_svc_name: plex
        plex_ssh_hardening: true
        plex_ssh_fail2ban: true
        plex_dnf_automatic: true
        plex_ssh_allowed_groups:
          - wheel
        plex_ssh_allowed_cidrs:
          - 10.0.0.0/8
```

The target host must already meet the firewall prerequisites above. Review the
host-wide package update before applying the role to an existing server.

## Testing

The default Molecule scenario tests the role on Rocky Linux 9 using Docker.
It installs Plex from its public RPM repository, checks idempotence, and
verifies the package, repository, running service, firewall rules, and the
hardened sshd configuration (`sshd -T`) with SSH restricted to a test
management network. It also checks that the fail2ban `sshd` jail is running
with the configured thresholds, that the journal is persistent, that the drift
check passes and detects deliberate drift, and that dnf-automatic is configured
for security-only updates.
The same scenario runs on pushes and pull requests in GitHub Actions.

Install Python 3.14 and Docker, start the Docker daemon, and run:

```sh
python3.14 -m venv .venv
. .venv/bin/activate
python -m pip install -r dependencies/requirements.txt
molecule test
```

The test needs internet access and a Linux Docker host capable of running a
privileged systemd container. Privileged containers have extensive host access;
run this only on a trusted test host. The test container name is derived from
the project path: do not run the same scenario concurrently from the same
checkout.

For iterative development, use `molecule converge` followed by
`molecule verify`; run `molecule destroy` to remove the test container.
The locally built test image remains available for subsequent runs.

## License

MIT. See [LICENSE](LICENSE).

## Author

Joshua Ross (`jershbytes`).
