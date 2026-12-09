# Amazon Linux 2023 の最新 AMI
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_launch_template" "app" {
  name_prefix   = "${local.name}-"
  image_id      = data.aws_ssm_parameter.al2023.insecure_value
  instance_type = var.instance_type

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2.name
  }

  vpc_security_group_ids = [aws_security_group.app.id]

  metadata_options {
    http_tokens                 = "required" # IMDSv2 のみ
    http_put_response_hop_limit = 2
  }

  monitoring {
    enabled = true
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh.tftpl", {
    region = var.region
  }))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${local.name}-app"
    }
  }
}

resource "aws_autoscaling_group" "app" {
  name                      = local.name
  vpc_zone_identifier       = module.vpc.private_subnets
  min_size                  = var.asg_min
  max_size                  = var.asg_max
  desired_capacity          = var.asg_desired
  target_group_arns         = [aws_lb_target_group.app.arn]
  health_check_type         = var.asg_health_check_type
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${local.name}-app"
    propagate_at_launch = true
  }

  lifecycle {
    # CodeDeploy が ASG にライフサイクルフックを追加するが、Terraform では管理しない
    ignore_changes = [desired_capacity]
  }
}
