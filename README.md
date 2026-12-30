<a href="https://filigran.io"><img src="./.github/img/readme/banner.svg" width="100%" alt="XTM Platform for Docker by Filigran"></a>

<p align="center">
  <a href="https://github.com/FiligranHQ/xtm-docker/actions/workflows/validate-compose.yml"><img src="https://github.com/FiligranHQ/xtm-docker/actions/workflows/validate-compose.yml/badge.svg?branch=main" alt="compose"></a>
  <a href="https://filigran.io/docs/"><img src="https://img.shields.io/badge/docs-read-001BDA?style=flat-square&labelColor=0A0C1C" alt="docs"></a>
  <a href="https://community.filigran.io"><img src="https://img.shields.io/badge/community-slack-001BDA?style=flat-square&labelColor=0A0C1C&logo=slack&logoColor=white" alt="community"></a>
</p>

<p align="center"><b>The whole XTM Platform on one machine: XTM One, OpenCTI, OpenAEV and OpenCRQ, wired together by Docker Compose.</b></p>

With this repository, you run the four products of the [XTM Platform](https://filigran.io), the open platform for Agentic CTEM, with their workers, connectors, collectors and injectors and one shared infrastructure. Every integration between the products is configured from a single `.env` file: the products register with [XTM One](https://github.com/XTM-One-Platform/xtm-one), [OpenCTI](https://github.com/OpenCTI-Platform/opencti) and [OpenAEV](https://github.com/OpenAEV-Platform/openaev) exchange threats and coverage, and [OpenCRQ](https://github.com/OpenCRQ-Platform/opencrq) reads both to price the risk.

## Table of contents

- [Part of the XTM Platform](#part-of-the-xtm-platform)
- [Architecture](#architecture)
- [Integrations](#integrations)
- [Quick start](#quick-start)
- [Access](#access)
- [Editions](#editions)
- [Configuration](#configuration)
- [Included modules](#included-modules)
- [Operations](#operations)
- [Upgrade](#upgrade)
- [Troubleshooting](#troubleshooting)
- [Community](#community)
- [About Filigran](#about-filigran)

## Part of the XTM Platform

The XTM Platform has five products. Each owns stages of the CTEM loop; XTM One runs the loop across them. This stack contains XTM One, OpenCTI, OpenCRQ and OpenAEV. XTM Hub is the online library that the products connect to.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/xtm-platform-ctem-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./.github/img/readme/xtm-platform-ctem-light.svg">
  <img alt="The XTM Platform and the CTEM loop: XTM One at the core, OpenCTI, OpenCRQ and OpenAEV as modules, XTM Hub as the library, around the five stages scoping, discovery, prioritization, validation and mobilization" src="./.github/img/readme/xtm-platform-ctem-light.svg" width="100%">
</picture>

| | Product | Role in CTEM | In this stack | Repository |
|---|---|---|---|---|
| <picture><source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/mark-xtm-one-dark.svg"><img src="./.github/img/readme/mark-xtm-one-light.svg" width="24" alt=""></picture> | **XTM One** | Core and agentic layer: runs CTEM across the modules and gets the fix done | `xtm-one`, `xtm-one-worker` | [XTM-One-Platform/xtm-one](https://github.com/XTM-One-Platform/xtm-one) |
| <picture><source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/mark-opencti-dark.svg"><img src="./.github/img/readme/mark-opencti-light.svg" width="24" alt=""></picture> | **OpenCTI** | Scoping and Discovery: know the adversary and the threats that target you | `opencti`, `worker`, 10 connectors | [OpenCTI-Platform/opencti](https://github.com/OpenCTI-Platform/opencti) |
| <picture><source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/mark-opencrq-dark.svg"><img src="./.github/img/readme/mark-opencrq-light.svg" width="24" alt=""></picture> | **OpenCRQ** | Prioritization: turn exposure into financial risk | `opencrq` | [OpenCRQ-Platform/opencrq](https://github.com/OpenCRQ-Platform/opencrq) |
| <picture><source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/mark-openaev-dark.svg"><img src="./.github/img/readme/mark-openaev-light.svg" width="24" alt=""></picture> | **OpenAEV** | Validation: prove your defenses against real attacker techniques | `openaev`, 4 collectors, 2 injectors | [OpenAEV-Platform/openaev](https://github.com/OpenAEV-Platform/openaev) |
| <picture><source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/mark-xtm-hub-dark.svg"><img src="./.github/img/readme/mark-xtm-hub-light.svg" width="24" alt=""></picture> | **XTM Hub** | Tradecraft library and gateway: integrations, dashboards and scenarios for every product | online, not part of the stack | [XTM-Hub/xtm-hub](https://github.com/XTM-Hub/xtm-hub) |

## Architecture

The stack is one Compose project. It contains the four products, their workers and modules, XTM Composer to manage the connectors and collectors, and one shared infrastructure. PostgreSQL holds one database each for OpenAEV, XTM One and OpenCRQ. RustFS (S3) holds one bucket per product.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/architecture-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./.github/img/readme/architecture-light.svg">
  <img alt="Architecture of the stack: the browser reaches XTM One on 8090, OpenCTI on 8080, OpenCRQ on 8082 and OpenAEV on 8081; each product runs with its workers and modules; XTM Composer manages the connectors and collectors; Elasticsearch, PostgreSQL with pgvector, RustFS, RabbitMQ and Redis are shared" src="./.github/img/readme/architecture-light.svg" width="100%">
</picture>

`docker-compose.yml` includes one file per part of the stack:

| File | Services |
|------|----------|
| `infra/redis.yml` | Redis |
| `infra/elasticsearch.yml` | Elasticsearch |
| `infra/postgresql.yml` | PostgreSQL + pgvector |
| `infra/rustfs.yml` | RustFS (S3) |
| `infra/rabbitmq.yml` | RabbitMQ, with `infra/rabbitmq.conf` |
| `infra/opensandbox.yml` | OpenSandbox, with `infra/opensandbox.toml` (`opensandbox` profile only) |
| `modules/xtm-one.yml` | XTM One, its worker and the initialisation of its database |
| `modules/opencti.yml` | OpenCTI, its worker and the default OpenCTI connectors |
| `modules/openaev.yml` | OpenAEV and the default OpenAEV collectors and injectors |
| `modules/opencrq.yml` | OpenCRQ and the initialisation of its database and bucket |
| `modules/xtm-composer.yml` | XTM Composer and the generation of its RSA key |

## Integrations

Inside the stack, every call uses the service name as host name (`http://xtm-one:4000`, `http://opencti:8080`, `http://openaev:8080`, `http://opencrq:3002`), so the public host names never need to resolve inside Docker. The credentials come from `.env`; nothing is wired by hand.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/integrations-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./.github/img/readme/integrations-light.svg">
  <img alt="Who calls whom: OpenCTI, OpenAEV and OpenCRQ register with XTM One with the registration token; OpenCTI and OpenAEV call each other with their admin tokens; OpenCRQ reads OpenCTI and OpenAEV through its connectors with their admin tokens; OpenAEV calls OpenCRQ with the OpenCRQ admin token" src="./.github/img/readme/integrations-light.svg" width="100%">
</picture>

| Caller | Callee | Credential | What for |
|---|---|---|---|
| OpenCTI, OpenAEV, OpenCRQ | XTM One | `PLATFORM_REGISTRATION_TOKEN` | Registration, the embedded AI assistant; then short-lived per-user tokens both ways |
| XTM One | OpenCTI, OpenAEV, OpenCRQ | per-user tokens it signs | Agents and platform MCP servers, on `OPENCTI_API_URL`, `OPENAEV_API_URL`, `OPENCRQ_API_URL` |
| OpenCTI | OpenAEV | `OPENAEV_ADMIN_TOKEN` | Scenarios from threats, links to OpenAEV (`XTM__OPENAEV_*`) |
| OpenAEV | OpenCTI | `OPENCTI_ADMIN_TOKEN` | Threat intelligence and security coverage written back (`OPENAEV_XTM_OPENCTI_*`) |
| OpenCRQ | OpenCTI | `OPENCTI_ADMIN_TOKEN` | OpenCRQ connector; OpenCRQ creates and binds its "OpenCRQ threat feed" live stream at start |
| OpenCRQ | OpenAEV | `OPENAEV_ADMIN_TOKEN` | OpenCRQ connector reading the bulk snapshots (`BULK_SNAPSHOT_EXPORT` preview feature, enabled on OpenAEV) |
| OpenAEV | OpenCRQ | `OPENCRQ_ADMIN_TOKEN` | Pivots and product switcher (`OPENAEV_XTM_OPENCRQ_*`) |
| OpenCTI | OpenCRQ | none | Product switcher link (`XTM__OPENCRQ_URL`) |
| OpenCTI worker and connectors, XTM Composer | OpenCTI | `OPENCTI_ADMIN_TOKEN` | Ingestion and connector management |
| OpenAEV collectors and injectors, XTM Composer | OpenAEV | `OPENAEV_ADMIN_TOKEN` | Collection, injection and collector management |

Each product signs its requests with its public URL (`*_EXTERNAL_SCHEME`, `*_HOST`, `*_PORT`) as its identity. [Connect the modules to each other](https://filigran.io/docs/deploy/configure/connect-modules/#public-and-internal-urls) explains the public and internal URLs in detail.

## Quick start

> [!WARNING]
> As is, this Docker Compose setup is suitable for development and pre-production environments. A production deployment needs more planning than running this setup unchanged: sizing, high availability, backups, security hardening and monitoring.

Requirements:

- Docker Engine 20.10+ or Podman, with Docker Compose v2.20.2+
- Under Podman: prepare the host once, as [Podman](#podman) describes
- Minimum 32 GB RAM
- At least 50GB available disk space
- On a Mac with an Apple chip (or any ARM machine): Docker Desktop with **Use Rosetta for x86_64/amd64 emulation** on. XTM One is published for amd64 only and runs through emulation. `modules/xtm-one.yml` sets its platform to `linux/amd64`, so you need nothing else.

```bash
git clone https://github.com/FiligranHQ/xtm-docker.git && cd xtm-docker
```

On a Linux host, Elasticsearch needs `vm.max_map_count` at 1048576 or more, as [Increase virtual memory](https://www.elastic.co/docs/deploy-manage/deploy/self-managed/vm-max-map-count) in the Elasticsearch documentation explains. Check its value:

```bash
sysctl vm.max_map_count
```

If it is lower than 1048576, set it to 1048576 now, and write it to a file of `/etc/sysctl.d/` to keep it after a reboot:

```bash
sudo sysctl -w vm.max_map_count=1048576
echo 'vm.max_map_count = 1048576' | sudo tee /etc/sysctl.d/90-xtm-elasticsearch.conf
```

Create the configuration:

```bash
docker compose -f init.yml run --rm init
```

This creates `.env` from [.env.sample](.env.sample), with a random value for every password, key and token, the users of PostgreSQL and RabbitMQ, and mail sent to `localhost` until you set your SMTP server. It runs in a temporary Alpine container, so it needs nothing but Docker, on Linux, macOS and Windows. It prints the URLs and the admin passwords; every secret stays in `.env`, which only you can read. It never overwrites an existing `.env`.

> **Your own values:** edit `.env` afterwards, before the first start, for your host names (`*_HOST`, `*_EXTERNAL_SCHEME`, `*_PORT`), your SMTP server or the admin email (`XTM_ADMIN_EMAIL`). `OPENCTI_ENCRYPTION_KEY` is a 32-byte base64 key, not a UUID. `PLATFORM_REGISTRATION_TOKEN` is the shared secret that lets OpenCTI, OpenAEV and OpenCRQ register with XTM One: every platform of the stack uses the same value. The full XTM One configuration (admin password, the credentials of its PostgreSQL role, S3 bucket, license) lives at the bottom of `.env`.

Start the stack:

```bash
docker compose up -d
```

Each image in the compose files has the exact version that we test this stack with. `docker compose up -d` starts the whole XTM stack: XTM One, OpenCTI, OpenAEV, OpenCRQ, XTM Composer, the default connectors, collectors and injectors, and the shared services. Every module is part of the platform: none is optional.

Every product registers with XTM One with the secret `PLATFORM_REGISTRATION_TOKEN`. Keep one value for the whole stack. Never keep the published default `xtm-default-registration-token`: with it, XTM One registers no new platform and withholds the Filigran license from the products.

The first start takes several minutes. It is done when `docker compose ps` shows every service `healthy`, or `exited (0)` for the one-shot init services.

### Podman

The stack runs on Podman with Docker Compose v2.20.2 or later. Install Docker Compose, such as with `sudo dnf install docker-compose` on Fedora. When Docker Compose is installed, `podman compose` runs it and connects it to the Podman socket. Use `podman compose` in place of `docker compose`, and `podman` in place of `docker`, in the commands of this page.

podman-compose 1.6.0 cannot start this stack. It makes each container require the containers of its dependencies. A service that depends on an init service then fails to start, because the init service has already exited.

Run Podman either rootful or rootless, and prepare the host once as the matching section describes.

#### Rootful Podman

The containers run as root. Run every command of this page as root, such as `sudo podman compose up -d`.

1. Turn on the Podman API socket: `sudo systemctl enable --now podman.socket`.
2. Turn on `podman-restart.service`: `sudo systemctl enable podman-restart.service`. Without it, Podman does not start the containers again after a reboot, even with `restart: always`.

#### Rootless Podman

The containers run as your user, without root privileges. Run every command of this page as this user.

1. Turn on the Podman API socket: `systemctl --user enable --now podman.socket`.
2. Turn on `podman-restart.service`: `systemctl --user enable podman-restart.service`. Without it, Podman does not start the containers again after a reboot, even with `restart: always`.
3. Let your containers run when you are logged out: `sudo loginctl enable-linger "$USER"`. Without it, the containers stop when you log out.

## Access

| Service | URL | Sign in with |
|---|---|---|
| XTM One | http://localhost:8090 | `XTM_ADMIN_EMAIL` / `XTM_ONE_ADMIN_PASSWORD` |
| OpenCTI | http://localhost:8080 | `XTM_ADMIN_EMAIL` / `OPENCTI_ADMIN_PASSWORD` |
| OpenAEV | http://localhost:8081 | `XTM_ADMIN_EMAIL` / `OPENAEV_ADMIN_PASSWORD` |
| OpenCRQ | http://localhost:8082 | XTM One, as `XTM_ADMIN_EMAIL` (XTM One's administrator is OpenCRQ's super administrator) |
| RabbitMQ management | http://localhost:15672 | `RABBITMQ_DEFAULT_USER` / `RABBITMQ_DEFAULT_PASS` |
| RustFS (S3) API | http://localhost:9000 | `S3_ACCESS_KEY` / `S3_SECRET_KEY` |

The ports come from `XTM_ONE_PORT`, `OPENCTI_PORT`, `OPENCRQ_PORT` and `OPENAEV_PORT` in `.env`. The OpenAEV host port is also written in `modules/openaev.yml` (`8081:8080`): change both together. `XTM_ADMIN_EMAIL` is the admin email of XTM One, OpenCTI and OpenAEV, so the users match between them.

## Editions

Without a license, the stack starts in the Community Edition of the four products, free and open source. The Enterprise Edition uses the same images: a Filigran license turns it on, with nothing to reinstall. In XTM One, it runs the AI agents, the chat and the automations. [Editions and licensing](https://filigran.io/docs/start/editions/) lists what it adds to each product.

One license, installed in XTM One, is enough for the stack. When OpenCTI, OpenAEV and OpenCRQ register with XTM One, at their start and then every 5 minutes, XTM One returns the license to them, and each product it covers turns on its Enterprise Edition.

To try it:

1. In XTM One, open **Administration > Settings > Platform** and copy the **Instance ID**.
2. Request a trial license on the [Enterprise Edition trial page](https://filigran.io/enterprise-editions-trial/): choose XTM One and give this identifier. The license is free, lasts one month and arrives by email.
3. On the same page of XTM One, in the **Enterprise License** card, click **Install License** and paste the certificate.

To keep the license in the configuration instead, set `XTM_ONE_ENTERPRISE_LICENSE` in `.env` to the whole certificate, between double quotes, then run `docker compose up -d`:

```bash
XTM_ONE_ENTERPRISE_LICENSE="-----BEGIN CERTIFICATE-----
...
-----END CERTIFICATE-----"
```

For a production license, [contact Filigran](https://filigran.io/contact/).

## Configuration

Every setting lives in [`.env.sample`](.env.sample), one block per component:

| Block | Holds |
|---|---|
| `DEPENDENCIES` | RustFS, RabbitMQ and PostgreSQL credentials, `ELASTIC_MEMORY_SIZE`, SMTP and IMAP, the OpenSandbox key and profile |
| `COMMON` | `XTM_STACK_GEN`, `COMPOSE_PROJECT_NAME`, the socket of the container engine, the XTM Composer id, `PLATFORM_REGISTRATION_TOKEN`, `XTM_ADMIN_EMAIL` |
| `OPENCTI` | Public URL, admin password and token, health key, encryption key |
| `OPENCTI CONNECTORS`, `OPENCTI DEFAULT DATA` | The connector ids |
| `OPENAEV` | Public URL, admin password and token, health key, encryption key and salt, IMAP switch, PostgreSQL role |
| `OPENAEV COLLECTORS`, `OPENAEV INJECTORS` | The collector and injector ids, the optional NVD API key |
| `XTM ONE` | Public URL, admin password, secret key, PostgreSQL role, S3 bucket, enterprise license, logs, the OpenSandbox switch |
| `OPENCRQ` | Public URL, admin token, PostgreSQL role, S3 bucket |

**Memory.** Set `ELASTIC_MEMORY_SIZE` to `4G` on a 32 GB host, and to `8G` on 64 GB and more.

**Workers.** The OpenCTI `worker` service runs 3 replicas (`deploy.replicas` in `modules/opencti.yml`); raise it for a higher ingestion throughput.

**External access.** Behind a reverse proxy, set the public URL of each product. The calls inside the stack still use the service names:

```bash
OPENCTI_EXTERNAL_SCHEME=https
OPENCTI_HOST=opencti.example.com
OPENCTI_PORT=443
# the same for OPENAEV_*, OPENCRQ_* and XTM_ONE_*
```

**OpenAEV.** The one-shot service `openaev-db-init` creates its role and database in `pgsql` on each start. Set `OPENAEV_POSTGRES_USER` once. If you change it after the first start, the `openaev` database and its tables stay owned by the old role.

**OpenCRQ.** Two one-shot services prepare its storage on each start: `opencrq-db-init` creates its role and database in `pgsql`, and `opencrq-bucket-init` its bucket in RustFS. OpenCRQ registers with XTM One with `PLATFORM_REGISTRATION_TOKEN`. OpenCRQ creates its first tenant at its first start; its OpenCTI and OpenAEV connectors feed it from then on. Its limits in this stack:

- Its session cookie is `Secure`: over plain HTTP, browsers accept it on `localhost` only, so a remote OpenCRQ must be published over TLS (`OPENCRQ_EXTERNAL_SCHEME=https`).
- The links it shows to OpenCTI and OpenAEV objects use the internal connector URLs (`http://opencti:8080`, `http://openaev:8080`).
- Set `OPENCRQ_POSTGRES_USER` once. If you change it after the first start, the `opencrq` database and its tables stay owned by the old role.
- It adds an HTTP and a worker process (heap capped at 512 MB and 4 GB) and about 50 PostgreSQL connections at peak to the `pgsql` instance.
- The automatic threat feed stream and the admin token as a bearer need OpenCRQ `0.261122.0` or later. The OpenCRQ image of the stack is a later version. On an older OpenCRQ, link a service account to the connectors in **Integrations** by hand; OpenAEV cannot call it.

**OpenSandbox.** XTM One runs the code of its agents in a sandbox: custom tools, the code interpreter, and the checks and services an agent starts in a repository workspace. These features are off until an administrator turns them on in XTM One. Without OpenSandbox, custom tools and the code interpreter run their code in a restricted process of the XTM One containers (`XTM_ONE_CUSTOM_TOOL_SANDBOX=auto`), and the checks and services of a repository workspace do not run.

With the `opensandbox` profile, the stack also starts the OpenSandbox server. The server starts one isolated container per run. It is off by default: the server mounts the socket of the container engine to start those containers, which gives it control of every container of the host. To run it, set in `.env`:

```bash
COMPOSE_PROFILES=opensandbox
XTM_ONE_CUSTOM_TOOL_SANDBOX=opensandbox
```

`OPENSANDBOX_API_KEY`, which `init-env.sh` draws, is the key XTM One sends to the server. Then run `docker compose up -d`: `opensandbox` starts, and `xtm-one` and `xtm-one-worker` are recreated with the new setting. The containers it starts have no network access unless `XTM_ONE_OPENSANDBOX_NETWORK_ALLOW` lists domains.

## Included modules

| Product | Module | What it does |
|---|---|---|
| OpenCTI | Export File STIX, CSV, TXT | Export data in STIX 2.1, CSV or plain text |
| OpenCTI | Import File STIX, Import File YARA | Import STIX 2.1 bundles and YARA rules |
| OpenCTI | Import Document, Analysis | Import and analyse PDF, HTML and text documents |
| OpenCTI | Import External Reference | Import external references |
| OpenCTI | OpenCTI Datasets, MITRE ATT&CK | Default marking definitions and identities, the ATT&CK framework |
| OpenAEV | MITRE ATT&CK, OpenAEV Scenarios | Attack techniques, Filigran scenarios and payloads |
| OpenAEV | Atomic Red Team | Red Canary's Atomic Red Team tests |
| OpenAEV | NVD NIST CVE | CVE data from NVD (an API key is recommended) |
| OpenAEV | Nmap, Nuclei injectors | Network and vulnerability scanning |

## Operations

```bash
docker compose ps                    # state and health of every service
docker compose logs -f opencrq       # follow one service (opencti, openaev, xtm-one, ...)
docker compose down                  # stop the stack, data kept
docker compose down -v               # stop and DELETE every volume
```

## Upgrade

We make sure that you can start the whole stack from any commit of the `main` branch. We support an upgrade from a release of this repository to a later one.

`XTM_STACK_GEN` in `.env` is the generation of your stack. A new generation changes the data in the volumes or the keys of `.env`, and a script of [`upgrade/`](upgrade) moves a stack from one generation to the next. A stack started before the first release has no `XTM_STACK_GEN`: it is generation 0, and [Upgrade a stack of generation 0](#upgrade-a-stack-of-generation-0) explains how to upgrade it.

To run the latest version:

```bash
git pull
docker compose up -d --remove-orphans
```

To run a given release, check out its tag instead of `git pull`:

```bash
git checkout <tag>
docker compose up -d --remove-orphans
```

`docker compose up -d` downloads the images of the new version. It recreates only the services whose image or settings changed, and the data stays in the volumes. `--remove-orphans` removes the containers of the services that the new version no longer has.

`docker compose pull` is optional. It downloads again an image whose publisher published the same version again, such as a rebuilt third-party image.

Read the release notes of each product before an upgrade, and compare your `.env` with [`.env.sample`](.env.sample). If the new version adds a block to `.env.sample`, set its values in your `.env` before the first start of the new version.

### Back up before an upgrade

This step is optional. A product can migrate its data at the first start of a new version. A backup lets you go back to the previous version.

Stop the stack and copy each volume into an archive in `backup/`:

```bash
docker compose down
mkdir -p backup
for v in esdata s3data pgdata amqpdata redisdata rsakeys; do
  docker run --rm -v xtm_$v:/data:ro -v "$PWD/backup":/backup:z docker.io/library/alpine:3.25.0 tar czf /backup/$v.tar.gz -C /data .
done
```

`xtm_` is the prefix of the volumes. It comes from `COMPOSE_PROJECT_NAME` in `.env`. Then upgrade as above.

To go back, stop the stack, check out the previous version, and restore each volume from its archive:

```bash
docker compose down
git checkout <previous version>
for v in esdata s3data pgdata amqpdata redisdata rsakeys; do
  docker run --rm -v xtm_$v:/data -v "$PWD/backup":/backup:z docker.io/library/alpine:3.25.0 sh -c "find /data -mindepth 1 -delete && tar xzf /backup/$v.tar.gz -C /data"
done
docker compose up -d --remove-orphans
```

### Upgrade a stack of generation 0

Generation 0 is the stack before the first release. It ran Silo for the object storage, its PostgreSQL volume was `pgsqlshareddata`, and OpenAEV connected as the PostgreSQL superuser. The steps below keep your data.

Back up the stack first, as [Back up before an upgrade](#back-up-before-an-upgrade) explains, with `pgsqlshareddata` in place of `pgdata`. Elasticsearch moves from version 8 to version 9. Elasticsearch 8 cannot read the data that Elasticsearch 9 writes, so only the backup lets you go back.

1. Stop the stack, then update this clone:

   ```bash
   docker compose down
   git pull
   ```

2. Upgrade `.env` and the volumes:

   ```bash
   sh upgrade/gen-0-to-1.sh
   ```

   Under Podman, run `ENGINE=podman sh upgrade/gen-0-to-1.sh`. The script does not start the stack. It writes `XTM_STACK_GEN=1` in `.env` once every step succeeds. If it fails, run it again: each step checks whether it is done already. It does four steps:
   - In `.env`, it keeps every value that you set. It renames the keys that changed name, draws the keys that are new, and drops the keys that the stack no longer reads. It lists each change, and it keeps a copy of the previous `.env`. If your products had different admin emails, `XTM_ADMIN_EMAIL` takes the email of XTM One.
   - It copies the PostgreSQL volume `pgsqlshareddata` to `pgdata`.
   - It gives the `s3data` volume to the user that runs RustFS. MinIO and Silo wrote it as root, and RustFS does not start on it.
   - It creates the PostgreSQL role of OpenAEV, and gives it the database of OpenAEV and its tables.

3. Start the stack:

   ```bash
   docker compose up -d --remove-orphans
   ```

   `--remove-orphans` removes the `minio` container.

4. Once every product works, remove the former PostgreSQL volume:

   ```bash
   docker volume rm xtm_pgsqlshareddata
   ```

## Troubleshooting

**A service does not start.** Read `docker compose ps` and `docker compose logs <service>`. On a Linux host, Elasticsearch needs `vm.max_map_count` at 1048576 or more ([Increase virtual memory](https://www.elastic.co/docs/deploy-manage/deploy/self-managed/vm-max-map-count)). A one-shot init service (`openaev-db-init`, `xtm-one-db-init`, `opencrq-db-init`, `opencrq-bucket-init`) that exits with an error keeps its product down. Its error message usually names the missing value of `.env`.

**Check each integration direction.** First, check that the caller reaches the callee on the internal network. Then, check what the callee shows:

| Direction | Reachability | What to look at |
|---|---|---|
| OpenCTI → XTM One | `docker compose exec opencti wget -qO- http://xtm-one:4000/api/health` | XTM One, **Settings** → **MCP Endpoint**: OpenCTI reports `Connected`; the AI assistant appears in OpenCTI |
| OpenAEV → XTM One | `docker compose exec openaev wget -qO- http://xtm-one:4000/api/health` | Same, for OpenAEV |
| OpenCRQ → XTM One | `docker compose exec opencrq wget -qO- http://xtm-one:4000/api/health` | Same, for OpenCRQ; sign-in to OpenCRQ through XTM One works |
| XTM One → each product | `docker compose exec xtm-one curl -fsS http://opencti:8080/health?health_access_key=$OPENCTI_HEALTHCHECK_ACCESS_KEY` (OpenAEV: `http://openaev:8080/api/health?health_access_key=...`) | An agent answer on the product's data; a `401` means `XTM JWT rejected` in `docker compose logs xtm-one`, which names the issuer, audience or key URL that did not match |
| OpenCTI ⇄ OpenAEV | `docker compose exec opencti wget -qO- "http://openaev:8080/api/health?health_access_key=$OPENAEV_HEALTHCHECK_KEY"` | OpenAEV's coverage connector in the connector list of OpenCTI |
| OpenCRQ → OpenCTI | `docker compose exec opencrq wget -qO- "http://opencti:8080/health?health_access_key=$OPENCTI_HEALTHCHECK_ACCESS_KEY"` | The "OpenCRQ threat feed" live stream in OpenCTI's data sharing |
| OpenCRQ → OpenAEV | `docker compose exec opencrq wget -qO- "http://openaev:8080/api/health?health_access_key=$OPENAEV_HEALTHCHECK_KEY"` | The OpenAEV connector in OpenCRQ **Integrations** |
| OpenAEV → OpenCRQ | `docker compose exec openaev wget -S --spider http://opencrq:3002/` (any HTTP status answers: the port is reached) | The OpenCRQ pivots and product switcher in OpenAEV |

The `$...` values are read from your shell: export them from `.env` first, or paste them. When every direction is reachable and a product still shows as not connected, check that `PLATFORM_REGISTRATION_TOKEN` and the admin tokens are the same on both sides, that the clocks of the host are synchronised (the tokens between the products live 10 minutes), and see [Troubleshoot XTM One](https://filigran.io/docs/deploy/operate/xtm-one/#troubleshoot-xtm-one).

**OpenAEV fails to register its coverage connector in OpenCTI.** OpenAEV sends a GraphQL introspection query that OpenCTI refuses by default since `7.261109.0`. `modules/opencti.yml` allows it on OpenCTI (`APP__GRAPHQL__PLAYGROUND__FORCE_DISABLED_INTROSPECTION=false`) until a released OpenAEV no longer needs it ([OpenAEV-Platform/openaev#9647](https://github.com/OpenAEV-Platform/openaev/issues/9647)).

## Community

- **Questions and discussion**: the Filigran [community Slack](https://community.filigran.io).
- **Bugs in this stack**: [issues of this repository](https://github.com/FiligranHQ/xtm-docker/issues).
- **Bugs in a product**: [XTM One](https://github.com/XTM-One-Platform/xtm-one/issues), [OpenCTI](https://github.com/OpenCTI-Platform/opencti/issues), [OpenAEV](https://github.com/OpenAEV-Platform/openaev/issues), [OpenCRQ](https://github.com/OpenCRQ-Platform/opencrq/issues).
- **Contributing**: read the [contributing guide](CONTRIBUTING.md).

## About Filigran

The XTM Platform is designed and developed by [Filigran](https://filigran.io), the company behind the XTM Platform for Agentic CTEM.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./.github/img/readme/filigran-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./.github/img/readme/filigran-light.svg">
  <img alt="Filigran" src="./.github/img/readme/filigran-light.svg" width="240">
</picture>
