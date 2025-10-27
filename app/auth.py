from datetime import datetime, timedelta
from jose import JWTError, jwt
from passlib.hash import bcrypt
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.orm import Session
from . import models, database

# Configurações do token
SECRET_KEY = "sua_chave_super_secreta"  # ⚠️ troque por algo seguro
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 60

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="token")


def verificar_senha(senha_plana, senha_hash):
    return bcrypt.verify(senha_plana, senha_hash)


def criar_token(dados: dict):
    to_encode = dados.copy()
    expire = datetime.utcnow() + timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    to_encode.update({"exp": expire})
    return jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)


def obter_usuario_por_email(db: Session, email: str):
    return db.query(models.Usuario).filter(models.Usuario.email == email).first()


def autenticar_usuario(db: Session, email: str, senha: str):
    usuario = obter_usuario_por_email(db, email)
    if not usuario:
        return False
    if not verificar_senha(senha, usuario.senha):
        return False
    return usuario


def obter_usuario_atual(token: str = Depends(oauth2_scheme), db: Session = Depends(database.SessionLocal)):
    credenciais_invalidas = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Token inválido ou expirado.",
        headers={"WWW-Authenticate": "Bearer"},
    )

    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        email: str = payload.get("sub")
        if email is None:
            raise credenciais_invalidas
    except JWTError:
        raise credenciais_invalidas

    usuario = obter_usuario_por_email(db, email=email)
    if usuario is None:
        raise credenciais_invalidas
    return usuario
