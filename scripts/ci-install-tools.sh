
set -euo pipefail
HELM_VERSION="${HELM_VERSION:-v3.16.4}"
mkdir -p "$HOME/bin"
export PATH="$HOME/bin:$PATH"

az aks install-cli --install-location "$HOME/bin/kubectl" --kubelogin-install-location "$HOME/bin/kubelogin" >/dev/null

if [[ "${1:-}" == "helm" ]]; then
  curl -fsSL "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz" -o /tmp/helm.tgz
  python3 -c 'import tarfile; tarfile.open("/tmp/helm.tgz", "r:gz").extract("linux-amd64/helm", "/tmp")'
  mv /tmp/linux-amd64/helm "$HOME/bin/helm"
fi
kubectl version --client
