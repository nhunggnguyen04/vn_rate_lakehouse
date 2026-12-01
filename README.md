# vn_rate_lakehouse

Tác giả: Nguyễn Hồng Nhung

Lakehouse serverless trên AWS thu thập **lãi suất tiết kiệm, tỷ giá, giá vàng** Việt Nam hằng ngày, mô hình hóa thành star schema, và **chatbot dùng LLM (Amazon Bedrock)** trả lời câu hỏi bằng dữ liệu thật.

> Trạng thái: đang xây dựng — tuần 1/7. Kế hoạch chi tiết: [`docs/PROJECT_PLAN.md`](docs/PROJECT_PLAN.md).

## Kiến trúc

```mermaid
flowchart LR
    EB[EventBridge Scheduler] --> SF[Step Functions]
    SF --> L[Lambda ingest × 4]
    L --> RAW[S3 raw/]
    L --> CLEAN[Iceberg clean]
    SF --> ATH[Athena MERGE]
    ATH --> GOLD[Iceberg gold<br/>star schema]
    SF -. lỗi .-> SNS[SNS email]
    UI[Chatbot Streamlit] <--> BR[Bedrock]
    UI <--> GOLD
```

## Công nghệ

AWS: IAM · S3 · Lambda · EventBridge Scheduler · Step Functions · Glue Data Catalog · Athena (Iceberg) · Bedrock · SNS · CloudWatch · Budgets
Công cụ: Terraform · GitHub Actions · Python 3.12 (pandas, awswrangler, boto3, pydantic, streamlit)

## Cấu trúc thư mục

| Thư mục | Nội dung |
| --- | --- |
| `docs/` | Kế hoạch, lộ trình nâng cao, hướng dẫn dựng, mô hình dữ liệu |
| `infra/` | Terraform cho toàn bộ hạ tầng |
| `src/vnrate/` | Code Lambda: parsers (hàm thuần), ingest (handler), common, dq |
| `sources/banks/` | Cấu hình từng ngân hàng |
| `sql/` | DDL, MERGE tầng gold, kiểm tra chất lượng, bảo trì |
| `seeds/` | CSV cho dimension tĩnh |
| `chatbot/` | App Streamlit, tool calling, bộ đánh giá |
| `scripts/` | Build Lambda, sinh dim_date, nạp seed, backfill |
| `tests/` | Unit test + file mẫu |

## Bắt đầu

```bash
make install    # tạo virtualenv, cài dependency
make test       # ruff + pytest
make plan       # terraform plan
make chat       # chạy chatbot
```

Hướng dẫn dựng từ đầu: [`docs/SETUP.md`](docs/SETUP.md).

## Chi phí

Ước tính ~$1–4/tháng (chủ yếu Bedrock), nằm trong AWS Free Tier credit. Chi phí thực tế sẽ cập nhật sau tuần 7.
