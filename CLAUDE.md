# CLAUDE.md — vn_rate_lakehouse

Tác giả: Nguyễn Hồng Nhung

Lakehouse serverless trên AWS thu thập tỷ giá, giá vàng, lãi suất tiết kiệm hằng ngày (S3 + Iceberg + Athena, điều phối bằng Step Functions, hạ tầng bằng Terraform) và chatbot Bedrock trả lời bằng dữ liệu thật. Kế hoạch: `docs/PROJECT_PLAN.md` (bản Junior — đang làm). `docs/ROADMAP_ADVANCED.md` chỉ dùng khi được yêu cầu.

## Cách hỗ trợ

- Người làm là Data Engineer dưới 1 năm kinh nghiệm, đã quen SQL, ETL, mô hình hóa dữ liệu, chưa quen cloud. Không giảng lại kiến thức nền; giải thích phần riêng của cloud (IAM, chi phí, serverless, Iceberg) và so sánh với cách làm on-prem khi hữu ích.
- Trả lời, comment, tài liệu bằng tiếng Việt; tên biến/bảng/hàm/resource tiếng Anh snake_case.
- Mọi file code và tài liệu mới ghi tác giả: Nguyễn Hồng Nhung.

## Chỉ dùng

- AWS: IAM, S3, Lambda (Python 3.12, ngoài VPC), EventBridge Scheduler, Step Functions (Standard), Glue Data Catalog, Athena engine v3 (Iceberg), Bedrock, SNS, SSM Parameter Store, CloudWatch Logs, Budgets.
- Công cụ: Terraform, GitHub Actions (OIDC).
- Python: `requests`, `pandas`, `awswrangler`, `boto3`, `pydantic`, `pytest`, `streamlit`, `ruff`.

## Không dùng (trừ khi được yêu cầu)

DynamoDB, Strands Agents, AgentCore, Telegram, LLM trích xuất dữ liệu, dbt, S3 Tables, Glue Crawler, Glue ETL job, NAT Gateway, EC2, RDS, Redshift, EMR, MWAA, QuickSight, OpenSearch, API Gateway, Secrets Manager.

## Quy ước bắt buộc

- Sau tuần 1, mọi resource tạo bằng Terraform trong `infra/`; tiền tố `vnrate-`, tag `project=vn_rate_lakehouse`.
- Pipeline idempotent theo tham số `dt`: clean xóa đúng ngày rồi ghi lại; gold dùng `MERGE INTO`.
- `raw/` bất biến. Tên bảng, cột, grain theo mục 5 của `docs/PROJECT_PLAN.md`.
- Log dạng JSON; mỗi Lambda có unit test với `tests/fixtures/`.
- IAM quyền tối thiểu, mỗi Lambda một role; không commit secret, access key, `.tfstate`.

## Chatbot

- Streamlit local + Bedrock Converse API, vòng lặp tool calling tự viết.
- Tool: `get_best_rates`, `get_fx_and_gold`, `calc_interest`, `run_sql`.
- `run_sql`: một câu SELECT/WITH, chỉ schema `gold`, tự thêm `LIMIT 200`, role chỉ đọc, workgroup giới hạn 100 MB/query.
- LLM không tự tính toán; câu trả lời ghi ngày dữ liệu.

## Cấu trúc repo (đặt code đúng chỗ)

- `src/vnrate/parsers/`: hàm thuần bytes → DataFrame, không gọi AWS; test bằng `tests/fixtures/`.
- `src/vnrate/ingest/`: handler Lambda (tải → `raw/` → parse → validate → Iceberg `clean`).
- `src/vnrate/common/`: ghi raw, ghi Iceberg, chạy Athena, logging dùng chung.
- `sql/`: DDL, `MERGE` gold (đánh số thứ tự, tham số `{dt}`), DQ, bảo trì. Không viết SQL lẫn trong Python, trừ tool chatbot.
- `infra/`: Terraform; `infra/modules/lambda_function` dùng lại cho mọi Lambda; ASL ở `infra/statemachine/`.
- `sources/banks/<bank>.yaml`: cấu hình từng ngân hàng. `seeds/`: CSV cho dimension tĩnh.
- `chatbot/`: Streamlit + tool calling + `sql_guard.py` + `eval/`.
