from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from .. import schemas, crud, database, auth

router = APIRouter(prefix="/treinos", tags=["Treinos"])

def get_db():
    db = database.SessionLocal()
    try:
        yield db
    finally:
        db.close()

@router.post("/", response_model=schemas.TreinoOut)
def criar_treino(
    treino: schemas.TreinoCreate,
    db: Session = Depends(get_db),
    usuario_atual = Depends(auth.obter_usuario_atual)
):
    return crud.criar_treino(db, treino)

@router.get("/", response_model=list[schemas.TreinoOut])
def listar_treinos(
    db: Session = Depends(get_db),
    usuario_atual = Depends(auth.obter_usuario_atual)
):
    return crud.listar_treinos(db)
