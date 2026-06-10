# Deployment

Thu muc nay chua tai lieu va cong cu dua Magento len moi truong production.

- `gcp/`: Docker production tren Google Cloud Compute Engine.
- `backups/`: noi luu database va media backup tren may local/VM. Noi dung thu muc
  nay bi Git bo qua.

Huong dan chinh: [Google Cloud VM](gcp/README.md).

Khong commit cac file sau:

- `deploy/gcp/.env`
- database dump (`*.sql`, `*.sql.gz`)
- media archive (`*.tar.gz`)
- `app/etc/env.php`
- Composer `auth.json`
