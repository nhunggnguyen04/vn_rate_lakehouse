# Kế hoạch dự án (bản Junior): Lakehouse lãi suất – tỷ giá – giá vàng trên AWS

- **Tác giả:** Nguyễn Hồng Nhung
- **Ngày cập nhật:** 2026-12-01
- **Repo:** `vn_rate_lakehouse`
- **Đối tượng:** Data Engineer đi làm dưới 1 năm (đã quen SQL, ETL, mô hình hóa dữ liệu), chưa từng làm việc trên cloud
- **Bản nâng cao (làm sau):** `docs/ROADMAP_ADVANCED.md`

> Ghi chú cho AI assistant (Claude): đây là tài liệu nguồn của dự án. Chỉ dùng đúng các dịch vụ và công cụ ở mục 2. Người làm đã biết SQL và mô hình hóa dữ liệu: không giảng lại kiến thức nền, tập trung giải thích phần riêng của cloud (IAM, chi phí, serverless, lakehouse) và so sánh với cách làm on-prem khi hữu ích. Mọi tài liệu và code ghi tác giả là Nguyễn Hồng Nhung. Trả lời bằng tiếng Việt.

---

## 0. Tóm tắt nhanh

| Mục | Giá trị |
| --- | --- |
| Mục tiêu | Lakehouse serverless trên AWS thu thập lãi suất tiết kiệm, tỷ giá, giá vàng hằng ngày; chatbot Bedrock trả lời bằng dữ liệu thật |
| Thời gian | 7 tuần, ~8–10 giờ/tuần |
| Chi phí | ~$1–4/tháng, nằm trong Free Tier credit ($100–200) |
| Ngôn ngữ | Python 3.12, SQL (Athena/Trino), Terraform (HCL) |
| Lưu trữ | S3 + Apache Iceberg, catalog là Glue Data Catalog |
| Điều phối | Step Functions, lịch bằng EventBridge Scheduler |
| AI | Bedrock Converse API + tool calling, giao diện Streamlit chạy local |

### Ràng buộc bắt buộc

1. Chỉ dùng dịch vụ serverless tính theo lượt; không dùng dịch vụ tính theo giờ.
2. Sau tuần 1, mọi resource tạo bằng Terraform; không sửa tay trên Console.
3. Lambda không đặt trong VPC.
4. Pipeline idempotent: chạy lại cùng ngày (hoặc backfill ngày cũ) không sinh dữ liệu trùng.
5. Bí mật lưu ở SSM Parameter Store (standard); không commit secret hay access key.
6. Chatbot chỉ đọc schema `gold`; LLM không tự tính toán (dùng `calc_interest`).
7. `raw/` bất biến: không sửa, không xóa.

---

## 1. Mục tiêu

**Sau dự án phải tự làm được**

1. Thiết lập tài khoản AWS đúng cách: IAM user, IAM role cho từng dịch vụ, trust policy, quyền tối thiểu, cảnh báo chi phí.
2. Dựng toàn bộ hạ tầng bằng Terraform và xóa/dựng lại được trong vài phút.
3. Xây pipeline ingest → clean → gold trên lakehouse Iceberg, nạp tăng dần bằng `MERGE INTO`, có SCD2.
4. Điều phối pipeline bằng Step Functions: retry, xử lý lỗi, cảnh báo, chạy bù (backfill).
5. Xây chatbot dùng LLM có tool calling, kiểm soát truy vấn và đánh giá được chất lượng.
6. Có CI cơ bản (lint, test, `terraform plan`) trên GitHub Actions.

**Đối chiếu on-prem → AWS**

| Đã quen (on-prem) | Tương đương trong dự án | Điểm khác cần học |
| --- | --- | --- |
| Database Oracle/SQL Server làm DWH | S3 + Iceberg + Athena | Lưu trữ tách khỏi xử lý; trả tiền theo dữ liệu quét, không theo máy |
| Bảng partition trong DB | Iceberg hidden partitioning | Partition là cấu trúc file trên S3; chọn sai thì tốn tiền quét |
| Job ETL (SSIS/ODI/Informatica) | Lambda + Athena SQL | Mỗi bước là một hàm ngắn, có giới hạn thời gian và bộ nhớ |
| Luồng job có phụ thuộc | Step Functions | Định nghĩa luồng bằng JSON (ASL), retry/catch khai báo sẵn |
| Lịch chạy bằng cron / SQL Agent | EventBridge Scheduler | Lịch là một resource, có múi giờ |
| User/role trong database | IAM user, role, policy | Dịch vụ cũng có danh tính (role) và phải được cấp quyền |
| Dựng server, cấu hình bằng tay | Terraform | Hạ tầng là code, review và tái tạo được |
| Email cảnh báo từ tool ETL | SNS | Gửi thông báo bằng một lệnh publish |

