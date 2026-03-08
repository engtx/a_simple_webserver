#!/bin/sh
#
#
# this script is used to ensure that the letsencrypt live directory exists and that the fullchain.pem and privkey.pem files are present
# if they are not present, the script will generate a temporary self-signed certificate
#
# Recall: the certs are created using the certbot container and then are copied to this project's letsencrypt live / archive directory
# Recall: vscode does not always have permission to read the files created in the letsencrypt directory. look at it as root on the server.
# 
set -e




#LE_DIR=/etc/letsencrypt/live/cyrusbavarian.com
LE_DIR=/home/reallyslick/_GIT/certbot/letsencrypt/letsencrypt/live/cyrusbavarian.com

# Ensure letsencrypt live dir exists
mkdir -p "$LE_DIR"

# If fullchain missing or empty, try to seed from mounted /etc/ssl or generate temporary self-signed cert
if [ ! -s "$LE_DIR/fullchain.pem" ] || [ ! -s "$LE_DIR/privkey.pem" ]; then
  if [ -f /etc/ssl/mycert.crt ] && [ -f /etc/ssl/mycert.key ]; then
    cp /etc/ssl/mycert.crt "$LE_DIR/fullchain.pem"
    cp /etc/ssl/mycert.key "$LE_DIR/privkey.pem"
    echo "Seeded Let's Encrypt path with provided mycert.crt/mycert.key"
  else
    echo "No provided certs found; generating temporary self-signed cert"
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
      -subj "/CN=cyrusbavarian.com" \
      -keyout "$LE_DIR/privkey.pem" \
      -out "$LE_DIR/fullchain.pem"
  fi
fi

# Execute original entrypoint to start Apache
exec docker-php-entrypoint apache2-foreground
