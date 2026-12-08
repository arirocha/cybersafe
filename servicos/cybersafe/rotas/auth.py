import os
import re
from datetime import datetime

from flask import Blueprint, g, jsonify, request
from mysql.connector import Error
from mysql.connector.errors import IntegrityError

from conexao import obter_conexao
from rotas.progresso import resumo_progresso
from seguranca import (
    conferir_senha,
    criar_hash_senha,
    exigir_autenticacao,
    extrair_token,
    gerar_token,
    hash_token,
    normalizar_email,
    serializar_usuario,
    validar_senha,
)


auth_bp = Blueprint("auth", __name__, url_prefix="/api/auth")

_EMAIL_RE = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]+$")


def _erro(mensagem, codigo="DADOS_INVALIDOS", status=400):
    return jsonify(erro={"codigo": codigo, "mensagem": mensagem}), status


def _dados():
    dados = request.get_json(silent=True)
    return dados if isinstance(dados, dict) else {}


def _validar_cadastro(dados):
    nome = str(dados.get("nome", "")).strip()
    email = normalizar_email(dados.get("email"))
    senha = str(dados.get("senha", ""))

    if len(nome) < 2 or len(nome) > 150:
        return None, "Informe um nome entre 2 e 150 caracteres."

    if not _EMAIL_RE.fullmatch(email) or len(email) > 255:
        return None, "Informe um e-mail válido."

    erro_senha = validar_senha(senha)
    if erro_senha:
        return None, erro_senha

    return {"nome": nome, "email": email, "senha": senha}, None


def _buscar_usuario_por_id(cursor, id_usuario, incluir_hash=False):
    campos = """
        id, nome, email, eh_admin, ativo, bloqueado, email_verificado,
        criado_em, atualizado_em, ultimo_login_em
    """
    if incluir_hash:
        campos += ", senha_hash"

    cursor.execute(
        f"""
        SELECT {campos}
        FROM usuarios
        WHERE id = %s
        LIMIT 1
        """,
        (id_usuario,),
    )
    return cursor.fetchone()


def _criar_sessao(cursor, id_usuario):
    token = gerar_token()
    horas = max(1, int(os.getenv("CYBERSAFE_SESSION_HOURS", "24")))

    # A expiração usa o relógio do MySQL, o mesmo da validação em
    # seguranca.py, evitando divergência de fuso com o Python.
    cursor.execute(
        """
        INSERT INTO sessoes_usuario (
            usuario_id,
            token_hash,
            dispositivo,
            endereco_ip,
            expira_em
        )
        VALUES (%s, %s, %s, %s, DATE_ADD(CURRENT_TIMESTAMP, INTERVAL %s HOUR))
        """,
        (
            id_usuario,
            hash_token(token),
            request.headers.get("User-Agent"),
            request.remote_addr,
            horas,
        ),
    )
    return token


def _resposta_sessao(token, usuario):
    return jsonify(
        dados={
            "token": token,
            "usuario": serializar_usuario(usuario),
        },
        mensagem="Autenticação realizada com sucesso.",
    )


@auth_bp.post("/cadastro")
def cadastrar():
    dados, erro = _validar_cadastro(_dados())
    if erro:
        return _erro(erro)

    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            """
            INSERT INTO usuarios (nome, email, senha_hash)
            VALUES (%s, %s, %s)
            """,
            (dados["nome"], dados["email"], criar_hash_senha(dados["senha"])),
        )

        id_usuario = cursor.lastrowid
        token = _criar_sessao(cursor, id_usuario)
        usuario = _buscar_usuario_por_id(cursor, id_usuario)
        conexao.commit()

        return _resposta_sessao(token, usuario), 201

    except IntegrityError:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Já existe uma conta com este e-mail.",
            codigo="EMAIL_JA_CADASTRADO",
            status=409,
        )
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível criar a conta.",
            codigo="ERRO_AO_CADASTRAR",
            status=503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@auth_bp.post("/login")
