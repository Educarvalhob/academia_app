from sqlalchemy.orm import Session
from passlib.context import CryptContext
from . import models, schemas

# Criar contexto para hash de senha (maneira recomendada pelo FastAPI)
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


# ---------- USUÁRIOS ----------
def criar_usuario(db: Session, usuario: schemas.UsuarioCreate):
    # Garante que a senha é string
    senha = str(usuario.senha)

    # Garante o limite máximo de 72 bytes do bcrypt
    senha_limpa = senha.encode("utf-8")[:72].decode("utf-8", errors="ignore")

    # Gera o hash da senha de forma segura
    senha_hash = pwd_context.hash(senha_limpa)

    # Cria o usuário no banco
    db_usuario = models.Usuario(
        nome=usuario.nome,
        email=usuario.email,
        senha=senha_hash,
        tipo=usuario.tipo
    )

    db.add(db_usuario)
    db.commit()
    db.refresh(db_usuario)
    return db_usuario


def listar_usuarios(db: Session):
    return db.query(models.Usuario).all()


# ---------- ATIVIDADES ----------
def criar_atividade(db: Session, atividade: schemas.AtividadeCreate):
    db_atividade = models.Atividade(**atividade.dict())
    db.add(db_atividade)
    db.commit()
    db.refresh(db_atividade)
    return db_atividade


def listar_atividades(db: Session):
    return db.query(models.Atividade).all()


# ---------- TREINOS ----------
def criar_treino(db: Session, treino: schemas.TreinoCreate):
    db_treino = models.Treino(**treino.dict())
    db.add(db_treino)
    db.commit()
    db.refresh(db_treino)
    return db_treino


def listar_treinos(db: Session):
    return db.query(models.Treino).all()
