import hashlib
import os
import secrets
from datetime import datetime, timedelta
from functools import wraps

from flask import g, jsonify, request
from werkzeug.security import check_password_hash, generate_password_hash

from conexao import obter_conexao


def normalizar_email(email):
    return str(email or "").strip().lower()


def validar_senha(senha):
    senha = str(senha or "")
    minimo = int(os.getenv("CYBERSAFE_MIN_PASSWORD_LENGTH", "8"))

    if len(senha) < minimo:
        return f"A senha deve ter pelo menos {minimo} caracteres."

    if len(senha) > 128:
        return "A senha não pode ter mais de 128 caracteres."

    return None


def criar_hash_senha(senha):
    return generate_password_hash(senha, method="scrypt")


def conferir_senha(senha_hash, senha):
    try:
        return check_password_hash(senha_hash, senha)
    except (TypeError, ValueError):
        return False


def gerar_token():
    return secrets.token_urlsafe(48)


def hash_token(token):
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def duracao_sessao():
    horas = int(os.getenv("CYBERSAFE_SESSION_HOURS", "24"))
    return timedelta(hours=max(1, horas))


def extrair_token():
    cabecalho = request.headers.get("Authorization", "")
    esquema, separador, token = cabecalho.partition(" ")

    if separador and esquema.lower() == "bearer" and token.strip():
        return token.strip()

    return None


def _resposta_nao_autorizado(mensagem="Autenticação necessária."):
    return jsonify(
        erro={
            "codigo": "NAO_AUTORIZADO",
            "mensagem": mensagem,
        }
    ), 401


def _buscar_usuario_por_token(token):
    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            """
            SELECT
                u.id,
                u.nome,
                u.email,
                u.eh_admin,
                u.ativo,
                u.bloqueado,
                u.email_verificado,
                u.criado_em,
                u.atualizado_em,
                s.id AS sessao_id
            FROM sessoes_usuario s
            INNER JOIN usuarios u ON u.id = s.usuario_id
            WHERE s.token_hash = %s
              AND s.revogada_em IS NULL
              AND s.expira_em > CURRENT_TIMESTAMP
              AND u.ativo = TRUE
            LIMIT 1
            """,
            (hash_token(token),),
        )
        usuario = cursor.fetchone()

        if usuario is None:
            return None

        cursor.execute(
            """
            UPDATE sessoes_usuario
            SET ultimo_acesso_em = CURRENT_TIMESTAMP
            WHERE id = %s
            """,
            (usuario["sessao_id"],),
        )
        conexao.commit()
        usuario.pop("sessao_id", None)
        return usuario

    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


def exigir_autenticacao(funcao):
    @wraps(funcao)
    def wrapper(*args, **kwargs):
        token = extrair_token()
        if token is None:
            return _resposta_nao_autorizado()

        usuario = _buscar_usuario_por_token(token)
        if usuario is None:
            return _resposta_nao_autorizado("Sessão inválida ou expirada.")

        g.usuario = usuario
        g.token = token
        return funcao(*args, **kwargs)

    return wrapper


def exigir_admin(funcao):
    @wraps(funcao)
    @exigir_autenticacao
    def wrapper(*args, **kwargs):
        if not bool(g.usuario.get("eh_admin")):
            return jsonify(
                erro={
                    "codigo": "ACESSO_ADMINISTRATIVO_NEGADO",
                    "mensagem": "Acesso restrito a administradores.",
                }
            ), 403

        return funcao(*args, **kwargs)

    return wrapper


def serializar_usuario(usuario):
    resultado = dict(usuario)
    resultado.pop("senha_hash", None)
    resultado.pop("sessao_id", None)

    for campo in ("criado_em", "atualizado_em", "ultimo_login_em"):
        valor = resultado.get(campo)
        if isinstance(valor, datetime):
            resultado[campo] = valor.isoformat()

    resultado["eh_admin"] = bool(resultado.get("eh_admin", False))
    resultado["ativo"] = bool(resultado.get("ativo", True))
    resultado["bloqueado"] = bool(resultado.get("bloqueado", False))
    resultado["email_verificado"] = bool(
        resultado.get("email_verificado", False)
    )
    return resultado
