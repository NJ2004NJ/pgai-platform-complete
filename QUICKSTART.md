# 🚀 Guia de Início Rápido - PGAI

## Para Começar em 5 Minutos

### Opção 1: Docker (Recomendado)

```bash
# 1. Clone o repositório
git clone https://github.com/pgai/platform.git
cd platform

# 2. Configure variáveis de ambiente
cp .env.example .env
# Edite .env com suas configurações

# 3. Inicie com Docker Compose
docker-compose up -d

# 4. Acesse a aplicação
# Frontend: http://localhost
# API: http://localhost/api
# Banco: localhost:5432
```

### Opção 2: Instalação Manual

```bash
# 1. Pré-requisitos
# - Node.js 18+
# - PostgreSQL 14+
# - Redis (opcional)

# 2. Instalar dependências
npm install

# 3. Configurar banco de dados
createdb pgai_production
psql pgai_production < database.sql

# 4. Configurar .env
cp .env.example .env
# Edite com suas configurações

# 5. Iniciar backend
npm start

# 6. Abrir frontend
# Abra index.html no navegador
# ou use: python -m http.server 8000
```

---

## Acesso ao Sistema

### Credenciais Padrão (Desenvolvimento)

```
Email: admin@pgai.ao
Senha: admin123
```

**⚠️ IMPORTANTE:** Altere as credenciais padrão em produção!

---

## Estrutura de Diretórios

```
pgai/
├── server.js              # Backend API
├── index.html             # Frontend React
├── database.sql           # Schema do banco
├── package.json           # Dependências Node
├── Dockerfile             # Container backend
├── docker-compose.yml     # Orquestração containers
├── nginx.conf             # Configuração Nginx
├── .env.example           # Template de variáveis
├── README.md              # Documentação principal
├── DEPLOYMENT.md          # Guia de deployment
└── QUICKSTART.md          # Este arquivo
```

---

## Comandos Úteis

### Docker

```bash
# Iniciar todos os serviços
docker-compose up -d

# Ver logs
docker-compose logs -f

# Parar serviços
docker-compose down

# Rebuild após mudanças
docker-compose up -d --build

# Acessar container
docker exec -it pgai-backend sh
```

### Backend

```bash
# Desenvolvimento
npm run dev

# Produção
npm start

# Testes
npm test

# Ver logs (PM2)
pm2 logs pgai-backend
```

### Banco de Dados

```bash
# Conectar ao banco
psql -U pgai_user -d pgai_production

# Backup
pg_dump pgai_production > backup.sql

# Restaurar
psql pgai_production < backup.sql

# Migrations (futuro)
npm run migrate
```

---

## Endpoints da API

### Base URL
```
http://localhost:3000/api
```

### Autenticação
```bash
# Registrar
POST /api/auth/register
{
  "email": "user@example.com",
  "senha": "senha123",
  "nome": "Nome do Usuário",
  "perfil": "produtor_individual"
}

# Login
POST /api/auth/login
{
  "email": "user@example.com",
  "senha": "senha123"
}
```

### Produção
```bash
# Listar safras
GET /api/safras
Headers: { "Authorization": "Bearer <token>" }

# Criar safra
POST /api/safras
Headers: { "Authorization": "Bearer <token>" }
{
  "cultura": "Milho",
  "areaPlantada": 50,
  "dataPlantio": "2024-02-01",
  "previsaoColheita": "2024-08-01"
}
```

---

## Testar a API com cURL

```bash
# Health check
curl http://localhost:3000/health

# Login
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@pgai.ao","senha":"admin123"}'

# Listar safras (substitua <TOKEN>)
curl http://localhost:3000/api/safras \
  -H "Authorization: Bearer <TOKEN>"
```

---

## Solução de Problemas Comuns

### Porta 3000 já em uso
```bash
# Descobrir processo
lsof -i :3000

# Matar processo
kill -9 <PID>

# Ou mudar porta no .env
PORT=3001
```

### Erro de conexão com banco
```bash
# Verificar se PostgreSQL está rodando
sudo systemctl status postgresql

# Verificar credenciais no .env
DATABASE_URL=postgresql://usuario:senha@localhost:5432/database
```

### Frontend não carrega
```bash
# Servir com Python
python -m http.server 8000

# Ou com Node
npx http-server -p 8000

# Acesse: http://localhost:8000
```

---

## Próximos Passos

1. **Personalizar**: Edite cores, logos e textos
2. **Dados de Teste**: Crie safras, transações, etc.
3. **Integração**: Configure integrações bancárias
4. **Deploy**: Siga o DEPLOYMENT.md para produção
5. **Monitoramento**: Configure logs e métricas

---

## Recursos Adicionais

- 📚 [Documentação Completa](README.md)
- 🚀 [Guia de Deploy](DEPLOYMENT.md)
- 🐛 [Reportar Bug](https://github.com/pgai/platform/issues)
- 💬 [Comunidade](https://discord.gg/pgai)
- 📧 [Suporte](mailto:suporte@pgai.ao)

---

## Checklist Inicial

- [ ] Node.js 18+ instalado
- [ ] PostgreSQL 14+ instalado
- [ ] Dependências instaladas (`npm install`)
- [ ] Banco de dados criado
- [ ] Schema importado
- [ ] `.env` configurado
- [ ] Backend rodando (http://localhost:3000)
- [ ] Frontend acessível (http://localhost:8000)
- [ ] Login funcional
- [ ] Criar primeira safra

---

**🌾 Bem-vindo ao PGAI!**

Se tiver dúvidas, consulte a documentação ou entre em contato com o suporte.