---

## 2. Công nghệ

**Dịch vụ AWS**

| Dịch vụ | Vai trò |
| --- | --- |
| IAM | User cho người làm; role riêng cho Lambda, Step Functions, EventBridge, chatbot |
| S3 | Data lake: `raw/`, warehouse Iceberg, kết quả Athena, Terraform state |
| Lambda (Python 3.12) | Ingest từng nguồn, kiểm tra chất lượng |
| EventBridge Scheduler | Kích hoạt state machine mỗi sáng |
| Step Functions (Standard) | Điều phối: ingest song song → transform → DQ → cảnh báo |
| Glue Data Catalog | Catalog cho bảng Iceberg (không dùng Glue Crawler/ETL job) |
| Athena (engine v3) | DDL Iceberg, `MERGE INTO`, truy vấn cho chatbot |
| Bedrock | LLM cho chatbot (Converse API, tool calling) |
| SNS | Email cảnh báo khi pipeline lỗi hoặc DQ thất bại |
| SSM Parameter Store | Lưu tham số, secret |
| CloudWatch Logs, AWS Budgets | Log, cảnh báo chi phí |

**Công cụ và thư viện**

- Terraform (provider AWS), state lưu trên S3.
- GitHub Actions: lint, test, `terraform fmt/validate/plan`.
- Python: `requests`, `pandas`, `awswrangler` (AWS SDK for pandas, Lambda layer có sẵn), `boto3`, `pydantic`, `pytest`, `streamlit`, `ruff`.

**Không dùng (để bản nâng cao):** DynamoDB, Strands Agents, AgentCore, Telegram, LLM trích xuất dữ liệu, dbt, S3 Tables, Glue Crawler, Glue ETL job, NAT Gateway, EC2, RDS, Redshift, EMR, MWAA, QuickSight, OpenSearch, API Gateway, Secrets Manager.

---

## 3. Kiến trúc

```mermaid
flowchart TD
    EB[EventBridge Scheduler<br/>8h30 Asia/Ho_Chi_Minh] --> SF
    subgraph SF[Step Functions: daily_pipeline]
        P[Parallel: Lambda ingest × 4] --> T[Athena MERGE INTO<br/>clean → gold]
        T --> D[Lambda / Athena DQ checks]
        D --> CH{DQ pass?}
    end
    SRC[Nguồn: VCB XML, NHNN, SJC,<br/>5–8 ngân hàng HTML] --> P
    P --> RAW[S3 raw/<br/>file gốc]
    P --> CLEAN[Iceberg clean.*]
    T --> GOLD[Iceberg gold.*<br/>star schema, SCD2]
    CH -- không --> SNS[SNS email cảnh báo]
    SF -. lỗi bất kỳ (Catch) .-> SNS
    GOLD --> ATH[Athena]
    UI[Chatbot Streamlit<br/>chạy local] <--> BR[Bedrock Converse]
    UI <--> ATH
```

**Luồng mỗi ngày**

1. EventBridge Scheduler khởi chạy state machine `daily_pipeline` với input `{"dt": "<hôm nay>"}`.
2. Nhánh Parallel chạy 4 Lambda ingest: mỗi Lambda tải nguồn, lưu file gốc vào `raw/`, parse, kiểm tra cơ bản, ghi vào bảng Iceberg `clean.*` của ngày `dt` (ghi đè đúng ngày đó).
3. Step Functions gọi Athena (`StartQueryExecution.sync`) chạy các câu `MERGE INTO` cập nhật dimension (SCD2) và fact ở `gold`.
4. Bước DQ chạy các câu kiểm tra, ghi kết quả vào `gold.dq_results`; thất bại thì publish SNS.
5. Mọi lỗi không xử lý được đi vào `Catch` → SNS.
6. Backfill: chạy tay state machine với `{"dt": "2026-12-01"}` cho ngày cần chạy lại.

