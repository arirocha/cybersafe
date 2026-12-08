from datetime import datetime

from flask import Blueprint, current_app, g, jsonify, request
from mysql.connector import Error

from conexao import obter_conexao
from seguranca import exigir_admin, exigir_autenticacao


noticias_bp = Blueprint("noticias", __name__)


def _formatar_noticia(noticia):
    noticia["autor"] = (
        "Contribuição anônima"
        if noticia.pop("anonima", False)
        else noticia.pop("autor_nome", None) or "Usuário CyberSafe"
    )

    for campo in ("criado_em", "publicada_em", "atualizado_em"):
        valor = noticia.get(campo)

        if isinstance(valor, datetime):
            noticia[campo] = valor.isoformat()

    return noticia


def _erro_validacao(mensagem):
    return jsonify(
        erro={
            "codigo": "DADOS_INVALIDOS",
            "mensagem": mensagem,
        }
    ), 400


def _exigir_chave_admin(funcao):
    """Compatibilidade de nome: agora usa sessão Bearer e eh_admin."""
    return exigir_admin(funcao)


@noticias_bp.get("/api/noticias")
def listar_noticias():
    conexao = None
    cursor = None

    try:
        busca = request.args.get("busca", "").strip()

        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)

        consulta = """
            SELECT
                id,
                titulo,
                resumo,
                fonte_url,
                autor_nome,
                anonima,
                status,
                justificativa,
                criado_em,
                atualizado_em,
                publicada_em
            FROM noticias
            WHERE status = 'publicada'
        """

        parametros = []

        if busca:
            consulta += """
                AND (
                    titulo LIKE %s
                    OR resumo LIKE %s
                    OR fonte_url LIKE %s
                )
            """

            termo = f"%{busca}%"
            parametros.extend([termo, termo, termo])

        consulta += """
            ORDER BY COALESCE(publicada_em, criado_em) DESC, id DESC
        """

        cursor.execute(consulta, parametros)

        noticias = [
            _formatar_noticia(noticia)
            for noticia in cursor.fetchall()
        ]

        return jsonify(
            dados=noticias,
            quantidade=len(noticias),
        )

    except Error:
        return jsonify(
            erro={
                "codigo": "ERRO_AO_LISTAR_NOTICIAS",
                "mensagem": "Não foi possível carregar as notícias.",
            }
        ), 503

    finally:
        if cursor is not None:
            cursor.close()

        if conexao is not None and conexao.is_connected():
            conexao.close()


@noticias_bp.post("/api/noticias")
@exigir_autenticacao
def sugerir_noticia():
    dados = request.get_json(silent=True) or {}

    titulo = str(dados.get("titulo", "")).strip()
    resumo = str(dados.get("resumo", "")).strip()
    fonte_url = str(dados.get("fonte_url", "")).strip()
    autor_nome = str(dados.get("autor_nome", "")).strip() or None
    anonima = bool(dados.get("anonima", False))

    if not titulo or len(titulo) > 200:
        return _erro_validacao(
            "Informe um título com até 200 caracteres."
        )

    if not resumo or len(resumo) > 5000:
        return _erro_validacao(
            "Informe um resumo com até 5.000 caracteres."
        )

    if (
        not fonte_url.startswith(("http://", "https://" ))
        or len(fonte_url) > 500
    ):
        return _erro_validacao(
            "Informe um link de fonte válido."
        )

    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()

        cursor.execute(
            """
            INSERT INTO noticias (
                usuario_id,
                titulo,
                resumo,
                fonte_url,
                autor_nome,
                anonima,
                status
            )
            VALUES (%s, %s, %s, %s, %s, %s, 'pendente')
            """,
            (
                g.usuario["id"],
                titulo,
                resumo,
                fonte_url,
                autor_nome,
                anonima,
            ),
        )

        conexao.commit()

        return jsonify(
            dados={
                "id": cursor.lastrowid,
                "status": "pendente",
            },
            mensagem="Sugestão enviada para análise.",
        ), 201

    except Error as erro:
        if conexao is not None:
            conexao.rollback()

        current_app.logger.exception(
            "Erro MySQL ao inserir sugestão de notícia: %s",
            erro,
        )

        return jsonify(
            erro={
                "codigo": "ERRO_AO_ENVIAR_NOTICIA",
                "mensagem": "Não foi possível enviar a sugestão.",
            }
        ), 503

    finally:
        if cursor is not None:
            cursor.close()

        if conexao is not None and conexao.is_connected():
            conexao.close()


