#!/bin/bash

function install_docker() {
    info "Setting up Docker..."
    if docker > /dev/null 2>&1; then
        info "Docker is already installed. Skipping installation.\n"
        return 0
    fi

    info "Updating package list..."
    run sudo apt-get update || { error "APT update failed"; exit 1; }

    info "Installing dependencies..."
    run sudo apt-get install -y ca-certificates curl || { error "Failed to install dependencies"; exit 1; }

    info "Adding Docker keyring directory"
    sudo install -m 0755 -d /etc/apt/keyrings || { error "Failed to create Docker keyring directory"; exit 1; }

    info "Downloading Docker key"
    run sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc || { error "Failed to download Docker key"; exit 1; }

    info "Changing permissions for Docker key"
    sudo chmod a+r /etc/apt/keyrings/docker.asc

    info "Adding Docker repository to APT sources"
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
      $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

    info "Updating package list after adding Docker repository"
    run sudo apt-get update || { error "APT update failed"; exit 1; }

    info "Installing Docker"
    run sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin || { error "Failed to install Docker"; exit 1; }

    info "Changing permissions for Docker socket"
    sudo chmod 666 /var/run/docker.sock

    if docker > /dev/null 2>&1; then
        success "Docker installed successfully\n"
    else
        error "Docker installation failed."
        exit 1
    fi
}

function install_kubectl() {
    info "Setting up kubectl..."
    if kubectl > /dev/null 2>&1; then
        info "kubectl is already installed. Skipping installation.\n"
        return 0
    fi

    local temp_file=$(mktemp)

    info "Downloading kubectl..."
    run curl -fsSL -o "${temp_file}" https://dl.k8s.io/release/v1.32.0/bin/linux/amd64/kubectl || { error "Failed to download kubectl"; exit 1; }

    info "Installing kubectl"
    run sudo install -o root -g root -m 0755 "${temp_file}" /usr/local/bin/kubectl || { error "Failed to install kubectl"; exit 1; }

    if kubectl > /dev/null 2>&1; then
        success "kubectl installed successfully.\n"
    else
        error "kubectl installation failed."
        exit 1
    fi
}

function install_k3d() {
    info "Setting up k3d..."
    if k3d > /dev/null 2>&1; then
        info "k3d is already installed. Skipping installation.\n"
        return 0
    fi

    local temp_file=$(mktemp)

    info "Downloading k3d installation script..."
    run curl -fsSL -o "${temp_file}" https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh || { error "Failed to download k3d installation script."; exit 1; }

    info "Changing permissions for k3d installation script"
    chmod 700 "${temp_file}"

    info "Installing k3d..."
    run "${temp_file}" || { error "Failed to install k3d"; exit 1; }

    if k3d > /dev/null 2>&1; then
        success "k3d installed successfully.\n"
    else
        error "k3d installation failed."
        exit 1
    fi
}

function install_helm() {
    info "Setting up Helm..."
    if helm > /dev/null 2>&1; then
        info "Helm is already installed. Skipping installation."
        return 0
    fi

    local temp_file=$(mktemp)

    info "Downloading Helm installation script..."
    run curl -fsSL -o "${temp_file}" https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 || { error "Failed to download Helm installation script."; exit 1; }

    info "Changing permissions for Helm installation script"
    chmod 700 "${temp_file}"

    info "Installing Helm..."
    run "${temp_file}"

    if helm > /dev/null 2>&1; then
        success "Helm installed successfully."
    else
        error "Helm installation failed."
        exit 1
    fi
}

source ./format.sh --source-only

install_docker
install_kubectl
install_k3d
install_helm
