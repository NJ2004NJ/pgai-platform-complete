const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

const app = express();
const PORT = process.env.PORT || 3000;
const JWT_SECRET = process.env.JWT_SECRET || 'pgai-secret-key-2024';

// Middleware
app.use(helmet());
app.use(cors());
app.use(express.json());

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutos
  max: 100
});
app.use('/api/', limiter);

// In-memory database (substituir por PostgreSQL em produção)
const db = {
  users: [],
  safras: [],
  financas: [],
  transportes: [],
  funcionarios: [],
  vendas: []
};

// Middleware de autenticação
const authenticateToken = (req, res, next) => {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];

  if (!token) {
    return res.status(401).json({ error: 'Token não fornecido' });
  }

  jwt.verify(token, JWT_SECRET, (err, user) => {
    if (err) {
      return res.status(403).json({ error: 'Token inválido' });
    }
    req.user = user;
    next();
  });
};

// ========== AUTENTICAÇÃO ==========

// Registro
app.post('/api/auth/register', async (req, res) => {
  try {
    const { email, senha, nome, perfil } = req.body;

    // Verificar se usuário já existe
    if (db.users.find(u => u.email === email)) {
      return res.status(400).json({ error: 'Email já cadastrado' });
    }

    // Hash da senha
    const hashedPassword = await bcrypt.hash(senha, 10);

    const user = {
      id: db.users.length + 1,
      email,
      senha: hashedPassword,
      nome,
      perfil,
      criadoEm: new Date().toISOString()
    };

    db.users.push(user);

    const token = jwt.sign({ id: user.id, email: user.email, perfil: user.perfil }, JWT_SECRET);

    res.status(201).json({
      token,
      user: { id: user.id, email: user.email, nome: user.nome, perfil: user.perfil }
    });
  } catch (error) {
    res.status(500).json({ error: 'Erro ao registrar usuário' });
  }
});

// Login
app.post('/api/auth/login', async (req, res) => {
  try {
    const { email, senha } = req.body;

    const user = db.users.find(u => u.email === email);
    if (!user) {
      return res.status(401).json({ error: 'Credenciais inválidas' });
    }

    const validPassword = await bcrypt.compare(senha, user.senha);
    if (!validPassword) {
      return res.status(401).json({ error: 'Credenciais inválidas' });
    }

    const token = jwt.sign({ id: user.id, email: user.email, perfil: user.perfil }, JWT_SECRET);

    res.json({
      token,
      user: { id: user.id, email: user.email, nome: user.nome, perfil: user.perfil }
    });
  } catch (error) {
    res.status(500).json({ error: 'Erro ao fazer login' });
  }
});

// ========== PRODUÇÃO - SAFRAS ==========

// Criar safra
app.post('/api/safras', authenticateToken, (req, res) => {
  try {
    const safra = {
      id: db.safras.length + 1,
      ...req.body,
      usuarioId: req.user.id,
      criadoEm: new Date().toISOString()
    };

    db.safras.push(safra);
    res.status(201).json(safra);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao criar safra' });
  }
});

// Listar safras
app.get('/api/safras', authenticateToken, (req, res) => {
  try {
    const safras = db.safras.filter(s => s.usuarioId === req.user.id);
    res.json(safras);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao listar safras' });
  }
});

// Atualizar safra
app.put('/api/safras/:id', authenticateToken, (req, res) => {
  try {
    const safraIndex = db.safras.findIndex(s => s.id === parseInt(req.params.id) && s.usuarioId === req.user.id);
    
    if (safraIndex === -1) {
      return res.status(404).json({ error: 'Safra não encontrada' });
    }

    db.safras[safraIndex] = {
      ...db.safras[safraIndex],
      ...req.body,
      atualizadoEm: new Date().toISOString()
    };

    res.json(db.safras[safraIndex]);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao atualizar safra' });
  }
});

// Deletar safra
app.delete('/api/safras/:id', authenticateToken, (req, res) => {
  try {
    const safraIndex = db.safras.findIndex(s => s.id === parseInt(req.params.id) && s.usuarioId === req.user.id);
    
    if (safraIndex === -1) {
      return res.status(404).json({ error: 'Safra não encontrada' });
    }

    db.safras.splice(safraIndex, 1);
    res.status(204).send();
  } catch (error) {
    res.status(500).json({ error: 'Erro ao deletar safra' });
  }
});

// ========== FINANÇAS ==========

// Dashboard financeiro
app.get('/api/financas/dashboard', authenticateToken, (req, res) => {
  try {
    const financas = db.financas.filter(f => f.usuarioId === req.user.id);
    
    const fluxoCaixa = financas.reduce((acc, f) => acc + (f.tipo === 'entrada' ? f.valor : -f.valor), 0);
    const receitas = financas.filter(f => f.tipo === 'entrada').reduce((acc, f) => acc + f.valor, 0);
    const despesas = financas.filter(f => f.tipo === 'saida').reduce((acc, f) => acc + f.valor, 0);

    res.json({
      fluxoCaixa,
      receitas,
      despesas,
      transacoes: financas.length
    });
  } catch (error) {
    res.status(500).json({ error: 'Erro ao carregar dashboard' });
  }
});

