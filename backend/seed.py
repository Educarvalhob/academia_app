"""Recria o banco do zero e popula com dados de demonstração.

Uso (dentro de backend/, com o venv ativo):
    python seed.py             # APAGA todas as tabelas e recria
    python seed.py --se-vazio  # só popula se o banco não tiver usuários (usado no deploy)

ATENÇÃO: sem --se-vazio, apaga todas as tabelas do banco configurado em DATABASE_URL.
Senha de todas as contas de demonstração: senha123

Só para desenvolvimento: com AMBIENTE=producao o script se recusa a rodar, porque
cria contas com senha pública (e, sem --se-vazio, apaga o banco). Em produção, crie
a primeira conta com criar_colaborador.py.
"""

import os
import sys

# Antes de importar o app: em produção, recusa sem tocar no banco.
if __name__ == "__main__" and os.getenv("AMBIENTE", "").strip().lower() == "producao":
    print("Recusado: o seed.py não roda com AMBIENTE=producao (contas com senha pública).")
    print("Crie o primeiro colaborador com: python criar_colaborador.py")
    sys.exit(1)

from datetime import datetime, time, timedelta  # noqa: E402

from sqlalchemy import MetaData  # noqa: E402

from app import models  # noqa: E402
from app.database import Base, SessionLocal, engine  # noqa: E402
from app.security import hash_password  # noqa: E402

SENHA_DEMO = "senha123"


def recriar_tabelas() -> None:
    # Reflete o banco atual para apagar também tabelas antigas (ex.: atividades).
    antigas = MetaData()
    antigas.reflect(bind=engine)
    antigas.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)


def popular() -> None:
    db = SessionLocal()
    try:
        senha = hash_password(SENHA_DEMO)

        def usuario(nome, email, tipo):
            return models.Usuario(nome=nome, email=email, senha_hash=senha, tipo=tipo)

        carla = usuario("Carla Mendes", "carla@academia.com", "colaborador")
        ana = usuario("Ana Souza", "ana@academia.com", "aluno")
        bruno = usuario("Bruno Lima", "bruno@academia.com", "aluno")
        diego = usuario("Diego Rocha", "diego@academia.com", "aluno")
        db.add_all([carla, ana, bruno, diego])
        db.flush()

        def ex(nome, series, repeticoes, descanso_seg, ordem):
            return models.Exercicio(
                nome=nome,
                series=series,
                repeticoes=repeticoes,
                descanso_seg=descanso_seg,
                ordem=ordem,
            )

        db.add_all(
            [
                models.Treino(
                    nome="Treino A - Superiores",
                    descricao="Foco em peito, costas e braços.",
                    aluno=ana,
                    colaborador=carla,
                    exercicios=[
                        ex("Supino reto", 4, "8-12", 90, 0),
                        ex("Remada curvada", 4, "8-12", 90, 1),
                        ex("Desenvolvimento com halteres", 3, "10-12", 60, 2),
                        ex("Rosca direta", 3, "12", 45, 3),
                    ],
                ),
                models.Treino(
                    nome="Treino B - Inferiores",
                    descricao="Pernas e core.",
                    aluno=bruno,
                    colaborador=carla,
                    exercicios=[
                        ex("Agachamento livre", 4, "6-10", 120, 0),
                        ex("Leg press", 3, "10-12", 90, 1),
                        ex("Cadeira flexora", 3, "12-15", 60, 2),
                        ex("Prancha", 3, "45s", 30, 3),
                    ],
                ),
            ]
        )

        hoje = datetime.now().date()

        def quando(dias, hora, minuto=0):
            return datetime.combine(hoje + timedelta(days=dias), time(hora, minuto))

        cat = models.CategoriaAula
        aulas = [
            (
                "Yoga Matinal",
                "Alongamento e respiração.",
                cat.YOGA,
                quando(1, 7),
                60,
                "Sala 2",
                15,
            ),
            (
                "Spinning",
                "Aula de alta intensidade.",
                cat.SPINNING,
                quando(1, 18, 30),
                45,
                "Sala de bikes",
                20,
            ),
            ("Crossfit", "WOD do dia.", cat.CROSSFIT, quando(2, 19), 60, "Box", 12),
            ("Pilates", "Pilates de solo.", cat.PILATES, quando(3, 9), 50, "Sala 2", 10),
            (
                "Funcional",
                "Circuito funcional.",
                cat.FUNCIONAL,
                quando(4, 17),
                45,
                "Área externa",
                18,
            ),
        ]
        criadas = {
            n: models.Aula(
                nome=n,
                descricao=d,
                categoria=c,
                data_hora=dh,
                duracao_min=dur,
                local=loc,
                vagas=v,
                instrutor=carla,
            )
            for n, d, c, dh, dur, loc, v in aulas
        }
        db.add_all(criadas.values())

        # Algumas vagas já ocupadas. A Ana fica sem inscrição, para a demonstração.
        db.add_all(
            [
                models.Inscricao(aula=criadas["Yoga Matinal"], aluno_id=bruno.id),
                models.Inscricao(aula=criadas["Pilates"], aluno_id=bruno.id),
                models.Inscricao(aula=criadas["Pilates"], aluno_id=diego.id),
            ]
        )

        db.commit()
    finally:
        db.close()


def banco_vazio() -> bool:
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        return db.query(models.Usuario).first() is None


if __name__ == "__main__":
    if "--se-vazio" in sys.argv:
        if not banco_vazio():
            print("O banco já tem dados; nada foi alterado.")
            sys.exit(0)
    else:
        recriar_tabelas()
    popular()
    print("Banco populado com dados de demonstração.")
    print("Colaborador: carla@academia.com")
    print("Alunos: ana@academia.com, bruno@academia.com, diego@academia.com")
    print(f"Senha de todos: {SENHA_DEMO}")
