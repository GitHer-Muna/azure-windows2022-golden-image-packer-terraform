# Windows DevOps Golden Image Pipeline (Packer & Terraform)

This repository automates the creation, publishing, and deployment of a Windows Server 2022 Golden Image preloaded with **Git**, **Terraform**, and **Packer**.

The image is built via **HashiCorp Packer**, stored as a versioned image in **Azure Compute Gallery**, and deployed into test/production VMs using **HashiCorp Terraform**.

## Architecture Overview

The workflow consists of four sequential stages:
1. **Developer Workstation:** Active Azure CLI authentication (`az login`) initiates the Packer build.
2. **Packer Build (`rg-packer-build`):** Packer provisions a temporary `Standard_D2s_v3` Windows VM, installs the DevOps toolset using Chocolatey, and verifies Sysprep generalization before capture.
3. **Azure Compute Gallery (`rg-packer-gallery`):** The generalized image is captured as `win-golden-devops:1.0.3` in `gal_devops_images`. Temporary build resources are automatically deleted.
4. **Terraform Deployment (`rg-packer-build`):** Terraform fetches the same image version and provisions a VM with associated network, NSG, public IP, and managed boot diagnostics.

## Building and deploying an image

The gallery image definition `win-golden-devops` must exist and be configured for a generalized, generation 2 Windows image. Image versions cannot be overwritten: choose an unused version, pass it to Packer as `image_version`, and set the same Terraform variable before deploying. The default in both configurations is `1.0.3`.

From `packer/`, run `packer init .` and `packer build -var="subscription_id=<subscription-id>" -var="image_version=<unused-version>" .`. If Sysprep fails, inspect `C:\Windows\System32\Sysprep\Panther\setuperr.log` on the build VM; failed build resources may be cleaned up by Packer.

Copy `terraform/terraform.tfvars.example` to `terraform/terraform.tfvars` if it does not already exist. Set `image_version` to the version successfully published by Packer. Terraform prompts for `admin_password`; do not commit it, and protect Terraform state because it contains sensitive values. Resources use the selected resource group's location.

Run `terraform plan` from `terraform/` after the gallery version has published. Review the plan before applying: changing a VM's source image requires replacing the VM. An existing failed deployment may need separate state or resource recovery; do not delete it without reviewing the impact.

---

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