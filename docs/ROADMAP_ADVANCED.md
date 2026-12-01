# Lộ trình nâng cao: vn_rate_lakehouse

- **Tác giả:** Nguyễn Hồng Nhung
- **Ngày cập nhật:** 2026-12-01
- **Điều kiện bắt đầu:** bản Junior trong `docs/PROJECT_PLAN.md` đã chạy ổn định ≥ 2 tuần (pipeline tự chạy, DQ xanh, chatbot đạt bộ đánh giá)

> Ghi chú cho AI assistant (Claude): chỉ dùng tài liệu này khi người làm yêu cầu một hạng mục nâng cao cụ thể. Mỗi hạng mục là một bước độc lập, làm lần lượt, không làm cùng lúc. Mọi tài liệu và code ghi tác giả là Nguyễn Hồng Nhung.

---

## Tổng quan các hạng mục

| # | Hạng mục | Học được gì | Dịch vụ/công cụ mới | Thời lượng ước tính | Chi phí thêm |
| --- | --- | --- | --- | --- | --- |
| 1 | Mở rộng 15–20 ngân hàng bằng LLM trích xuất | LLM trong pipeline, structured output, đánh giá extraction | Bedrock (structured output), DynamoDB | 2 tuần | ~$1–3/tháng |
| 2 | Chatbot lên cloud + Telegram | Webhook, Lambda Function URL, xác thực | Lambda Function URL, DynamoDB | 1 tuần | ~0 |
| 3 | Agent framework | Agent loop có sẵn, memory, observability | Strands Agents, (tùy chọn) Bedrock AgentCore | 1 tuần | ~$0–2/tháng |
| 4 | RAG cho điều khoản sản phẩm, tin NHNN | Embedding, chunking, vector search, agentic RAG | S3 Vectors hoặc LanceDB trên S3 | 1–2 tuần | ~$0–1/tháng |
| 5 | dbt cho tầng gold | Quản lý model SQL, test, lineage, docs | dbt-athena | 1 tuần | 0 |
| 6 | S3 Tables | Iceberg do AWS quản lý, so sánh với tự quản lý | S3 Tables | 3–5 ngày | ~0 |

---

## 1. Mở rộng 15–20 ngân hàng bằng LLM trích xuất

Áp dụng cho các ngân hàng có bảng lãi suất phức tạp (PDF, HTML lộn xộn) mà `pandas.read_html` không xử lý được.

- Phát hiện thay đổi: tính SHA-256 nội dung trang, lưu trong DynamoDB bảng `page_hashes`; không đổi thì bỏ qua, không gọi LLM (cắt phần lớn chi phí Bedrock).
- Làm sạch HTML/PDF để giảm token; gọi Bedrock với JSON schema sinh từ Pydantic model `DepositRate`.
- Validate (0–15%, đủ kỳ hạn chính, lệch so với hôm trước < 1 điểm %); lỗi ghi `clean.extraction_errors` + SNS.
- Lưu `extracted_by_model`, `prompt_version` trên từng dòng.
- Đánh giá: gán nhãn tay 30–50 trang, đo độ chính xác theo trường trước khi thêm ngân hàng mới.
- Trang render bằng JavaScript: tìm API JSON ẩn (DevTools → Network); không có thì bỏ.

## 2. Chatbot lên cloud + Telegram

- Lambda nhận webhook Telegram qua Lambda Function URL; kiểm tra secret token, chỉ nhận chat ID của chủ dự án.
- Lịch sử chat lưu DynamoDB.
- Cảnh báo chủ động: lãi suất thay đổi ≥ 0,3 điểm % → LLM viết 2–3 dòng giải thích, gửi Telegram; tóm tắt tuần sáng thứ Hai.
- Giới hạn số câu hỏi/ngày để kiểm soát chi phí.

## 3. Agent framework

- Viết lại vòng lặp tool calling bằng Strands Agents SDK; so sánh độ dài code và khả năng debug với bản tự viết.
- (Tùy chọn) chạy agent trên Bedrock AgentCore Runtime để học Memory, Gateway, Observability. Lưu ý AgentCore tính phí theo nhiều thành phần; xem trang giá trước khi bật.

## 4. RAG

- Dữ liệu: điều khoản sản phẩm tiết kiệm (rút trước hạn, điều kiện ưu đãi), thông cáo NHNN về lãi suất.
- Thêm tool `search_docs(query)`; agent tự quyết định khi nào tra văn bản, khi nào chạy SQL.
- Embedding bằng model embedding trên Bedrock; lưu bằng S3 Vectors hoặc LanceDB trên S3.
- Tránh Bedrock Knowledge Bases dùng OpenSearch Serverless (phí tối thiểu cao).
- Đánh giá: bộ câu hỏi có đáp án trích dẫn đúng đoạn văn bản.

## 5. dbt cho tầng gold

- Chuyển `sql/gold/` sang dự án dbt-athena: model incremental cho fact, snapshot cho SCD2, test `unique`/`not_null`/`relationships`.
- Step Functions gọi dbt qua Lambda container hoặc chạy dbt trong GitHub Actions theo lịch.
- Sinh tài liệu lineage bằng `dbt docs`.

## 6. S3 Tables

- Tạo một table bucket, chuyển một bảng fact sang S3 Tables.
- So sánh với Iceberg tự quản lý: bảo trì tự động (compaction, snapshot expiry), chi phí, cách truy vấn từ Athena.

---

## Khác (khi có thời gian)

- Dự báo xu hướng lãi suất ngắn hạn bằng mô hình chuỗi thời gian đơn giản.
- Thêm lãi suất cho vay, tiền gửi USD, giá bạc, giá vàng thế giới.
- Dashboard public (Streamlit Community Cloud đọc dữ liệu gold đã export).

**Nguồn tham khảo**

- Amazon Bedrock AgentCore Pricing: https://aws.amazon.com/bedrock/agentcore/pricing/
- Amazon Bedrock Pricing: https://aws.amazon.com/bedrock/pricing/
- AWS Free Tier FAQ: https://aws.amazon.com/free/faqs/
