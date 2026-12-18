#!/bin/bash
# Usage: ./mkkeys.sh <output-dir>   (creates a dev CA + one signing cert)
set -euo pipefail
OUT="${1:?output dir}"; ORG="Victor Dev"
[ -e "$OUT" ] && { echo "$OUT exists, refusing to overwrite"; exit 1; }
mkdir -p "$OUT"/{private,certs}; cd "$OUT"
touch index.txt; echo 01 > serial
cat > openssl.cnf <<'CNF'
[ ca ]
default_ca = CA_default
[ CA_default ]
dir = .
database = $dir/index.txt
new_certs_dir = $dir/certs
certificate = $dir/ca.cert.pem
serial = $dir/serial
private_key = $dir/private/ca.key.pem
default_startdate = 19700101000000Z
default_enddate = 99991231235959Z
default_md = sha256
policy = policy_any
email_in_dn = no
copy_extensions = none
[ policy_any ]
organizationName = match
commonName = supplied
[ req ]
default_bits = 4096
distinguished_name = dn
encrypt_key = no
default_md = sha256
prompt = no
[ dn ]
commonName = unused
[ v3_ca ]
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer:always
basicConstraints = critical,CA:TRUE
keyUsage = critical,keyCertSign,cRLSign
[ v3_leaf ]
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer:always
basicConstraints = CA:FALSE
keyUsage = critical,digitalSignature
CNF
export OPENSSL_CONF=$PWD/openssl.cnf
openssl req -newkey rsa:4096 -keyout private/ca.key.pem -out ca.csr.pem -subj "/O=$ORG/CN=$ORG RAUC CA"
openssl ca -batch -selfsign -extensions v3_ca -in ca.csr.pem -out ca.cert.pem -keyfile private/ca.key.pem
openssl req -newkey rsa:4096 -keyout private/dev-1.key.pem -out dev-1.csr.pem -subj "/O=$ORG/CN=$ORG Signing 1"
openssl ca -batch -extensions v3_leaf -in dev-1.csr.pem -out dev-1.cert.pem
chmod 600 private/*.pem
echo "Done. CA: $PWD/ca.cert.pem  cert: $PWD/dev-1.cert.pem  key: $PWD/private/dev-1.key.pem"
