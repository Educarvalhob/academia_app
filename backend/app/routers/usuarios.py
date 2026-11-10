from fastapi import APIRouter, HTTPException, status
from sqlalchemy.orm import Session

from .. import models, schemas
from ..auth import Colaborador
from ..database import DbSession
from ..security import hash_password

router = APIRouter(prefix="/usuarios", tags=["Usuários"])


def criar_usuario_no_banco(db: Session, dados: schemas.RegistroIn, tipo: str) -> models.Usuario:
    email = dados.email.lower()
    if db.query(models.Usuario).filter(models.Usuario.email == email).first():
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="E-mail já cadastrado.")

    usuario = models.Usuario(
        nome=dados.nome,
        email=email,
        senha_hash=hash_password(dados.senha),
        tipo=tipo,
    )
    db.add(usuario)
    db.commit()
    db.refresh(usuario)
    return usuario


@router.get("/", response_model=list[schemas.UsuarioOut])
def listar_usuarios(
    db: DbSession,
    _: Colaborador,
    tipo: schemas.TipoUsuario | None = None,
):
    """Lista usuários (ex.: `?tipo=aluno` para o dropdown de treinos). Só colaborador."""
    query = db.query(models.Usuario)
    if tipo:
        query = query.filter(models.Usuario.tipo == tipo)
    return query.order_by(models.Usuario.nome).all()


@router.post("/", response_model=schemas.UsuarioOut, status_code=status.HTTP_201_CREATED)
def criar_usuario(
    dados: schemas.UsuarioCreate,
    db: DbSession,
    _: Colaborador,
):
    """Colaborador cria aluno ou outro colaborador."""
    return criar_usuario_no_banco(db, dados, tipo=dados.tipo)
