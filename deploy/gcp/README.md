# Host Magento tren Google Cloud VM bang Docker

Huong dan nay trien khai Magento 2.4.8-p3 tu chinh repository nay len mot
Google Compute Engine VM. Stack production gom:

- Caddy: HTTPS tu dong va reverse proxy.
- Nginx + PHP-FPM 8.3: chay Magento.
- MariaDB 11.4.
- Valkey/Redis: cache, full-page cache va session.
- OpenSearch 2.12.
- RabbitMQ.
- Cron Magento.

Chi cong `80` va `443` duoc public. Database, Redis, OpenSearch va RabbitMQ chi
nam trong Docker internal network.

## 1. Chuan bi truoc khi dua len VM

Tai may local, dam bao code moi nhat da duoc commit va push:

```bash
git status
git add .
git commit -m "Add Docker and Google Cloud deployment"
git push origin main
```

Tao database dump moi nhat tu moi truong Docker local:

```bash
cd docker/local
bin/mysqldump | gzip > ../../deploy/backups/database-current.sql.gz
cd ../..
```

Dong goi media:

```bash
tar -czf deploy/backups/media-current.tar.gz pub/media
```

Lay `crypt/key` hien tai trong `app/etc/env.php`. Gia tri nay phai duoc giu
nguyen khi chuyen database sang VM. Khong commit no vao Git.

## 2. Tao Google Cloud project

1. Mo Google Cloud Console.
2. Tao project va lien ket Billing account.
3. Bat Compute Engine API.
4. Cai Google Cloud CLI tren may local neu muon dung cac lenh `gcloud`.

Dat bien dung cho cac lenh ben duoi:

```bash
export PROJECT_ID="your-project-id"
export REGION="asia-southeast1"
export ZONE="asia-southeast1-b"
export VM_NAME="ecom-magento"

gcloud config set project "$PROJECT_ID"
gcloud services enable compute.googleapis.com
```

`asia-southeast1` la Singapore, thuong phu hop cho nguoi dung Viet Nam. Co the
chon region khac neu khach hang cua ban o khu vuc khac.

## 3. Tao static IP va VM

Magento + OpenSearch can nhieu RAM. Cau hinh khoi dau de nghi:

- `e2-standard-4`: 4 vCPU, 16 GB RAM.
- Ubuntu 24.04 LTS.
- 100 GB `pd-balanced`.

Tao static IP:

```bash
gcloud compute addresses create ecom-magento-ip --region="$REGION"

export STATIC_IP=$(
  gcloud compute addresses describe ecom-magento-ip \
    --region="$REGION" \
    --format="value(address)"
)

echo "$STATIC_IP"
```

Tao VM:

```bash
gcloud compute instances create "$VM_NAME" \
  --zone="$ZONE" \
  --machine-type=e2-standard-4 \
  --image-family=ubuntu-2404-lts-amd64 \
  --image-project=ubuntu-os-cloud \
  --boot-disk-size=100GB \
  --boot-disk-type=pd-balanced \
  --address="$STATIC_IP" \
  --tags=magento-web
```

Mo HTTP va HTTPS:

```bash
gcloud compute firewall-rules create allow-magento-http \
  --network=default \
  --allow=tcp:80 \
  --target-tags=magento-web \
  --source-ranges=0.0.0.0/0

gcloud compute firewall-rules create allow-magento-https \
  --network=default \
  --allow=tcp:443 \
  --target-tags=magento-web \
  --source-ranges=0.0.0.0/0
```

Khong tao firewall rule cho `3306`, `6379`, `9200`, `5672` hoac `15672`.

## 4. Tro domain vao VM

Tai nha cung cap DNS, tao ban ghi:

```text
Type: A
Name: shop (hoac @)
Value: STATIC_IP cua VM
TTL: 300
```

Vi du domain `shop.example.com` phai tro toi static IP truoc khi Caddy co the
cap chung chi HTTPS.

Kiem tra:

```bash
dig +short shop.example.com
```

## 5. SSH va cai Docker

SSH vao VM:

```bash
gcloud compute ssh "$VM_NAME" --zone="$ZONE"
```

Trong VM:

```bash
git clone https://github.com/formerchild05/e-comerce.git ~/ecom
cd ~/ecom
chmod +x deploy/gcp/scripts/*.sh docker/local/setup-env.sh
./deploy/gcp/scripts/install-docker-ubuntu.sh
```

Dang xuat va SSH lai de group `docker` co hieu luc:

```bash
exit
gcloud compute ssh "$VM_NAME" --zone="$ZONE"
cd ~/ecom
docker version
docker compose version
```

Neu repository private, dung GitHub Deploy Key hoac Personal Access Token.

## 6. Tao production secrets

