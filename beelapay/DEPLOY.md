# Putting BeelaPay on your server

You get three addresses on one server:

| Address | What it is |
|---|---|
| `example.com` | Public website |
| `app.example.com` | Web app for customers, shops and staff |
| `api.example.com` | API, also used by the mobile app |

**This is a demo version.** Bank transfers, mobile money, cards, exchange rates and SMS are
simulated. Don't take real money or real identity documents with it.

## What you need

- A Linux server with 4 GB of memory and 20 GB of free disk. MongoDB 7 needs a processor with AVX, which
  the cheapest virtual servers sometimes lack.
- [Docker](https://docs.docker.com/engine/install/), including Docker Compose.
- Three DNS "A" records pointing at the server: `example.com`, `app.example.com` and `api.example.com`.
- Ports 80 and 443 open.

## Install

1. Copy the source code to the server and open the deployment folder:

   ```bash
   unzip beelapay-source.zip && cd beelapay/infrastructure/deploy
   ```

2. Create the settings file, with your own domain. This also creates random passwords and keys:

   ```bash
   ./setup.sh example.com
   ```

   Look through `.env`. Change the three addresses there if you want different ones.

3. Build and start. The first time takes several minutes. The databases are set up automatically:

   ```bash
   docker compose up -d --build
   ```

4. Check that everything says "running" or "healthy". `migrate` should say "Exited (0)":

   ```bash
   docker compose ps -a
   ```

5. Create the first admin. Copy the password it prints, because it is shown once:

   ```bash
   docker compose exec api npm run create-staff -- --phone +211900000001 --name "Your Name"
   ```

   Sign in with it at `https://app.example.com`. Some actions, such as reversing a payment, need a second
   staff member to approve them, so create another account with a different phone number.
   `--role` can be `super_admin` (the default), `admin`, `finance_operator`, `finance_approver`,
   `compliance`, `support` or `merchant_operator`.

## If nginx already runs on the server

1. In `.env`, empty this line: `COMPOSE_PROFILES=`
2. Start as above. The parts then listen only on the server itself:

   | Address | Send to |
   |---|---|
   | `example.com` | `http://127.0.0.1:5174` |
   | `app.example.com` | `http://127.0.0.1:5173` |
   | `api.example.com` | `http://127.0.0.1:4000` |

3. Add one block like this per address, then get certificates with `certbot --nginx`:

   ```nginx
   server {
     listen 80;
     server_name api.example.com;
     client_max_body_size 10m;
     location / {
       proxy_pass http://127.0.0.1:4000;
       proxy_set_header Host $host;
       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
       proxy_set_header X-Forwarded-Proto $scheme;
     }
   }
   ```

If Cloudflare or a load balancer sits in front as well, set `TRUST_PROXY: 2` for `api` in
`docker-compose.yml`. Otherwise all visitors share one rate limit.

## Showing it to someone

1. Open an account at `https://app.example.com/register`. The code appears on screen, because no SMS is sent.
2. Choose a PIN, then create and activate a wallet.
3. Add money. It is test money.
4. Under identity verification, upload **both** an ID and a selfie. Any picture works. With only one, it is rejected.
5. Sign in as staff and approve the customer. They can then order cards.

Codes for password and PIN resets are never shown on screen, since anyone could then take over an account.
You can read them on the server:

```bash
docker compose logs api | grep sandbox-sms | tail -3
```

## Changing something

- **Prices, interest, banks and provider charges:** as staff, under System configuration.
- **Addresses, or website wording:** edit `.env`, then run `docker compose up -d --build`.
- **New source code:** back up, replace the files but keep `infrastructure/deploy/.env`, then run the same
  command. Database updates run by themselves.

## Backup

Do this daily, and keep copies on another machine, together with `.env`:

```bash
docker compose exec -T postgres pg_dump -U beelapay -Fc beelapay_ledger > ledger.dump
```

```bash
docker compose exec -T mongodb mongodump --quiet --archive --gzip --db beelapay > app.gz
```

```bash
docker compose exec -T api tar -C /data/documents -cf - . > documents.tar
```

To restore on a new, empty server, use the same `.env` and start only the databases:

```bash
docker compose up -d --wait postgres mongodb
```

```bash
docker compose exec -T postgres pg_restore -U beelapay -d beelapay_ledger < ledger.dump
```

```bash
docker compose exec -T mongodb mongorestore --quiet --archive --gzip < app.gz
```

```bash
docker compose up -d --build --wait api && docker compose exec -T api tar -C /data/documents -xf - < documents.tar
```

```bash
docker compose up -d --build
```

`docker compose down` stops everything and keeps the data. Adding `-v` **deletes all data**.

## Mobile app

The Android app must be built with your API address:

```bash
cd apps/mobile && flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

The iPhone app needs a Mac. See `apps/mobile/ios/README.md`.

## If something is wrong

| What you see | What to do |
|---|---|
| Any problem | `docker compose logs --tail 100 api` |
| Certificate warning, or no page | Check the three DNS records and ports 80 and 443, then `docker compose logs caddy` |
| "Couldn't connect" in the web app | An address in `.env` is wrong. Correct it and rebuild with `docker compose up -d --build` |
| `mongodb` keeps restarting | The processor has no AVX. Use another server type |
| Password authentication failed | `.env` was replaced after the database was created. Put the original back |

## Before real customers

In `.env`, set `NODE_ENV=production`, `SHOW_SIGNUP_CODES=false` and `SAMPLE_PROVIDER_CHARGES=false`.
That alone is not enough: BeelaPay also needs its licences and approvals, and real SMS, bank, mobile-money,
card and exchange-rate services. See `documentation/19_Production_Readiness_Operations.md` and
`documentation/22_MVP_Gap_Analysis.md`.
