variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that contains the lab resources."
  type        = string
  default     = "rg-aks-devops-junction"
}

variable "location" {
  description = "Azure region. Keep this configurable because VM availability varies by subscription."
  type        = string
  default     = "centralus"
}

variable "cluster_name" {
  description = "AKS cluster name."
  type        = string
  default     = "aks-devops-junction"
}

variable "dns_prefix" {
  description = "DNS prefix for the AKS API endpoint."
  type        = string
  default     = "aksdevopsjunction"
}

variable "node_count" {
  description = "Number of nodes for the educational cluster."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 1 && var.node_count <= 3
    error_message = "node_count must be between 1 and 3 for this lab."
  }
}

variable "vm_size" {
  description = "Node VM size. Change it if the selected SKU is unavailable in your subscription/region."
  type        = string
  default     = "Standard_B2ps_v2"
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key used by AKS Linux nodes."
  type        = string
  default     = "~/.ssh/aks_devops_junction.pub"
}

variable "tags" {
  description = "Common resource tags."
  type        = map(string)
  default = {
    project     = "cloud-integrations-module-4"
    environment = "lab"
    managed_by  = "terraform"
  }
}