```bash
cd ~/ecom
cp deploy/gcp/.env.example deploy/gcp/.env
chmod 600 deploy/gcp/.env
nano deploy/gcp/.env
```

Bat buoc thay:

- `DOMAIN`.
- Tat ca password MariaDB va RabbitMQ.
- `MAGENTO_BACKEND_FRONTNAME`.
- `MAGENTO_CRYPT_KEY`: dung dung key tu he thong local.
- `OPENWEATHER_API_KEY`: API key cua module Thoi tiet.
- Magento Marketplace public/private key neu VM chua co Composer auth.

Tao password ngau nhien:

```bash
openssl rand -base64 32
```

## 7. Chuyen database va media len VM

Tu may local:

```bash
gcloud compute scp \
  deploy/backups/database-current.sql.gz \
  "$VM_NAME":~/ \
  --zone="$ZONE"

gcloud compute scp \
  deploy/backups/media-current.tar.gz \
  "$VM_NAME":~/ \
  --zone="$ZONE"
```

Trong VM, khoi dong database va import:

```bash
cd ~/ecom
./deploy/gcp/scripts/restore-db.sh ~/database-current.sql.gz
tar -xzf ~/media-current.tar.gz -C ~/ecom
```

Khong copy `app/etc/env.php` local. Script deploy se tao lai file nay tu
`deploy/gcp/.env`, nhung van dung lai `MAGENTO_CRYPT_KEY` cu.

## 8. Trien khai Magento

```bash
cd ~/ecom
./deploy/gcp/scripts/deploy.sh
```

Script thuc hien:

1. Pull Docker images.
2. Khoi dong MariaDB, Redis, OpenSearch, RabbitMQ va PHP-FPM.
3. Chay `composer install --no-dev`.
4. Tao/cap nhat `app/etc/env.php`.
5. Chay `setup:upgrade`.
6. Cap nhat domain HTTPS va OpenSearch.
7. Compile DI, deploy static content `vi_VN`, reindex.
8. Chuyen sang production mode.
9. Khoi dong Nginx, Caddy va cron.

Kiem tra:

```bash
./deploy/gcp/scripts/compose.sh ps
./deploy/gcp/scripts/compose.sh logs -f caddy app phpfpm
curl -I "https://YOUR_DOMAIN/"
```

Lay duong dan Admin:

```bash
./deploy/gcp/scripts/compose.sh exec -T phpfpm \
  php bin/magento info:adminuri
```

## 9. Cap nhat code lan sau

```bash
cd ~/ecom
git pull --ff-only origin main
./deploy/gcp/scripts/deploy.sh
```

Khong sua code truc tiep tren VM. Sua local, commit, push, sau do pull va deploy.

## 10. Backup

Tao backup database va media:

```bash
cd ~/ecom
./deploy/gcp/scripts/backup.sh
ls -lh deploy/backups
```

Nen day backup sang Cloud Storage hoac mot he thong ngoai VM. Snapshot boot disk
khong thay the cho database backup nhat quan.

Them cron backup hang ngay luc 02:30:

```bash
crontab -e
```

```cron
30 2 * * * cd /home/YOUR_USER/ecom && ./deploy/gcp/scripts/backup.sh >> /home/YOUR_USER/ecom/deploy/backups/backup.log 2>&1
```

## 11. Van hanh va xu ly loi

Xem trang thai:

```bash
./deploy/gcp/scripts/compose.sh ps
```

Xem log:

```bash
./deploy/gcp/scripts/compose.sh logs -f --tail=200
```

Flush Magento cache:

```bash
./deploy/gcp/scripts/compose.sh exec -T phpfpm \
  php bin/magento cache:flush
```

Restart:

```bash
./deploy/gcp/scripts/compose.sh restart
```

Neu OpenSearch khong khoi dong:

```bash
sysctl vm.max_map_count
free -h
./deploy/gcp/scripts/compose.sh logs opensearch
```

`vm.max_map_count` phai la `262144`. Neu VM thieu RAM, nang machine type thay vi
mo public OpenSearch tren Internet.

Neu HTTPS chua duoc cap:

```bash
dig +short YOUR_DOMAIN
./deploy/gcp/scripts/compose.sh logs caddy
```

Dam bao DNS da tro dung static IP va firewall cho phep `80/443`.

## Tai lieu chinh thuc

- Google Cloud - tao Compute Engine VM:
  https://cloud.google.com/compute/docs/instances/create-start-instance
- Google Cloud - static external IP:
  https://cloud.google.com/compute/docs/ip-addresses/reserve-static-external-ip-address
- Google Cloud - VPC firewall:
  https://cloud.google.com/firewall/docs/using-firewalls
- Docker Engine tren Ubuntu:
  https://docs.docker.com/engine/install/ubuntu/
- Docker Compose plugin:
  https://docs.docker.com/compose/install/linux/
