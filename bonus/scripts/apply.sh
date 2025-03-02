#!/bin/bash

function create_cluster() {
    info "Deleting existing cluster"
    run k3d cluster delete --all || { error "Failed to delete existing cluster"; exit 1; }

    info "Creating cluster..."
    run k3d cluster create cluster \
        --port '8080:80@loadbalancer' \
        --wait || { error "Failed to create cluster"; exit 1; }

    success "Cluster created successfully.\n"
}

function create_namespace() {
    info "Creating namespace..."

    kubectl create namespace dev
    kubectl create namespace argocd
    kubectl create namespace gitlab

    success "Namespaces created successfully.\n"
}

function apply_domain() {
    info "Creating domaines..."

    echo "127.0.0.1       dev.local"    | sudo tee -a /etc/hosts
    echo "127.0.0.1       argocd.local" | sudo tee -a /etc/hosts
    echo "127.0.0.1       gitlab.local" | sudo tee -a /etc/hosts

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
    warn "Access ArgoCD at ${BOLD}http://argocd.local:8080${NO_COLOR}${YELLOW} with username '${BOLD}admin${NO_COLOR}${YELLOW}' and password '${BOLD}${ARGOCD_PASSWORD}${NO_COLOR}${YELLOW}'."
    warn "Access the application at ${BOLD}http://dev.local:8080${NO_COLOR}${YELLOW}.\n"
}

function install_gitlab() {
    info "Setting up GitLab..."

    CONFS=$(dirname "$0")/../confs

    info "Adding GitLab Helm repository"
    run helm repo add gitlab https://charts.gitlab.io || { error "Failed to add GitLab Helm repository"; exit 1; }
    run helm repo update || { error "Failed to update Helm repositories"; exit 1; }

    info "Installing GitLab..."
    run helm upgrade -i gitlab gitlab/gitlab -f $CONFS/gitlab/values.yaml -n gitlab || { error "Failed to install GitLab"; exit 1; }

    info "Waiting for GitLab pods to be ready..."
    run kubectl wait --for=condition=ready pod -l gitlab.com/webservice-name=default -n gitlab --timeout=900s || { error "GitLab server failed to start"; exit 1; }

    info "Apply external ingress for GitLab"
    kubectl apply -f $CONFS/gitlab/ingress.yaml

    success "GitLab installed successfully."

    GITLAB_PASSWORD=$(kubectl get secret gitlab-gitlab-initial-root-password -n gitlab -o jsonpath="{.data.password}" | base64 -d)
    warn "Access GitLab at ${BOLD}http://gitlab.local:8080${NO_COLOR}${YELLOW} with username '${BOLD}root${NO_COLOR}${YELLOW}' and password '${BOLD}${GITLAB_PASSWORD}${NO_COLOR}${YELLOW}'."
}

source ./format.sh --source-only

create_cluster
create_namespace
apply_domain
install_argocd
install_gitlab
