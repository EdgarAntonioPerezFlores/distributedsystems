variable "servers" {
  type = list(string)
  validation {
    condition     = length(distinct(var.servers)) == 3 && length(var.servers) == 3 && alltrue([for ip in var.servers : can(cidrnetmask("${ip}/32"))])
    error_message = "Introduce tres IPv4 distintas en el orden inicial, segundo y tercero."
  }
}
variable "ssh_user" { type = string }
variable "kubeconfig" { type = string }
variable "k3s_version" {
  type    = string
  default = "v1.33.5+k3s1"
}
