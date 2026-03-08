# Certbot SSL: cablogic.net → cyrusbavarian.com

Steps and config changes for switching the certbot SSL setup to **cyrusbavarian.com**.

---

## 1. Apache SSL config (`conf/httpd-ssl.conf`)

**Change:** Point certificate paths to the new domain.

```diff
- SSLCertificateFile "/etc/letsencrypt/live/cablogic.net/fullchain.pem"
- SSLCertificateKeyFile "/etc/letsencrypt/live/cablogic.net/privkey.pem"
+ SSLCertificateFile "/etc/letsencrypt/live/cyrusbavarian.com/fullchain.pem"
+ SSLCertificateKeyFile "/etc/letsencrypt/live/cyrusbavarian.com/privkey.pem"
```

*(ServerName was already `cyrusbavarian.com`.)*

---

## 2. Prestart script (`scripts/prestart.sh`)

**Change:** Use the new domain for the Let’s Encrypt live dir and for the self-signed fallback CN.

```diff
- LE_DIR=/etc/letsencrypt/live/cablogic.net
+ LE_DIR=/etc/letsencrypt/live/cyrusbavarian.com
```

```diff
-   -subj "/CN=cablogic.net" \
+   -subj "/CN=cyrusbavarian.com" \
```

---

## 3. Git ignore (`.gitignore`)

**Change:** Ignore the new domain’s private key path.

```diff
- letsencrypt/live/cablogic.net/privkey.pem
+ letsencrypt/live/cyrusbavarian.com/privkey.pem
```

---

## 4. Optional: local cert dir

If you have a local `letsencrypt/live/cablogic.net/` directory, either:

- Rename it to `letsencrypt/live/cyrusbavarian.com/`, or  
- Remove it and obtain new certs for `cyrusbavarian.com` (see step 5).

---

## 5. Obtain/renew cert for cyrusbavarian.com

Run certbot for the new domain (e.g. after bringing up the stack). Use your real email for expiry notices:

```bash
docker compose run --rm certbot certonly --webroot -w /var/www/certbot \
  -d cyrusbavarian.com -d www.cyrusbavarian.com
```

For non-interactive runs (e.g. cron or script):

```bash
docker compose run --rm certbot certonly --webroot -w /var/www/certbot \
  -d cyrusbavarian.com -d www.cyrusbavarian.com \
  --non-interactive --agree-tos --email your@email.com
```

**Note:** Port 80 must be reachable from the internet so Let's Encrypt can complete the HTTP-01 challenge. Ensure `cyrusbavarian.com` and `www.cyrusbavarian.com` DNS point to this host and that no firewall blocks port 80.

For renewal (e.g. cron):

```bash
docker-compose run --rm certbot renew
```

---

## Summary

| File / area              | Change                                      |
|--------------------------|---------------------------------------------|
| `conf/httpd-ssl.conf`    | `cablogic.net` → `cyrusbavarian.com` in cert paths |
| `scripts/prestart.sh`    | `LE_DIR` and `-subj /CN=...` → cyrusbavarian.com |
| `.gitignore`             | privkey path → cyrusbavarian.com            |
| Local `letsencrypt/live/`| Use or create `cyrusbavarian.com` dir       |
| Certbot                  | `certonly -d cyrusbavarian.com` / `renew`   |
