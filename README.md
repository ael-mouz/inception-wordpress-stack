*This project has been created as part of the 42 curriculum by ael-mouz.*

# Inception · WordPress infrastructure

[![Stack checks](https://github.com/ael-mouz/inception-wordpress-stack/actions/workflows/check.yml/badge.svg)](https://github.com/ael-mouz/inception-wordpress-stack/actions/workflows/check.yml)
[![Render checks](https://github.com/ael-mouz/inception-wordpress-stack/actions/workflows/demo.yml/badge.svg)](https://github.com/ael-mouz/inception-wordpress-stack/actions/workflows/demo.yml)

**[Open WordPress](https://inception-ael-mouz.onrender.com/wordpress/)** · [Service directory](https://inception-ael-mouz.onrender.com/website/) · [REST API](https://inception-ael-mouz.onrender.com/wp-json/wp/v2/posts) · [Run locally](#run-locally) · [Architecture](#architecture)

Follow a request from NGINX to PHP-FPM, inspect the published content in MariaDB, and see how Redis caches WordPress objects. The full lab runs eight services in Docker Compose. A smaller deployment on Render lets you explore the blog without installing Docker.

[![Inception Notes, the custom WordPress theme by ael-mouz](docs/blog.png)](https://inception-ael-mouz.onrender.com/inside-wordpress/)

## Explore the live demo

| Destination | What to try |
| --- | --- |
| [Inside the WordPress stack](https://inception-ael-mouz.onrender.com/inside-wordpress/) | Read the article in the custom Inception Notes theme. |
| [Posts API](https://inception-ael-mouz.onrender.com/wp-json/wp/v2/posts) | Compare `title.rendered` with the headline on the blog. Public reads need no key. |
| [WordPress dashboard](https://inception-ael-mouz.onrender.com/wp-admin/) | Sign in with an authorized demo account. |
| [Adminer](https://inception-ael-mouz.onrender.com/adminer) | Two sign-ins protect the read-only views for published posts, pages and categories. |
| [Portainer gallery](https://inception-ael-mouz.onrender.com/portainer/) | View screenshots of the eight local containers. Live Docker controls stay on the local host. |
| [Health endpoint](https://inception-ael-mouz.onrender.com/healthz) | Check whether NGINX is responding. The [scheduled check](.github/workflows/demo.yml) also reads the WordPress API. |

<table>
<tr><td width="50%"><a href="https://inception-ael-mouz.onrender.com/website/"><img src="docs/directory.png" alt="Service directory in the local lab"></a></td><td width="50%"><a href="https://inception-ael-mouz.onrender.com/adminer"><img src="docs/hydra.png" alt="Hydra Dark in Adminer with the three read-only showcase views"></a></td></tr>
<tr><td>Local service directory</td><td>Adminer · Hydra Dark</td></tr>
</table>

```sh
curl -fsS 'https://inception-ael-mouz.onrender.com/wp-json/wp/v2/posts?per_page=1&_fields=title,link'
```

> **Demo availability**
> The [Render Blueprint](render.yaml) runs a single Free web service. Render terminates TLS and forwards traffic to [NGINX](render/nginx.conf). WordPress, MariaDB and Redis run alongside it. The filesystem is temporary. A restart, redeploy or idle spin-down can reset edits and uploads. Keep important data in the local stack.
>
> The monitor checks NGINX and WordPress every ten minutes from 07:03 through 22:53 UTC. Outside that window, the first request may need to wake the service. Scheduled runs can be delayed. The badge reflects the latest completed check. [Render Free limits](https://render.com/docs/free) · [Check history](https://github.com/ael-mouz/inception-wordpress-stack/actions/workflows/demo.yml)

## Architecture

The [Compose manifest](srcs/docker-compose.yml) builds separate Debian Bookworm images. NGINX serves the site files read-only and sends PHP requests to the appropriate runtime. MariaDB and Redis share an internal network with WordPress. Neither publishes a host port.

```mermaid
flowchart LR
    B[Browser] -->|HTTPS · 443| N[NGINX]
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

MariaDB initializes the application schema. After it passes its health check, WP-CLI installs WordPress, creates the owner and editor accounts, and enables Redis Object Cache. NGINX waits for PHP-FPM. The local stack uses standard WordPress content. The [custom blog theme](render/inception-notes/) and SQL preview belong to the Render demo.

## Run locally

Use a Linux VM with Git, Docker Engine, Compose v2 with `--wait`, GNU Make, OpenSSL and curl. Install Python 3.11 or newer for the full test suite. First boot needs internet access for Debian packages, WordPress, plugins and release downloads.

```sh
git clone https://github.com/ael-mouz/inception-wordpress-stack.git
cd inception-wordpress-stack
make init
```

[init.sh](init.sh) copies [the environment template](srcs/.env.example) to `srcs/.env` and generates missing passwords under `secrets/`. Before first boot, add `127.0.0.1 ael-mouz.42.fr` to the VM's `/etc/hosts`. If you change `DOMAIN_NAME`, use the same hostname in both files. Open the browser inside the VM.

```sh
make up
make status
make check
```

Compare the browser certificate fingerprint with this output before accepting the self-signed local certificate.

```sh
docker compose -f srcs/docker-compose.yml exec nginx openssl x509 -in /etc/nginx/ssl/server.crt -noout -sha256 -fingerprint
```

### Local access

| Service | Address | Credentials |
| --- | --- | --- |
| Blog | [Home](https://ael-mouz.42.fr/) | Public |
| Directory | [Service links](https://ael-mouz.42.fr/website/) | Public |
| WordPress | [Dashboard](https://ael-mouz.42.fr/wp-admin/) | `WP_OWNER` or `WP_EDITOR` in `srcs/.env`, paired with `secrets/owner_password` or `secrets/editor_password` |
| Adminer | [Database](https://ael-mouz.42.fr/adminer) | MySQL server `mariadb`, user and database `wordpress`, password in `secrets/db_password` |
| FTPS | `127.0.0.1:2121` | User `transfer`, password in `secrets/ftp_password`. Use explicit TLS, passive mode and TLS session reuse. |
| Portainer | [Local console](https://localhost:9443) | User `admin`, initial password in `secrets/management_password` |

Keep the plaintext secret files private. Back them up separately and never commit them. Change WordPress passwords in the dashboard and save them in a password manager. Initial passwords only seed new users. Editing `srcs/.env` does not migrate existing accounts or URLs.

### Operations

| Command | Effect |
| --- | --- |
| `make up` | Build and start the six default services. |
| `make showcase` | Start all eight services on a trusted VM. |
| `make transfer` | Enable FTPS write access to the website. |
| `make management` | Enable Portainer with control of the entire Docker host via its socket. |
| `make status` / `make logs` | Inspect health or follow logs. Press Ctrl+C to leave the logs. |
| `make down` | Remove project containers and networks while retaining named volumes. |
| `make re` | Rebuild the default stack with existing data. |

To return to six services, run `make down` followed by `make up`. If startup fails, check the logs, available disk space, internet connectivity and whether port 443 is free.

## Development and verification

Each service has a Dockerfile and startup script in [requirements](srcs/requirements/). Optional services and the directory live under [bonus](srcs/requirements/bonus/). After changing an image, run `make up` or `make showcase` to apply the build.

```sh
docker compose -f srcs/docker-compose.yml --profile '*' config -q
docker compose -f srcs/docker-compose.yml build nginx
docker compose -f srcs/docker-compose.yml restart nginx
docker compose -f srcs/docker-compose.yml logs --tail 40 wordpress
docker compose -f srcs/docker-compose.yml exec wordpress wp --allow-root redis status
```

Run the full checks on a disposable development VM with the original generated passwords.

```sh
make showcase
make verify
```

- [Smoke tests](tests/smoke.sh) check HTTPS routes, configuration protection, database privileges, Redis and credential leaks in logs. Certificate trust is bypassed only for local checks.
- [Integration tests](tests/integration.py) verify TLS versions and port bindings, create and delete drafts as both WordPress roles, query the site URL through Adminer, check Hydra Dark, exercise Redis across processes, compare encrypted file transfers byte for byte and restart the directory through Portainer.
- [Continuous integration](.github/workflows/check.yml) replaces the containers, checks a saved WordPress option and a file, then repeats the tests. To check manually, save a draft, run `make re` and reopen it.

### Storage and recovery

| Named volume | Container path | Contents |
| --- | --- | --- |
| `database` | `/var/lib/mysql` | Accounts, posts and settings |
| `site` | `/var/www/html` | Core files, plugins, uploads and private configuration |
| `certificates` | `/etc/nginx/ssl` | TLS certificate and private key |
| `management` | `/data` | Portainer configuration |

Back up the site files and a consistent database dump together. Protect backups like credentials. When rotating database credentials, synchronize the database account, `secrets/db_password` and the existing site's `wp-config.php`.

```sh
docker info --format '{{.DockerRootDir}}'
docker volume ls --filter label=com.docker.compose.project=inception
docker volume inspect inception_database inception_site
```

For a fresh dedicated 42 VM using rootful Docker, merge `"data-root": "/home/ael-mouz/data"` into `/etc/docker/daemon.json` before creating volumes. Restart Docker and verify the paths above. This changes storage for the whole daemon and can hide existing data on a populated host.

### Design choices

- **VMs and containers.** The VM supplies a separate kernel and host boundary. Containers share that kernel and can be replaced independently.
- **Secrets and environment variables.** Local Compose services mount only the password files they need. Environment variables carry the site name, domain and usernames.
- **Bridge and host networking.** Bridge networks provide service-name discovery and isolation. Host networking would share the host network namespace.
- **Volumes and bind mounts.** Docker manages named volumes across container replacements. Bind mounts couple the stack to specific host paths.

## Resources

[Docker Compose](https://docs.docker.com/compose/) · [NGINX FastCGI](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html) · [WP-CLI](https://developer.wordpress.org/cli/commands/) · [MariaDB](https://mariadb.com/docs/server/) · [Hydra Dark by Niyko](https://github.com/Niyko/Hydra-Dark-Theme-for-Adminer)

AI assistance supported code review, service setup, credential handling, theme development, deployment, testing and documentation.

Maintained by [ael-mouz](https://github.com/ael-mouz).