def login():
    dados = _dados()
    email = normalizar_email(dados.get("email"))
    senha = str(dados.get("senha", ""))

    if not email or not senha:
        return _erro("Informe e-mail e senha.", codigo="CREDENCIAIS_INVALIDAS", status=401)

    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            """
            SELECT id, nome, email, senha_hash, eh_admin, ativo, bloqueado,
                   email_verificado, criado_em, atualizado_em,
                   ultimo_login_em
            FROM usuarios
            WHERE email = %s
            LIMIT 1
            """,
            (email,),
        )
        usuario = cursor.fetchone()

        if usuario is None or not usuario["ativo"]:
            return _erro(
                "E-mail ou senha inválidos.",
                codigo="CREDENCIAIS_INVALIDAS",
                status=401,
            )

        if not conferir_senha(usuario["senha_hash"], senha):
            return _erro(
                "E-mail ou senha inválidos.",
                codigo="CREDENCIAIS_INVALIDAS",
                status=401,
            )

        token = _criar_sessao(cursor, usuario["id"])
        cursor.execute(
            """
            UPDATE usuarios
            SET ultimo_login_em = CURRENT_TIMESTAMP
            WHERE id = %s
            """,
            (usuario["id"],),
        )
        usuario["ultimo_login_em"] = datetime.now()
        conexao.commit()

        return _resposta_sessao(token, usuario)

    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível realizar o login.",
            codigo="ERRO_AO_LOGAR",
            status=503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@auth_bp.post("/logout")
@exigir_autenticacao
def logout():
    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            """
            UPDATE sessoes_usuario
            SET revogada_em = CURRENT_TIMESTAMP
            WHERE token_hash = %s
              AND revogada_em IS NULL
            """,
            (hash_token(extrair_token()),),
        )
        conexao.commit()
        return jsonify(mensagem="Sessão encerrada com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível encerrar a sessão.",
            codigo="ERRO_AO_SAIR",
            status=503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@auth_bp.get("/me")
@exigir_autenticacao
def usuario_atual():
    dados = serializar_usuario(g.usuario)
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        dados.update(resumo_progresso(cursor, g.usuario["id"]))
    except Error:
        pass  # o perfil continua utilizável sem o resumo de progresso
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()
    return jsonify(dados=dados)


@auth_bp.patch("/me")
@exigir_autenticacao
def atualizar_perfil():
    dados = _dados()
    nome = str(dados.get("nome", g.usuario["nome"])).strip()
    email = normalizar_email(dados.get("email", g.usuario["email"]))

    if len(nome) < 2 or len(nome) > 150:
        return _erro("Informe um nome entre 2 e 150 caracteres.")
    if not _EMAIL_RE.fullmatch(email) or len(email) > 255:
        return _erro("Informe um e-mail válido.")

    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            "SELECT id FROM usuarios WHERE email = %s AND id <> %s LIMIT 1",
            (email, g.usuario["id"]),
        )
        if cursor.fetchone() is not None:
            return _erro(
                "Já existe uma conta com este e-mail.",
                codigo="EMAIL_JA_CADASTRADO",
                status=409,
            )

        cursor.execute(
            """
            UPDATE usuarios
            SET nome = %s, email = %s
            WHERE id = %s AND ativo = TRUE
            """,
            (nome, email, g.usuario["id"]),
        )
        usuario = _buscar_usuario_por_id(cursor, g.usuario["id"])
        conexao.commit()
        return jsonify(dados=serializar_usuario(usuario))
    except IntegrityError:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Já existe uma conta com este e-mail.",
            codigo="EMAIL_JA_CADASTRADO",
            status=409,
        )
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível atualizar o perfil.",
            codigo="ERRO_AO_ATUALIZAR_PERFIL",
            status=503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@auth_bp.patch("/me/senha")
