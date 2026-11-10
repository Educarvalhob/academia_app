from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm

from .. import schemas
from ..auth import UsuarioLogado, autenticar_usuario, criar_token
from ..database import DbSession
from .usuarios import criar_usuario_no_banco

router = APIRouter(prefix="/auth", tags=["Autenticação"])


@router.post("/login", response_model=schemas.TokenOut)
def login(form_data: Annotated[OAuth2PasswordRequestForm, Depends()], db: DbSession):
    """Login com e-mail no campo `username` (padrão OAuth2 do Swagger)."""
    usuario = autenticar_usuario(db, form_data.username, form_data.password)
    if usuario is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="E-mail ou senha inválidos.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return schemas.TokenOut(
        access_token=criar_token(usuario),
        id=usuario.id,
        nome=usuario.nome,
        tipo=usuario.tipo,
    )


@router.post("/registro", response_model=schemas.UsuarioOut, status_code=status.HTTP_201_CREATED)
def registro(dados: schemas.RegistroIn, db: DbSession):
    """Cadastro público. Sempre cria um aluno."""
    return criar_usuario_no_banco(db, dados, tipo="aluno")


@router.get("/me", response_model=schemas.UsuarioOut)
def usuario_logado(usuario: UsuarioLogado):
    """Dados do usuário dono do token (usado pelo app para validar a sessão)."""
    return usuario
