# Inception-of-Things — part 3

Welcome to **Inception-of-Thing — part 3**, a self-contained Kubernetes-based deployment that integrates:

* **Docker** and **Kubernetes** (via **k3d**)
* **ArgoCD** (for continuous delivery of the application)
* A sample application that demonstrates end-to-end GitOps

This part includes a **Vagrantfile** to quickly provision a local Ubuntu virtual machine with all the scripts and configurations needed to run the entire system.

## Installation & Setup

### 1. Clone the Repository

```bash
git clone https://github.com/lucas-ht/Inception-of-Things.git
cd Inception-of-Things/bonus
```

### 2. Run the Installation Script

The installation script will install `Docker`, `kubectl` and `k3d` if they are not already installed on your system. You may be prompted to enter your sudo password during installation:

```bash
cd scripts
./install.sh
```

> [!WARNING]
> This script is designed for Ubuntu-based systems. If you’re using another distribution, the commands may differ.

### 3. Create the Cluster and Deploy Services

Once the dependencies are set up, run the `apply.sh` script to:

1. Create or recreate the local k3d cluster.
2. Set up namespaces and ingress routes for `dev.local` and `argocd.local`.
3. Install ArgoCD inside the cluster.

```bash
./apply.sh
```

> [!NOTE]
> This will take some time as it pulls and configures various Docker images (ArgoCD, etc.).

---

## Accessing the Services

Once the scripts have run successfully, you can access the following services:

1. **ArgoCD**
   * URL: http://argocd.local:8080
   * Admin User: Printed at the end of `apply.sh`
2. **Sample Application** (if configured in app.yaml and recognized by ArgoCD)
   * URL: http://dev.local:8080

> [!IMPORTANT]
> The script appends entries to your hosts file, mapping the following hostnames to `127.0.0.1`:

```bash
127.0.0.1    dev.local
127.0.0.1    argocd.local
```
