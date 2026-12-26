#!/usr/bin/env bash
# Hushyor'ni serverda ishga tushiradi yoki yangilaydi (Ubuntu/Debian, nginx).
#   git pull && sudo bash deploy.sh
# Qayta-qayta ishlatsa bo'ladi. Boshqa loyihalarning konteyner va nginx fayllariga tegmaydi.
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$0")")"

ENV_FILE=.env
SITE=hushyor
WEBROOT=/var/www/hushyor-certbot
AVAILABLE=/etc/nginx/sites-available/$SITE.conf
ENABLED=/etc/nginx/sites-enabled/$SITE.conf

say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
die() { printf '\n\033[1;31mXATO: %s\033[0m\n' "$*" >&2; exit 1; }
trap 'die "$LINENO-qatorda to‘xtadi: $BASH_COMMAND"' ERR

env_get() { sed -n "s/^$1=//p" "$ENV_FILE" | tail -1; }
env_set() {
  if grep -q "^$1=" "$ENV_FILE"; then sed -i "s|^$1=.*|$1=$2|" "$ENV_FILE"
  else printf '%s=%s\n' "$1" "$2" >> "$ENV_FILE"; fi
}
dc() { docker compose --env-file "$ENV_FILE" -f infra/docker-compose.prod.yml "$@"; }
port_busy() { [ -n "$(ss -Hltn "sport = :$1")" ]; }

# ---------------------------------------------------------------- tekshiruv
say "Tekshiruv"
[ "$(id -u)" = 0 ] || die "root kerak: sudo bash deploy.sh"
command -v docker >/dev/null || die "Docker o‘rnatilmagan"
docker compose version >/dev/null 2>&1 || die "Docker Compose v2 yo‘q: apt install docker-compose-plugin"
[ -f "$ENV_FILE" ] || die ".env yo‘q. Kompyuterdagi .env.prod faylini shu papkaga .env nomi bilan ko‘chiring"
sed -i 's/\r$//' "$ENV_FILE"
chmod 600 "$ENV_FILE"
for key in DOMAIN POSTGRES_PASSWORD JWT_SECRET TELEGRAM_BOT_TOKEN TELEGRAM_BOT_USERNAME; do
  [ -n "$(env_get $key)" ] || die ".env da $key bo‘sh"
done
[ "$(env_get APP_ENV)" = prod ] || die ".env da APP_ENV=prod bo‘lishi kerak (local .env ko‘chirilgan bo‘lishi mumkin)"
[ -n "$(env_get TELEGRAM_ADMIN_IDS)" ] || echo "Eslatma: TELEGRAM_ADMIN_IDS bo‘sh, botda “Adminga yozish” ishlamaydi"
case "$(env_get JWT_SECRET)" in change-me*) die "JWT_SECRET almashtirilmagan" ;; esac
DOMAIN=$(env_get DOMAIN)

