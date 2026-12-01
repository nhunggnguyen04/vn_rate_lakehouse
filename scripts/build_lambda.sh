#!/usr/bin/env bash
# Đóng gói src/vnrate thành dist/lambda.zip (dependency nặng dùng Lambda layer AWS SDK for pandas).
# Tác giả: Nguyễn Hồng Nhung
set -euo pipefail
rm -rf dist && mkdir -p dist/pkg
cp -r src/vnrate dist/pkg/
cp -r sources dist/pkg/
(cd dist/pkg && zip -qr ../lambda.zip .)
echo "Đã tạo dist/lambda.zip"
