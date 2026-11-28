#!/usr/bin/env bash
set -euo pipefail

SECRETS_DIR=${SECRETS_DIR:-.secrets}
KEY_FILE="${SECRETS_DIR}/sealed-secrets.key"
CERT_FILE="${SECRETS_DIR}/sealed-secrets.crt"
SECRET_PREFIX=sealed-secrets-key

fail() { echo "error: $*" >&2; exit 1; }

generate() {
  command -v openssl >/dev/null || fail "openssl is required"

  # Never overwrite an existing key pair
  if [ -e "$KEY_FILE" ] || [ -e "$CERT_FILE" ]; then
    fail "${SECRETS_DIR} already holds a key pair"
  fi

  # 4096-bit RSA key and a certificate valid for 10 years
  mkdir -p "$SECRETS_DIR"
  (umask 077 && openssl req -x509 -nodes -newkey rsa:4096 -keyout "$KEY_FILE" -out "$CERT_FILE" \
    -subj "/CN=sealed-secrets" -days 3650 2>/dev/null)
  echo "created ${KEY_FILE} and ${CERT_FILE}"
  echo "store both in your password manager now"
}

install_key() {
  command -v kubectl >/dev/null || fail "kubectl not found; run 'mise install'"
  command -v openssl >/dev/null || fail "openssl is required"
  [ -n "$context" ] || fail "usage: sealing-key.sh install --context <name>"
  [ -f "$KEY_FILE" ] && [ -f "$CERT_FILE" ] \
    || fail "no key pair in ${SECRETS_DIR}; run 'sealing-key.sh generate' or restore it from your password manager"

  # Named after the certificate, so a new pair is added beside the old one and the same pair is a no-op
  fingerprint=$(openssl x509 -in "$CERT_FILE" -noout -fingerprint -sha256)
  secret_name="${SECRET_PREFIX}-$(echo "${fingerprint#*=}" | tr -d ':' | cut -c1-8 | tr '[:upper:]' '[:lower:]')"

  # TLS secret labelled so the controller uses it as a sealing key
  kubectl --context "$context" -n kube-system create secret tls "$secret_name" \
    --cert "$CERT_FILE" --key "$KEY_FILE" --dry-run=client -o yaml \
    | kubectl --context "$context" label --local -f - sealedsecrets.bitnami.com/sealed-secrets-key=active -o yaml \
    | kubectl --context "$context" apply -f -

  # Fingerprint, to compare clusters
  echo "$fingerprint"
}

cmd=${1:-}
shift || true
context=""
while [ $# -gt 0 ]; do
  case "$1" in
    --context) context=${2:-}; shift 2 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

case "$cmd" in
  generate) generate ;;
  install) install_key ;;
  *) fail "usage: sealing-key.sh generate | install --context <name>" ;;
esac
