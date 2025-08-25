# Azure Multi-Cloud CI/CD Infrastructure Variables

# ============================================================================
# ENVIRONMENT VARIABLES
# ============================================================================

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "staging"
  
  validation {
    condition     = can(regex("^(dev|staging|prod)$", var.environment))
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US 2"
  
  validation {
    condition = contains([
      "East US", "East US 2", "West US", "West US 2", "West US 3",
      "Central US", "South Central US", "North Central US",
      "West Europe", "North Europe", "UK South", "UK West",
      "Southeast Asia", "East Asia", "Japan East", "Japan West",
      "Australia East", "Australia Southeast", "Brazil South",
      "Canada Central", "Canada East", "France Central",
      "Germany West Central", "India Central", "Korea Central",
      "Norway East", "South Africa North", "Switzerland North",
      "UAE North"
    ], var.location)
    error_message = "Location must be a valid Azure region."
  }
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "multicloud-cicd"
  
  validation {
    condition     = can(regex("^[a-z0-9-]{3,20}$", var.project_name))
    error_message = "Project name must be 3-20 characters long and contain only lowercase letters, numbers, and hyphens."
  }
}

# ============================================================================
# KUBERNETES VARIABLES
# ============================================================================

variable "kubernetes_version" {
  description = "Kubernetes version for AKS cluster"
  type        = string
  default     = "1.28.3"
  
  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.kubernetes_version))
    error_message = "Kubernetes version must be in semantic version format (e.g., 1.28.3)."
  }
}

variable "node_count" {
  description = "Number of AKS nodes"
  type        = number
  default     = 3
  
  validation {
    condition     = var.node_count >= 1 && var.node_count <= 100
    error_message = "Node count must be between 1 and 100."
  }
}

variable "vm_size" {
  description = "VM size for AKS nodes"
  type        = string
  default     = "Standard_D4s_v3"
  
  validation {
    condition = contains([
      "Standard_B2s", "Standard_B2ms", "Standard_B4ms",
      "Standard_D2s_v3", "Standard_D4s_v3", "Standard_D8s_v3",
      "Standard_D2s_v4", "Standard_D4s_v4", "Standard_D8s_v4",
      "Standard_E2s_v3", "Standard_E4s_v3", "Standard_E8s_v3",
      "Standard_F2s_v2", "Standard_F4s_v2", "Standard_F8s_v2"
    ], var.vm_size)
    error_message = "VM size must be a valid Azure VM size for AKS."
  }
}

# ============================================================================
# AUTO-SCALING VARIABLES
# ============================================================================

variable "enable_auto_scaling" {
  description = "Enable auto scaling for AKS cluster"
  type        = bool
  default     = true
}

variable "min_count" {
  description = "Minimum number of nodes for auto scaling"
  type        = number
  default     = 1
  
  validation {
    condition     = var.min_count >= 0 && var.min_count <= 50
    error_message = "Minimum count must be between 0 and 50."
  }
}

variable "max_count" {
  description = "Maximum number of nodes for auto scaling"
  type        = number
  default     = 10
  
  validation {
    condition     = var.max_count >= 1 && var.max_count <= 100
    error_message = "Maximum count must be between 1 and 100."
  }
}

# ============================================================================
# DATABASE VARIABLES
# ============================================================================

variable "postgresql_version" {
  description = "PostgreSQL version"
  type        = string
  default     = "15"
  
  validation {
    condition     = contains(["11", "12", "13", "14", "15"], var.postgresql_version)
    error_message = "PostgreSQL version must be one of: 11, 12, 13, 14, 15."
  }
}

variable "postgresql_sku_name" {
  description = "PostgreSQL SKU name"
  type        = string
  default     = "GP_Standard_D4s_v3"
  
  validation {
    condition = contains([
      "B_Standard_B1ms", "B_Standard_B2s",
      "GP_Standard_D2s_v3", "GP_Standard_D4s_v3", "GP_Standard_D8s_v3",
      "MO_Standard_E4s_v3", "MO_Standard_E8s_v3", "MO_Standard_E16s_v3"
    ], var.postgresql_sku_name)
    error_message = "PostgreSQL SKU must be a valid Azure Database for PostgreSQL SKU."
  }
}

variable "postgresql_storage_mb" {
  description = "PostgreSQL storage in MB"
  type        = number
  default     = 32768
  
  validation {
    condition     = var.postgresql_storage_mb >= 32768 && var.postgresql_storage_mb <= 16777216
    error_message = "PostgreSQL storage must be between 32768 MB (32 GB) and 16777216 MB (16 TB)."
  }
}

variable "backup_retention_days" {
  description = "Database backup retention in days"
  type        = number
  default     = 7
  
  validation {
    condition     = var.backup_retention_days >= 7 && var.backup_retention_days <= 35
    error_message = "Backup retention must be between 7 and 35 days."
  }
}

# ============================================================================
# REDIS VARIABLES
# ============================================================================