@noticias_bp.get("/api/noticias/minhas")
@exigir_autenticacao
def listar_minhas_noticias():
    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            """
            SELECT
                id,
                titulo,
                resumo,
                fonte_url,
                autor_nome,
                anonima,
                status,
                justificativa,
                criado_em,
                atualizado_em,
                publicada_em
            FROM noticias
            WHERE usuario_id = %s
            ORDER BY criado_em DESC, id DESC
            """,
            (g.usuario["id"],),
        )

        noticias = [
            _formatar_noticia(noticia)
            for noticia in cursor.fetchall()
        ]
        return jsonify(dados=noticias, quantidade=len(noticias))
    except Error:
        return jsonify(
            erro={
                "codigo": "ERRO_AO_LISTAR_MINHAS_NOTICIAS",
                "mensagem": "Não foi possível carregar suas sugestões.",
            }
        ), 503
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@noticias_bp.get("/api/admin/noticias")
@_exigir_chave_admin
def listar_noticias_admin():
    conexao = None
    cursor = None

    try:
        status = request.args.get(
            "status",
            "pendente",
        ).strip()

        status_validos = {
            "pendente",
            "publicada",
            "rejeitada",
            "todas",
        }

        if status not in status_validos:
            return _erro_validacao(
                "Status de moderação inválido."
            )

        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)

        consulta = """
            SELECT
                id,
                titulo,
                resumo,
                fonte_url,
                autor_nome,
                anonima,
                status,
                justificativa,
                criado_em,
                atualizado_em,
                publicada_em
            FROM noticias
        """

        parametros = []

        if status != "todas":
            consulta += " WHERE status = %s"
            parametros.append(status)

        consulta += """
            ORDER BY criado_em DESC, id DESC
        """

        cursor.execute(consulta, parametros)

        noticias = [
            _formatar_noticia(noticia)
            for noticia in cursor.fetchall()
        ]

        return jsonify(
            dados=noticias,
            quantidade=len(noticias),
        )

    except Error:
        return jsonify(
            erro={
                "codigo": "ERRO_AO_LISTAR_MODERACAO",
                "mensagem": "Não foi possível carregar as sugestões.",
            }
        ), 503

    finally:
        if cursor is not None:
            cursor.close()

        if conexao is not None and conexao.is_connected():
            conexao.close()


@noticias_bp.patch("/api/admin/noticias/<int:id_noticia>")
@_exigir_chave_admin
def moderar_noticia(id_noticia):
    dados = request.get_json(silent=True) or {}

    status = str(dados.get("status", "")).strip()
    justificativa = (
        str(dados.get("justificativa", "")).strip()
        or None
    )

    if status not in {"publicada", "rejeitada"}:
        return _erro_validacao(
            "O status deve ser publicada ou rejeitada."
        )

    if status == "rejeitada" and not justificativa:
        return _erro_validacao(
            "Informe uma justificativa para rejeitar a sugestão."
        )

    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()

        cursor.execute(
            """
            UPDATE noticias
            SET
                status = %s,
                justificativa = %s,
                publicada_em = CASE
                    WHEN %s = 'publicada'
                    THEN CURRENT_TIMESTAMP
                    ELSE publicada_em
                END
            WHERE id = %s
            """,
            (
                status,
                justificativa,
                status,
                id_noticia,
            ),
        )

        if cursor.rowcount == 0:
            return jsonify(
                erro={
                    "codigo": "NOTICIA_NAO_ENCONTRADA",
                    "mensagem": "Sugestão não encontrada.",
                }
            ), 404

        conexao.commit()

        return jsonify(
            mensagem="Notícia moderada com sucesso.",
            status=status,
        )

    except Error:
        if conexao is not None:
            conexao.rollback()

        return jsonify(
            erro={
                "codigo": "ERRO_AO_MODERAR_NOTICIA",
                "mensagem": "Não foi possível atualizar a notícia.",
            }
        ), 503

    finally:
        if cursor is not None:
            cursor.close()

        if conexao is not None and conexao.is_connected():
            conexao.close()


@noticias_bp.delete("/api/admin/noticias/<int:id_noticia>")
@_exigir_chave_admin
def excluir_noticia(id_noticia):
    conexao = None
    cursor = None

    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()

        cursor.execute(
            "DELETE FROM noticias WHERE id = %s",
            (id_noticia,),
        )

        if cursor.rowcount == 0:
            return jsonify(
                erro={
                    "codigo": "NOTICIA_NAO_ENCONTRADA",
                    "mensagem": "Notícia não encontrada.",
                }
            ), 404

        conexao.commit()

        return jsonify(
            mensagem="Notícia excluída com sucesso.",
        ), 200

    except Error as erro:
        if conexao is not None:
            conexao.rollback()

        current_app.logger.exception(
            "Erro MySQL ao excluir notícia: %s",
            erro,
        )

        return jsonify(
            erro={
                "codigo": "ERRO_AO_EXCLUIR_NOTICIA",
                "mensagem": "Não foi possível excluir a notícia.",
            }
        ), 503

    finally:
        if cursor is not None:
            cursor.close()

        if conexao is not None and conexao.is_connected():
            conexao.close()
