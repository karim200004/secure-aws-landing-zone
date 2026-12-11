output "production" {
  description = "Production VPC summary."
  value = {
    vpc_id               = module.production.vpc_id
    vpc_cidr             = module.production.vpc_cidr
    public_subnets       = module.production.public_subnet_ids
    private_app_subnets  = module.production.private_app_subnet_ids
    private_data_subnets = module.production.private_data_subnet_ids
    availability_zones   = module.production.availability_zones
  }
}

output "development" {
  description = "Development VPC summary."
  value = {
    vpc_id               = module.development.vpc_id
    vpc_cidr             = module.development.vpc_cidr
    public_subnets       = module.development.public_subnet_ids
    private_app_subnets  = module.development.private_app_subnet_ids
    private_data_subnets = module.development.private_data_subnet_ids
    availability_zones   = module.development.availability_zones
  }
}

output "sandbox" {
  description = "Sandbox VPC summary."
  value = {
    vpc_id               = module.sandbox.vpc_id
    vpc_cidr             = module.sandbox.vpc_cidr
    public_subnets       = module.sandbox.public_subnet_ids
    private_app_subnets  = module.sandbox.private_app_subnet_ids
    private_data_subnets = module.sandbox.private_data_subnet_ids
    availability_zones   = module.sandbox.availability_zones
  }
}
