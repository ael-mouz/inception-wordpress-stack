# Running Inception

Follow the [first boot instructions](README.md#instructions) once. Start the stack with `make up`. The first run downloads WordPress and its Redis plugin. Use `make status` to see whether MariaDB and WordPress are healthy. A running NGINX container serves all the routes below.

| Route | Purpose | Sign in |
| --- | --- | --- |
| [Home](https://ael-mouz.42.fr/) | Public posts and pages | No account required |
| [Dashboard](https://ael-mouz.42.fr/wp-admin/) | Manage the site or edit posts | Use WP_OWNER or WP_EDITOR from srcs/.env |
| [Directory](https://ael-mouz.42.fr/website/) | Shortcuts to services | No account required |
| [Adminer](https://ael-mouz.42.fr/adminer) | Inspect the WordPress database | MySQL server `mariadb`, user and database `wordpress` |

## First login

Compare the certificate fingerprint shown by your browser with the output below before accepting the local certificate.

```sh
docker compose -f srcs/docker-compose.yml exec nginx openssl x509 -in /etc/nginx/ssl/server.crt -noout -sha256 -fingerprint
```

Open the appropriate file in the local `secrets/` directory privately. The initial WordPress passwords are in `owner_password` and `editor_password`. Adminer uses `db_password`. Never paste these files into issues, screenshots or commits.

Change WordPress passwords from the dashboard profile page. The files seed new users only. Store updated passwords in a password manager. Preserve the database password alongside backups.

## Optional services

Run `make showcase` to start everything. Use a client supporting TLS session reuse for passive transfers. Portainer connects to the local Docker environment on first initialization.

- `make transfer` starts explicit FTPS on 127.0.0.1 port 2121. Use passive mode, username `transfer` and `ftp_password`. This grants write access to the website.
- `make management` starts [Portainer](https://localhost:9443) with user `admin` and initial password `management_password`. It can control the entire Docker host. Only enable it on a trusted development VM.

Run `make down` followed by `make up` to return to the default services.

## Check and recover

Run `make check` to test HTTPS routes, Redis and database permissions. If startup fails, use `make logs` and check network connectivity, available disk space and port 443. Press Ctrl+C to leave the logs.

Use `make down` to stop the project. Use `make up` to start again. Both retain named volumes. Verify persistence by creating a draft, running `make re` and reopening the draft.
