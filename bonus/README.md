# Inception-of-Things — bonus

Welcome to **Inception-of-Thing — bonus**, a self-contained Kubernetes-based deployment that integrates:

* **Docker** and **Kubernetes** (via **k3d**)
* **GitLab** (for source control and CI/CD)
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

The installation script will install `Docker`, `kubectl`, `k3d`, and `Helm` if they are not already installed on your system. You may be prompted to enter your sudo password during installation:

```bash
cd scripts
./install.sh
```

> [!WARNING]
> This script is designed for Ubuntu-based systems. If you’re using another distribution, the commands may differ.

### 3. Create the Cluster and Deploy Services

Once the dependencies are set up, run the `apply.sh` script to:

1. Create or recreate the local k3d cluster.
2. Set up namespaces and ingress routes for `dev.local`, `argocd.local`, and `gitlab.local`.
3. Install GitLab and ArgoCD inside the cluster.

```bash
./apply.sh
```

> [!NOTE]
> This will take some time as it pulls and configures various Docker images (GitLab, ArgoCD, etc.).

### 4. Import and Configure GitLab Project

If you want to automatically create a GitLab user and import a sample project from GitHub into your new GitLab instance, run:

```bash
./gitlab.sh
```

This script:

* Creates a new GitLab user with a randomly generated password.
* Creates (or retrieves) a project and imports its code from the specified GitHub URL.
* Configures Git credentials locally and pushes all code to your local GitLab instance.

---

## Accessing the Services

Once the scripts have run successfully, you can access the following services:

1. **GitLab**
   * URL: http://gitlab.local:8080
   * Admin User: Printed at the end of `apply.sh`
   * Additional User: Printed at the end of `gitlab.sh`
2. **ArgoCD**
   * URL: http://argocd.local:8080
   * Admin User: Printed at the end of `apply.sh`
3. **Sample Application** (if configured in app.yaml and recognized by ArgoCD)
   * URL: http://dev.local:8080

> [!IMPORTANT]
> The script appends entries to your hosts file, mapping the following hostnames to `127.0.0.1`:

```bash
127.0.0.1    dev.local
127.0.0.1    argocd.local
127.0.0.1    gitlab.local
```
