from dataclasses import dataclass


@dataclass(frozen=True)
class Usuario:
    id: int
    nome: str
    email: str
    eh_admin: bool
    ativo: bool
    email_verificado: bool

    @classmethod
    def de_linha(cls, linha):
        return cls(
            id=int(linha["id"]),
            nome=str(linha.get("nome") or ""),
            email=str(linha.get("email") or ""),
            eh_admin=bool(linha.get("eh_admin", False)),
            ativo=bool(linha.get("ativo", True)),
            email_verificado=bool(linha.get("email_verificado", False)),
        )

    def para_json(self):
        return {
            "id": self.id,
            "nome": self.nome,
            "email": self.email,
            "eh_admin": self.eh_admin,
            "ativo": self.ativo,
            "email_verificado": self.email_verificado,
        }
