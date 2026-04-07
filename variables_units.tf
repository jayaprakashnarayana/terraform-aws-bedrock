variable "provisioned_model_units" {
  description = "Number of model units to allocate for provisioned throughput. Note: 1 unit is usually sufficient for testing but read AWS docs for capacity guarantees."
  type        = number
  default     = 1
}
