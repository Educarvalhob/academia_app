"""Testes do criar_colaborador.py e da trava do seed.py em produção."""

import os
import subprocess
import sys
from pathlib import Path

import pytest

import criar_colaborador as cc
from app import models
from app.database import SessionLocal

from .conftest import entrar

BACKEND = Path(__file__).resolve().parent.parent


def _usuarios():
    with SessionLocal() as db:
        return db.query(models.Usuario).all()


def test_cria_colaborador_que_consegue_entrar(client):
    assert cc.criar("Maria Silva", "Maria@Academia.com", "uma-senha-boa") is True
    [u] = _usuarios()
    assert (u.tipo, u.email) == ("colaborador", "maria@academia.com")
    assert "uma-senha-boa" not in u.senha_hash
    headers = entrar(client, "maria@academia.com", "uma-senha-boa")
    assert client.get("/auth/me", headers=headers).json()["tipo"] == "colaborador"


def test_rodar_de_novo_nao_altera_nada():
    assert cc.criar("Maria", "maria@academia.com", "uma-senha-boa") is True
    assert cc.criar("Outra", "MARIA@academia.com", "outra-senha-boa") is False
    [u] = _usuarios()
    assert u.nome == "Maria"


@pytest.mark.parametrize(
    "nome,email,senha",
    [
        ("", "a@b.com", "uma-senha-boa"),
        ("Maria", "nao-e-email", "uma-senha-boa"),
        ("Maria", "a@b.com", "curta"),
        ("Maria", "a@b.com", "x" * 73),
        ("Maria", "a@b.com", "senha123"),
    ],
)
def test_dados_invalidos_nao_criam_nada(nome, email, senha):
    with pytest.raises(ValueError):
        cc.criar(nome, email, senha)
    assert _usuarios() == []


def test_sem_variaveis_nao_cria_e_nao_falha(monkeypatch, capsys):
    for v in ("COLABORADOR_NOME", "COLABORADOR_EMAIL", "COLABORADOR_SENHA"):
        monkeypatch.delenv(v, raising=False)
    assert cc.main([]) == 0
    assert "Nenhum colaborador criado" in capsys.readouterr().out
    assert _usuarios() == []


def test_variaveis_de_ambiente_criam(monkeypatch):
    monkeypatch.setenv("COLABORADOR_NOME", "Maria")
    monkeypatch.setenv("COLABORADOR_EMAIL", "maria@academia.com")
    monkeypatch.setenv("COLABORADOR_SENHA", "uma-senha-boa")
    assert cc.main([]) == 0
    assert len(_usuarios()) == 1


@pytest.mark.parametrize("args", [[], ["--se-vazio"]])
def test_seed_recusa_em_producao(args):
    env = {**os.environ, "AMBIENTE": "producao"}
    r = subprocess.run(
        [sys.executable, "seed.py", *args], cwd=BACKEND, env=env, capture_output=True, text=True
    )
    assert r.returncode == 1
    assert "Recusado" in r.stdout


def test_remover_contas_demo_apaga_so_contas_com_senha_publica(client):
    import remover_contas_demo as rc
    from app.security import hash_password

    with SessionLocal() as db:
        carla = models.Usuario(
            nome="Carla",
            email="carla@academia.com",
            senha_hash=hash_password("senha123"),
            tipo="colaborador",
        )
        ana = models.Usuario(
            nome="Ana",
            email="ana@academia.com",
            senha_hash=hash_password("senha123"),
            tipo="aluno",
        )
        # mesmo e-mail do seed, mas senha própria: não pode ser apagada
        bruno = models.Usuario(
            nome="Bruno",
            email="bruno@academia.com",
            senha_hash=hash_password("senha-propria-1"),
            tipo="aluno",
        )
        real = models.Usuario(
            nome="Real",
            email="real@academia.com",
            senha_hash=hash_password("senha-real-123"),
            tipo="colaborador",
        )
        db.add_all([carla, ana, bruno, real])
        db.flush()
        db.add(
            models.Treino(
                nome="A",
                descricao="",
                aluno=ana,
                colaborador=carla,
                exercicios=[
                    models.Exercicio(
                        nome="Supino", series=3, repeticoes="10", descanso_seg=60, ordem=0
                    )
                ],
            )
        )
        db.commit()

    assert rc.remover() == 2
    assert sorted(u.email for u in _usuarios()) == ["bruno@academia.com", "real@academia.com"]
    with SessionLocal() as db:
        assert db.query(models.Treino).count() == 0
        assert db.query(models.Exercicio).count() == 0
    assert rc.remover() == 0
