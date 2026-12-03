# Authentik

Deploiement prevu : chart officiel lifechurch/authentik (ou goauthentik/helm).

Ordre de mise en place :
1. StorageClass truenas-nfs operationnelle (voir ../truenas-csi-values.yaml)
2. helm install authentik authentik/authentik -n authentik --create-namespace -f values.yaml
3. IngressRoute Traefik vers le service authentik (port 9000/9443)
4. DNS : A record auth.<domaine> -> IP LoadBalancer de Traefik
5. Redis : integre au chart (ou bitnami/redis en sidecar)
