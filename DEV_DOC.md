# Developer guide

## Build and configuration

Use the [README quick start](README.md#instructions) on a clean Linux VM. Docker must be able to reach Debian, GitHub and WordPress downloads. Run commands from the repository root.

- `init.sh` copies `srcs/.env.example` on first use and creates missing passwords with OpenSSL. Keep the secret directory private and backed up separately. Never reuse credentials from older revisions.
- `srcs/docker-compose.yml` defines builds, health checks, profiles, networks and volumes. Inspect the configuration with `docker compose -f srcs/docker-compose.yml --profile '*' config -q`.
- Each subdirectory of `srcs/requirements/` contains a Dockerfile and a shell entrypoint. Bonus services live under `bonus/`. Build a single image with `docker compose -f srcs/docker-compose.yml build nginx`. Run `make up` to apply changes.

MariaDB initializes the application database and restricts its user to that schema. Local administration uses the Unix socket. WordPress waits for the database health check, creates missing users, activates Redis caching and starts PHP-FPM. NGINX waits for PHP-FPM and reads the site volume read-only. Redis is an expendable cache.

## VM storage

Docker stores named volumes beneath its configured data root on a standard rootful Linux installation. On a **fresh dedicated 42 VM**, set Docker's `data-root` to `/home/ael-mouz/data` in `/etc/docker/daemon.json` before creating volumes. Merge the setting with any existing configuration, restart Docker and verify the paths below. This setting affects the entire daemon. Changing it on an existing host can hide existing Docker data.

```sh
docker info --format '{{.DockerRootDir}}'
docker volume ls --filter label=com.docker.compose.project=inception
docker volume inspect inception_database inception_site
```

| Volume | Container path | Contents |
| --- | --- | --- |
| database | /var/lib/mysql | Accounts, posts, settings |
| site | /var/www/html | WordPress core, plugins, uploads and private configuration |
| certificates | /etc/nginx/ssl | Local TLS key and certificate |
| management | /data | Optional Portainer configuration |

Back up both site files and a consistent database dump. Protect backups like credentials. Keep `secrets/db_password` synchronized with the existing site's wp-config.php if rotating database credentials. Changing the environment file alone does not migrate an installed site's URL or accounts.

## Inspect and test

```sh
docker compose -f srcs/docker-compose.yml logs --tail 40 wordpress
docker compose -f srcs/docker-compose.yml restart nginx
docker compose -f srcs/docker-compose.yml exec wordpress wp --allow-root redis status
make check
```

The [integration workflow](.github/workflows/check.yml) rebuilds containers and verifies a saved option survives. The smoke script bypasses local certificate trust only for its loopback requests. The site uses self-signed TLS and downloads WordPress and its plugin on first boot. Use a reviewed update and certificate policy before adapting it to a public environment.
