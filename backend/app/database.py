from typing import Annotated

from fastapi import Depends
from sqlalchemy import create_engine, event
from sqlalchemy.orm import Session, declarative_base, sessionmaker

from .config import DATABASE_URL

_eh_sqlite = DATABASE_URL.startswith("sqlite")

engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False} if _eh_sqlite else {},
    # No Postgres hospedado a conexão pode cair enquanto o serviço hiberna.
    pool_pre_ping=not _eh_sqlite,
)

if _eh_sqlite:
    # O SQLite só respeita ON DELETE CASCADE com foreign_keys ligado.
    @event.listens_for(engine, "connect")
    def _ativar_foreign_keys(conexao, _):
        cursor = conexao.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()


SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

Base = declarative_base()


def get_db():
    """Dependência do FastAPI: abre uma sessão por requisição e fecha no fim."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


# Atalho para declarar a sessão do banco nas rotas: `db: DbSession`.
DbSession = Annotated[Session, Depends(get_db)]
