"""Remove as contas de demonstração do seed.py de um banco que já as recebeu.

Serve para limpar uma instalação em que o seed rodou antes da trava de produção.
Só apaga uma conta se o e-mail for um dos quatro do seed E a senha ainda for a
senha pública de demonstração; uma conta com o mesmo e-mail e outra senha não é
tocada. Apaga também os treinos (com exercícios) e as aulas ligados a essas contas.

É seguro rodar a cada subida: sem contas de demonstração, não faz nada.
"""

import sys

from sqlalchemy import or_

from app import models
from app.database import Base, SessionLocal, engine
from app.security import verify_password

SENHA_DEMO = "senha123"  # mesma do seed.py (não se importa o seed: ele recusa produção)
EMAILS_DEMO = (
    "carla@academia.com",
    "ana@academia.com",
    "bruno@academia.com",
    "diego@academia.com",
)


def remover() -> int:
    """Apaga as contas de demonstração e devolve quantas foram removidas."""
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        contas = [
            u
            for u in db.query(models.Usuario).filter(models.Usuario.email.in_(EMAILS_DEMO)).all()
            if verify_password(SENHA_DEMO, u.senha_hash)
        ]
        if not contas:
            return 0
        ids = [u.id for u in contas]
        treinos = (
            db.query(models.Treino)
            .filter(or_(models.Treino.aluno_id.in_(ids), models.Treino.colaborador_id.in_(ids)))
            .all()
        )
        for treino in treinos:
            db.delete(treino)  # os exercícios saem junto (cascade)
        for aula in db.query(models.Aula).filter(models.Aula.instrutor_id.in_(ids)).all():
            db.delete(aula)
        db.flush()
        for conta in contas:
            db.delete(conta)
        db.commit()
        return len(contas)


def main() -> int:
    n = remover()
    print(f"Contas de demonstração removidas: {n}." if n else "Nenhuma conta de demonstração.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
