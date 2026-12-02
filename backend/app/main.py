from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .config import CORS_ORIGEM_LOCAL, CORS_ORIGINS
from .database import Base, engine
from .migracoes import atualizar_esquema
from .routers import aulas, auth, treinos, usuarios

# Sem Alembic (cortado no plano): o banco é criado pelo create_all, e as mudanças
# de modelo em tabelas que já existem são aplicadas por atualizar_esquema.
Base.metadata.create_all(bind=engine)
atualizar_esquema(engine)

app = FastAPI(title="Academia API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_origin_regex=None if CORS_ORIGINS else CORS_ORIGEM_LOCAL,
    # O token vai no header Authorization, não em cookie.
    allow_credentials=False,
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["Authorization", "Content-Type"],
)

app.include_router(auth.router)
app.include_router(usuarios.router)
app.include_router(treinos.router)
app.include_router(aulas.router)


@app.get("/", tags=["Status"])
def status():
    return {"status": "ok", "docs": "/docs"}
