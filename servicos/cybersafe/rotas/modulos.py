from flask import Blueprint, jsonify, request
from mysql.connector import Error

from conexao import obter_conexao


modulos_bp = Blueprint("modulos", __name__)


@modulos_bp.get("/api/modulos")
def listar_modulos():
    conexao = None
    cursor = None

    try:
        busca = request.args.get("busca", "").strip()

        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)

        consulta = """
            SELECT
                id,
                icone,
                titulo,
                subtitulo,
                dificuldade,
                duracao_minutos,
                cor_destaque,
                ordem
            FROM modulos
            WHERE ativo = TRUE
        """

        parametros = []

        if busca:
            consulta += """
                AND (
                    titulo LIKE %s
                    OR subtitulo LIKE %s
                )
            """

            termo = f"%{busca}%"
            parametros.extend([termo, termo])

        consulta += """
            ORDER BY ordem ASC, id ASC
        """

        cursor.execute(consulta, parametros)
        modulos = cursor.fetchall()

        return jsonify(
            dados=modulos,
            quantidade=len(modulos)
        )

    except Error:
        return jsonify(
            erro={
                "codigo": "ERRO_AO_LISTAR_MODULOS",
                "mensagem": "Não foi possível carregar os módulos."
            }
        ), 503

    finally:
        if cursor is not None:
            cursor.close()

        if conexao is not None and conexao.is_connected():
            conexao.close()

@modulos_bp.get("/api/modulos/<int:id_modulo>")
def obter_modulo(id_modulo):
    conexao = None
    cursor_modulo = None
    cursor_licoes = None

    try:
        conexao = obter_conexao()

        cursor_modulo = conexao.cursor(dictionary=True)

        consulta_modulo = """
            SELECT
                id,
                icone,
                titulo,
                subtitulo,
                dificuldade,
                duracao_minutos,
                cor_destaque,
                ordem
            FROM modulos
            WHERE id = %s
              AND ativo = TRUE
        """

        cursor_modulo.execute(
            consulta_modulo,
            (id_modulo,)
        )

        modulo = cursor_modulo.fetchone()

        if modulo is None:
            return jsonify(
                erro={
                    "codigo": "MODULO_NAO_ENCONTRADO",
                    "mensagem": "O módulo solicitado não foi encontrado."
                }
            ), 404

        cursor_licoes = conexao.cursor(dictionary=True)

        consulta_licoes = """
            SELECT
                id,
                modulo_id,
                titulo,
                conteudo,
                ordem
            FROM licoes
            WHERE modulo_id = %s
              AND ativo = TRUE
            ORDER BY ordem ASC, id ASC
        """

        cursor_licoes.execute(
            consulta_licoes,
            (id_modulo,)
        )

        modulo["licoes"] = cursor_licoes.fetchall()

        return jsonify(modulo)

    except Error:
        return jsonify(
            erro={
                "codigo": "ERRO_AO_OBTER_MODULO",
                "mensagem": "Não foi possível carregar o módulo."
            }
        ), 503

    finally:
        if cursor_modulo is not None:
            cursor_modulo.close()

        if cursor_licoes is not None:
            cursor_licoes.close()

        if conexao is not None and conexao.is_connected():
            conexao.close()
            
@modulos_bp.get("/api/modulos/<int:id_modulo>/quiz")
def obter_quiz(id_modulo):
    conexao = None
    cursor_questoes = None
    cursor_alternativas = None

    try:
        conexao = obter_conexao()

        cursor_questoes = conexao.cursor(dictionary=True)

        consulta_questoes = """
            SELECT
                id,
                modulo_id,
                pergunta,
                explicacao,
                ordem
            FROM questoes
            WHERE modulo_id = %s
              AND ativo = TRUE
            ORDER BY ordem ASC, id ASC
        """

        cursor_questoes.execute(
            consulta_questoes,
            (id_modulo,)
        )

        questoes = cursor_questoes.fetchall()

        if not questoes:
            return jsonify(
                erro={
                    "codigo": "QUIZ_NAO_ENCONTRADO",
                    "mensagem": "Este módulo ainda não possui questões."
                }
            ), 404

        cursor_alternativas = conexao.cursor(dictionary=True)

        for questao in questoes:
            consulta_alternativas = """
                SELECT
                    id,
                    questao_id,
                    texto,
                    correta,
                    ordem
                FROM alternativas
                WHERE questao_id = %s
                ORDER BY ordem ASC, id ASC
            """

            cursor_alternativas.execute(
                consulta_alternativas,
                (questao["id"],)
            )

            questao["alternativas"] = cursor_alternativas.fetchall()

        return jsonify(
            modulo_id=id_modulo,
            quantidade=len(questoes),
            questoes=questoes
        )

    except Error:
        return jsonify(
            erro={
                "codigo": "ERRO_AO_OBTER_QUIZ",
                "mensagem": "Não foi possível carregar o questionário."
            }
        ), 503

    finally:
        if cursor_questoes is not None:
            cursor_questoes.close()

        if cursor_alternativas is not None:
            cursor_alternativas.close()

        if conexao is not None and conexao.is_connected():
            conexao.close()

