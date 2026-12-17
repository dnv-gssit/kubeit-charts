#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "Usage: $0 [--dry-run] SUBSCRIPTION VAULT CERT_NAME INGRESS_FQDN RABBITMQ_CLUSTER NAMESPACE"
    echo "RABBITMQ_CLUSTER is the RabbitmqCluster resource name, including the tenant suffix."
    echo "Without --dry-run, Key Vault creates a certificate or a new version of an existing certificate."
}

dry_run=false
case ${1:-} in
    --dry-run) dry_run=true; shift ;;
    -h|--help) usage; exit 0 ;;
esac

if [[ $# -ne 6 ]]; then
    usage >&2
    exit 2
fi
for argument in "$@"; do
    if [[ -z $argument ]]; then
        usage >&2
        exit 2
    fi
done

subscription=$1
vault=$2
certificate=$3
hostname=${4%%.*}
domain=${4#*.}
if [[ $4 != ?*.?* || ${#4} -gt 64 ]]; then
    echo 'Provide a base ingress FQDN of at most 64 characters for the common name.' >&2
    exit 2
fi

policy=$(jq -n --arg host "$hostname" --arg domain "$domain" --arg service "$5" --arg namespace "$6" '
    {
        issuerParameters: {name: "Self"},
        keyProperties: {exportable: true, keyType: "RSA", keySize: 2048, reuseKey: false},
        secretProperties: {contentType: "application/x-pem-file"},
        x509CertificateProperties: {
            subject: "CN=\($host).\($domain)",
            subjectAlternativeNames: {dnsNames: [
                "\($host).\($domain)",
                "\($host).green.\($domain)",
                "\($host).blue.\($domain)",
                "\($service).\($namespace).svc",
                "*.\($service)-nodes.\($namespace).svc.cluster.local"
            ]},
            validityInMonths: 24
        }
    }')

if [[ $dry_run == true ]]; then
    printf '%s\n' "$policy"
    exit 0
fi

az keyvault certificate create --subscription "$subscription" --vault-name "$vault" \
    --name "$certificate" --policy "$policy" --query id --output tsv