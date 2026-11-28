# Resource budget

Memory and CPU for the server (a Raspberry Pi 5 with 16 GB of RAM). Requests and limits come from each component's values. Usage is what `kubectl top pods` reported on an idle local cluster.

| Component | CPU request | Memory request | Memory limit | Memory in use |
|---|---|---|---|---|
| Argo CD (5 pods) | 250m | 640Mi | 1408Mi | 525Mi |
| Sealed Secrets | 10m | 32Mi | 128Mi | 34Mi |
| Traefik | 25m | 32Mi | 128Mi | 42Mi |
| cloudflared (2 pods) | 20m | 64Mi | 256Mi | 40Mi |
| Postgres (dyfal-donc) | 25m | 64Mi | 512Mi | 22Mi |
| dyfal-donc api | 50m | 112Mi | 384Mi | 97Mi |
| dyfal-donc tts | 100m | 320Mi | 768Mi | 337Mi after speaking |
| dyfal-donc web | 50m | 64Mi | 256Mi | 54Mi |

k3s itself and its system pods are not included yet.
