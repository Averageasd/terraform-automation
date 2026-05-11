resource "aws_vpc" "ng_vpc" {
    cidr_block = var.vpc_cidr
    enable_dns_hostnames = true
    enable_dns_support = true 
    tags = {
        Name = "ng_vpc"

    }
}

resource "aws_internet_gateway" "ng_internet_gateway" {
    vpc_id = aws_vpc.ng_vpc.id

    tags = {
      Name = "ng_igw"
    }
}

resource "aws_route_table" "ng_rt_table" {
  vpc_id = aws_vpc.ng_vpc.id

  tags = {
    Name = "ng_public"
  }
}

# has route that connects to internet directly
resource "aws_route" "default_route" {
  route_table_id = aws_route_table.ng_rt_table.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id = aws_internet_gateway.ng_internet_gateway.id
}

resource "aws_subnet" "ng_public_subnet" {
    vpc_id = aws_vpc.ng_vpc.id
    cidr_block =  "10.0.1.0/24"
    map_public_ip_on_launch = true
    availability_zone = "us-east-1a"
}

resource "aws_route_table_association" "public_rt_association" {
    subnet_id = aws_subnet.ng_public_subnet.id
    route_table_id = aws_route_table.ng_rt_table.id
}

resource "aws_security_group" "ng_web_sg" {
  vpc_id = aws_vpc.ng_vpc.id
  
  // allow ssh and browser access (port 22 and 80 respectively)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "static_web_ec2" {
  ami           = "ami-0eb38b817b93460ac"
  instance_type = "t2.small"
  key_name   = "nodejs-test-keypair"
  subnet_id              = aws_subnet.ng_public_subnet.id
  vpc_security_group_ids = [aws_security_group.ng_web_sg.id]
  associate_public_ip_address = true
  tags = {
    Name = "terraform-web-tier"
  }
}

resource "null_resource" "setup" {
  depends_on = [aws_instance.static_web_ec2]
  
  # trigger when node.js code changes
  triggers = {
    app_hash = filemd5("app.js")
  }

  connection {
    type        = "ssh"
    host        = aws_instance.static_web_ec2.public_ip
    user        = "ec2-user"
    private_key = file("nodejs-test-keypair.pem")
  }

  # create folders inside EC2 and install nodejs 
  provisioner "remote-exec" {
    inline = [
      "sudo yum update -y",
      "curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -",
      "sudo yum install -y nodejs",
      "sudo npm install -g pm2",
      "rm -rf /home/ec2-user/app",
      "mkdir -p /home/ec2-user/app"
    ]
  }
}

resource "null_resource" "deploy_app" {

  depends_on = [null_resource.setup]

  triggers = {
    app_hash = filemd5("app.js")
  }

  connection {
    type        = "ssh"
    host        = aws_instance.static_web_ec2.public_ip
    user        = "ec2-user"
    private_key = file("nodejs-test-keypair.pem")
  }

  provisioner "file" {
    source      = "app.js"
    destination = "/home/ec2-user/app/app.js"
  }

  provisioner "file" {
    source      = "package.json"
    destination = "/home/ec2-user/app/package.json"
  }

  provisioner "remote-exec" {
    inline = [
      "cd /home/ec2-user/app",

      # install only app dependencies
      "npm install express cors",

      # restart app safely
      "pm2 delete backend || true",
      "pm2 start app.js --name backend"
    ]
  }
}

output "public_ip" {
  value = aws_instance.static_web_ec2.public_ip
}