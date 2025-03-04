# Inception-of-Things

Welcome to **Inception-of-Things** — a multi-part journey exploring various Kubernetes setups, tooling, and workflows. This repository is divided into four parts (p1, p2, p3, and bonus), each showcasing a different approach or technology stack for container orchestration and CI/CD.

---

## Overview

In **Inception-of-Things**, we explore:

* **Vagrant**-based environments to provision and manage virtual machines.
* **k3s** and **k3d**, lightweight Kubernetes distributions, for local development.
* **Docker** and container orchestration basics.
* **GitOps** workflows with **ArgoCD**.
* *(Bonus)* Integrating **GitLab** within a local Kubernetes cluster for CI/CD.

Each part of the project builds on the previous ones or demonstrates a different approach, from a minimal cluster with no apps to a full-blown environment with continuous delivery pipelines.

---

## Project Descriptions

### Part 1 (p1)

* **Location**: [`./p1`](./p1)
* **Objective**: Spin up two Vagrant VMs with **k3s** installed. Demonstrates basic provisioning and cluster setup with **no application** deployed.
* **Key Points**:
  * Familiarize with Vagrant’s multi-VM approach.
  * Understand minimal Kubernetes deployment using k3s.
  * No additional scripts or manifests—just a cluster skeleton.

### Part 2 (p2)

* **Location**: [`./p2`](./p2)
* **Objective**: A single VM environment via Vagrant with **k3s** installed, and three sample apps (app1, app2, app3) are deployed automatically.
* **Key Points**:
  * Demonstrates how to bundle multiple applications in a single k3s node.
  * Uses simple `deployment.yaml`, `service.yaml`, and `ingress.yaml` for each app.
  * No external CI/CD—just statically applied manifests.

### Part 3 (p3)

* **Location**: [`./p3`](./p3)
* **Objective**: Local dev environment using **k3d** (Kubernetes in Docker) and **ArgoCD**, where application manifests are pulled from a [GitHub repository](https://github.com/lucas-ht/lhutt-iot-app).
* **Key Points**:
  * Introduces GitOps principles with ArgoCD.
  * No local GitLab; continuous delivery from GitHub directly.
  * Scripts for installation and applying resources.

### Bonus

* **Location**: [`./bonus`](./bonus)
* **Objective**: A full-blown environment with **k3d**, **GitLab**, and **ArgoCD**. A local GitLab instance provides source control and CI/CD pipelines, while ArgoCD handles deployments.
* **Key Points**:
  * Installs GitLab inside the k3d cluster for end-to-end code hosting, building, and deployment.
  * Creates a GitLab user and project, pulls code from a [GitHub repository](https://github.com/lucas-ht/lhutt-iot-app), and pushes it into the local GitLab.
  * Ideal for exploring advanced GitOps workflows, local CI/CD, and the synergy between GitLab and ArgoCD.

---

## Getting Started

Each part of the project has its own README.md with detailed steps on installation and usage. Typically, you’ll need:

* **Vagrant** (for parts 1 and 2, optionally for the part 3 and bonus if you use it).
* The dependencies are installed via a script for part 3 and bonus.
* Some basic knowledge of Kubernetes manifests.

To get started:

1. Pick a folder (p1, p2, p3, or bonus) that interests you.
2. Read the corresponding README.md for instructions.
3. Follow the steps to provision the VM(s) or environment.

> [!WARNING]
> The project is designed for Ubuntu-based systems. If you’re using another distribution, the commands/scripts may differ.