// Registrar transação
app.post('/api/financas', authenticateToken, (req, res) => {
  try {
    const transacao = {
      id: db.financas.length + 1,
      ...req.body,
      usuarioId: req.user.id,
      criadoEm: new Date().toISOString()
    };

    db.financas.push(transacao);
    res.status(201).json(transacao);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao registrar transação' });
  }
});

// ========== LOGÍSTICA ==========

// Criar transporte
app.post('/api/transportes', authenticateToken, (req, res) => {
  try {
    const transporte = {
      id: db.transportes.length + 1,
      ...req.body,
      usuarioId: req.user.id,
      status: 'pendente',
      criadoEm: new Date().toISOString()
    };

    db.transportes.push(transporte);
    res.status(201).json(transporte);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao criar transporte' });
  }
});

// Listar transportes
app.get('/api/transportes', authenticateToken, (req, res) => {
  try {
    const transportes = db.transportes.filter(t => t.usuarioId === req.user.id);
    res.json(transportes);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao listar transportes' });
  }
});

// Atualizar status do transporte
app.patch('/api/transportes/:id/status', authenticateToken, (req, res) => {
  try {
    const transporteIndex = db.transportes.findIndex(t => t.id === parseInt(req.params.id) && t.usuarioId === req.user.id);
    
    if (transporteIndex === -1) {
      return res.status(404).json({ error: 'Transporte não encontrado' });
    }

    db.transportes[transporteIndex].status = req.body.status;
    db.transportes[transporteIndex].atualizadoEm = new Date().toISOString();

    res.json(db.transportes[transporteIndex]);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao atualizar status' });
  }
});

// ========== RECURSOS HUMANOS ==========

// Cadastrar funcionário
app.post('/api/funcionarios', authenticateToken, (req, res) => {
  try {
    const funcionario = {
      id: db.funcionarios.length + 1,
      ...req.body,
      usuarioId: req.user.id,
      criadoEm: new Date().toISOString()
    };

    db.funcionarios.push(funcionario);
    res.status(201).json(funcionario);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao cadastrar funcionário' });
  }
});

// Listar funcionários
app.get('/api/funcionarios', authenticateToken, (req, res) => {
  try {
    const funcionarios = db.funcionarios.filter(f => f.usuarioId === req.user.id);
    res.json(funcionarios);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao listar funcionários' });
  }
});

// ========== COMERCIALIZAÇÃO ==========

// Registrar venda
app.post('/api/vendas', authenticateToken, (req, res) => {
  try {
    const venda = {
      id: db.vendas.length + 1,
      ...req.body,
      usuarioId: req.user.id,
      criadoEm: new Date().toISOString()
    };

    db.vendas.push(venda);
    res.status(201).json(venda);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao registrar venda' });
  }
});

// Listar vendas
app.get('/api/vendas', authenticateToken, (req, res) => {
  try {
    const vendas = db.vendas.filter(v => v.usuarioId === req.user.id);
    res.json(vendas);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao listar vendas' });
  }
});

// Dashboard de vendas
app.get('/api/vendas/dashboard', authenticateToken, (req, res) => {
  try {
    const vendas = db.vendas.filter(v => v.usuarioId === req.user.id);
    
    const totalVendas = vendas.reduce((acc, v) => acc + v.valor, 0);
    const vendasMes = vendas.filter(v => {
      const dataVenda = new Date(v.criadoEm);
      const agora = new Date();
      return dataVenda.getMonth() === agora.getMonth() && dataVenda.getFullYear() === agora.getFullYear();
    });

    res.json({
      totalVendas,
      quantidadeVendas: vendas.length,
      vendasMes: vendasMes.length,
      mediaVenda: vendas.length > 0 ? totalVendas / vendas.length : 0
    });
  } catch (error) {
    res.status(500).json({ error: 'Erro ao carregar dashboard de vendas' });
  }
});

// ========== RELATÓRIOS E ANALYTICS ==========

// Visão geral da plataforma
app.get('/api/analytics/overview', authenticateToken, (req, res) => {
  try {
    const safras = db.safras.filter(s => s.usuarioId === req.user.id);
    const transportes = db.transportes.filter(t => t.usuarioId === req.user.id);
    const vendas = db.vendas.filter(v => v.usuarioId === req.user.id);
    const funcionarios = db.funcionarios.filter(f => f.usuarioId === req.user.id);

    res.json({
      safras: {
        total: safras.length,
        ativas: safras.filter(s => s.status === 'ativa').length
      },
      transportes: {
        total: transportes.length,
        ativos: transportes.filter(t => t.status === 'em_transito').length
      },
      vendas: {
        total: vendas.length,
        valorTotal: vendas.reduce((acc, v) => acc + v.valor, 0)
      },
      funcionarios: {
        total: funcionarios.length,
        ativos: funcionarios.filter(f => f.status === 'ativo').length
      }
    });
  } catch (error) {
    res.status(500).json({ error: 'Erro ao carregar overview' });
  }
});

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'OK', timestamp: new Date().toISOString() });
});

// Iniciar servidor
app.listen(PORT, () => {
  console.log(`🌾 PGAI Backend rodando na porta ${PORT}`);
  console.log(`📊 Ambiente: ${process.env.NODE_ENV || 'development'}`);
});
