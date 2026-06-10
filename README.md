# E-commerce Magento

Du an Magento 2.4.8-p3 cho shop van phong pham.

## Cau truc

- `app/code/`: cac module tuy chinh.
- `pub/media/`: media duoc theo doi boi Git khi can thiet.
- `docker/local/`: bo Docker development da hop nhat tu repository ngoai.
- `deploy/gcp/`: Docker production va huong dan Google Cloud VM.
- `Magento_seetup.pdf`: tai lieu setup Magento tai root repository.

## Chay local bang Docker

```bash
cd docker/local
./setup-env.sh
bin/start
```

## Trien khai Google Cloud

Doc huong dan tung buoc:

```text
deploy/gcp/README.md
```

Production secrets, database dump, media archive, `app/etc/env.php` va Composer
credentials khong duoc commit vao Git.
