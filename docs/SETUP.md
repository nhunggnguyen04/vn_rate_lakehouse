# Hướng dẫn dựng dự án từ đầu

Tác giả: Nguyễn Hồng Nhung

> Cập nhật dần theo từng tuần. Mục tiêu: người khác (hoặc chính bạn ở tài khoản AWS mới) làm theo là dựng lại được toàn bộ.

## 1. Chuẩn bị tài khoản AWS (tuần 1)

- [ ] Tạo tài khoản, bật MFA cho root
- [ ] Tạo IAM user, cấu hình `aws configure --profile vnrate`
- [ ] Tạo AWS Budgets $1/$5/$10

## 2. Dựng hạ tầng

```bash
cp infra/terraform.tfvars.example infra/terraform.tfvars   # điền giá trị
make plan
make apply
```

## 3. Nạp dữ liệu seed

TODO

## 4. Chạy pipeline lần đầu

TODO

## 5. Chạy chatbot

TODO
