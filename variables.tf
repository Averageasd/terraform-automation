variable "vpc_cidr" {
    type = string    
}

variable "public_cidrs" {
    type = list(string)
}

variable "azones" {
    type = list(string)
}

variable "private_cidrs" {
    type = list(string)
}

variable "access_ip" {
    type=string
    default = "0.0.0.0/0"
}