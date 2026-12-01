#!/bin/sh
# Writes the self-signed HTTPS certificate Caddy serves: caddy/certs/site.crt and site.key, valid for 10 years.
# Run it on the server from the repo root before the first `docker compose up`, and again if SITE_ADDRESS changes:
#   sh caddy/make-cert.sh              (uses SITE_ADDRESS from .env)
#   sh caddy/make-cert.sh 192.168.1.50 (or pass the address)
# Running it again makes a new certificate, so each browser warns once more.
set -eu

addr="${1:-$(sed -n 's/^SITE_ADDRESS=//p' .env 2>/dev/null | tr -d "\"'\r")}"
[ -n "$addr" ] || { echo "No address: set SITE_ADDRESS in .env or pass it as the first argument." >&2; exit 1; }

case "$addr" in
	*[!0-9.]*) san="DNS:$addr" ;;
	*) san="IP:$addr" ;;
esac

mkdir -p caddy/certs
# CA:FALSE matters: Firefox won't let you accept the risk for a self-signed certificate marked as a CA.
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 3650 \
	-keyout caddy/certs/site.key -out caddy/certs/site.crt \
	-subj "/CN=$addr" \
	-addext "subjectAltName=$san" \
	-addext "basicConstraints=critical,CA:FALSE" \
	-addext "keyUsage=critical,digitalSignature" \
	-addext "extendedKeyUsage=serverAuth"
chmod 600 caddy/certs/site.key

echo "Made caddy/certs/site.crt for $addr:"
openssl x509 -in caddy/certs/site.crt -noout -enddate -fingerprint -sha256