---

## 4. Nguồn dữ liệu

| Dữ liệu | Nguồn | Định dạng | Cách parse | Lambda |
| --- | --- | --- | --- | --- |
| Tỷ giá Vietcombank | https://portal.vietcombank.com.vn/UserControls/TVPortal.TyGia/pXML.aspx | XML | `pandas.read_xml` | `ingest_vcb_fx` |
| Tỷ giá trung tâm | NHNN (https://sbv.gov.vn) | HTML | `pandas.read_html` | `ingest_sbv_central` |
| Giá vàng SJC | Website SJC hoặc VNAppMob Gold API (https://vapi-vnappmob.readthedocs.io/en/latest/gold.html) | HTML / JSON | `pandas.read_html` / `json` | `ingest_gold_price` |
| Lãi suất tiết kiệm | Website 5–8 ngân hàng có bảng HTML tĩnh | HTML | `pandas.read_html` + cấu hình từng ngân hàng | `ingest_deposit_rate` |

- Mỗi ngân hàng một file `sources/<bank>.yaml` (url, vị trí bảng, ánh xạ cột) để thêm ngân hàng không cần sửa code.
- Chỉ chọn trang có `<table>` trong HTML nguồn; trang render bằng JavaScript để bản nâng cao.
- Đọc `robots.txt` và điều khoản từng trang; mỗi trang 1 lần/ngày; chỉ dùng cho học tập cá nhân.

---

## 5. Mô hình dữ liệu

### 5.1 Raw

- `s3://vn-rate-lake-<tên>/raw/source=<nguồn>/dt=YYYY-MM-DD/<HHMMSS>.<xml|html|json>`
- Bất biến. Mọi lần parse lại đều đọc từ đây.

### 5.2 Clean — Iceberg (database `clean`)

| Bảng | Cột | Partition |
| --- | --- | --- |
| `clean.fx_rate` | `dt`, `bank_code`, `currency_code`, `buy_cash`, `buy_transfer`, `sell`, `fetched_at` | `month(dt)` |
| `clean.sbv_central_rate` | `dt`, `currency_code`, `central_rate`, `fetched_at` | `year(dt)` |
| `clean.gold_price` | `dt`, `brand`, `gold_type`, `buy`, `sell`, `fetched_at` | `month(dt)` |
| `clean.deposit_rate` | `dt`, `bank_code`, `channel`, `term_months`, `rate_pct`, `fetched_at` | `month(dt)` |

Ghi từ Lambda bằng `awswrangler.athena.to_iceberg(...)`; trước khi ghi xóa dữ liệu của đúng ngày `dt` (`DELETE FROM ... WHERE dt = ...`) để chạy lại không trùng.

### 5.3 Gold — star schema (database `gold`)

**Dimension**

| Bảng | Khóa | Cột chính | Loại |
| --- | --- | --- | --- |
| `dim_date` | `date_key` (YYYYMMDD) | `date`, `day_of_week`, `month`, `quarter`, `year`, `is_weekend` | Tĩnh, sinh sẵn 2025–2030 |
| `dim_bank` | `bank_sk` | `bank_code`, `bank_name`, `bank_type`, `valid_from`, `valid_to`, `is_current` | **SCD2** (nguồn: `seeds/bank.csv`) |
| `dim_term` | `term_months` | `term_label`, `term_group` | Tĩnh |
| `dim_currency` | `currency_code` | `currency_name` | Tĩnh |

**Fact và mart**

| Bảng | Loại | Grain | Measure | Cách nạp |
| --- | --- | --- | --- | --- |
| `fact_deposit_rate_daily` | Periodic snapshot | ngày × ngân hàng × kênh × kỳ hạn | `rate_pct` | `MERGE` theo `dt` |
| `fact_deposit_rate_change` | Transaction | 1 lần lãi suất thay đổi | `old_rate`, `new_rate`, `delta_bps` | So sánh `dt` với ngày trước, `INSERT` |
| `fact_fx_rate_daily` | Periodic snapshot | ngày × ngân hàng × ngoại tệ | `buy_cash`, `buy_transfer`, `sell`, `central_rate`, `spread_pct` | `MERGE` theo `dt` |
| `fact_gold_price_daily` | Periodic snapshot | ngày × loại vàng | `buy`, `sell`, `spread` | `MERGE` theo `dt` |
| `mart_best_rate` | Aggregate | ngày × kỳ hạn × kênh | top 5 ngân hàng, rate cao nhất | Ghi đè theo `dt` |
| `dq_results` | Log | 1 lần kiểm tra | `check_name`, `dt`, `passed`, `detail` | `INSERT` |

**SCD2 cho `dim_bank` (mẫu hai bước trên Athena)**

```sql
-- 1) Đóng bản ghi đang hiệu lực khi thuộc tính thay đổi
MERGE INTO gold.dim_bank t
USING staging_bank s
ON t.bank_code = s.bank_code AND t.is_current = true
WHEN MATCHED AND (t.bank_name <> s.bank_name OR t.bank_type <> s.bank_type)
  THEN UPDATE SET valid_to = current_date, is_current = false;

-- 2) Chèn phiên bản mới cho bản ghi mới hoặc vừa bị đóng
INSERT INTO gold.dim_bank
SELECT ... FROM staging_bank s
LEFT JOIN gold.dim_bank t ON t.bank_code = s.bank_code AND t.is_current = true
WHERE t.bank_code IS NULL;
```

**Kiểm tra chất lượng (chạy sau transform)**

- Mỗi ngân hàng trong `sources/` có dữ liệu ngày `dt`.
- `rate_pct` trong 0–15; đủ kỳ hạn 1/3/6/12 tháng.
- Giá vàng, tỷ giá > 0; chênh lệch so với ngày trước < 10%.
- Không trùng khóa grain trong các fact.

**Bảo trì Iceberg:** chạy `OPTIMIZE ... REWRITE DATA USING BIN_PACK` và `VACUUM` hàng tuần (thêm một lịch EventBridge riêng).

---

## 6. Chatbot LLM

Streamlit chạy local, gọi Bedrock Converse API; vòng lặp tool calling tự viết (không framework).

| Tool | Input | Làm gì |
| --- | --- | --- |
| `get_best_rates` | `term_months`, `channel`, `dt?` | Top ngân hàng từ `gold.mart_best_rate` |
| `get_fx_and_gold` | `dt` | Tỷ giá, tỷ giá trung tâm, giá vàng của ngày |
| `calc_interest` | `principal`, `rate_pct`, `months` | Tính tiền lãi bằng Python |
| `run_sql` | câu SQL | Cho câu hỏi ngoài 3 tool trên, có guard bên dưới |

**Guard cho `run_sql`**

- Chỉ một câu lệnh, bắt đầu bằng `SELECT`/`WITH`; chặn `INSERT/UPDATE/DELETE/MERGE/DROP/CREATE`.
- Chỉ được tham chiếu bảng trong schema `gold`; tự thêm `LIMIT 200` nếu thiếu.
- Chạy bằng IAM role chỉ có quyền đọc `gold` và một Athena workgroup riêng giới hạn 100 MB quét mỗi query.
- System prompt kèm schema các bảng gold (tên cột, ý nghĩa, grain).

**Đánh giá:** 20 câu hỏi mẫu kèm đáp án (10 câu dùng tool cố định, 10 câu cần `run_sql`); mục tiêu đúng ≥ 17/20. Ghi kết quả mỗi lần đổi prompt hoặc model.

---

## 7. Hạ tầng bằng code và CI

**Cấu trúc repo**

Nguyên tắc: parser là hàm thuần (test offline được), handler Lambda chỉ lo I/O; một package Python `vnrate` đóng thành một zip dùng cho mọi Lambda; SQL nằm trong file `.sql`; thêm ngân hàng chỉ cần thêm file YAML.

```
vn_rate_lakehouse/
├── README.md  CLAUDE.md  Makefile  pyproject.toml  .gitignore  .env.example
├── docs/
│   ├── PROJECT_PLAN.md  ROADMAP_ADVANCED.md  SETUP.md  data_model.md
│   └── images/
├── infra/                                # Terraform, một root module
│   ├── providers.tf  backend.tf  variables.tf  outputs.tf  terraform.tfvars.example
│   ├── s3.tf  glue_athena.tf  iam.tf  lambda.tf
│   ├── stepfunctions.tf  scheduler.tf  sns.tf  budgets.tf  github_oidc.tf
│   ├── modules/lambda_function/          # function + log group + role, dùng lại cho mọi Lambda
│   └── statemachine/daily_pipeline.asl.json.tftpl
├── src/vnrate/
│   ├── config.py
│   ├── common/      raw_store.py  iceberg.py  athena.py  log.py
│   ├── parsers/     vcb_fx.py  sbv_central.py  gold_price.py  bank_table.py
│   ├── schemas/     models.py
│   ├── ingest/      vcb_fx.py  sbv_central.py  gold_price.py  deposit_rate.py
│   └── dq/          handler.py
├── sources/banks/                        # <bank>.yaml
├── sql/
│   ├── ddl/clean/  ddl/gold/
│   ├── gold/                             # 01_…, 10_…, 20_… chạy theo thứ tự, tham số {dt}
│   ├── dq/
│   └── maintenance/
├── seeds/                                # bank.csv  term.csv  currency.csv
├── chatbot/
│   ├── app.py  agent.py  tools.py  sql_guard.py  prompts.py
│   └── eval/        questions.yaml  run_eval.py
├── scripts/         build_lambda.sh  gen_dim_date.py  load_seeds.py  backfill.py
├── tests/
│   ├── fixtures/
│   └── test_*.py
└── .github/workflows/ci.yml
```

**CI (GitHub Actions)**

- Mỗi pull request: `ruff check`, `pytest`, `terraform fmt -check`, `terraform validate`, `terraform plan` (đăng nhập AWS bằng OIDC, role chỉ đọc).
- `terraform apply` chạy tay từ máy sau khi review plan.

**Quy ước code**

- Log dạng JSON (`dt`, `source`, `rows`, `status`), không `print`.
- Mỗi Lambda ingest có unit test dùng file trong `tests/fixtures/`.
- Tên resource có tiền tố `vnrate-`, tag `project=vn_rate_lakehouse`.

---

## 8. Kế hoạch 7 tuần

| Tuần | Chủ đề | Xong khi… |
| --- | --- | --- |
| 1 | Nền tảng AWS + Terraform | `terraform apply` dựng bucket, Glue database, Athena workgroup, Budgets; `destroy` rồi dựng lại được |
| 2 | Lambda ingest + lịch | 4 Lambda ghi `raw/` mỗi sáng, triển khai bằng Terraform |
| 3 | Tầng clean trên Iceberg | 4 bảng `clean` nạp hằng ngày, chạy lại không trùng |
| 4 | Tầng gold: SCD2, nạp tăng dần | Đủ dimension, fact, mart; `MERGE` cho ra kết quả đúng khi chạy 2 lần |
| 5 | Step Functions + cảnh báo + backfill | Pipeline tự chạy từ đầu đến cuối; lỗi có email; backfill 7 ngày thành công |
| 6 | Chatbot Bedrock | Đúng ≥ 17/20 câu đánh giá |
| 7 | CI, tài liệu, rà soát | CI xanh, README đầy đủ, IAM không thừa quyền, chi phí thực tế ghi lại |

### Tuần 1 — Nền tảng AWS và Terraform

Công việc

- [ ] Tạo tài khoản (Free plan), MFA cho root, IAM user cho bản thân; Budgets $1/$5/$10.
- [ ] Chọn một region có Bedrock và dùng cố định.
- [ ] Làm tay trên Console một lần: bucket, upload CSV, bảng Athena, `SELECT` — để hiểu từng thành phần.
- [ ] Xóa hết, viết lại bằng Terraform: bucket (chặn public, lifecycle cho `athena-results/`), Glue database `clean`/`gold`, Athena workgroup (giới hạn quét), Budgets; state trên S3.

Kiến thức cần học

- IAM: user vs role, identity policy vs trust policy, nguyên tắc quyền tối thiểu.
- Mô hình chi phí cloud: trả theo lượt/dung lượng quét; vì sao tránh NAT Gateway, EC2.
- Terraform: provider, resource, variable, output, state, `plan`/`apply`/`destroy`.
- Region, ARN, tag.

### Tuần 2 — Lambda ingest và lịch chạy

Công việc

- [ ] Module `src/common`: ghi file `raw/`, logging JSON.
- [ ] 4 Lambda ingest (mục 4), mỗi Lambda chỉ ghi `raw/` ở tuần này.
- [ ] IAM role cho từng Lambda chỉ được ghi đúng prefix của nó.
- [ ] Đóng gói và triển khai bằng Terraform (`archive_file` + layer AWS SDK for pandas).
- [ ] Unit test với fixtures.

Kiến thức cần học

- Lambda: handler, event, timeout, memory, layer, giới hạn 15 phút, cold start.
- Đóng gói dependency cho Lambda.
- CloudWatch Logs, đọc lỗi, log có cấu trúc.

### Tuần 3 — Tầng clean trên Iceberg

Công việc

- [ ] Viết DDL Iceberg cho 4 bảng `clean` trong `sql/ddl/`, chạy qua Terraform hoặc script.
- [ ] Mở rộng Lambda ingest: parse → validate (Pydantic) → `DELETE` ngày `dt` → `to_iceberg`.
- [ ] Thử chạy lại cùng ngày 2 lần, kiểm tra không trùng.
- [ ] Thử time travel: `SELECT ... FOR TIMESTAMP AS OF` trước và sau lần chạy lại.

Kiến thức cần học

- Lakehouse vs data lake vs DWH; Iceberg: snapshot, manifest, metadata, ACID trên S3.
- Hidden partitioning, chọn partition theo cách truy vấn.
- Parquet và chi phí Athena; xem "Data scanned" của mỗi query.
- Idempotency trong pipeline cloud.

### Tuần 4 — Tầng gold: SCD2 và nạp tăng dần

Công việc

- [ ] Seed CSV cho bank/term/currency; sinh `dim_date`.
- [ ] SQL `MERGE` cho `dim_bank` (SCD2) và các fact theo `dt` trong `sql/gold/`.
- [ ] `fact_deposit_rate_change` và `mart_best_rate`.
- [ ] Kiểm tra: chạy cùng `dt` 2 lần cho kết quả giống hệt; đổi tên một ngân hàng trong seed để thấy SCD2 hoạt động.

Kiến thức cần học

- `MERGE INTO` trên Iceberg/Athena và khác biệt với `MERGE` trên database truyền thống.
- Full refresh vs incremental trên lakehouse; chi phí của mỗi cách.
- Bảo trì bảng: `OPTIMIZE`, `VACUUM`, vấn đề file nhỏ.

### Tuần 5 — Step Functions, cảnh báo, backfill

Công việc

- [ ] Viết `daily_pipeline.asl.json`: Parallel ingest → Athena `.sync` cho từng file SQL → DQ → Choice → SNS.
- [ ] Retry có backoff cho bước ingest; `Catch` toàn cục → SNS.
- [ ] SNS topic + đăng ký email; EventBridge Scheduler gọi state machine lúc 8h30.
- [ ] Chạy backfill 7 ngày (từ `raw/` đã có hoặc chạy lại ingest nếu nguồn còn dữ liệu).
- [ ] Lịch bảo trì Iceberg hàng tuần.

Kiến thức cần học

- Step Functions: ASL, Task, Parallel, Choice, Retry/Catch, service integration `.sync`.
- IAM role cho Step Functions và EventBridge (ai được gọi ai).
- Thiết kế pipeline có thể chạy lại theo tham số ngày.

### Tuần 6 — Chatbot Bedrock

Công việc

- [ ] Bật quyền model trong Bedrock; gọi Converse API thử.
- [ ] 4 tool (mục 6) + JSON schema; vòng lặp tool calling, log từng bước gọi tool.
- [ ] Guard cho `run_sql`, IAM role và workgroup riêng cho chatbot.
- [ ] Giao diện Streamlit; bộ 20 câu đánh giá + script chấm tự động.

Kiến thức cần học

- Token, context, temperature, chi phí theo token, chọn model theo chi phí/chất lượng.
- Tool calling; viết mô tả tool và system prompt có schema.
- Rủi ro text-to-SQL và cách giới hạn (cú pháp, quyền IAM, giới hạn quét).
- Đánh giá LLM bằng bộ câu hỏi cố định.

### Tuần 7 — CI, tài liệu, rà soát

Công việc

- [ ] IAM OIDC provider + role chỉ đọc cho GitHub Actions; workflow `ci.yml`.
- [ ] README: bài toán, kiến trúc, mô hình dữ liệu, ảnh Step Functions và chatbot, chi phí thực tế.
- [ ] Rà soát IAM (IAM Access Analyzer), xóa quyền thừa.
- [ ] Đối chiếu chi phí thực tế với ước tính bằng Cost Explorer.
- [ ] Video demo 2 phút, bài LinkedIn.

Kiến thức cần học

- OIDC giữa GitHub và AWS (không cần access key).
- Đọc Cost Explorer; gắn tag để lọc chi phí.
- Viết tài liệu kỹ thuật cho dự án cá nhân.

---

## 9. Chi phí

| Dịch vụ | Mức dùng/tháng | Chi phí (USD) |
| --- | --- | --- |
| Lambda | ~300 lượt | 0 |
| EventBridge Scheduler | ~40 lượt | 0 |
| Step Functions Standard | ~30 lần chạy × ~20 transition | 0 (trong 4.000 transition miễn phí) |
| SNS (email) | vài email | 0 |
| Glue Data Catalog | < 1.000 object | 0 |
| CloudWatch Logs | < 500 MB | 0 |
| S3 | < 1 GB | ~0,05 |
| Athena | ~2.000 query × tối thiểu 10 MB | ~0,2 |
| Bedrock | ~500 câu chat, model nhỏ | ~1–3 |
| **Tổng** | | **~1–4** |

**Guardrail (tuần 1)**

- [ ] Budgets $1/$5/$10, bật Cost Anomaly Detection.
- [ ] CloudWatch Logs retention 7 ngày (khai báo trong Terraform).
- [ ] Athena workgroup pipeline giới hạn 1 GB/query; workgroup chatbot 100 MB/query.
- [ ] Không tạo dịch vụ tính theo giờ (NAT Gateway, EC2, RDS, Redshift, Glue job, OpenSearch).
- [ ] Free plan hết hạn sau 6 tháng hoặc khi hết credit: nhờ Terraform, dựng lại ở tài khoản mới trong vài phút; export `gold` ra Parquet định kỳ.

---

## 10. Rủi ro

| Rủi ro | Cách giảm thiểu |
| --- | --- |
| Website đổi cấu trúc, ingest lỗi | DQ "thiếu ngân hàng" + SNS; sửa `sources/<bank>.yaml`, backfill từ `raw/` |
| `MERGE` sai sinh dữ liệu trùng | Test chạy 2 lần cùng `dt`; DQ kiểm tra trùng khóa grain |
| Chatbot sinh SQL tốn tiền hoặc sai | Guard cú pháp, role chỉ đọc, workgroup giới hạn quét, bộ đánh giá |
| Chi phí vượt dự kiến | Budgets, giới hạn workgroup, tag |
| Lộ secret | OIDC, Parameter Store, `.gitignore`, không commit `.tfstate` |

---

## 11. Sau khi xong

Làm tiếp theo `docs/ROADMAP_ADVANCED.md`: LLM trích xuất cho 15–20 ngân hàng, chatbot lên Lambda + Telegram, agent framework, RAG, dbt, S3 Tables.

**Nguồn tham khảo**

- AWS Free Tier FAQ: https://aws.amazon.com/free/faqs/
- Amazon Bedrock Pricing: https://aws.amazon.com/bedrock/pricing/
- Apache Iceberg on AWS (Glue Catalog, Athena, S3 Tables): https://bigdataboutique.com/blog/apache-iceberg-on-aws
- Vietcombank — tỷ giá XML: https://portal.vietcombank.com.vn/UserControls/TVPortal.TyGia/pXML.aspx
- VNAppMob Gold Price API: https://vapi-vnappmob.readthedocs.io/en/latest/gold.html
- NHNN — mô tả số liệu tỷ giá hối đoái: https://sbv.gov.vn/documents/d/sbv_portal/580116
