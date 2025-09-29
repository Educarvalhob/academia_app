from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from .. import schemas, crud, database

router = APIRouter(prefix="/atividades", tags=["Atividades"])

def get_db():
    db = database.SessionLocal()
    try:
        yield db
    finally:
        db.close()

@router.post("/", response_model=schemas.AtividadeOut)
def criar_atividade(atividade: schemas.AtividadeCreate, db: Session = Depends(get_db)):
    return crud.criar_atividade(db, atividade)

@router.get("/", response_model=list[schemas.AtividadeOut])
def listar_atividades(db: Session = Depends(get_db)):
    return crud.listar_atividades(db)
