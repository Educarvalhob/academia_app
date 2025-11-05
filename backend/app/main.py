from fastapi import FastAPI
from fastapi.security import OAuth2PasswordBearer
from fastapi.middleware.cors import CORSMiddleware
from .database import Base, engine
from .routers import usuarios, atividades, treinos, auth

# Criar tabelas no banco
Base.metadata.create_all(bind=engine)

app = FastAPI(title="Academia API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Registrar rotas
app.include_router(usuarios.router)
app.include_router(atividades.router)
app.include_router(treinos.router)
app.include_router(auth.router)
