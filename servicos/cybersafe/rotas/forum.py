import json
from datetime import datetime

from flask import Blueprint, g, jsonify, request
from mysql.connector import Error

from conexao import obter_conexao
from seguranca import exigir_admin, exigir_autenticacao


forum_bp = Blueprint("forum", __name__)


def _formatar_data(valor):
    return valor.isoformat() if isinstance(valor, datetime) else valor


def _formatar_resposta(resposta):
    resposta["criado_em"] = _formatar_data(resposta.get("criado_em"))
    return resposta


def _formatar_publicacao(publicacao):
    publicacao["criado_em"] = _formatar_data(publicacao.get("criado_em"))
    publicacao["atualizado_em"] = _formatar_data(publicacao.get("atualizado_em"))
    if publicacao.get("resposta_preview"):
        publicacao["resposta_preview"] = _formatar_resposta(publicacao["resposta_preview"])
    return publicacao


def _erro(mensagem, codigo="DADOS_INVALIDOS", status=400):
    return jsonify(erro={"codigo": codigo, "mensagem": mensagem}), status


def _verificar_participacao():
    if bool(g.usuario.get("bloqueado", False)):
        return _erro(
            "Sua conta está bloqueada para participar do fórum.",
            "USUARIO_BLOQUEADO",
            403,
        )
    return None


def _buscar_publicacoes(cursor, busca="", incluir_inativas=False):
    consulta = """
        SELECT
            p.id, p.usuario_id, p.titulo, p.texto, p.autor_nome,
            p.criado_em, p.atualizado_em, p.ativa,
            u.bloqueado AS autor_bloqueado,
            COUNT(DISTINCT c.id) AS curtidas,
            COUNT(DISTINCT r.id) AS respostas,
            EXISTS (
                SELECT 1
                FROM forum_curtidas c2
                WHERE c2.publicacao_id = p.id
                  AND c2.cliente_id = %s
            ) AS curtida_pelo_usuario,
            (
                SELECT JSON_OBJECT(
                    'id', r2.id,
                    'usuario_id', r2.usuario_id,
                    'texto', r2.texto,
                    'autor_nome', r2.autor_nome,
                    'criado_em', r2.criado_em
                )
                FROM forum_respostas r2
                WHERE r2.publicacao_id = p.id AND r2.ativa = TRUE
                ORDER BY r2.criado_em ASC, r2.id ASC
                LIMIT 1
            ) AS resposta_preview
        FROM forum_publicacoes p
        LEFT JOIN usuarios u ON u.id = p.usuario_id
        LEFT JOIN forum_curtidas c ON c.publicacao_id = p.id
        LEFT JOIN forum_respostas r
          ON r.publicacao_id = p.id AND r.ativa = TRUE
    """
    parametros = [f"usuario:{g.usuario['id']}"]
    filtros = []
    if not incluir_inativas:
        filtros.append("p.ativa = TRUE")
    if busca:
        filtros.append("(p.titulo LIKE %s OR p.texto LIKE %s OR p.autor_nome LIKE %s)")
        termo = f"%{busca}%"
        parametros.extend([termo, termo, termo])
    if filtros:
        consulta += " WHERE " + " AND ".join(filtros)
    consulta += " GROUP BY p.id ORDER BY p.criado_em DESC, p.id DESC"
    cursor.execute(consulta, parametros)

    publicacoes = []
    for item in cursor.fetchall():
        preview = item.get("resposta_preview")
        if isinstance(preview, str):
            try:
                item["resposta_preview"] = json.loads(preview)
            except json.JSONDecodeError:
                item["resposta_preview"] = None
        item["ativa"] = bool(item.get("ativa"))
        item["autor_bloqueado"] = bool(item.get("autor_bloqueado"))
        publicacoes.append(_formatar_publicacao(item))
    return publicacoes


