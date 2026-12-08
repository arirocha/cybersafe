from flask import Blueprint, g, jsonify, request
from mysql.connector import Error

from conexao import obter_conexao
from seguranca import exigir_autenticacao


progresso_bp = Blueprint("progresso", __name__)

# Percentual mínimo de acertos para considerar o módulo concluído.
APROVACAO_MINIMA = 70


def _erro(mensagem, codigo="DADOS_INVALIDOS", status=400):
    return jsonify(erro={"codigo": codigo, "mensagem": mensagem}), status


def resumo_progresso(cursor, id_usuario):
    """Progresso geral (0-100) e quantidade de módulos concluídos."""
    cursor.execute("SELECT COUNT(*) AS total FROM modulos WHERE ativo = TRUE")
    total = int(cursor.fetchone()["total"])

    cursor.execute(
        """
        SELECT COALESCE(SUM(p.percentual), 0) AS soma,
               COUNT(p.concluido_em) AS concluidos
        FROM usuarios_progresso_modulos p
        INNER JOIN modulos m ON m.id = p.modulo_id AND m.ativo = TRUE
        WHERE p.usuario_id = %s
        """,
        (id_usuario,),
    )
    linha = cursor.fetchone()
    soma = float(linha["soma"])
    progresso = round(soma / total, 2) if total else 0.0
    return {
        "progresso": progresso,
        "modulos_concluidos": int(linha["concluidos"]),
    }


@progresso_bp.post("/api/modulos/<int:id_modulo>/quiz/resultado")
@exigir_autenticacao
def registrar_resultado_quiz(id_modulo):
    dados = request.get_json(silent=True)
    respostas = dados.get("respostas") if isinstance(dados, dict) else None
    if not isinstance(respostas, dict):
        return _erro("Informe as respostas do questionário.")

    escolhidas = {}
    for chave, valor in respostas.items():
        try:
            escolhidas[int(chave)] = int(valor)
        except (TypeError, ValueError):
            return _erro("Formato de resposta inválido.")

    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)

        cursor.execute(
            "SELECT id FROM modulos WHERE id = %s AND ativo = TRUE",
            (id_modulo,),
        )
        if cursor.fetchone() is None:
            return _erro("Módulo não encontrado.", "MODULO_NAO_ENCONTRADO", 404)

        # A correção é feita aqui: o cliente só envia o que marcou.
        cursor.execute(
            """
            SELECT q.id AS questao_id, a.id AS alternativa_id
            FROM questoes q
            INNER JOIN alternativas a
              ON a.questao_id = q.id AND a.correta = TRUE
            WHERE q.modulo_id = %s AND q.ativo = TRUE
            """,
            (id_modulo,),
        )
        corretas = {}
        for linha in cursor.fetchall():
            corretas.setdefault(linha["questao_id"], set()).add(
                linha["alternativa_id"]
            )

        total = len(corretas)
        if total == 0:
            return _erro(
                "Este módulo ainda não possui questões.",
                "QUIZ_NAO_ENCONTRADO",
                404,
            )

        acertos = sum(
            1
            for id_questao, ids in corretas.items()
            if escolhidas.get(id_questao) in ids
        )
        percentual = round(acertos * 100 / total, 2)

        cursor.execute(
            """
            INSERT INTO resultados_quiz_usuario
                (usuario_id, modulo_id, quantidade_questoes,
                 quantidade_acertos, percentual)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (g.usuario["id"], id_modulo, total, acertos, percentual),
        )
        # Mantém o melhor desempenho; a conclusão não é desfeita depois.
        cursor.execute(
            """
            INSERT INTO usuarios_progresso_modulos
                (usuario_id, modulo_id, percentual, iniciado_em, concluido_em)
            VALUES (%s, %s, %s, CURRENT_TIMESTAMP,
                    IF(%s >= %s, CURRENT_TIMESTAMP, NULL)) AS novo
            ON DUPLICATE KEY UPDATE
                percentual = GREATEST(usuarios_progresso_modulos.percentual,
                                      novo.percentual),
                concluido_em = IF(
                    usuarios_progresso_modulos.concluido_em IS NULL
                        AND novo.percentual >= %s,
                    CURRENT_TIMESTAMP,
                    usuarios_progresso_modulos.concluido_em
                )
            """,
            (
                g.usuario["id"], id_modulo, percentual,
                percentual, APROVACAO_MINIMA, APROVACAO_MINIMA,
            ),
        )
        resumo = resumo_progresso(cursor, g.usuario["id"])
        conexao.commit()

        return jsonify(
            dados={
                "quantidade_questoes": total,
                "quantidade_acertos": acertos,
                "percentual": percentual,
                **resumo,
            },
            mensagem="Resultado registrado com sucesso.",
        ), 201
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível registrar o resultado.",
            "ERRO_AO_REGISTRAR_RESULTADO",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@progresso_bp.get("/api/progresso")
@exigir_autenticacao
def obter_progresso():
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            """
            SELECT modulo_id, percentual, concluido_em IS NOT NULL AS concluido
            FROM usuarios_progresso_modulos
            WHERE usuario_id = %s
            ORDER BY modulo_id
            """,
            (g.usuario["id"],),
        )
        modulos = [
            {
                "modulo_id": linha["modulo_id"],
                "percentual": float(linha["percentual"]),
                "concluido": bool(linha["concluido"]),
            }
            for linha in cursor.fetchall()
        ]
        return jsonify(
            dados={**resumo_progresso(cursor, g.usuario["id"]), "modulos": modulos}
        )
    except Error:
        return _erro(
            "Não foi possível carregar o progresso.",
            "ERRO_AO_CARREGAR_PROGRESSO",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()