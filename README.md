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

## Requirements

- An EL 8, 9, or 10 host with DNF, systemd, and Python available.
- Privilege escalation for package, repository, service, and firewall changes.
- A running firewalld instance, its Python bindings (`python3-firewall` on
  Rocky Linux 9), and the configured firewalld service definition.
- Network access to the configured OS repositories, `repo.plex.tv`, and
  `downloads.plex.tv`.
- Ansible and the `ansible.posix` collection on the controller. Role metadata
  declares Ansible 2.9 as the minimum; the included tests use Ansible 15.

No other Ansible roles are required.

## Role variables

These defaults are defined in `defaults/main.yml`:

| Variable | Default | Description |
| --- | --- | --- |
| `plex_pkg_name` | `plexmediaserver` | Package to install. |
| `plex_svc_name` | `{{ plex_pkg_name }}` | Service started and enabled by the handler. |
| `firewalld_svc_name` | `plex` | Existing firewalld service to enable. |
| `plex_pkg_state` | `latest` | Defined but currently unused; the Plex package task uses `present`. |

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
```

The target host must already meet the firewall prerequisites above. Review the
host-wide package update before applying the role to an existing server.

## Testing

The default Molecule scenario tests the role on Rocky Linux 9 using Docker.
It installs Plex from its public RPM repository, checks idempotence, and
verifies the package, repository, running service, and firewall rules.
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
