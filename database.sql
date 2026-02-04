-- ============================================
-- PGAI - Database Schema
-- Plataforma de Gestão Agroindustrial Integrada
-- PostgreSQL 14+
-- ============================================

-- Extensões necessárias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- ============================================
-- TABELA: users
-- Gerenciamento de usuários do sistema
-- ============================================
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    senha_hash VARCHAR(255) NOT NULL,
    nome VARCHAR(255) NOT NULL,
    perfil VARCHAR(50) NOT NULL CHECK (perfil IN ('produtor_individual', 'cooperativa', 'agroindustria', 'banco', 'admin')),
    telefone VARCHAR(20),
    documento VARCHAR(50),
    ativo BOOLEAN DEFAULT true,
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ultimo_acesso TIMESTAMP
);

-- Índices para users
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_perfil ON users(perfil);

-- ============================================
-- TABELA: safras
-- Gestão de safras e produção agrícola
-- ============================================
CREATE TABLE safras (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    cultura VARCHAR(100) NOT NULL,
    area_plantada DECIMAL(10, 2) NOT NULL, -- em hectares
    data_plantio DATE NOT NULL,
    previsao_colheita DATE NOT NULL,
    data_colheita DATE,
    quantidade_colhida DECIMAL(10, 2), -- em toneladas
    status VARCHAR(50) DEFAULT 'planejada' CHECK (status IN ('planejada', 'plantada', 'em_desenvolvimento', 'colhida', 'cancelada')),
    observacoes TEXT,
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para safras
CREATE INDEX idx_safras_usuario ON safras(usuario_id);
CREATE INDEX idx_safras_status ON safras(status);
CREATE INDEX idx_safras_cultura ON safras(cultura);

-- ============================================
-- TABELA: insumos
-- Controle de insumos utilizados nas safras
-- ============================================
CREATE TABLE insumos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    safra_id UUID NOT NULL REFERENCES safras(id) ON DELETE CASCADE,
    tipo VARCHAR(50) NOT NULL CHECK (tipo IN ('fertilizante', 'semente', 'pesticida', 'defensivo', 'outro')),
    nome VARCHAR(255) NOT NULL,
    quantidade DECIMAL(10, 2) NOT NULL,
    unidade VARCHAR(20) NOT NULL, -- kg, L, unidades
    custo_unitario DECIMAL(10, 2),
    custo_total DECIMAL(12, 2),
    fornecedor VARCHAR(255),
    data_aplicacao DATE,
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para insumos
CREATE INDEX idx_insumos_safra ON insumos(safra_id);
CREATE INDEX idx_insumos_tipo ON insumos(tipo);

-- ============================================
-- TABELA: financas
-- Controle financeiro e transações
-- ============================================
CREATE TABLE financas (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    tipo VARCHAR(20) NOT NULL CHECK (tipo IN ('entrada', 'saida')),
    categoria VARCHAR(100) NOT NULL, -- venda, compra_insumo, salario, etc
    descricao TEXT,
    valor DECIMAL(12, 2) NOT NULL,
    moeda VARCHAR(10) DEFAULT 'KZ',
    data_transacao DATE NOT NULL,
    metodo_pagamento VARCHAR(50), -- dinheiro, transferencia, cheque
    referencia VARCHAR(100), -- número de nota fiscal, recibo
    safra_id UUID REFERENCES safras(id),
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para financas
CREATE INDEX idx_financas_usuario ON financas(usuario_id);
CREATE INDEX idx_financas_tipo ON financas(tipo);
CREATE INDEX idx_financas_data ON financas(data_transacao);

-- ============================================
-- TABELA: transportes
-- Gestão de logística e transportes
-- ============================================
CREATE TABLE transportes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    veiculo VARCHAR(100) NOT NULL,
    placa VARCHAR(20),
    motorista VARCHAR(255) NOT NULL,
    telefone_motorista VARCHAR(20),
    origem VARCHAR(255) NOT NULL,
    destino VARCHAR(255) NOT NULL,
    carga_descricao TEXT,
    peso DECIMAL(10, 2), -- em toneladas
    data_saida TIMESTAMP,
    data_chegada TIMESTAMP,
    status VARCHAR(50) DEFAULT 'pendente' CHECK (status IN ('pendente', 'em_transito', 'concluido', 'cancelado')),
    custo DECIMAL(12, 2),
    observacoes TEXT,
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para transportes
CREATE INDEX idx_transportes_usuario ON transportes(usuario_id);
CREATE INDEX idx_transportes_status ON transportes(status);
CREATE INDEX idx_transportes_data_saida ON transportes(data_saida);

-- ============================================
-- TABELA: funcionarios
-- Gestão de recursos humanos
-- ============================================
CREATE TABLE funcionarios (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    nome VARCHAR(255) NOT NULL,
    cpf VARCHAR(20) UNIQUE,
    cargo VARCHAR(100) NOT NULL,
    data_admissao DATE NOT NULL,
    data_demissao DATE,
    salario DECIMAL(10, 2),
    telefone VARCHAR(20),
    email VARCHAR(255),
    endereco TEXT,
    status VARCHAR(50) DEFAULT 'ativo' CHECK (status IN ('ativo', 'inativo', 'ferias', 'afastado')),
    observacoes TEXT,
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para funcionarios
CREATE INDEX idx_funcionarios_usuario ON funcionarios(usuario_id);
CREATE INDEX idx_funcionarios_status ON funcionarios(status);
CREATE INDEX idx_funcionarios_cargo ON funcionarios(cargo);

-- ============================================
-- TABELA: folha_pagamento
-- Controle de pagamentos de funcionários
-- ============================================
CREATE TABLE folha_pagamento (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    funcionario_id UUID NOT NULL REFERENCES funcionarios(id) ON DELETE CASCADE,
    mes_referencia DATE NOT NULL,
    salario_base DECIMAL(10, 2) NOT NULL,
    bonus DECIMAL(10, 2) DEFAULT 0,
    descontos DECIMAL(10, 2) DEFAULT 0,
    valor_liquido DECIMAL(10, 2) NOT NULL,
    data_pagamento DATE,
    status VARCHAR(50) DEFAULT 'pendente' CHECK (status IN ('pendente', 'pago', 'cancelado')),
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para folha_pagamento
CREATE INDEX idx_folha_funcionario ON folha_pagamento(funcionario_id);
CREATE INDEX idx_folha_mes ON folha_pagamento(mes_referencia);
CREATE INDEX idx_folha_status ON folha_pagamento(status);

-- ============================================
-- TABELA: vendas
-- Gestão de vendas e comercialização
-- ============================================
CREATE TABLE vendas (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    safra_id UUID REFERENCES safras(id),
    cliente VARCHAR(255) NOT NULL,
    produto VARCHAR(255) NOT NULL,
    quantidade DECIMAL(10, 2) NOT NULL,
    unidade VARCHAR(20) NOT NULL,
    preco_unitario DECIMAL(10, 2) NOT NULL,
    valor_total DECIMAL(12, 2) NOT NULL,
    data_venda DATE NOT NULL,
    forma_pagamento VARCHAR(50),
    status VARCHAR(50) DEFAULT 'pendente' CHECK (status IN ('pendente', 'confirmada', 'entregue', 'cancelada')),
    observacoes TEXT,
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para vendas
CREATE INDEX idx_vendas_usuario ON vendas(usuario_id);
CREATE INDEX idx_vendas_safra ON vendas(safra_id);
CREATE INDEX idx_vendas_data ON vendas(data_venda);
CREATE INDEX idx_vendas_status ON vendas(status);

-- ============================================
-- TABELA: contratos
-- Contratos de venda e parcerias
-- ============================================
CREATE TABLE contratos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    tipo VARCHAR(50) NOT NULL CHECK (tipo IN ('venda', 'compra', 'parceria', 'arrendamento')),
    contraparte VARCHAR(255) NOT NULL,
    descricao TEXT NOT NULL,
    valor DECIMAL(12, 2),
    data_inicio DATE NOT NULL,
    data_fim DATE,
    arquivo_url VARCHAR(500),
    status VARCHAR(50) DEFAULT 'ativo' CHECK (status IN ('ativo', 'concluido', 'cancelado')),
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para contratos
CREATE INDEX idx_contratos_usuario ON contratos(usuario_id);
CREATE INDEX idx_contratos_tipo ON contratos(tipo);
CREATE INDEX idx_contratos_status ON contratos(status);

-- ============================================
-- TABELA: estoque
-- Controle de estoque de produtos
-- ============================================
CREATE TABLE estoque (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    produto VARCHAR(255) NOT NULL,
    quantidade DECIMAL(10, 2) NOT NULL,
    unidade VARCHAR(20) NOT NULL,
    localizacao VARCHAR(255),
    safra_id UUID REFERENCES safras(id),
    data_entrada DATE NOT NULL,
    data_validade DATE,
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para estoque
CREATE INDEX idx_estoque_usuario ON estoque(usuario_id);
CREATE INDEX idx_estoque_produto ON estoque(produto);

-- ============================================
-- TABELA: credito_agricola
-- Gestão de crédito e financiamento
-- ============================================
CREATE TABLE credito_agricola (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    instituicao_financeira VARCHAR(255) NOT NULL,
    tipo_credito VARCHAR(100) NOT NULL,
    valor_solicitado DECIMAL(12, 2) NOT NULL,
    valor_aprovado DECIMAL(12, 2),
    taxa_juros DECIMAL(5, 2),
    prazo_meses INTEGER,
    data_solicitacao DATE NOT NULL,
    data_aprovacao DATE,
    status VARCHAR(50) DEFAULT 'em_analise' CHECK (status IN ('em_analise', 'aprovado', 'reprovado', 'ativo', 'quitado')),
    observacoes TEXT,
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para credito_agricola
CREATE INDEX idx_credito_usuario ON credito_agricola(usuario_id);
CREATE INDEX idx_credito_status ON credito_agricola(status);

-- ============================================
-- TABELA: auditoria
-- Log de ações do sistema
-- ============================================
CREATE TABLE auditoria (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    usuario_id UUID REFERENCES users(id),
    acao VARCHAR(100) NOT NULL,
    tabela VARCHAR(100),
    registro_id UUID,
    dados_antigos JSONB,
    dados_novos JSONB,
    ip VARCHAR(50),
    user_agent VARCHAR(500),
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para auditoria
CREATE INDEX idx_auditoria_usuario ON auditoria(usuario_id);
CREATE INDEX idx_auditoria_acao ON auditoria(acao);
CREATE INDEX idx_auditoria_data ON auditoria(criado_em);

-- ============================================
-- VIEWS
-- ============================================

-- View: Dashboard Financeiro
CREATE VIEW view_dashboard_financeiro AS
SELECT 
    u.id as usuario_id,
    u.nome,
    COALESCE(SUM(CASE WHEN f.tipo = 'entrada' THEN f.valor ELSE 0 END), 0) as total_receitas,
    COALESCE(SUM(CASE WHEN f.tipo = 'saida' THEN f.valor ELSE 0 END), 0) as total_despesas,
    COALESCE(SUM(CASE WHEN f.tipo = 'entrada' THEN f.valor ELSE -f.valor END), 0) as fluxo_caixa
FROM users u
LEFT JOIN financas f ON u.id = f.usuario_id
GROUP BY u.id, u.nome;

-- View: Produção Consolidada
CREATE VIEW view_producao_consolidada AS
SELECT 
    u.id as usuario_id,
    u.nome,
    COUNT(DISTINCT s.id) as total_safras,
    SUM(s.area_plantada) as area_total,
    SUM(s.quantidade_colhida) as producao_total,
    COUNT(CASE WHEN s.status = 'planejada' THEN 1 END) as safras_planejadas,
    COUNT(CASE WHEN s.status = 'em_desenvolvimento' THEN 1 END) as safras_em_desenvolvimento,
    COUNT(CASE WHEN s.status = 'colhida' THEN 1 END) as safras_colhidas
FROM users u
LEFT JOIN safras s ON u.id = s.usuario_id
GROUP BY u.id, u.nome;

-- View: Vendas Consolidadas
CREATE VIEW view_vendas_consolidadas AS
SELECT 
    u.id as usuario_id,
    u.nome,
    COUNT(v.id) as total_vendas,
    SUM(v.valor_total) as receita_vendas,
    AVG(v.valor_total) as ticket_medio
FROM users u
LEFT JOIN vendas v ON u.id = v.usuario_id
WHERE v.status = 'confirmada'
GROUP BY u.id, u.nome;

-- ============================================
-- TRIGGERS
-- ============================================

-- Trigger: Atualizar updated_at automaticamente
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.atualizado_em = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Aplicar trigger em todas as tabelas relevantes
CREATE TRIGGER update_safras_updated_at BEFORE UPDATE ON safras
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_transportes_updated_at BEFORE UPDATE ON transportes
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_funcionarios_updated_at BEFORE UPDATE ON funcionarios
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_vendas_updated_at BEFORE UPDATE ON vendas
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- DADOS DE EXEMPLO (Development)
-- ============================================

-- Usuário de teste (senha: admin123)
INSERT INTO users (email, senha_hash, nome, perfil) VALUES
('admin@pgai.ao', '$2a$10$YourHashedPasswordHere', 'Administrador PGAI', 'admin');

-- Culturas comuns em Angola
INSERT INTO safras (usuario_id, cultura, area_plantada, data_plantio, previsao_colheita, status) 
SELECT id, 'Milho', 50.00, '2024-02-01', '2024-08-01', 'em_desenvolvimento' 
FROM users WHERE email = 'admin@pgai.ao';

-- ============================================
-- GRANTS (Ajustar conforme necessário)
-- ============================================

-- GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO pgai_app;
-- GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO pgai_app;
