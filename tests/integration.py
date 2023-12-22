"""Exercise a disposable, full Inception deployment with its initial credentials."""
import ftplib
import io
import json
import re
import secrets
import socket
import ssl
import subprocess
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import build_opener, HTTPSHandler, HTTPCookieProcessor, ProxyHandler, Request

env = dict(line.split("=", 1) for line in Path("srcs/.env").read_text().splitlines()
           if line and not line.startswith("#"))
domain = env["DOMAIN_NAME"]
site = "https://" + domain
manager = "https://localhost:9443"
resolve = socket.getaddrinfo


def loopback(host, *args, **kwargs):
    if host not in (domain, "localhost", "127.0.0.1"):
        raise ValueError("Only local test services are allowed")
    return resolve("127.0.0.1", *args, **kwargs)


socket.getaddrinfo = loopback
tls = ssl._create_unverified_context()


def password(role):
    return Path("secrets", role + "_password").read_text().strip()


def browser():
    return build_opener(ProxyHandler({}), HTTPSHandler(context=tls), HTTPCookieProcessor())


def page(client, path, form=None):
    body = urlencode(form).encode() if form is not None else None
    with client.open(site + path, body, timeout=20) as response:
        return response.read().decode()


def compose(*args):
    return subprocess.check_output(["docker", "compose", "-f", "srcs/docker-compose.yml",
                                    "--profile", "*", *args], text=True).strip()


def portainer():
    client = browser()
    token = ""
    with client.open(manager + "/api/status", timeout=10) as status:
        csrf = status.headers["X-Csrf-Token"]

    def api(path, data=None):
        req = Request(manager + "/api/" + path,
                      json.dumps(data).encode() if data is not None else None,
                      {"X-Csrf-Token": csrf, "Referer": manager + "/", "Content-Type": "application/json", "Authorization": "Bearer " + token})
        with client.open(req, timeout=20) as response:
            return json.loads(response.read() or b"null")

    token = api("auth", {"Username": "admin", "Password": password("management")})["jwt"]
    # Use bearer authentication alone for API calls after sign-in.
    client = build_opener(ProxyHandler({}), HTTPSHandler(context=tls))
    endpoints = api("endpoints")
    assert endpoints, "Missing local Docker environment"
    engine = f"endpoints/{endpoints[0]['Id']}/docker/"
    cid = compose("ps", "-q", "website")
    assert cid and any(c["Id"] == cid for c in api(engine + "containers/json"))
    target = engine + "containers/" + cid
    api(target + "/restart?t=2", {})
    assert api(target + "/json")["State"]["Running"]
    print("Portainer authenticated, listed and restarted the static site")


class SecureFTP(ftplib.FTP_TLS):
    # vsftpd binds each data connection to the authenticated control session.
    def ntransfercmd(self, cmd, rest=None):
        sock, size = ftplib.FTP.ntransfercmd(self, cmd, rest)
        return self.context.wrap_socket(sock, server_hostname=self.host,
                                        session=self.sock.session), size


def transfer():
    name = "check-" + secrets.token_hex(8) + ".txt"
    data = secrets.token_bytes(64)
    with SecureFTP(context=tls, timeout=15) as ftp:
        ftp.connect("127.0.0.1", 2121)
        ftp.login("transfer", password("ftp"))
        ftp.prot_p()
        ftp.storbinary("STOR " + name, io.BytesIO(data))
        try:
            buf = io.BytesIO()
            ftp.retrbinary("RETR " + name, buf.write)
            assert buf.getvalue() == data
            with browser().open(site + "/" + name, timeout=10) as response:
                assert response.read() == data
        finally:
            ftp.delete(name)
    print("FTPS encrypted upload, download, HTTPS comparison and deletion")


def adminer():
    client = browser()
    login = page(client, "/adminer")
    assert "adminer.css" in login and "Hydra-Dark-Theme-for-Adminer" in page(client, "/adminer.css"), "Hydra theme missing"
    response = page(client, "/adminer", {
        "auth[driver]": "server", "auth[server]": "mariadb",
        "auth[username]": "wordpress", "auth[password]": password("db"),
        "auth[db]": "wordpress"})
    assert "wp_options" in response, "Adminer could not list tables"
    sql = "/adminer?server=mariadb&username=wordpress&db=wordpress&sql="
    form = page(client, sql)
    token = re.search(r'name="token" value="([^"]+)"', form)[1]
    result = page(client, sql, {"token": token, "query":
        "SELECT option_value FROM wp_options WHERE option_name='siteurl'", "execute": "Execute"})
    assert site in result, "Site URL missing from Adminer query result"
    print("Adminer login, WordPress table list and SQL site URL lookup")


