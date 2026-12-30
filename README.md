# AccuKnox DevOps practical assessment

[![WiseCow CI](https://github.com/ummadisettycharansai/accuknox-devops-practical-assessment/actions/workflows/ci-cd.yaml/badge.svg)](https://github.com/ummadisettycharansai/accuknox-devops-practical-assessment/actions/workflows/ci-cd.yaml)

**Problem 1** packages the [WiseCow Bash server](https://github.com/nyrahul/wisecow)
as a non-root Debian image and delivers it to Kubernetes.
**Problem 2** provides independent Linux resource and HTTP availability checks.

```mermaid
flowchart LR
  Client -->|HTTPS 443| Traefik
  Traefik -->|HTTP 80| Service
  Service -->|4499| A[WiseCow pod A]
  Service -->|4499| B[WiseCow pod B]
  CM[cert-manager] --> Secret[TLS secret] --> Traefik
  GitHub --> Tests[Docker and Kind tests] -->|main| GHCR
  GHCR -->|optional CD| Deployment
  Deployment --> A
  Deployment --> B
```

## Repository map

| Path | Contents |
| --- | --- |
| [Problem-Statement-1](Problem-Statement-1/) | Dockerfile, .dockerignore, deployment guide and wisecow-app with source and license |
| [kubernetes](Problem-Statement-1/kubernetes/) | Deployment, Service, Ingress and cert-manager issuer and certificate |
| [.github/workflows](.github/workflows/) | Root-level ci-cd.yaml for both problems |
| [Problem-Statement-2](Problem-Statement-2/) | system-health-monitor and application-health-checker with usage guides |
| [screenshots](screenshots/) | Evidence guide |
| Root | README, Git exclusions and LF line-ending rules |

## Install and run

Use Git, Docker with Linux containers, curl and Bash on Linux or WSL.
Install procps, awk and coreutils for the resource monitor.

```bash
git clone https://github.com/ummadisettycharansai/accuknox-devops-practical-assessment.git
cd accuknox-devops-practical-assessment
docker build -t wisecow:local Problem-Statement-1
docker run --rm -d --name cow -p 127.0.0.1:4499:4499 wisecow:local
sleep 1
curl -i http://127.0.0.1:4499/
sleep 1
Problem-Statement-2/application-health-checker/app_checker.sh http://127.0.0.1:4499/
docker stop cow
Problem-Statement-2/system-health-monitor/health_monitor.sh
```

## Kubernetes and TLS

With Kind and kubectl installed, run from the repository root in Bash.

```bash
kind create cluster --name assessment
kind load docker-image wisecow:local --name assessment
cd Problem-Statement-1/kubernetes
kubectl set image --local -f deployment.yaml wisecow=wisecow:local -o yaml | kubectl apply -f -
kubectl apply -f service.yaml -f ingress.yaml
kubectl rollout status deployment/wisecow --timeout=180s
kubectl get pods,svc,ingress
kubectl port-forward svc/wisecow 8080:80
```

In a second terminal run `curl -i http://localhost:8080`. This checks HTTP.
For HTTPS follow the [complete standalone TLS guide](Problem-Statement-1/README.md)
with Helm and OpenSSL. It covers local trust, Traefik, DNS and Let's Encrypt.

## GitHub Actions

Push and pull request runs validate Bash, exercise Docker and deploy into a
temporary Kind cluster. The workflow tests Service access, checks cert-manager
resources against CRDs and verifies the cow through Traefik with a temporary
certificate. Main pushes transfer the tested image to a separate publish job
using an artifact. Only that job has packages write access. It uses GitHub's
automatic token to publish `ghcr.io/ummadisettycharansai/accuknox-devops-practical-assessment`
with the commit SHA and main tags. Package visibility is separate from repository visibility.

To enable persistent deployment after public TLS bootstrap:

1. Create a GitHub environment named production restricted to main. Configure
   its secret KUBE_CONFIG_B64 with a base64-encoded, self-contained kubeconfig
   for an API endpoint reachable from the runner. Use a dedicated identity
   scoped to wisecow with get/list/watch/create/update/patch on deployments,
   services and ingresses. Avoid admin credentials. Rotate access before expiry.
2. From a trusted Bash terminal with GitHub CLI authenticated, use
   `base64 -w0 < /secure/path/deploy.kubeconfig | gh secret set KUBE_CONFIG_B64 --env production`.
   Never print the encoded value or commit the file.
3. Under Settings → Secrets and variables → Actions → Variables set repository
   WISECOW_HOST to the certificate hostname and DEPLOY_ENABLED to true.
   Confirm image pull access, then push to main. Inspect rollout and HTTPS
   steps in Actions. Leave the flag unset to skip persistent deployment.

## Testing and screenshots

Run from the root after the Docker demo.

```bash
shellcheck Problem-Statement-2/*/*.sh
PROCESS_LIMIT=0 Problem-Statement-2/system-health-monitor/health_monitor.sh
TIMEOUT=2 Problem-Statement-2/application-health-checker/app_checker.sh http://127.0.0.1:1
```

Local validation returned HTTP 200 and cow markup for both upstream and Docker.
ShellCheck passed. Ubuntu WSL reported a warning for 36 processes against
limit 0. Loopback checks returned UP for 200, DOWN for 404 and DOWN with
000 for a refused connection. Both negative examples above intentionally exit 1.

See [evidence capture guidance](screenshots/) and [live workflow logs](https://github.com/ummadisettycharansai/accuknox-devops-practical-assessment/actions).
No production deployment or public certificate is claimed.

## Troubleshooting

* Connection reset immediately after a response can occur while netcat restarts.
  Pause between requests. Inspect `docker logs cow` for startup errors.
* For stalled pods inspect `kubectl describe pods` and verify image pull access.
  For Service failures check `kubectl get endpointslices` and readiness.
* For TLS errors compare the requested hostname with the Ingress and certificate
  DNS names, then check the secret in the same namespace.

## Future improvements

Pin external actions and base images to reviewed digests, add image signing,
and load-test the sequential upstream listener before increasing traffic.
