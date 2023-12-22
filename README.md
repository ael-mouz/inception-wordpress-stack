*This project has been created as part of the 42 curriculum by ael-mouz.*

# Inception · WordPress Stack

[![Stack checks](https://github.com/ael-mouz/inception-wordpress-stack/actions/workflows/check.yml/badge.svg)](https://github.com/ael-mouz/inception-wordpress-stack/actions/workflows/check.yml)
[User guide](USER_DOC.md) · [Developer guide](DEV_DOC.md) · [Compose manifest](srcs/docker-compose.yml)

![Inception service directory with WordPress, Dashboard, Adminer and Portainer](docs/directory.png)

## Eight services in one lab

Run `make showcase` on a trusted development VM to enable all eight services. Portainer has Docker host control and FTPS can edit site files. For the six-service configuration, run `make up` on a stopped stack.

| Service | What the [integration tests](tests/integration.py) exercise |
| --- | --- |
| NGINX | TLS 1.2 and 1.3, certificate name and expiry, protected configuration |
| WordPress + PHP-FPM | Owner and editor dashboard logins, role-specific menus, draft creation and deletion |
| MariaDB | Private network, root account scope, persisted WordPress options |
| Redis | Cross-process cache writes and reads, deletion and rejection of unauthenticated commands |
| Adminer | Sign in through the web form, list WordPress tables and query the site URL using SQL |
| Static directory | Open the four links and fetch the icons, background and stylesheet |
| FTPS | Reject plaintext login, upload and retrieve a random file over TLS, compare its HTTPS bytes and delete it |
| Portainer | Authenticate, list Docker containers, restart the directory service and check its state |

Run `make verify` with Python 3.11+ on a fresh showcase using the original generated credentials. This creates temporary drafts and a file, then restarts the directory. The [CI workflow](.github/workflows/check.yml) repeats the checks after replacing the containers and checks both the database and file storage.

## Description

A local WordPress infrastructure lab. Each service starts from a Debian Bookworm image and has its own Dockerfile. A single HTTPS endpoint serves WordPress, a static service directory and Adminer. Replacing the containers keeps posts, accounts, uploads and the TLS certificate intact.

```mermaid
flowchart LR
    Browser -->|HTTPS · 443| N[NGINX]
    N -->|FastCGI| W[WordPress · PHP-FPM]
    N -->|/adminer| A[Adminer · PHP-FPM]
    N -->|/website/| S[Static directory]
    W --> D[(MariaDB)]
    A --> D
    W --> R[(Redis)]
    W --- V[(Site files)]
    N -. read only .-> V
    F[FTPS] --> V
    P[Portainer] --> H[Docker Engine]
```

## Instructions

Use a Linux VM with Docker Engine, Compose v2 with `--wait`, GNU Make, OpenSSL, curl and Git. Run these commands on the machine where you will open the site.

```sh
git clone https://github.com/ael-mouz/inception-wordpress-stack.git
cd inception-wordpress-stack
make init
```

Add `127.0.0.1 ael-mouz.42.fr` to `/etc/hosts` once. If you change the domain in `srcs/.env`, use the same name in the hosts file before first boot.

```sh
make up
make check
```

Open [WordPress](https://ael-mouz.42.fr) or the [service directory](https://ael-mouz.42.fr/website/). The self-signed certificate is for local development. See the [user guide](USER_DOC.md) for logins and certificate verification.

| Command | Effect |
| --- | --- |
| `make status` | Show containers and health checks |
| `make logs` | Follow service logs |
| `make down` | Remove project containers and networks, keeping volumes |
| `make re` | Rebuild and start with existing data |
| `make transfer` | Enable local FTPS access to site files |
| `make management` | Enable local Portainer with privileged Docker socket access |

## Design choices

- **VMs and containers.** The VM provides a separate kernel and host boundary. Docker shares that kernel across independently replaceable services.
- **Secrets and environment variables.** Compose mounts passwords as files only where needed. The domain, site title and usernames live in an ignored environment file. The secret files remain plaintext on disk.
- **Bridge and host networking.** Compose provides DNS by service name. MariaDB and Redis only join the internal backend network. Host networking would remove this separation.
- **Named volumes and bind mounts.** Docker manages site, database and certificate storage across container replacements. A bind mount depends on a particular host path. This portable default leaves storage under Docker's data root. See [VM storage](DEV_DOC.md#vm-storage) for the 42 layout.

## Resources

[Docker Compose](https://docs.docker.com/compose/) · [NGINX FastCGI](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html) · [WP-CLI](https://developer.wordpress.org/cli/commands/) · [MariaDB](https://mariadb.com/docs/server/)

AI assistance was used to review the original stack, refactor service startup and credential handling, write smoke tests and prepare documentation.

Maintained by [ael-mouz](https://github.com/ael-mouz).
