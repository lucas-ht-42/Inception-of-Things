#!/bin/bash

function create_cluster() {
    info "Deleting existing cluster"
    run k3d cluster delete --all || { error "Failed to delete existing cluster"; exit 1; }

    info "Creating cluster..."
    run k3d cluster create cluster    \
        --port '8080:80@loadbalancer' \
        --wait || { error "Failed to create cluster"; exit 1; }

    success "Cluster created successfully.\n"
}

function create_namespace() {
    info "Creating namespace..."

    kubectl create namespace dev
    kubectl create namespace argocd

    success "Namespaces created successfully.\n"
}

function apply_domain() {
    info "Creating domaines..."

    if ! grep -qF -- "dev.local" /etc/hosts; then
        echo "127.0.0.1       dev.local"    | sudo tee -a /etc/hosts
    fi
    if ! grep -qF -- "argocd.local" /etc/hosts; then
        echo "127.0.0.1       argocd.local"    | sudo tee -a /etc/hosts
    fi

    success "Domaines created successfully.\n"
}

function install_argocd() {
    info "Setting up ArgoCD..."

    CONFS=$(dirname "$0")/../confs

    info "Installing ArgoCD..."
    run kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml || { error "Failed to install ArgoCD"; exit 1; }

    info "Waiting for ArgoCD server to be ready..."
    run kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-server -n argocd --timeout=600s || { error "ArgoCD server failed to start"; exit 1; }

    info "Patching ArgoCD deployment to run in insecure mode"
    kubectl patch deployment argocd-server -n argocd --type='strategic' --patch '{
      "spec": {
        "template": {
          "spec": {
            "containers": [{
              "name": "argocd-server",
              "args": ["argocd-server", "--insecure"]
            }]
          }
        }
      }
    }'

    info "Apply ingress for ArgoCD"
    kubectl apply -f $CONFS/argocd/ingress.yaml

    info "Creating ArgoCD application"
    kubectl apply -f $CONFS/argocd/app.yaml

    success "ArgoCD installed successfully."

    ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
    important "Access ArgoCD at ${BOLD}http://argocd.local:8080${NO_COLOR}${MAGENTA} with username '${BOLD}admin${NO_COLOR}${MAGENTA}' and password '${BOLD}${ARGOCD_PASSWORD}${NO_COLOR}${MAGENTA}'."
    important "Access the application at ${BOLD}http://dev.local:8080${NO_COLOR}${MAGENTA}.\n"
}

source ./format.sh --source-only

create_cluster
create_namespace
apply_domain
install_argocd
