from fastapi import FastAPI
from .database import Base, engine
from .routers import usuarios, atividades, treinos

# Criar tabelas no banco
Base.metadata.create_all(bind=engine)

app = FastAPI(title="Academia API")

# Registrar rotas
app.include_router(usuarios.router)
app.include_router(atividades.router)
app.include_router(treinos.router)