def wordpress():
    for role, field in [("owner", "WP_OWNER"), ("editor", "WP_EDITOR")]:
        client = browser()
        page(client, "/wp-login.php")
        dashboard = page(client, "/wp-login.php", {"log": env[field], "pwd": password(role),
                         "testcookie": "1", "redirect_to": site + "/wp-admin/"})
        assert 'id="wpadminbar"' in dashboard, role
        assert ('id="menu-plugins"' in dashboard) == (role == "owner")
        nonce = page(client, "/wp-admin/admin-ajax.php?action=rest-nonce")
        url = site + "/?rest_route=/wp/v2/posts"
        headers = {"X-WP-Nonce": nonce, "Content-Type": "application/json"}
        title = "Integration " + secrets.token_hex(6)
        create = Request(url, json.dumps({"title": title, "status": "draft"}).encode(), headers)
        with client.open(create, timeout=15) as response:
            post = json.load(response)
        assert post["status"] == "draft"
        delete = Request(url + "/" + str(post["id"]) + "&force=true", headers=headers,
                         method="DELETE")
        with client.open(delete, timeout=15) as response:
            assert json.load(response)["deleted"]
        print(role, "dashboard, permissions and draft creation/deletion")


def cache():
    def wp(*args):
        return compose("exec", "-T", "wordpress", "wp", "--allow-root", "cache", *args)

    key = secrets.token_hex(12)
    wp("set", key, "stored", "integration", "60")
    assert wp("get", key, "integration") == "stored"
    wp("delete", key, "integration")
    assert "NOAUTH" in compose("exec", "-T", "redis", "redis-cli", "PING")
    print("Redis cross-process cache and unauthenticated access rejection")


def directory():
    client = browser()
    portal = page(client, "/website/")
    for path in ["/", "/wp-admin/", "/adminer", manager]:
        assert f'href="{path}"' in portal
        with client.open(path if path == manager else site + path, timeout=20) as response:
            assert response.status == 200 and response.read()
    for asset in re.findall('src="./assets/([^"]+)"', portal) + ["site42-bg.png", "../style.css"]:
        with client.open(site + "/website/assets/" + asset, timeout=15) as response:
            assert response.status == 200 and response.read()
    print("Directory links, icons, stylesheet and background")


def security():
    services = compose("ps", "--services", "--status", "running").split()
    assert set(services) == {"nginx", "wordpress", "mariadb", "redis", "website",
                             "ftp", "adminer", "portainer"}
    for service in services:
        cid = compose("ps", "-q", service)
        bindings = json.loads(subprocess.check_output(
            ["docker", "inspect", "--format", "{{json .HostConfig.PortBindings}}", cid]))
        expected = {"nginx": {443}, "ftp": {2121, *range(40000, 40006)}, "portainer": {9443}}
        published = [entry for group in (bindings or {}).values() for entry in group]
        assert all(entry["HostIp"] == "127.0.0.1" for entry in published)
        assert {int(entry["HostPort"]) for entry in published} == expected.get(service, set())
    for version in (ssl.TLSVersion.TLSv1_2, ssl.TLSVersion.TLSv1_3):
        context = ssl._create_unverified_context()
        context.minimum_version = context.maximum_version = version
        with socket.create_connection((domain, 443), timeout=10) as raw:
            with context.wrap_socket(raw, server_hostname=domain) as conn:
                cert = ssl.DER_cert_to_PEM_cert(conn.getpeercert(binary_form=True))
        subprocess.run(["openssl", "x509", "-checkend", "0", "-noout"],
                       input=cert, text=True, check=True)
        assert "DNS:" + domain in subprocess.check_output(
            ["openssl", "x509", "-noout", "-ext", "subjectAltName"], input=cert, text=True)
    with ftplib.FTP(timeout=10) as ftp:
        ftp.connect("127.0.0.1", 2121)
        try:
            ftp.login("transfer", "invalid")
        except ftplib.error_perm as error:
            assert "encryption" in str(error).lower() or "ssl" in str(error).lower()
        else:
            raise AssertionError("Insecure FTP accepted")
    print("Eight services, loopback ports, TLS versions, SAN and plaintext FTP rejection")


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Run Python without optimization to keep assertions enabled")
    security()
    wordpress()
    adminer()
    cache()
    transfer()
    directory()
    portainer()