variable "redis_sku_name" {
  description = "Redis cache SKU name"
  type        = string
  default     = "Premium"
  
  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.redis_sku_name)
    error_message = "Redis SKU must be one of: Basic, Standard, Premium."
  }
}

variable "redis_family" {
  description = "Redis cache family"
  type        = string
  default     = "P"
  
  validation {
    condition     = contains(["C", "P"], var.redis_family)
    error_message = "Redis family must be C (Basic/Standard) or P (Premium)."
  }
}

variable "redis_capacity" {
  description = "Redis cache capacity"
  type        = number
  default     = 1
  
  validation {
    condition     = var.redis_capacity >= 0 && var.redis_capacity <= 6
    error_message = "Redis capacity must be between 0 and 6."
  }
}

# ============================================================================
# APPLICATION GATEWAY VARIABLES
# ============================================================================

variable "app_gateway_sku_name" {
  description = "Application Gateway SKU name"
  type        = string
  default     = "WAF_v2"
  
  validation {
    condition     = contains(["Standard_v2", "WAF_v2"], var.app_gateway_sku_name)
    error_message = "Application Gateway SKU must be Standard_v2 or WAF_v2."
  }
}

variable "app_gateway_capacity" {
  description = "Application Gateway capacity"
  type        = number
  default     = 2
  
  validation {
    condition     = var.app_gateway_capacity >= 1 && var.app_gateway_capacity <= 125
    error_message = "Application Gateway capacity must be between 1 and 125."
  }
}

# ============================================================================
# MONITORING VARIABLES
# ============================================================================

variable "log_retention_days" {
  description = "Log Analytics workspace retention in days"
  type        = number
  default     = 30
  
  validation {
    condition     = var.log_retention_days >= 30 && var.log_retention_days <= 730
    error_message = "Log retention must be between 30 and 730 days."
  }
}

variable "enable_container_insights" {
  description = "Enable Container Insights for AKS"
  type        = bool
  default     = true
}

variable "enable_azure_policy" {
  description = "Enable Azure Policy for AKS"
  type        = bool
  default     = true
}

variable "enable_key_vault_secrets_provider" {
  description = "Enable Key Vault secrets provider for AKS"
  type        = bool
  default     = true
}

# ============================================================================
# NETWORKING VARIABLES
# ============================================================================

variable "vnet_address_space" {
  description = "Virtual network address space"
  type        = list(string)
  default     = ["10.0.0.0/16"]
  
  validation {
    condition     = length(var.vnet_address_space) >= 1
    error_message = "At least one address space must be specified."
  }
}

variable "aks_subnet_prefix" {
  description = "AKS subnet address prefix"
  type        = list(string)
  default     = ["10.0.1.0/24"]
}

variable "app_gateway_subnet_prefix" {
  description = "Application Gateway subnet address prefix"
  type        = list(string)
  default     = ["10.0.2.0/24"]
}

variable "database_subnet_prefix" {
  description = "Database subnet address prefix"
  type        = list(string)
  default     = ["10.0.3.0/24"]
}

variable "service_cidr" {
  description = "Kubernetes service CIDR"
  type        = string
  default     = "172.16.0.0/16"
  
  validation {
    condition     = can(cidrhost(var.service_cidr, 0))
    error_message = "Service CIDR must be a valid CIDR block."
  }
}

variable "dns_service_ip" {
  description = "Kubernetes DNS service IP"
  type        = string
  default     = "172.16.0.10"
  
  validation {
    condition     = can(regex("^(?:[0-9]{1,3}\\.){3}[0-9]{1,3}$", var.dns_service_ip))
    error_message = "DNS service IP must be a valid IP address."
  }
}

# ============================================================================
# SECURITY VARIABLES
# ============================================================================

variable "enable_rbac" {
  description = "Enable Kubernetes RBAC"
  type        = bool
  default     = true
}

variable "enable_private_cluster" {
  description = "Enable private AKS cluster"
  type        = bool
  default     = false
}

variable "authorized_ip_ranges" {
  description = "Authorized IP ranges for AKS API server access"
  type        = list(string)
  default     = []
}

variable "key_vault_soft_delete_retention_days" {
  description = "Key Vault soft delete retention in days"
  type        = number
  default     = 7
  
  validation {
    condition     = var.key_vault_soft_delete_retention_days >= 7 && var.key_vault_soft_delete_retention_days <= 90
    error_message = "Key Vault soft delete retention must be between 7 and 90 days."
  }
}

variable "enable_purge_protection" {
  description = "Enable Key Vault purge protection"
  type        = bool
  default     = false
}

# ============================================================================
# TAGGING VARIABLES
# ============================================================================

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default = {
    Project     = "multi-cloud-cicd"
    Environment = "staging"
    ManagedBy   = "terraform"
    CostCenter  = "Engineering"
    Owner       = "DevOps-Team"
  }
  
  validation {
    condition     = length(var.tags) <= 50
    error_message = "Maximum of 50 tags are allowed per resource."
  }
}

variable "additional_tags" {
  description = "Additional tags to merge with default tags"
  type        = map(string)
  default     = {}
}
