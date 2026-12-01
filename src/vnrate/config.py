"""Đọc cấu hình từ biến môi trường.

Tác giả: Nguyễn Hồng Nhung
Tuần thực hiện: 2 (xem docs/PROJECT_PLAN.md).
"""

import os

REGION = os.environ.get("AWS_REGION", "us-east-1")
BUCKET = os.environ.get("BUCKET", "")
ATHENA_WORKGROUP = os.environ.get("ATHENA_WORKGROUP", "vnrate-pipeline")