@forum_bp.get("/api/forum")
@exigir_autenticacao
def listar_publicacoes():
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        busca = request.args.get("busca", "").strip()
        publicacoes = _buscar_publicacoes(cursor, busca=busca)
        return jsonify(dados=publicacoes, quantidade=len(publicacoes))
    except Error:
        return _erro("Não foi possível carregar as publicações.", "ERRO_AO_LISTAR_FORUM", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.post("/api/forum")
@exigir_autenticacao
def criar_publicacao():
    bloqueio = _verificar_participacao()
    if bloqueio is not None:
        return bloqueio

    dados = request.get_json(silent=True) or {}
    titulo = str(dados.get("titulo", "")).strip()
    texto = str(dados.get("texto", "")).strip()
    if not titulo or len(titulo) > 200:
        return _erro("Informe um título com até 200 caracteres.")
    if not texto or len(texto) > 5000:
        return _erro("Informe o texto da dúvida com até 5.000 caracteres.")

    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            """
            INSERT INTO forum_publicacoes (usuario_id, titulo, texto, autor_nome)
            VALUES (%s, %s, %s, %s)
            """,
            (g.usuario["id"], titulo, texto, g.usuario["nome"]),
        )
        conexao.commit()
        return jsonify(dados={"id": cursor.lastrowid}, mensagem="Dúvida publicada com sucesso."), 201
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível publicar a dúvida.", "ERRO_AO_CRIAR_PUBLICACAO", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.post("/api/forum/<int:id_publicacao>/respostas")
@exigir_autenticacao
def criar_resposta(id_publicacao):
    bloqueio = _verificar_participacao()
    if bloqueio is not None:
        return bloqueio

    dados = request.get_json(silent=True) or {}
    texto = str(dados.get("texto", "")).strip()
    if not texto or len(texto) > 5000:
        return _erro("Informe uma resposta com até 5.000 caracteres.")

    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            "SELECT id FROM forum_publicacoes WHERE id = %s AND ativa = TRUE",
            (id_publicacao,),
        )
        if cursor.fetchone() is None:
            return _erro("Publicação não encontrada.", "PUBLICACAO_NAO_ENCONTRADA", 404)
        cursor.execute(
            """
            INSERT INTO forum_respostas (publicacao_id, usuario_id, texto, autor_nome)
            VALUES (%s, %s, %s, %s)
            """,
            (id_publicacao, g.usuario["id"], texto, g.usuario["nome"]),
        )
        conexao.commit()
        return jsonify(dados={"id": cursor.lastrowid}, mensagem="Resposta publicada com sucesso."), 201
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível publicar a resposta.", "ERRO_AO_CRIAR_RESPOSTA", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.post("/api/forum/<int:id_publicacao>/curtidas")
@exigir_autenticacao
def curtir_publicacao(id_publicacao):
    cliente_id = f"usuario:{g.usuario['id']}"
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            "SELECT id FROM forum_publicacoes WHERE id = %s AND ativa = TRUE",
            (id_publicacao,),
        )
        if cursor.fetchone() is None:
            return _erro("Publicação não encontrada.", "PUBLICACAO_NAO_ENCONTRADA", 404)

        cursor.execute(
            "SELECT id FROM forum_curtidas WHERE publicacao_id = %s AND cliente_id = %s",
            (id_publicacao, cliente_id),
        )
        curtida = cursor.fetchone()
        if curtida:
            cursor.execute("DELETE FROM forum_curtidas WHERE id = %s", (curtida["id"],))
            acao = "removida"
            curtida_pelo_usuario = False
        else:
            cursor.execute(
                "INSERT INTO forum_curtidas (publicacao_id, cliente_id) VALUES (%s, %s)",
                (id_publicacao, cliente_id),
            )
            acao = "adicionada"
            curtida_pelo_usuario = True

        conexao.commit()
        cursor.execute(
            "SELECT COUNT(*) AS total FROM forum_curtidas WHERE publicacao_id = %s",
            (id_publicacao,),
        )
        return jsonify(
            acao=acao,
            curtidas=cursor.fetchone()["total"],
            curtida_pelo_usuario=curtida_pelo_usuario,
        )
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível atualizar a curtida.", "ERRO_AO_CURTIR", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.get("/api/forum/<int:id_publicacao>/respostas")
@exigir_autenticacao
def listar_respostas(id_publicacao):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            "SELECT id FROM forum_publicacoes WHERE id = %s AND ativa = TRUE",
            (id_publicacao,),
        )
        if cursor.fetchone() is None:
            return _erro("Publicação não encontrada.", "PUBLICACAO_NAO_ENCONTRADA", 404)

        cursor.execute(
            """
            SELECT id, usuario_id, texto, autor_nome, criado_em
            FROM forum_respostas
            WHERE publicacao_id = %s AND ativa = TRUE
            ORDER BY criado_em ASC, id ASC
            """,
            (id_publicacao,),
        )
        respostas = [_formatar_resposta(item) for item in cursor.fetchall()]
        return jsonify(dados=respostas, quantidade=len(respostas))
    except Error:
        return _erro("Não foi possível carregar as respostas.", "ERRO_AO_LISTAR_RESPOSTAS", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.delete("/api/forum/<int:id_publicacao>")
@exigir_autenticacao
def excluir_publicacao_usuario(id_publicacao):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            """
            UPDATE forum_publicacoes
            SET ativa = FALSE, atualizado_em = CURRENT_TIMESTAMP
            WHERE id = %s AND usuario_id = %s AND ativa = TRUE
            """,
            (id_publicacao, g.usuario["id"]),
        )
        if cursor.rowcount == 0:
            return _erro("Publicação não encontrada ou não pertence ao usuário.", "PUBLICACAO_NAO_AUTORIZADA", 404)
        conexao.commit()
        return jsonify(mensagem="Dúvida apagada com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível apagar a dúvida.", "ERRO_AO_EXCLUIR_PUBLICACAO", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.delete("/api/forum/respostas/<int:id_resposta>")
@exigir_autenticacao
def excluir_resposta_usuario(id_resposta):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            """
            UPDATE forum_respostas
            SET ativa = FALSE
            WHERE id = %s AND usuario_id = %s AND ativa = TRUE
            """,
            (id_resposta, g.usuario["id"]),
        )
        if cursor.rowcount == 0:
            return _erro("Resposta não encontrada ou não pertence ao usuário.", "RESPOSTA_NAO_AUTORIZADA", 404)
        conexao.commit()
        return jsonify(mensagem="Resposta apagada com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível apagar a resposta.", "ERRO_AO_EXCLUIR_RESPOSTA", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.get("/api/admin/forum")
@exigir_admin
def listar_publicacoes_admin():
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        busca = request.args.get("busca", "").strip()
        publicacoes = _buscar_publicacoes(cursor, busca=busca, incluir_inativas=True)
        return jsonify(dados=publicacoes, quantidade=len(publicacoes))
    except Error:
        return _erro("Não foi possível carregar a moderação do fórum.", "ERRO_AO_LISTAR_FORUM_ADMIN", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.post("/api/admin/forum/<int:id_publicacao>/respostas")
@exigir_admin
def responder_como_admin(id_publicacao):
    dados = request.get_json(silent=True) or {}
    texto = str(dados.get("texto", "")).strip()
    if not texto or len(texto) > 5000:
        return _erro("Informe uma resposta com até 5.000 caracteres.")
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute("SELECT id FROM forum_publicacoes WHERE id = %s AND ativa = TRUE", (id_publicacao,))
        if cursor.fetchone() is None:
            return _erro("Publicação não encontrada.", "PUBLICACAO_NAO_ENCONTRADA", 404)
        cursor.execute(
            "INSERT INTO forum_respostas (usuario_id, publicacao_id, texto, autor_nome) VALUES (%s, %s, %s, %s)",
            (g.usuario["id"], id_publicacao, texto, g.usuario["nome"]),
        )
        conexao.commit()
        return jsonify(mensagem="Resposta administrativa publicada com sucesso.", id=cursor.lastrowid), 201
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível publicar a resposta.", "ERRO_AO_RESPONDER_FORUM", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.delete("/api/admin/forum/<int:id_publicacao>")
@exigir_admin
def excluir_publicacao_admin(id_publicacao):
    return _excluir_registro("forum_publicacoes", id_publicacao, "PUBLICACAO_NAO_ENCONTRADA", "Publicação excluída com sucesso.")


@forum_bp.delete("/api/admin/forum/respostas/<int:id_resposta>")
@exigir_admin
def excluir_resposta_admin(id_resposta):
    return _excluir_registro("forum_respostas", id_resposta, "RESPOSTA_NAO_ENCONTRADA", "Resposta excluída com sucesso.")


def _excluir_registro(tabela, registro_id, codigo, mensagem):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(f"DELETE FROM {tabela} WHERE id = %s", (registro_id,))
        if cursor.rowcount == 0:
            return _erro("Registro não encontrado.", codigo, 404)
        conexao.commit()
        return jsonify(mensagem=mensagem)
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível excluir o conteúdo.", "ERRO_AO_EXCLUIR_FORUM", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@forum_bp.patch("/api/admin/usuarios/<int:id_usuario>/bloqueio")
@exigir_admin
def alterar_bloqueio_usuario(id_usuario):
    dados = request.get_json(silent=True) or {}
    bloqueado = dados.get("bloqueado")
    if not isinstance(bloqueado, bool):
        return _erro("Informe bloqueado como verdadeiro ou falso.")
    motivo = str(dados.get("motivo_bloqueio", "")).strip() or None
    if motivo and len(motivo) > 500:
        return _erro("O motivo do bloqueio deve ter até 500 caracteres.")
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute("SELECT id, eh_admin FROM usuarios WHERE id = %s AND ativo = TRUE", (id_usuario,))
        usuario = cursor.fetchone()
        if usuario is None:
            return _erro("Usuário não encontrado.", "USUARIO_NAO_ENCONTRADO", 404)
        if usuario[1]:
            return _erro("Administradores não podem ser bloqueados pelo fórum.", "ADMIN_NAO_PODE_SER_BLOQUEADO", 400)
        cursor.execute(
            "UPDATE usuarios SET bloqueado = %s, motivo_bloqueio = %s WHERE id = %s",
            (bloqueado, motivo if bloqueado else None, id_usuario),
        )
        conexao.commit()
        return jsonify(mensagem="Usuário bloqueado com sucesso." if bloqueado else "Usuário desbloqueado com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível alterar o bloqueio.", "ERRO_AO_BLOQUEAR_USUARIO", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()
