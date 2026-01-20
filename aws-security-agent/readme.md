# AWS Security Agent Demo

Vulnerable API để test AWS Security Agent penetration testing.

## Quick Start

### 1. Chạy local

```bash
cd vulnerable-api
pip install -r requirements.txt
python app.py
```

API chạy ở `http://localhost:5000`

### 2. Test vulnerabilities

```bash
chmod +x test-vulns.sh
./test-vulns.sh http://localhost:5000
```

### 3. Deploy AWS (Terraform)

```bash
cd vulnerable-api
terraform init
terraform apply
```

Output sẽ cho bạn URL của app.

## Vulnerabilities

| # | Type | Endpoint | Payload |
|---|------|----------|---------|
| 1 | SQL Injection | POST /login | `' OR '1'='1' --` |
| 2 | SQL Injection | GET /users?search= | `' UNION SELECT...` |
| 3 | IDOR | GET /users/{id} | Không cần auth |
| 4 | XSS | GET /search?q= | `<script>alert(1)</script>` |
| 5 | Data Exposure | GET /admin/config | Secrets trong response |

## Test với AWS Security Agent

1. Truy cập: https://console.aws.amazon.com/security-agent/home?region=us-east-1
2. Tạo Agent Space
3. Enable Penetration Testing
4. Add target domain (cần verify ownership)
5. Run penetration test

## Cấu trúc

```
vulnerable-api/
├── app.py           # Flask API với vulnerabilities
├── requirements.txt
├── Dockerfile
├── main.tf          # Terraform deploy AWS
└── test-vulns.sh    # Script test vulnerabilities
```

⚠️ **CHỈ DÙNG CHO DEMO - KHÔNG DEPLOY PRODUCTION**
