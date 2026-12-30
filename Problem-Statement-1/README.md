# WiseCow deployment guide

The [upstream script](https://github.com/nyrahul/wisecow/tree/32b220c9deecb46d621f6c849599d838b39ad488)
is included unchanged with its Apache 2.0 license. Bash creates a FIFO named
`response` in the current directory. OpenBSD nc listens on TCP 4499, reads a
request and returns fortune output rendered by cowsay. No runtime variables
are required. The port is fixed, so there is no ConfigMap.

On Debian or Ubuntu install bash, coreutils, netcat-openbsd, cowsay, fortune-mod
and fortunes-min. From Problem-Statement-1 run the script in a private scratch
directory because it replaces any existing response file.

```bash
script="$PWD/wisecow-app/wisecow.sh"
(cd "$(mktemp -d)" && PATH="$PATH:/usr/games" bash "$script")
# In another terminal
curl -i http://localhost:4499
```

The single-stage image has no compile step. Kubernetes mounts an emptyDir at
/work for the FIFO, drops capabilities and runs UID 10001 with a read-only
root filesystem. Each replica handles one request at a time. HTTP probes test
the full handler. Bursts can hit the short interval between listeners.

## Local Kubernetes with verified TLS

Start here from Problem-Statement-1 in Bash with Docker, Kind, kubectl, Helm,
OpenSSL 1.1.1+ and curl. Use a fresh cluster for this exercise.

```bash
docker build -t wisecow:local .
kind create cluster --name cow
kind load docker-image wisecow:local --name cow
cd kubernetes
kubectl create namespace wisecow
kubectl set image --local -f deployment.yaml wisecow=wisecow:local -o yaml |
  kubectl -n wisecow apply -f -
kubectl -n wisecow apply -f service.yaml -f ingress.yaml
kubectl -n wisecow rollout status deployment/wisecow --timeout=180s
helm repo add traefik https://traefik.github.io/charts
helm install traefik traefik/traefik --set service.spec.type=ClusterIP --wait
tmp=$(mktemp -d)
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=wisecow.test \
  -addext subjectAltName=DNS:wisecow.test -keyout "$tmp/tls.key" -out "$tmp/tls.crt"
kubectl -n wisecow create secret tls wisecow-tls --key="$tmp/tls.key" --cert="$tmp/tls.crt"
rm "$tmp/tls.key"
kubectl port-forward svc/traefik 8443:443 &
forward=$!
sleep 5
curl --cacert "$tmp/tls.crt" --resolve wisecow.test:8443:127.0.0.1 https://wisecow.test:8443/
kill "$forward"
```

After the demo remove only this disposable cluster with `kind delete cluster --name cow`.

## Public endpoint

Use a separate reachable cluster with Traefik (class traefik, entrypoints web
and websecure), cert-manager including CRDs, and a wisecow namespace. Point
public DNS A/AAAA records to the load balancer. Allow TCP 80 for ACME HTTP-01
and 443 for HTTPS. The application route only uses websecure. TLS terminates
at Traefik. The internal Service carries HTTP.

From kubernetes/ set HOST and EMAIL to your real DNS name and ACME contact.
An administrator applies the cluster-wide issuer once. Use a fresh namespace
without a self-signed secret. Confirm the intended cluster before applying.

```bash
kubectl config current-context
kubectl create namespace wisecow
sed "s/admin@example.com/${EMAIL:?}/g" cert-manager/clusterissuer.yaml | kubectl apply -f -
sed "s/wisecow.test/${HOST:?}/g" cert-manager/certificate.yaml | kubectl -n wisecow apply -f -
kubectl -n wisecow wait --for=condition=Ready certificate/wisecow --timeout=10m
kubectl -n wisecow apply -f deployment.yaml -f service.yaml
sed "s/wisecow.test/$HOST/g" ingress.yaml | kubectl -n wisecow apply -f -
kubectl -n wisecow rollout status deployment/wisecow
curl -fsS "https://$HOST/"
```

The sample deployment uses the GHCR main tag for bootstrap. Ensure the package
is readable first. For private packages provision a pull secret outside Git
and attach it to the namespace's default service account. CD selects the
commit tag. Check `kubectl -n wisecow describe challenge` for ACME failures.
See the [pipeline setup](../README.md#github-actions) before enabling CD.
