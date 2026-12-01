# Biến đầu vào
# Tác giả: Nguyễn Hồng Nhung
# Tuần thực hiện: 1

variable "region" {
  description = "AWS region (chọn region có Bedrock)"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Tên dự án, dùng cho tag"
  type        = string
  default     = "vn_rate_lakehouse"
}

variable "owner" {
  description = "Chủ dự án"
  type        = string
  default     = "Nguyen Hong Nhung"
}

variable "bucket_name" {
  description = "Tên S3 bucket cho data lake (duy nhất toàn cầu, chỉ chữ thường và dấu gạch ngang)"
  type        = string
}

variable "alert_email" {
  description = "Email nhận cảnh báo chi phí và lỗi pipeline"
  type        = string
}
