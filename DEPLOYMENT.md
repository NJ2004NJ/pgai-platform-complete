# 🚀 Guia de Deployment - PGAI

## Índice
1. [Preparação do Ambiente](#preparação-do-ambiente)
2. [Deployment em Produção](#deployment-em-produção)
3. [Configuração de Segurança](#configuração-de-segurança)
4. [Monitoramento](#monitoramento)
5. [Backup e Recuperação](#backup-e-recuperação)
6. [Troubleshooting](#troubleshooting)

---

## 1. Preparação do Ambiente

### 1.1 Requisitos do Servidor

#### Servidor de Aplicação
- **CPU**: 4 vCPUs (mínimo 2 vCPUs)
- **RAM**: 8 GB (mínimo 4 GB)
- **Storage**: 100 GB SSD
- **OS**: Ubuntu 22.04 LTS ou CentOS 8+

#### Servidor de Banco de Dados
- **CPU**: 4 vCPUs (mínimo 2 vCPUs)
- **RAM**: 16 GB (mínimo 8 GB)
- **Storage**: 500 GB SSD com IOPS provisionado
- **OS**: Ubuntu 22.04 LTS

### 1.2 Software Necessário

```bash
# Atualizar sistema
sudo apt update && sudo apt upgrade -y

# Instalar Node.js 18 LTS
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt install -y nodejs

# Instalar PostgreSQL 14
sudo apt install -y postgresql-14 postgresql-contrib-14

# Instalar Nginx
sudo apt install -y nginx

# Instalar PM2 (Process Manager)
sudo npm install -g pm2

# Instalar Redis (opcional, para cache)
sudo apt install -y redis-server

# Instalar certbot (SSL)
sudo apt install -y certbot python3-certbot-nginx
```

---

## 2. Deployment em Produção

### 2.1 Configuração do Banco de Dados

```bash
# Conectar ao PostgreSQL
sudo -u postgres psql

# Criar banco de dados e usuário
CREATE DATABASE pgai_production;
CREATE USER pgai_user WITH ENCRYPTED PASSWORD 'SuaSenhaSegura123!';
GRANT ALL PRIVILEGES ON DATABASE pgai_production TO pgai_user;

# Sair do psql
\q

# Importar schema
sudo -u postgres psql pgai_production < database.sql

# Configurar pg_hba.conf para permitir conexões locais
sudo nano /etc/postgresql/14/main/pg_hba.conf
# Adicionar: host pgai_production pgai_user 127.0.0.1/32 md5
sudo systemctl restart postgresql
```

### 2.2 Deploy do Backend

```bash
# Criar diretório da aplicação
sudo mkdir -p /var/www/pgai
sudo chown -R $USER:$USER /var/www/pgai

# Clonar ou copiar arquivos
cd /var/www/pgai
# git clone <seu-repositorio> . OU copiar arquivos

# Instalar dependências
npm install --production

# Criar arquivo .env
cat > .env << EOF
NODE_ENV=production
PORT=3000
DATABASE_URL=postgresql://pgai_user:SuaSenhaSegura123!@localhost:5432/pgai_production
JWT_SECRET=$(openssl rand -base64 32)
REDIS_URL=redis://localhost:6379
ALLOWED_ORIGINS=https://pgai.ao,https://www.pgai.ao
EOF

# Iniciar com PM2
pm2 start server.js --name pgai-backend
pm2 save
pm2 startup
```

### 2.3 Deploy do Frontend

```bash
# Criar diretório para frontend
sudo mkdir -p /var/www/pgai/public

# Copiar index.html
sudo cp index.html /var/www/pgai/public/

# Configurar Nginx
sudo nano /etc/nginx/sites-available/pgai
```

Adicionar a seguinte configuração:

```nginx
server {
    listen 80;
    server_name pgai.ao www.pgai.ao;

    # Frontend
    location / {
        root /var/www/pgai/public;
        index index.html;
        try_files $uri $uri/ /index.html;
    }

    # API Backend
    location /api {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # Segurança
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    # Gzip
    gzip on;
    gzip_vary on;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml application/xml+rss text/javascript;
}
```

```bash
# Ativar site
sudo ln -s /etc/nginx/sites-available/pgai /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx

# Configurar SSL com Let's Encrypt
sudo certbot --nginx -d pgai.ao -d www.pgai.ao
```

---

## 3. Configuração de Segurança

### 3.1 Firewall (UFW)

```bash
# Configurar firewall
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow 'Nginx Full'
sudo ufw enable
```

### 3.2 Fail2Ban (Proteção contra ataques)

```bash
# Instalar fail2ban
sudo apt install -y fail2ban

# Configurar
sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local
sudo nano /etc/fail2ban/jail.local

# Adicionar proteção para nginx
[nginx-http-auth]
enabled = true
filter = nginx-http-auth
port = http,https
logpath = /var/log/nginx/error.log

sudo systemctl restart fail2ban
```

### 3.3 PostgreSQL Hardening

```bash
# Editar postgresql.conf
sudo nano /etc/postgresql/14/main/postgresql.conf

# Configurações recomendadas:
# listen_addresses = 'localhost'
# max_connections = 100
# shared_buffers = 256MB
# effective_cache_size = 1GB
# work_mem = 4MB

sudo systemctl restart postgresql
```

---

## 4. Monitoramento

### 4.1 PM2 Monitoring

```bash
# Monitorar processos
pm2 monit

# Ver logs
pm2 logs pgai-backend

# Configurar PM2 Plus (opcional)
pm2 link <secret_key> <public_key>
```

### 4.2 Nginx Monitoring

```bash
# Verificar status
sudo systemctl status nginx

# Ver logs de acesso
sudo tail -f /var/log/nginx/access.log

# Ver logs de erro
sudo tail -f /var/log/nginx/error.log
```

### 4.3 Database Monitoring

```bash
# Conectar ao PostgreSQL
sudo -u postgres psql pgai_production

-- Ver conexões ativas
SELECT * FROM pg_stat_activity;

-- Ver tamanho do banco
SELECT pg_size_pretty(pg_database_size('pgai_production'));

-- Ver queries lentas
SELECT * FROM pg_stat_statements ORDER BY total_time DESC LIMIT 10;
```

---

## 5. Backup e Recuperação

### 5.1 Backup Automático do Banco de Dados

```bash
# Criar script de backup
sudo nano /usr/local/bin/backup-pgai.sh
```

```bash
#!/bin/bash
BACKUP_DIR="/var/backups/pgai"
DATE=$(date +%Y%m%d_%H%M%S)
mkdir -p $BACKUP_DIR

# Backup do banco
pg_dump -U pgai_user -h localhost pgai_production | gzip > $BACKUP_DIR/pgai_$DATE.sql.gz

# Manter apenas backups dos últimos 30 dias
find $BACKUP_DIR -name "pgai_*.sql.gz" -mtime +30 -delete

# Upload para cloud storage (opcional)
# aws s3 cp $BACKUP_DIR/pgai_$DATE.sql.gz s3://pgai-backups/
```

```bash
# Tornar executável
sudo chmod +x /usr/local/bin/backup-pgai.sh

# Agendar com cron (diário às 2AM)
sudo crontab -e
# Adicionar: 0 2 * * * /usr/local/bin/backup-pgai.sh
```

### 5.2 Restauração de Backup

```bash
# Restaurar backup
gunzip < /var/backups/pgai/pgai_20240101_020000.sql.gz | psql -U pgai_user -h localhost pgai_production
```

---

## 6. Troubleshooting

### 6.1 Servidor não inicia

```bash
# Verificar logs do PM2
pm2 logs pgai-backend --lines 100

# Verificar se porta está em uso
sudo lsof -i :3000

# Verificar variáveis de ambiente
pm2 env 0
```

### 6.2 Problemas de conexão com banco

```bash
# Testar conexão
psql -U pgai_user -h localhost -d pgai_production

# Verificar se PostgreSQL está rodando
sudo systemctl status postgresql

# Ver logs do PostgreSQL
sudo tail -f /var/log/postgresql/postgresql-14-main.log
```

### 6.3 Nginx 502 Bad Gateway

```bash
# Verificar se backend está rodando
pm2 status

# Verificar logs do Nginx
sudo tail -f /var/log/nginx/error.log

# Testar conexão local
curl http://localhost:3000/health
```

---

## 7. Variáveis de Ambiente (.env)

### Exemplo completo de .env para produção:

```bash
# Ambiente
NODE_ENV=production

# Servidor
PORT=3000
HOST=0.0.0.0

# Banco de Dados
DATABASE_URL=postgresql://pgai_user:SuaSenhaSegura@localhost:5432/pgai_production
DB_POOL_MIN=2
DB_POOL_MAX=10

# JWT
JWT_SECRET=<seu_secret_gerado_com_openssl>
JWT_EXPIRES_IN=7d

# Redis
REDIS_URL=redis://localhost:6379
REDIS_TTL=3600

# CORS
ALLOWED_ORIGINS=https://pgai.ao,https://www.pgai.ao

# Email (para notificações)
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=noreply@pgai.ao
SMTP_PASSWORD=<sua_senha>

# Cloud Storage (opcional)
AWS_ACCESS_KEY_ID=<sua_key>
AWS_SECRET_ACCESS_KEY=<seu_secret>
AWS_S3_BUCKET=pgai-uploads

# Logging
LOG_LEVEL=info
LOG_FILE=/var/log/pgai/app.log

# Rate Limiting
RATE_LIMIT_WINDOW_MS=900000
RATE_LIMIT_MAX_REQUESTS=100
```

---

## 8. Checklist de Deploy

- [ ] Servidor provisionado e configurado
- [ ] PostgreSQL instalado e configurado
- [ ] Banco de dados criado e schema importado
- [ ] Node.js e dependências instaladas
- [ ] Arquivo .env configurado corretamente
- [ ] Backend rodando com PM2
- [ ] Nginx configurado e testado
- [ ] SSL/HTTPS configurado
- [ ] Firewall (UFW) ativado
- [ ] Fail2Ban configurado
- [ ] Backup automático agendado
- [ ] Monitoramento configurado
- [ ] DNS apontando para o servidor
- [ ] Testes de carga realizados
- [ ] Documentação atualizada

---

## 9. Contatos de Suporte

- **DevOps**: devops@pgai.ao
- **Banco de Dados**: dba@pgai.ao
- **Segurança**: security@pgai.ao
- **Emergência 24/7**: +244 XXX XXX XXX

---

## 10. Atualizações e Manutenção

### Deploy de Novas Versões

```bash
# 1. Fazer backup
/usr/local/bin/backup-pgai.sh

# 2. Baixar nova versão
cd /var/www/pgai
git pull origin main

# 3. Instalar dependências
npm install --production

# 4. Rodar migrações de banco (se houver)
npm run migrate

# 5. Reiniciar aplicação
pm2 restart pgai-backend

# 6. Verificar saúde
curl https://pgai.ao/api/health
```

### Manutenção Regular

- **Diária**: Verificar logs e backups
- **Semanal**: Atualizar pacotes de segurança
- **Mensal**: Revisar métricas de performance
- **Trimestral**: Testes de recuperação de desastre

---

**PGAI** - Deployment Guide v1.0
