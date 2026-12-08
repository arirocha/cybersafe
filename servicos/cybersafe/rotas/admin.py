from flask import Blueprint, jsonify, request
from mysql.connector import Error

from conexao import obter_conexao
from seguranca import exigir_admin


admin_bp = Blueprint("admin", __name__, url_prefix="/api/admin")


def _erro(mensagem, codigo="DADOS_INVALIDOS", status=400):
    return jsonify(erro={"codigo": codigo, "mensagem": mensagem}), status


@admin_bp.get("/modulos")
@exigir_admin
def listar_modulos_admin():
    conexao = None
    cursor = None
    try:
        busca = request.args.get("busca", "").strip()
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        consulta = """
            SELECT m.id, m.icone, m.titulo, m.subtitulo, m.dificuldade,
                   m.duracao_minutos, m.cor_destaque, m.ordem, m.ativo,
                   COUNT(DISTINCT l.id) AS quantidade_licoes,
                   COUNT(DISTINCT q.id) AS quantidade_questoes
            FROM modulos m
            LEFT JOIN licoes l
              ON l.modulo_id = m.id AND l.ativo = TRUE
            LEFT JOIN questoes q
              ON q.modulo_id = m.id AND q.ativo = TRUE
        """
        parametros = []
        if busca:
            consulta += """
                WHERE m.titulo LIKE %s OR m.subtitulo LIKE %s
            """
            termo = f"%{busca}%"
            parametros.extend([termo, termo])
        consulta += """
            GROUP BY m.id, m.icone, m.titulo, m.subtitulo, m.dificuldade,
                     m.duracao_minutos, m.cor_destaque, m.ordem, m.ativo
            ORDER BY m.ordem ASC, m.id ASC
        """
        cursor.execute(consulta, parametros)
        modulos = cursor.fetchall()
        for modulo in modulos:
            modulo["ativo"] = bool(modulo["ativo"])
            modulo["quantidade_licoes"] = int(modulo["quantidade_licoes"])
            modulo["quantidade_questoes"] = int(modulo["quantidade_questoes"])
        return jsonify(dados=modulos, quantidade=len(modulos))
    except Error:
        return _erro(
            "Não foi possível carregar os módulos administrativos.",
            "ERRO_AO_LISTAR_MODULOS_ADMIN",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.patch("/modulos/<int:id_modulo>")
@exigir_admin
def editar_modulo_admin(id_modulo):
    dados = request.get_json(silent=True) or {}
    campos = {}
    tipos = {
        "titulo": str,
        "subtitulo": str,
        "dificuldade": str,
        "icone": str,
        "cor_destaque": str,
        "duracao_minutos": int,
        "ordem": int,
        "ativo": bool,
    }
    for campo, tipo in tipos.items():
        if campo not in dados:
            continue
        valor = dados[campo]
        if tipo is str:
            valor = str(valor).strip()
            if not valor:
                return _erro(f"O campo {campo} não pode ficar vazio.")
        elif tipo is int:
            try:
                valor = int(valor)
            except (TypeError, ValueError):
                return _erro(f"O campo {campo} deve ser numérico.")
            if valor < 0:
                return _erro(f"O campo {campo} não pode ser negativo.")
        elif tipo is bool and not isinstance(valor, bool):
            return _erro(f"O campo {campo} deve ser booleano.")
        campos[campo] = valor

    if not campos:
        return _erro("Informe pelo menos um campo para atualizar.")

    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        valores = list(campos.values()) + [id_modulo]
        atualizacoes = ", ".join(f"{campo} = %s" for campo in campos)
        cursor.execute(
            f"UPDATE modulos SET {atualizacoes} WHERE id = %s", valores
        )
        if cursor.rowcount == 0:
            return _erro("Módulo não encontrado.", "MODULO_NAO_ENCONTRADO", 404)
        conexao.commit()
        return jsonify(mensagem="Módulo atualizado com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível atualizar o módulo.",
            "ERRO_AO_ATUALIZAR_MODULO",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.delete("/modulos/<int:id_modulo>")
@exigir_admin
def excluir_modulo_admin(id_modulo):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            "UPDATE modulos SET ativo = FALSE WHERE id = %s", (id_modulo,)
        )
        if cursor.rowcount == 0:
            return _erro("Módulo não encontrado.", "MODULO_NAO_ENCONTRADO", 404)
        conexao.commit()
        return jsonify(mensagem="Módulo desativado com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível desativar o módulo.",
            "ERRO_AO_EXCLUIR_MODULO",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.get("/modulos/<int:id_modulo>/licoes")
@exigir_admin
def listar_licoes_admin(id_modulo):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            """
            SELECT id, modulo_id, titulo, conteudo, ordem, ativo,
                   criado_em, atualizado_em
            FROM licoes
            WHERE modulo_id = %s AND ativo = TRUE
            ORDER BY ordem ASC, id ASC
            """,
            (id_modulo,),
        )
        licoes = cursor.fetchall()
        for licao in licoes:
            licao["ativo"] = bool(licao["ativo"])
            for campo in ("criado_em", "atualizado_em"):
                if licao.get(campo) is not None:
                    licao[campo] = licao[campo].isoformat()
        return jsonify(dados=licoes, quantidade=len(licoes))
    except Error:
        return _erro(
            "Não foi possível carregar as lições.",
            "ERRO_AO_LISTAR_LICOES_ADMIN",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.post("/modulos/<int:id_modulo>/licoes")
@exigir_admin
def criar_licao_admin(id_modulo):
    dados = request.get_json(silent=True) or {}
    titulo = str(dados.get("titulo", "")).strip()
    conteudo = str(dados.get("conteudo", "")).strip()

    if not titulo:
        return _erro("Informe o título da lição.")
    if len(titulo) > 150:
        return _erro("O título da lição deve ter até 150 caracteres.")
    if not conteudo:
        return _erro("Informe o conteúdo da lição.")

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

        cursor.execute(
            """
            SELECT COALESCE(MAX(ordem), 0) + 1 AS proxima_ordem
            FROM licoes
            WHERE modulo_id = %s
            """,
            (id_modulo,),
        )
        ordem = int(cursor.fetchone()["proxima_ordem"])

        cursor.execute(
            """
            INSERT INTO licoes (modulo_id, titulo, conteudo, ordem)
            VALUES (%s, %s, %s, %s)
            """,
            (id_modulo, titulo, conteudo, ordem),
        )
        conexao.commit()

        return jsonify(
            dados={
                "id": cursor.lastrowid,
                "modulo_id": id_modulo,
                "titulo": titulo,
                "conteudo": conteudo,
                "ordem": ordem,
                "ativo": True,
            },
            mensagem="Lição criada com sucesso.",
        ), 201
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível criar a lição.",
            "ERRO_AO_CRIAR_LICAO",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.patch("/licoes/<int:id_licao>")
@exigir_admin
def editar_licao_admin(id_licao):
    dados = request.get_json(silent=True) or {}
    campos = {}
    for campo in ("titulo", "conteudo"):
        if campo in dados:
            valor = str(dados[campo]).strip()
            if not valor:
                return _erro(f"O campo {campo} não pode ficar vazio.")
            campos[campo] = valor
    if "ativo" in dados:
        if not isinstance(dados["ativo"], bool):
            return _erro("O campo ativo deve ser booleano.")
        campos["ativo"] = dados["ativo"]
    if not campos:
        return _erro("Informe pelo menos um campo para atualizar.")

    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        valores = list(campos.values()) + [id_licao]
        atualizacoes = ", ".join(f"{campo} = %s" for campo in campos)
        cursor.execute(
            f"UPDATE licoes SET {atualizacoes} WHERE id = %s", valores
        )
        if cursor.rowcount == 0:
            return _erro("Lição não encontrada.", "LICAO_NAO_ENCONTRADA", 404)
        conexao.commit()
        return jsonify(mensagem="Lição atualizada com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível atualizar a lição.",
            "ERRO_AO_ATUALIZAR_LICAO",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.delete("/licoes/<int:id_licao>")
@exigir_admin
def excluir_licao_admin(id_licao):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            "UPDATE licoes SET ativo = FALSE WHERE id = %s", (id_licao,)
        )
        if cursor.rowcount == 0:
            return _erro("Lição não encontrada.", "LICAO_NAO_ENCONTRADA", 404)
        conexao.commit()
        return jsonify(mensagem="Lição desativada com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro(
            "Não foi possível desativar a lição.",
            "ERRO_AO_EXCLUIR_LICAO",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


def _validar_alternativas(dados):
    alternativas = dados.get("alternativas")
    if not isinstance(alternativas, list) or len(alternativas) < 2:
        return None, "Informe pelo menos duas alternativas."
    if len(alternativas) > 6:
        return None, "Informe no máximo seis alternativas."

    resultado = []
    quantidade_corretas = 0
    for item in alternativas:
        if not isinstance(item, dict):
            return None, "Formato de alternativa inválido."
        texto = str(item.get("texto", "")).strip()
        if not texto:
            return None, "Todas as alternativas devem ser preenchidas."
        correta = item.get("correta") is True
        quantidade_corretas += int(correta)
        resultado.append((texto, correta))

    if quantidade_corretas != 1:
        return None, "Informe exatamente uma alternativa correta."
    return resultado, None


@admin_bp.get("/modulos/<int:id_modulo>/questoes")
@exigir_admin
def listar_questoes_admin(id_modulo):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor(dictionary=True)
        cursor.execute(
            """
            SELECT id, modulo_id, pergunta, explicacao, ordem, ativo
            FROM questoes
            WHERE modulo_id = %s AND ativo = TRUE
            ORDER BY ordem ASC, id ASC
            """,
            (id_modulo,),
        )
        questoes = cursor.fetchall()
        for questao in questoes:
            cursor.execute(
                """
                SELECT id, questao_id, texto, correta, ordem
                FROM alternativas
                WHERE questao_id = %s
                ORDER BY ordem ASC, id ASC
                """,
                (questao["id"],),
            )
            questao["alternativas"] = cursor.fetchall()
            questao["ativo"] = bool(questao["ativo"])
            for alternativa in questao["alternativas"]:
                alternativa["correta"] = bool(alternativa["correta"])
        return jsonify(dados=questoes, quantidade=len(questoes))
    except Error:
        return _erro(
            "Não foi possível carregar as questões.",
            "ERRO_AO_LISTAR_QUESTOES_ADMIN",
            503,
        )
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.post("/modulos/<int:id_modulo>/questoes")
@exigir_admin
def criar_questao_admin(id_modulo):
    dados = request.get_json(silent=True) or {}
    pergunta = str(dados.get("pergunta", "")).strip()
    explicacao = str(dados.get("explicacao", "")).strip()
    alternativas, erro = _validar_alternativas(dados)

    if not pergunta:
        return _erro("Informe a pergunta.")
    if not explicacao:
        return _erro("Informe a explicação da resposta.")
    if erro:
        return _erro(erro)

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

        cursor.execute(
            """
            SELECT COALESCE(MAX(ordem), 0) + 1 AS proxima_ordem
            FROM questoes
            WHERE modulo_id = %s
            """,
            (id_modulo,),
        )
        ordem = int(cursor.fetchone()["proxima_ordem"])
        cursor.execute(
            """
            INSERT INTO questoes (modulo_id, pergunta, explicacao, ordem)
            VALUES (%s, %s, %s, %s)
            """,
            (id_modulo, pergunta, explicacao, ordem),
        )
        id_questao = cursor.lastrowid
        cursor.executemany(
            """
            INSERT INTO alternativas (questao_id, texto, correta, ordem)
            VALUES (%s, %s, %s, %s)
            """,
            [
                (id_questao, texto, correta, indice + 1)
                for indice, (texto, correta) in enumerate(alternativas)
            ],
        )
        conexao.commit()
        return jsonify(mensagem="Questão criada com sucesso.", id=id_questao), 201
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível criar a questão.", "ERRO_AO_CRIAR_QUESTAO", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.patch("/questoes/<int:id_questao>")
@exigir_admin
def editar_questao_admin(id_questao):
    dados = request.get_json(silent=True) or {}
    pergunta = str(dados.get("pergunta", "")).strip()
    explicacao = str(dados.get("explicacao", "")).strip()
    alternativas, erro = _validar_alternativas(dados)
    if not pergunta:
        return _erro("Informe a pergunta.")
    if not explicacao:
        return _erro("Informe a explicação da resposta.")
    if erro:
        return _erro(erro)

    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute(
            "SELECT id FROM questoes WHERE id = %s AND ativo = TRUE",
            (id_questao,),
        )
        if cursor.fetchone() is None:
            return _erro("Questão não encontrada.", "QUESTAO_NAO_ENCONTRADA", 404)

        cursor.execute(
            """
            UPDATE questoes
            SET pergunta = %s, explicacao = %s
            WHERE id = %s AND ativo = TRUE
            """,
            (pergunta, explicacao, id_questao),
        )

        cursor.execute("DELETE FROM alternativas WHERE questao_id = %s", (id_questao,))
        cursor.executemany(
            """
            INSERT INTO alternativas (questao_id, texto, correta, ordem)
            VALUES (%s, %s, %s, %s)
            """,
            [
                (id_questao, texto, correta, indice + 1)
                for indice, (texto, correta) in enumerate(alternativas)
            ],
        )
        conexao.commit()
        return jsonify(mensagem="Questão atualizada com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível atualizar a questão.", "ERRO_AO_ATUALIZAR_QUESTAO", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()


@admin_bp.delete("/questoes/<int:id_questao>")
@exigir_admin
def excluir_questao_admin(id_questao):
    conexao = None
    cursor = None
    try:
        conexao = obter_conexao()
        cursor = conexao.cursor()
        cursor.execute("UPDATE questoes SET ativo = FALSE WHERE id = %s", (id_questao,))
        if cursor.rowcount == 0:
            return _erro("Questão não encontrada.", "QUESTAO_NAO_ENCONTRADA", 404)
        conexao.commit()
        return jsonify(mensagem="Questão desativada com sucesso.")
    except Error:
        if conexao is not None:
            conexao.rollback()
        return _erro("Não foi possível desativar a questão.", "ERRO_AO_EXCLUIR_QUESTAO", 503)
    finally:
        if cursor is not None:
            cursor.close()
        if conexao is not None and conexao.is_connected():
            conexao.close()
