"""Configuração dos testes: cada teste roda num banco SQLite novo e temporário.

As variáveis de ambiente são definidas antes de importar o app, para que ele
nunca abra o academia.db de verdade.
"""

import os
import tempfile
from pathlib import Path

_PASTA = Path(tempfile.mkdtemp(prefix="academia_testes_"))
os.environ["DATABASE_URL"] = f"sqlite:///{(_PASTA / 'teste.db').as_posix()}"
os.environ["SECRET_KEY"] = "chave-so-para-os-testes-" + "x" * 16
os.environ["CORS_ORIGINS"] = ""
os.environ["AMBIENTE"] = "desenvolvimento"

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app import models  # noqa: E402
from app.database import Base, SessionLocal, engine  # noqa: E402
from app.main import app  # noqa: E402
from app.security import hash_password  # noqa: E402

SENHA = "senha123"


@pytest.fixture(autouse=True)
def banco_limpo():
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    yield


@pytest.fixture
def client():
    with TestClient(app) as c:
        yield c


def criar_usuario(nome: str, email: str, tipo: str) -> int:
    """Cria direto no banco (POST /usuarios exige um colaborador logado)."""
    with SessionLocal() as db:
        u = models.Usuario(nome=nome, email=email, senha_hash=hash_password(SENHA), tipo=tipo)
        db.add(u)
        db.commit()
        return u.id


def entrar(client: TestClient, email: str, senha: str = SENHA) -> dict:
    r = client.post("/auth/login", data={"username": email, "password": senha})
    assert r.status_code == 200, r.text
    return {"Authorization": f"Bearer {r.json()['access_token']}"}


@pytest.fixture
def pessoas(client):
    """Dois colaboradores e dois alunos, já com o header de login de cada um."""
    ids = {
        "carla": criar_usuario("Carla", "carla@teste.com", "colaborador"),
        "rui": criar_usuario("Rui", "rui@teste.com", "colaborador"),
        "ana": criar_usuario("Ana", "ana@teste.com", "aluno"),
        "bruno": criar_usuario("Bruno", "bruno@teste.com", "aluno"),
    }
    headers = {nome: entrar(client, f"{nome}@teste.com") for nome in ids}
    return ids, headers
