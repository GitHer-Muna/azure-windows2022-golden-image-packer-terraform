# Windows DevOps Golden Image Pipeline (Packer & Terraform)

This repository automates the creation, publishing, and deployment of a Windows Server 2022 Golden Image preloaded with **Git**, **Terraform**, and **Packer**.

The image is built via **HashiCorp Packer**, stored as a versioned image in **Azure Compute Gallery**, and deployed into VMs using **HashiCorp Terraform**.

## Architecture Overview

The pipeline follows four stages:

1. Developer Workstation: Authenticates with Azure CLI and triggers the Packer build.

2. Packer Build (rg-packer-build): Creates a temporary Windows Server 2022 VM, installs Git, Terraform, and Packer using Chocolatey, and generalizes the image with Sysprep.

3. Azure Compute Gallery (rg-packer-gallery): Stores the generalized image as a versioned image in gal_devops_images.

4. Terraform Deployment (rg-packer-build): Uses the published image to provision a Windows VM with networking and supporting Azure resources.

5. Cleanup: terraform destroy removes the Terraform-managed VM and associated networking resources. The Azure Compute Gallery image is retained.

## Directory Structure

```text

├── .gitignore
├── README.md
├── docs/
│   └── architecture.png
├── packer/
│   ├── windows-golden.pkr.hcl
│   └── scripts/
│       └── install-devops-tools.ps1
└── terraform/
    ├── main.tf
    ├── outputs.tf
    ├── providers.tf
    ├── terraform.tfvars.example
    └── variables.tf
```