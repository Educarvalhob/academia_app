"""Cria a primeira conta de colaborador, sem dados de demonstração.

É o jeito de começar em produção: o seed.py cria contas com senha pública e,
por isso, é recusado quando AMBIENTE=producao.

Duas formas de usar (dentro de backend/):

    # 1) Pelo terminal; a senha é pedida sem aparecer na tela
    python criar_colaborador.py --nome "Maria Silva" --email maria@academia.com

    # 2) Por variáveis de ambiente (é o que o render.yaml usa na subida)
    COLABORADOR_NOME, COLABORADOR_EMAIL, COLABORADOR_SENHA

É seguro rodar a cada subida: se o e-mail já existe, nada é alterado. Se as
variáveis não estiverem definidas, avisa e segue sem criar (a API sobe igual).
"""

import argparse
import getpass
import os
import sys

from pydantic import EmailStr, TypeAdapter, ValidationError

from app import models
from app.database import Base, SessionLocal, engine
from app.security import hash_password

SENHA_MIN = 8
SENHA_MAX = 72  # limite do bcrypt, o mesmo da API
SENHAS_PROIBIDAS = {"senha123", "12345678", "123456789", "password", "senha1234", "academia123"}


def validar(nome: str, email: str, senha: str) -> tuple[str, str]:
    """Devolve (nome, e-mail em minúsculas) ou levanta ValueError com o motivo."""
    nome = (nome or "").strip()
    if not nome or len(nome) > 120:
        raise ValueError("Informe um nome de 1 a 120 caracteres.")
    try:
        email = str(TypeAdapter(EmailStr).validate_python((email or "").strip())).lower()
    except ValidationError:
        raise ValueError("E-mail inválido.") from None
    if not SENHA_MIN <= len(senha or "") <= SENHA_MAX:
        raise ValueError(f"A senha deve ter de {SENHA_MIN} a {SENHA_MAX} caracteres.")
    if senha.lower() in SENHAS_PROIBIDAS:
        raise ValueError("Escolha uma senha menos óbvia.")
    return nome, email


def criar(nome: str, email: str, senha: str) -> bool:
    """Cria o colaborador. Devolve False se o e-mail já existia (nada é alterado)."""
    nome, email = validar(nome, email, senha)
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        if db.query(models.Usuario).filter(models.Usuario.email == email).first():
            return False
        db.add(
            models.Usuario(
                nome=nome, email=email, senha_hash=hash_password(senha), tipo="colaborador"
            )
        )
        db.commit()
    return True


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Cria uma conta de colaborador.")
    ap.add_argument("--nome", default=os.getenv("COLABORADOR_NOME"))
    ap.add_argument("--email", default=os.getenv("COLABORADOR_EMAIL"))
    args = ap.parse_args(argv)
    senha = os.getenv("COLABORADOR_SENHA")

    if not args.nome or not args.email:
        print(
            "Nenhum colaborador criado: defina COLABORADOR_NOME e COLABORADOR_EMAIL "
            "(e COLABORADOR_SENHA) ou use --nome e --email."
        )
        return 0
    if senha is None:
        if not sys.stdin.isatty():
            print("Nenhum colaborador criado: defina COLABORADOR_SENHA.")
            return 0
        senha = getpass.getpass("Senha: ")
        if senha != getpass.getpass("Repita a senha: "):
            print("As senhas não coincidem.")
            return 1
    try:
        criado = criar(args.nome, args.email, senha)
    except ValueError as erro:
        print(f"Colaborador não criado: {erro}")
        return 1
    print("Colaborador criado." if criado else "Esse e-mail já existe; nada foi alterado.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
