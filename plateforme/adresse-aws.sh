#!/usr/bin/env bash
# Donne a une application son adresse publique sur AWS :
#   http://<application>.<domaine>, le domaine etant dans plateforme/domaine-aws
# Appele par le pipeline commun : l'application ne choisit pas son adresse.
# Usage, depuis la racine du depot :
#   plateforme/adresse-aws.sh <application> <dossier aws> <service>
set -euo pipefail

app=$1
dossier=$2
service=$3
domaine=$(tr -d '[:space:]' < plateforme/domaine-aws)
[[ "$domaine" =~ ^[a-z0-9-]+(\.[a-z0-9-]+)+$ ]] || { echo "Domaine invalide : $domaine"; exit 1; }

cat > "$dossier/ingress.yaml" <<YAML
# Adresse publique, ecrite par la plateforme (plateforme/adresse-aws.sh).
# Traefik, la porte d'entree du serveur, envoie cette adresse vers l'application.
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: $app
  labels:
    app: $app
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
