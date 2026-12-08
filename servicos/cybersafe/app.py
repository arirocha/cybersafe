import os

from flask import Flask, jsonify

from rotas.admin import admin_bp
from rotas.auth import auth_bp
from rotas.forum import forum_bp
from rotas.modulos import modulos_bp
from rotas.noticias import noticias_bp
from rotas.progresso import progresso_bp
from conexao import testar_conexao


aplicativo = Flask(__name__)

aplicativo.register_blueprint(auth_bp)
aplicativo.register_blueprint(admin_bp)
aplicativo.register_blueprint(modulos_bp)
aplicativo.register_blueprint(noticias_bp)
aplicativo.register_blueprint(forum_bp)
aplicativo.register_blueprint(progresso_bp)


@aplicativo.get("/api/status")
def status():
    return jsonify(
        situacao="ok",
        mensagem="API do CyberSafe funcionando"
    )


@aplicativo.get("/api/banco/status")
def status_banco():
    banco_disponivel = testar_conexao()

    if banco_disponivel:
        return jsonify(
            situacao="ok",
            mensagem="Conexão com o MySQL funcionando"
        )

    return jsonify(
        situacao="erro",
        mensagem="Não foi possível conectar ao MySQL"
    ), 503


if __name__ == "__main__":
    # O modo debug do Flask expõe um console que executa código; fica
    # desligado por padrão e só liga com FLASK_DEBUG=1. O host padrão é
    # local; use CYBERSAFE_HOST=0.0.0.0 para testar em celular físico.
    aplicativo.run(
        host=os.getenv("CYBERSAFE_HOST", "127.0.0.1"),
        port=int(os.getenv("CYBERSAFE_PORT", "5000")),
        debug=os.getenv("FLASK_DEBUG") == "1"
    )