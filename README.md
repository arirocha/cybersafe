# CyberSafe

Aplicativo educativo sobre segurança digital, desenvolvido como Trabalho de Conclusão de Curso.

O CyberSafe tem módulos de aprendizado com lições e quizzes, acompanhamento do progresso do usuário, um fórum de dúvidas, uma área de notícias e um painel de administração.

## Tecnologias

| Parte | Tecnologia | Pasta |
|---|---|---|
| Aplicativo | Flutter (Dart) | `app/` |
| API | Python + Flask | `servicos/cybersafe/` |
| Banco de dados | MySQL 8.4 (Docker) | `servicos/` |

## Estrutura

```
cybersafe-corrigido/
├── app/                      # aplicativo Flutter
└── servicos/
    ├── docker-compose.yml    # banco de dados MySQL
    ├── cybersafe.sql         # tabelas e conteúdo inicial
    ├── .env.example          # modelo das variáveis de ambiente
    └── cybersafe/            # API Flask
        ├── app.py
        ├── conexao.py
        ├── rotas/
        └── requirements.txt
```

## Pré-requisitos

- [Docker](https://docs.docker.com/get-docker/) com Docker Compose
- Python 3
- [Flutter SDK](https://docs.flutter.dev/get-started/install)

## Como rodar

### 1. Configurar as variáveis de ambiente

Na pasta `servicos`, copie o modelo e troque as senhas por senhas suas:

```bash
cd servicos
cp .env.example .env
nano .env
```

O arquivo `.env` guarda as senhas do banco e é lido pelo Docker e pela API. Ele não vai para o repositório.

### 2. Subir o banco de dados

Ainda na pasta `servicos`:

```bash
docker compose up -d
docker compose ps banco
```

Espere o status mostrar `healthy`. Depois, importe as tabelas e o conteúdo inicial:

```bash
docker exec -i cybersafe-banco sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < cybersafe.sql
```

O banco fica disponível só no próprio computador, na porta `3307`.

### 3. Rodar a API

```bash
cd cybersafe
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

A API roda em `http://127.0.0.1:5000`. Para testar a conexão com o banco, abra:

```
http://127.0.0.1:5000/api/banco/status
```

### 4. Rodar o aplicativo

Em outro terminal, na pasta `app`:

```bash
cd app
flutter pub get
flutter run
```

## Conta de administrador

Cadastre uma conta pelo aplicativo e promova-a a administrador, trocando o e-mail no comando:

```bash
docker exec -it cybersafe-banco sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" cybersafe -e "UPDATE usuarios SET eh_admin = TRUE WHERE email = '\''seu@email.com'\'';"'
```

## Recomeçar o banco do zero

O comando abaixo apaga todos os dados do banco, inclusive as contas. Depois dele, é preciso importar o `cybersafe.sql` de novo (passo 2).

```bash
cd servicos
docker compose down -v
docker compose up -d
```

## Problemas comuns

- **`Access denied for user`**: a senha usada não é a do `.env`. Confira o arquivo com `cat .env`. Se o banco foi criado com outra senha, recrie-o com `docker compose down -v`.
- **`Can't connect ... (2002)`**: o MySQL ainda está iniciando. Espere o status `healthy` e tente de novo.
- **`Variável de ambiente MYSQL_PASSWORD não definida`**: o `.env` não está na pasta `servicos` ou tem outro nome. Confira com `ls -a`.
- **`externally-managed-environment` no `pip install`**: o ambiente virtual não está ativado. Rode `source .venv/bin/activate` na pasta `servicos/cybersafe`.

## Autoria

- **Autora:** Ariane Rocha dos Santos.
- **Orientação:** Críjina Chagas Flores de Souza.
- **Curso e instituição:** Bacharelado em Sistemas de Informação, IFBA.