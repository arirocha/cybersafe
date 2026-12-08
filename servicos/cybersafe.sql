SET NAMES utf8mb4;
SET CHARACTER SET utf8mb4;

CREATE DATABASE IF NOT EXISTS cybersafe
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE cybersafe;

CREATE TABLE IF NOT EXISTS modulos (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    icone VARCHAR(50) NOT NULL DEFAULT 'shield-check',
    titulo VARCHAR(150) NOT NULL,
    subtitulo VARCHAR(255) NOT NULL,
    dificuldade VARCHAR(30) NOT NULL,
    duracao_minutos SMALLINT UNSIGNED NOT NULL,
    cor_destaque CHAR(7) NOT NULL DEFAULT '#0066FF',
    ordem SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_modulos_titulo (titulo)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS licoes (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    modulo_id INT UNSIGNED NOT NULL,
    titulo VARCHAR(150) NOT NULL,
    conteudo TEXT NOT NULL,
    ordem SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_licoes_modulo_titulo (modulo_id, titulo),
    CONSTRAINT fk_licoes_modulo
        FOREIGN KEY (modulo_id)
        REFERENCES modulos(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS questoes (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    modulo_id INT UNSIGNED NOT NULL,
    pergunta TEXT NOT NULL,
    explicacao TEXT NOT NULL,
    ordem SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_questoes_modulo
        FOREIGN KEY (modulo_id)
        REFERENCES modulos(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS alternativas (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    questao_id INT UNSIGNED NOT NULL,
    texto VARCHAR(255) NOT NULL,
    correta BOOLEAN NOT NULL DEFAULT FALSE,
    ordem SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    UNIQUE KEY uq_alternativas_questao_texto (questao_id, texto),
    CONSTRAINT fk_alternativas_questao
        FOREIGN KEY (questao_id)
        REFERENCES questoes(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;


INSERT INTO modulos (icone, titulo, subtitulo, dificuldade, duracao_minutos, cor_destaque, ordem)
SELECT 'lock-keyhole', 'Senhas Seguras',
       'Aprenda a criar e gerenciar senhas que realmente protegem você.',
       'Iniciante', 8, '#0066FF', 1
WHERE NOT EXISTS (SELECT 1 FROM modulos WHERE titulo = 'Senhas Seguras');

INSERT INTO modulos (icone, titulo, subtitulo, dificuldade, duracao_minutos, cor_destaque, ordem)
SELECT 'mail-warning', 'Phishing',
       'Reconheça e evite golpes que chegam por e-mail e mensagens.',
       'Iniciante', 10, '#F59E0B', 2
WHERE NOT EXISTS (SELECT 1 FROM modulos WHERE titulo = 'Phishing');

INSERT INTO modulos (icone, titulo, subtitulo, dificuldade, duracao_minutos, cor_destaque, ordem)
SELECT 'shield-check', 'Autenticação em Dois Fatores',
       'Uma camada extra de proteção para suas contas mais importantes.',
       'Iniciante', 7, '#7A3CFF', 3
WHERE NOT EXISTS (SELECT 1 FROM modulos WHERE titulo = 'Autenticação em Dois Fatores');

INSERT INTO modulos (icone, titulo, subtitulo, dificuldade, duracao_minutos, cor_destaque, ordem)
SELECT 'wifi', 'Wi-Fi Público',
       'Entenda os riscos de redes abertas e como se proteger.',
       'Intermediário', 9, '#06B6D4', 4
WHERE NOT EXISTS (SELECT 1 FROM modulos WHERE titulo = 'Wi-Fi Público');

INSERT INTO modulos (icone, titulo, subtitulo, dificuldade, duracao_minutos, cor_destaque, ordem)
SELECT 'bug', 'Malware',
       'Aprenda como softwares maliciosos funcionam e como evitá-los.',
       'Intermediário', 11, '#FF5C70', 5
WHERE NOT EXISTS (SELECT 1 FROM modulos WHERE titulo = 'Malware');

INSERT INTO modulos (icone, titulo, subtitulo, dificuldade, duracao_minutos, cor_destaque, ordem)
SELECT 'eye', 'Privacidade Digital',
       'Proteja seus dados pessoais no mundo conectado.',
       'Avançado', 12, '#4CD964', 6
WHERE NOT EXISTS (SELECT 1 FROM modulos WHERE titulo = 'Privacidade Digital');


INSERT INTO licoes (modulo_id, titulo, conteudo, ordem)
SELECT id,
       'O que é uma senha forte?',
       'Uma senha forte é longa, única e difícil de adivinhar. Evite usar nomes, datas de nascimento ou sequências simples.',
       1
FROM modulos
WHERE titulo = 'Senhas Seguras'
  AND NOT EXISTS (
      SELECT 1 FROM licoes
      WHERE licoes.modulo_id = modulos.id
        AND licoes.titulo = 'O que é uma senha forte?'
  );

INSERT INTO licoes (modulo_id, titulo, conteudo, ordem)
SELECT id,
       'Como criar uma senha segura',
       'Use uma combinação de palavras, números e símbolos. Para cada conta, utilize uma senha diferente.',
       2
FROM modulos
WHERE titulo = 'Senhas Seguras'
  AND NOT EXISTS (
      SELECT 1 FROM licoes
      WHERE licoes.modulo_id = modulos.id
        AND licoes.titulo = 'Como criar uma senha segura'
  );

INSERT INTO licoes (modulo_id, titulo, conteudo, ordem)
SELECT id,
       'Como armazenar suas senhas',
       'Um gerenciador de senhas pode ajudar a armazenar senhas únicas de maneira mais segura.',
       3
FROM modulos
WHERE titulo = 'Senhas Seguras'
  AND NOT EXISTS (
      SELECT 1 FROM licoes
      WHERE licoes.modulo_id = modulos.id
        AND licoes.titulo = 'Como armazenar suas senhas'
  );


INSERT INTO questoes (modulo_id, pergunta, explicacao, ordem)
SELECT id,
       'Qual característica ajuda a tornar uma senha mais segura?',
       'Uma senha segura deve ser longa, única e difícil de adivinhar.',
       1
FROM modulos
WHERE titulo = 'Senhas Seguras'
  AND NOT EXISTS (
      SELECT 1 FROM questoes
      WHERE questoes.modulo_id = modulos.id
        AND questoes.pergunta = 'Qual característica ajuda a tornar uma senha mais segura?'
  );

INSERT INTO questoes (modulo_id, pergunta, explicacao, ordem)
SELECT id,
       'Por que devemos utilizar senhas diferentes em cada conta?',
       'Se uma senha for descoberta, as outras contas continuarão protegidas quando utilizarem senhas diferentes.',
       2
FROM modulos
WHERE titulo = 'Senhas Seguras'
  AND NOT EXISTS (
      SELECT 1 FROM questoes
      WHERE questoes.modulo_id = modulos.id
        AND questoes.pergunta = 'Por que devemos utilizar senhas diferentes em cada conta?'
  );

INSERT INTO questoes (modulo_id, pergunta, explicacao, ordem)
SELECT id,
       'Qual recurso pode ajudar a armazenar senhas com segurança?',
       'Um gerenciador de senhas pode armazenar senhas únicas e ajudar o usuário a não precisar memorizá-las.',
       3
FROM modulos
WHERE titulo = 'Senhas Seguras'
  AND NOT EXISTS (
      SELECT 1 FROM questoes
      WHERE questoes.modulo_id = modulos.id
        AND questoes.pergunta = 'Qual recurso pode ajudar a armazenar senhas com segurança?'
  );


INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Usar uma senha longa e única.', TRUE, 1
FROM questoes
WHERE pergunta = 'Qual característica ajuda a tornar uma senha mais segura?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Usar uma senha longa e única.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Usar o nome do usuário.', FALSE, 2
FROM questoes
WHERE pergunta = 'Qual característica ajuda a tornar uma senha mais segura?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Usar o nome do usuário.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Repetir a mesma senha em todas as contas.', FALSE, 3
FROM questoes
WHERE pergunta = 'Qual característica ajuda a tornar uma senha mais segura?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Repetir a mesma senha em todas as contas.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Usar apenas números simples.', FALSE, 4
FROM questoes
WHERE pergunta = 'Qual característica ajuda a tornar uma senha mais segura?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Usar apenas números simples.'
  );


INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Para que todas as contas tenham a mesma senha.', FALSE, 1
FROM questoes
WHERE pergunta = 'Por que devemos utilizar senhas diferentes em cada conta?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Para que todas as contas tenham a mesma senha.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Para evitar que a descoberta de uma senha comprometa várias contas.', TRUE, 2
FROM questoes
WHERE pergunta = 'Por que devemos utilizar senhas diferentes em cada conta?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Para evitar que a descoberta de uma senha comprometa várias contas.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Porque senhas diferentes são sempre mais fáceis de memorizar.', FALSE, 3
FROM questoes
WHERE pergunta = 'Por que devemos utilizar senhas diferentes em cada conta?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Porque senhas diferentes são sempre mais fáceis de memorizar.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Para permitir que qualquer pessoa acesse as contas.', FALSE, 4
FROM questoes
WHERE pergunta = 'Por que devemos utilizar senhas diferentes em cada conta?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Para permitir que qualquer pessoa acesse as contas.'
  );


INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Um gerenciador de senhas.', TRUE, 1
FROM questoes
WHERE pergunta = 'Qual recurso pode ajudar a armazenar senhas com segurança?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Um gerenciador de senhas.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Um arquivo público compartilhado na internet.', FALSE, 2
FROM questoes
WHERE pergunta = 'Qual recurso pode ajudar a armazenar senhas com segurança?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Um arquivo público compartilhado na internet.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Uma mensagem enviada para várias pessoas.', FALSE, 3
FROM questoes
WHERE pergunta = 'Qual recurso pode ajudar a armazenar senhas com segurança?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Uma mensagem enviada para várias pessoas.'
  );

INSERT INTO alternativas (questao_id, texto, correta, ordem)
SELECT id, 'Uma lista escrita em um local público.', FALSE, 4
FROM questoes
WHERE pergunta = 'Qual recurso pode ajudar a armazenar senhas com segurança?'
  AND NOT EXISTS (
      SELECT 1 FROM alternativas
      WHERE alternativas.questao_id = questoes.id
        AND alternativas.texto = 'Uma lista escrita em um local público.'
  );


CREATE TABLE IF NOT EXISTS noticias (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT UNSIGNED NULL,
    titulo VARCHAR(200) NOT NULL,
    resumo TEXT NOT NULL,
    fonte_url VARCHAR(500) NOT NULL,
    autor_nome VARCHAR(150) NULL,
    anonima BOOLEAN NOT NULL DEFAULT FALSE,
    status ENUM('pendente', 'publicada', 'rejeitada') NOT NULL DEFAULT 'pendente',
    justificativa TEXT NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    publicada_em DATETIME NULL,
    INDEX idx_noticias_usuario (usuario_id, criado_em),
    INDEX idx_noticias_status_criado (status, criado_em)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

SET @coluna_usuario_noticias = (
    SELECT COUNT(*)
    FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'noticias'
      AND COLUMN_NAME = 'usuario_id'
);
SET @sql_coluna_usuario_noticias = IF(
    @coluna_usuario_noticias = 0,
    'ALTER TABLE noticias ADD COLUMN usuario_id INT UNSIGNED NULL AFTER id',
    'SELECT 1'
);
PREPARE stmt_coluna_usuario_noticias FROM @sql_coluna_usuario_noticias;
EXECUTE stmt_coluna_usuario_noticias;
DEALLOCATE PREPARE stmt_coluna_usuario_noticias;

SET @indice_usuario_noticias = (
    SELECT COUNT(*)
    FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'noticias'
      AND INDEX_NAME = 'idx_noticias_usuario'
);
SET @sql_indice_usuario_noticias = IF(
    @indice_usuario_noticias = 0,
    'ALTER TABLE noticias ADD INDEX idx_noticias_usuario (usuario_id, criado_em)',
    'SELECT 1'
);
PREPARE stmt_indice_usuario_noticias FROM @sql_indice_usuario_noticias;
EXECUTE stmt_indice_usuario_noticias;
DEALLOCATE PREPARE stmt_indice_usuario_noticias;

INSERT INTO noticias (titulo, resumo, fonte_url, autor_nome, anonima, status, publicada_em)
SELECT
    'Campanha alerta sobre golpes que usam falsas encomendas por SMS',
    'Mensagens fraudulentas simulam taxas de entrega pendentes para direcionar vítimas a páginas que roubam dados pessoais e bancários.',
    'https://www.gov.br/anatel/pt-br/assuntos/noticias',
    'Equipe CyberSafe', FALSE, 'publicada', CURRENT_TIMESTAMP
WHERE NOT EXISTS (
    SELECT 1 FROM noticias
    WHERE titulo = 'Campanha alerta sobre golpes que usam falsas encomendas por SMS'
);


CREATE TABLE IF NOT EXISTS forum_publicacoes (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    titulo VARCHAR(200) NOT NULL,
    texto TEXT NOT NULL,
    autor_nome VARCHAR(150) NOT NULL DEFAULT 'Usuário CyberSafe',
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    ativa BOOLEAN NOT NULL DEFAULT TRUE,
    INDEX idx_forum_publicacoes_ativas (ativa, criado_em)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS forum_respostas (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    publicacao_id INT UNSIGNED NOT NULL,
    texto TEXT NOT NULL,
    autor_nome VARCHAR(150) NOT NULL DEFAULT 'Usuário CyberSafe',
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ativa BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_forum_respostas_publicacao
        FOREIGN KEY (publicacao_id)
        REFERENCES forum_publicacoes(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    INDEX idx_forum_respostas_publicacao (publicacao_id, ativa, criado_em)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS forum_curtidas (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    publicacao_id INT UNSIGNED NOT NULL,
    cliente_id VARCHAR(100) NOT NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_forum_curtidas_publicacao
        FOREIGN KEY (publicacao_id)
        REFERENCES forum_publicacoes(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE KEY uq_forum_curtida_cliente (publicacao_id, cliente_id)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

INSERT INTO forum_publicacoes (titulo, texto, autor_nome)
SELECT
    'Como saber se um link recebido por SMS é seguro?',
    'Recebi uma mensagem dizendo que tenho uma encomenda retida. Existe alguma forma de verificar o link sem precisar abri-lo?',
    'Marina Costa'
WHERE NOT EXISTS (
    SELECT 1 FROM forum_publicacoes
    WHERE titulo = 'Como saber se um link recebido por SMS é seguro?'
);

INSERT INTO forum_publicacoes (titulo, texto, autor_nome)
SELECT
    'Aplicativo autenticador funciona sem internet?',
    'Gostaria de entender melhor como os códigos de autenticação são gerados e se dependem de conexão.',
    'Rafael Lima'
WHERE NOT EXISTS (
    SELECT 1 FROM forum_publicacoes
    WHERE titulo = 'Aplicativo autenticador funciona sem internet?'
);

INSERT INTO forum_respostas (publicacao_id, texto, autor_nome)
SELECT p.id,
       'O mais seguro é não usar o link da mensagem. Entre diretamente no aplicativo ou site oficial da transportadora e consulte o código de rastreio.',
       'Rafael Lima'
FROM forum_publicacoes p
WHERE p.titulo = 'Como saber se um link recebido por SMS é seguro?'
  AND NOT EXISTS (
      SELECT 1 FROM forum_respostas r
      WHERE r.publicacao_id = p.id
  );


CREATE TABLE IF NOT EXISTS usuarios (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    email VARCHAR(255) NOT NULL,
    senha_hash VARCHAR(255) NOT NULL,
    eh_admin BOOLEAN NOT NULL DEFAULT FALSE,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    email_verificado BOOLEAN NOT NULL DEFAULT FALSE,
    ultimo_login_em DATETIME NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_usuarios_email (email),
    INDEX idx_usuarios_admin_ativo (eh_admin, ativo),
    INDEX idx_usuarios_ativo (ativo)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS sessoes_usuario (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT UNSIGNED NOT NULL,
    token_hash CHAR(64) NOT NULL,
    dispositivo VARCHAR(255) NULL,
    endereco_ip VARCHAR(45) NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ultimo_acesso_em DATETIME NULL,
    expira_em DATETIME NOT NULL,
    revogada_em DATETIME NULL,
    CONSTRAINT fk_sessoes_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE KEY uq_sessoes_token_hash (token_hash),
    INDEX idx_sessoes_usuario_ativas (usuario_id, revogada_em, expira_em),
    INDEX idx_sessoes_expiracao (expira_em)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS recuperacoes_senha (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT UNSIGNED NOT NULL,
    token_hash CHAR(64) NOT NULL,
    expira_em DATETIME NOT NULL,
    usado_em DATETIME NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_recuperacoes_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE KEY uq_recuperacoes_token_hash (token_hash),
    INDEX idx_recuperacoes_usuario (usuario_id, usado_em, expira_em)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS usuarios_progresso_modulos (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT UNSIGNED NOT NULL,
    modulo_id INT UNSIGNED NOT NULL,
    percentual DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    iniciado_em DATETIME NULL,
    concluido_em DATETIME NULL,
    atualizado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_progresso_modulo_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_progresso_modulo_modulo
        FOREIGN KEY (modulo_id)
        REFERENCES modulos(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    UNIQUE KEY uq_progresso_usuario_modulo (usuario_id, modulo_id),
    INDEX idx_progresso_usuario (usuario_id, atualizado_em)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS resultados_quiz_usuario (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT UNSIGNED NOT NULL,
    modulo_id INT UNSIGNED NOT NULL,
    quantidade_questoes SMALLINT UNSIGNED NOT NULL,
    quantidade_acertos SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    percentual DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    concluido_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_resultados_quiz_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_resultados_quiz_modulo
        FOREIGN KEY (modulo_id)
        REFERENCES modulos(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    INDEX idx_resultados_quiz_usuario (usuario_id, concluido_em),
    INDEX idx_resultados_quiz_modulo (modulo_id, concluido_em)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;


SET @tem_bloqueado = (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'usuarios'
      AND COLUMN_NAME = 'bloqueado'
);
SET @sql_bloqueado = IF(
    @tem_bloqueado = 0,
    'ALTER TABLE usuarios ADD COLUMN bloqueado BOOLEAN NOT NULL DEFAULT FALSE AFTER ativo',
    'SELECT 1'
);
PREPARE stmt_bloqueado FROM @sql_bloqueado;
EXECUTE stmt_bloqueado;
DEALLOCATE PREPARE stmt_bloqueado;

SET @tem_motivo = (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'usuarios'
      AND COLUMN_NAME = 'motivo_bloqueio'
);
SET @sql_motivo = IF(
    @tem_motivo = 0,
    'ALTER TABLE usuarios ADD COLUMN motivo_bloqueio VARCHAR(500) NULL AFTER bloqueado',
    'SELECT 1'
);
PREPARE stmt_motivo FROM @sql_motivo;
EXECUTE stmt_motivo;
DEALLOCATE PREPARE stmt_motivo;

SET @tem_usuario_publicacao = (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'forum_publicacoes'
      AND COLUMN_NAME = 'usuario_id'
);
SET @sql_usuario_publicacao = IF(
    @tem_usuario_publicacao = 0,
    'ALTER TABLE forum_publicacoes ADD COLUMN usuario_id INT UNSIGNED NULL AFTER id',
    'SELECT 1'
);
PREPARE stmt_usuario_publicacao FROM @sql_usuario_publicacao;
EXECUTE stmt_usuario_publicacao;
DEALLOCATE PREPARE stmt_usuario_publicacao;

SET @tem_usuario_resposta = (
    SELECT COUNT(*) FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'forum_respostas'
      AND COLUMN_NAME = 'usuario_id'
);
SET @sql_usuario_resposta = IF(
    @tem_usuario_resposta = 0,
    'ALTER TABLE forum_respostas ADD COLUMN usuario_id INT UNSIGNED NULL AFTER id',
    'SELECT 1'
);
PREPARE stmt_usuario_resposta FROM @sql_usuario_resposta;
EXECUTE stmt_usuario_resposta;
DEALLOCATE PREPARE stmt_usuario_resposta;

SET @tem_indice_publicacao = (
    SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'forum_publicacoes'
      AND INDEX_NAME = 'idx_forum_publicacoes_usuario'
);
SET @sql_indice_publicacao = IF(
    @tem_indice_publicacao = 0,
    'ALTER TABLE forum_publicacoes ADD INDEX idx_forum_publicacoes_usuario (usuario_id)',
    'SELECT 1'
);
PREPARE stmt_indice_publicacao FROM @sql_indice_publicacao;
EXECUTE stmt_indice_publicacao;
DEALLOCATE PREPARE stmt_indice_publicacao;

SET @tem_indice_resposta = (
    SELECT COUNT(*) FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE()
      AND TABLE_NAME = 'forum_respostas'
      AND INDEX_NAME = 'idx_forum_respostas_usuario'
);
SET @sql_indice_resposta = IF(
    @tem_indice_resposta = 0,
    'ALTER TABLE forum_respostas ADD INDEX idx_forum_respostas_usuario (usuario_id)',
    'SELECT 1'
);
PREPARE stmt_indice_resposta FROM @sql_indice_resposta;
EXECUTE stmt_indice_resposta;
DEALLOCATE PREPARE stmt_indice_resposta;

UPDATE forum_publicacoes p
INNER JOIN usuarios u ON u.nome = p.autor_nome
SET p.usuario_id = u.id
WHERE p.usuario_id IS NULL;

UPDATE forum_respostas r
INNER JOIN usuarios u ON u.nome = r.autor_nome
SET r.usuario_id = u.id
WHERE r.usuario_id IS NULL;
