import os
from pathlib import Path

import mysql.connector
from dotenv import load_dotenv
from mysql.connector import Error

# Lê servicos/.env (o mesmo arquivo usado pelo docker-compose).
load_dotenv(Path(__file__).resolve().parent.parent / ".env")


def _obrigatoria(nome):
    valor = os.getenv(nome)
    if not valor:
        raise RuntimeError(
            f"Variável de ambiente {nome} não definida. "
            "Copie servicos/.env.example para servicos/.env e preencha."
        )
    return valor


def obter_conexao():
    return mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "127.0.0.1"),
        port=int(os.getenv("MYSQL_PORT", "3307")),
        database=os.getenv("MYSQL_DATABASE", "cybersafe"),
        user=os.getenv("MYSQL_USER", "cybersafe"),
        password=_obrigatoria("MYSQL_PASSWORD"),
        charset="utf8mb4",
        collation="utf8mb4_unicode_ci",
    )


def testar_conexao():
    conexao = None

    try:
        conexao = obter_conexao()

        if conexao.is_connected():
            return True

    except Error as erro:
        print(f"Erro ao conectar ao MySQL: {erro}")
        return False

    finally:
        if conexao is not None and conexao.is_connected():
            conexao.close()

    return False