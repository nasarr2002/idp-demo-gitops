#!/usr/bin/env bash
# Donne a une application son adresse sur la plateforme locale :
#   http://<application>.<domaine>, le domaine etant dans plateforme/domaine-local
# Appele par le pipeline commun : l'application ne choisit pas son adresse.
# Usage, depuis la racine du depot :
#   plateforme/adresse-locale.sh <application> <dossier local> <service>
set -euo pipefail

app=$1
dossier=$2
service=$3
domaine=$(tr -d '[:space:]' < plateforme/domaine-local)
[[ "$domaine" =~ ^[a-z0-9-]+(\.[a-z0-9-]+)+$ ]] || { echo "Domaine invalide : $domaine"; exit 1; }

cat > "$dossier/ingress.yaml" <<YAML
# Adresse locale, ecrite par la plateforme (plateforme/adresse-locale.sh).
# Traefik, la porte d'entree de K3s, envoie cette adresse vers l'application.
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: $app-idp-local
  labels:
    app: $app
  annotations:
    # Un cluster sans Traefik (Kind) ne doit pas attendre cette adresse
    argocd.argoproj.io/ignore-healthcheck: "true"
spec:
  ingressClassName: traefik
  rules:
    - host: $app.$domaine
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: $service
                port:
                  number: 80
YAML

k="$dossier/kustomization.yaml"
grep -q '^  - ingress.yaml' "$k" || sed -i 's/^resources:\(\r\?\)$/resources:\n  - ingress.yaml\1/' "$k"
grep -q '^  - ingress.yaml' "$k"