need=()
command -v nginx >/dev/null || need+=(nginx)
command -v certbot >/dev/null || need+=(certbot)
command -v curl >/dev/null || need+=(curl)
if [ ${#need[@]} -gt 0 ]; then
  say "O‘rnatilmoqda: ${need[*]}"
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${need[@]}"
fi
[ -d /etc/nginx/sites-enabled ] || die "/etc/nginx/sites-enabled yo‘q, nginx boshqacha sozlangan"
nginx -t 2>/dev/null || die "Serverdagi nginx sozlamasida oldindan xato bor, avval uni tuzating: nginx -t"
other=$(grep -RlE "server_name[^;]*[[:space:]]$DOMAIN[[:space:];]" /etc/nginx/sites-enabled /etc/nginx/conf.d 2>/dev/null \
  | grep -vxF "$ENABLED" || true)
[ -z "$other" ] || die "$DOMAIN boshqa nginx faylida ham bor: $other"

# ---------------------------------------------------------------- port
# Tanlangan port .env da saqlanadi. Band bo'lsa (bizniki emas) keyingi bo'shi olinadi.
PORT=$(env_get API_PORT); PORT=${PORT:-9140}
mine=$(docker ps --filter label=com.docker.compose.project=hushyor \
  --filter label=com.docker.compose.service=api --format '{{.Ports}}')
if [[ "$mine" != *"127.0.0.1:$PORT->"* ]]; then
  while port_busy "$PORT"; do PORT=$((PORT + 1)); done
fi
env_set API_PORT "$PORT"
echo "Ichki port: 127.0.0.1:$PORT"

# ---------------------------------------------------------------- backend
if [ -n "$(dc ps -q --status running db 2>/dev/null)" ]; then
  say "Baza nusxasi olinmoqda"
  mkdir -p backups && chmod 700 backups
  file=backups/hushyor-$(date +%Y%m%d-%H%M%S).sql.gz
  dc exec -T db pg_dump -U hushyor hushyor | gzip > "$file"
  echo "$file"
  # Oxirgi 7 ta nusxa qoladi
  ls -1t backups/hushyor-*.sql.gz | tail -n +8 | xargs -r rm --
fi

say "Yig‘ish va ishga tushirish (api, worker, bot, db, redis)"
dc build api
if ! dc up -d --remove-orphans; then
  dc logs --tail 40 api
  die "Konteynerlar ko‘tarilmadi, sababi yuqoridagi logda"
fi
curl -fsS -m 10 "http://127.0.0.1:$PORT/health" >/dev/null
echo "API ishlayapti"

# ---------------------------------------------------------------- nginx + SSL
CERT=/etc/letsencrypt/live/$DOMAIN
acme="location /.well-known/acme-challenge/ { root $WEBROOT; }"

# stdin'dagi sozlamani qo'yadi; nginx qabul qilmasa, eskisini qaytaradi.
put_site() {
  local old=""
  if [ -f "$AVAILABLE" ]; then old=$(mktemp); cp "$AVAILABLE" "$old"; fi
  cat > "$AVAILABLE"
  ln -sfn "$AVAILABLE" "$ENABLED"
  if ! nginx -t; then
    if [ -n "$old" ]; then cp "$old" "$AVAILABLE"; else rm -f "$ENABLED" "$AVAILABLE"; fi
    die "nginx sozlamani qabul qilmadi, avvalgi holat qaytarildi"
  fi
  [ -z "$old" ] || rm -f "$old"
  if systemctl is-active -q nginx; then systemctl reload nginx; else systemctl start nginx; fi
}

mkdir -p "$WEBROOT"
if [ ! -f "$CERT/fullchain.pem" ]; then
  say "SSL sertifikat olinmoqda: $DOMAIN"
  put_site <<NGINX
server {
    listen 80;
    server_name $DOMAIN;
    $acme
    location / { return 404; }
}
NGINX
  email=$(env_get CERTBOT_EMAIL)
  if [ -n "$email" ]; then contact=(-m "$email"); else contact=(--register-unsafely-without-email); fi
  # Uzaytirish avtomatik (certbot.timer), yangilanganda nginx qayta o'qiydi.
  certbot certonly --webroot -w "$WEBROOT" -d "$DOMAIN" --cert-name "$DOMAIN" \
    --non-interactive --agree-tos "${contact[@]}" --deploy-hook "systemctl reload nginx"
fi

say "nginx sozlanmoqda"
put_site <<NGINX
# deploy.sh yozadi, qo'lda o'zgartirilsa keyingi deploy'da yo'qoladi.
server {
    listen 80;
    server_name $DOMAIN;
    $acme
    location / { return 301 https://\$host\$request_uri; }
}

server {
    listen 443 ssl http2;
    server_name $DOMAIN;

    ssl_certificate     $CERT/fullchain.pem;
    ssl_certificate_key $CERT/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;

    client_max_body_size 20m;

    location / {
        proxy_pass http://127.0.0.1:$PORT;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$remote_addr;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 60s;
    }
}
NGINX

# ---------------------------------------------------------------- yakuniy tekshiruv
say "Yakuniy tekshiruv"
# Yiqilib qayta turayotgan konteyner ham "running" ko'rinadi, shuning uchun
# 10 soniya ichida qayta ishga tushganini ham tekshiramiz.
state() { docker inspect -f '{{.State.Status}} {{.RestartCount}}' "$(dc ps -aq "$1")"; }
declare -A before
for s in db redis api worker bot; do before[$s]=$(state "$s"); done
sleep 10
dc ps
bad=""
for s in db redis api worker bot; do
  now=$(state "$s")
  if [[ "$now" != running* || "$now" != "${before[$s]}" ]]; then bad="$bad $s"; fi
done
if [ -n "$bad" ]; then
  # shellcheck disable=SC2086
  dc logs --tail 30 $bad
  die "Ishlamayapti:$bad"
fi
if [[ "$(dc logs --since 60s bot 2>&1)" == *TelegramConflictError* ]]; then
  printf '\n\033[1;33mDIQQAT: bot boshqa joyda ham ishlayapti (masalan, kompyuteringizda). U yerdagisini to‘xtating.\033[0m\n'
fi
curl -fsS -m 15 --resolve "$DOMAIN:443:127.0.0.1" "https://$DOMAIN/health"; echo
say "Tayyor: https://$DOMAIN  (bot: @$(env_get TELEGRAM_BOT_USERNAME))"