@exigir_autenticacao
def alterar_senha():
    dados = _dados()
    senha_atual = str(dados.get("senha_atual", ""))
    nova_senha = str(dados.get("nova_senha", ""))
    erro_senha = validar_senha(nova_senha)

    if not senha_atual or erro_senha:
        return _erro(erro_senha or "Informe a senha atual.")

    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            "SELECT senha_hash FROM usuarios WHERE id = %s AND ativo = TRUE",
            (g.usuario["id"],),
        )
        usuario = cursor.fetchone()

        if usuario is None or not conferir_senha(usuario["senha_hash"], senha_atual):
            return _erro(
                "A senha atual está incorreta.",
                codigo="SENHA_ATUAL_INVALIDA",
                status=401,
            )

        cursor.execute(
            "UPDATE usuarios SET senha_hash = %s WHERE id = %s",
            (criar_hash_senha(nova_senha), g.usuario["id"]),
        )
        cursor.execute(
            """
            UPDATE sessoes_usuario
            SET revogada_em = CURRENT_TIMESTAMP
            WHERE usuario_id = %s
              AND token_hash <> %s
              AND revogada_em IS NULL
            """,
            (g.usuario["id"], hash_token(extrair_token())),
        )
        conexao.commit()
        return jsonify(mensagem="Senha alterada com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível alterar a senha.",
            codigo="ERRO_AO_ALTERAR_SENHA",
            status=503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@auth_bp.delete("/me")
@exigir_autenticacao
def excluir_conta():
    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            "DELETE FROM usuarios WHERE id = %s AND ativo = TRUE",
            (g.usuario["id"],),
        )

        if cursor.rowcount == 0:
            conexao.rollback()
            return _erro(
                "A conta não está disponível para exclusão.",
                codigo="CONTA_NAO_ENCONTRADA",
                status=404,
            )

        conexao.commit()
        return jsonify(mensagem="Conta excluída com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível excluir a conta.",
            codigo="ERRO_AO_EXCLUIR_CONTA",
            status=503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@auth_bp.post("/recuperar-senha")
def solicitar_recuperacao():
    dados = _dados()
    email = normalizar_email(dados.get("email"))

    if not _EMAIL_RE.fullmatch(email):
        return _erro("Informe um e-mail válido.")

    conexao = None
    cursor = None
    token_desenvolvimento = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            "SELECT id FROM usuarios WHERE email = %s AND ativo = TRUE LIMIT 1",
            (email,),
        )
        usuario = cursor.fetchone()

        if usuario is not None:
            token_desenvolvimento = gerar_token()
            cursor.execute(
                """
                INSERT INTO recuperacoes_senha (usuario_id, token_hash, expira_em)
                VALUES (%s, %s, DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 30 MINUTE))
                """,
                (usuario["id"], hash_token(token_desenvolvimento)),
            )

        conexao.commit()
        resposta = {
            "mensagem": "Se o e-mail estiver cadastrado, você receberá instruções para recuperar a senha."
        }

        if os.getenv("CYBERSAFE_EXPOSE_RESET_TOKEN") == "true":
            resposta["token_desenvolvimento"] = token_desenvolvimento

        return jsonify(resposta), 202
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível solicitar a recuperação de senha.",
            codigo="ERRO_AO_RECUPERAR_SENHA",
            status=503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@auth_bp.post("/redefinir-senha")
def redefinir_senha():
    dados = _dados()
    token = str(dados.get("token", "")).strip()
    nova_senha = str(dados.get("nova_senha", ""))
    erro_senha = validar_senha(nova_senha)

    if not token or erro_senha:
        return _erro(erro_senha or "Token de recuperação inválido.")

    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            """
            SELECT usuario_id
            FROM recuperacoes_senha
            WHERE token_hash = %s
              AND usado_em IS NULL
              AND expira_em > CURRENT_TIMESTAMP
            LIMIT 1
            """,
            (hash_token(token),),
        )
        recuperacao = cursor.fetchone()

        if recuperacao is None:
            return _erro(
                "Token inválido ou expirado.",
                codigo="TOKEN_RECUPERACAO_INVALIDO",
                status=401,
            )

        id_usuario = recuperacao[0]
        cursor.execute(
            "UPDATE usuarios SET senha_hash = %s WHERE id = %s AND ativo = TRUE",
            (criar_hash_senha(nova_senha), id_usuario),
        )
        cursor.execute(
            """
            UPDATE recuperacoes_senha
            SET usado_em = CURRENT_TIMESTAMP
            WHERE token_hash = %s
            """,
            (hash_token(token),),
        )
        cursor.execute(
            """
            UPDATE sessoes_usuario
            SET revogada_em = CURRENT_TIMESTAMP
            WHERE usuario_id = %s AND revogada_em IS NULL
            """,
            (id_usuario,),
        )
        conexao.commit()
        return jsonify(mensagem="Senha redefinida com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível redefinir a senha.",
            codigo="ERRO_AO_REDEFINIR_SENHA",
            status=503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()