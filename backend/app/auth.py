"""Token JWT e dependências de autorização por perfil."""

from datetime import UTC, datetime, timedelta
from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from jose import JWTError, jwt
from sqlalchemy.orm import Session

from . import models
from .config import ACCESS_TOKEN_EXPIRE_MINUTES, ALGORITHM, SECRET_KEY
from .database import DbSession
from .security import verify_password

# tokenUrl aponta para a rota real, para o botão Authorize do Swagger funcionar.
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")


def criar_token(usuario: models.Usuario) -> str:
    expira = datetime.now(UTC) + timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    dados = {"sub": str(usuario.id), "tipo": usuario.tipo, "exp": expira}
    return jwt.encode(dados, SECRET_KEY, algorithm=ALGORITHM)


def autenticar_usuario(db: Session, email: str, senha: str) -> models.Usuario | None:
    usuario = db.query(models.Usuario).filter(models.Usuario.email == email.lower()).first()
    if usuario is None or not verify_password(senha, usuario.senha_hash):
        return None
    return usuario


def obter_usuario_atual(
    token: Annotated[str, Depends(oauth2_scheme)], db: DbSession
) -> models.Usuario:
    credenciais_invalidas = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Token inválido ou expirado.",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        usuario_id = int(payload.get("sub"))
    except (JWTError, TypeError, ValueError):
        raise credenciais_invalidas from None

    usuario = db.get(models.Usuario, usuario_id)
    if usuario is None:
        raise credenciais_invalidas
    return usuario


UsuarioLogado = Annotated[models.Usuario, Depends(obter_usuario_atual)]


def _exige_tipo(tipo: str):
    def dependencia(usuario: UsuarioLogado) -> models.Usuario:
        if usuario.tipo != tipo:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Acesso permitido apenas para {tipo}.",
            )
        return usuario

    return dependencia


exige_colaborador = _exige_tipo("colaborador")
exige_aluno = _exige_tipo("aluno")

# Atalhos para as rotas: `usuario: Colaborador` já exige o perfil.
Colaborador = Annotated[models.Usuario, Depends(exige_colaborador)]
Aluno = Annotated[models.Usuario, Depends(exige_aluno)]
