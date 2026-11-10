from datetime import date, datetime, time, timedelta
from typing import Annotated

from fastapi import APIRouter, HTTPException, Query, Response, status
from sqlalchemy.orm import Session, joinedload

from .. import models, schemas
from ..auth import Colaborador, UsuarioLogado
from ..database import DbSession

router = APIRouter(prefix="/aulas", tags=["Aulas"])


def _buscar_aula(db: Session, aula_id: int) -> models.Aula:
    aula = (
        db.query(models.Aula)
        .options(joinedload(models.Aula.instrutor))
        .filter(models.Aula.id == aula_id)
        .first()
    )
    if aula is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Aula não encontrada.")
    return aula


def _exige_instrutor(aula: models.Aula, usuario: models.Usuario) -> None:
    if aula.instrutor_id != usuario.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Só o instrutor da aula pode alterá-la.",
        )


@router.get("/", response_model=list[schemas.AulaOut])
def listar_aulas(
    db: DbSession,
    _: UsuarioLogado,
    de: Annotated[date | None, Query(description="Data inicial (AAAA-MM-DD), inclusiva")] = None,
    ate: Annotated[date | None, Query(description="Data final (AAAA-MM-DD), inclusiva")] = None,
):
    """Calendário de aulas em ordem cronológica. Aberto a qualquer usuário logado."""
    if de and ate and de > ate:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="A data inicial deve ser anterior ou igual à final.",
        )
    query = db.query(models.Aula).options(joinedload(models.Aula.instrutor))
    if de:
        query = query.filter(models.Aula.data_hora >= datetime.combine(de, time.min))
    if ate:
        query = query.filter(
            models.Aula.data_hora < datetime.combine(ate + timedelta(days=1), time.min)
        )
    return query.order_by(models.Aula.data_hora).all()


@router.get("/{aula_id}", response_model=schemas.AulaOut)
def obter_aula(
    aula_id: int,
    db: DbSession,
    _: UsuarioLogado,
):
    return _buscar_aula(db, aula_id)


@router.post("/", response_model=schemas.AulaOut, status_code=status.HTTP_201_CREATED)
def criar_aula(
    dados: schemas.AulaCreate,
    db: DbSession,
    colaborador: Colaborador,
):
    """O instrutor da aula é sempre o colaborador logado."""
    aula = models.Aula(**dados.model_dump(), instrutor_id=colaborador.id)
    db.add(aula)
    db.commit()
    return _buscar_aula(db, aula.id)


@router.put("/{aula_id}", response_model=schemas.AulaOut)
def atualizar_aula(
    aula_id: int,
    dados: schemas.AulaCreate,
    db: DbSession,
    colaborador: Colaborador,
):
    aula = _buscar_aula(db, aula_id)
    _exige_instrutor(aula, colaborador)
    for campo, valor in dados.model_dump().items():
        setattr(aula, campo, valor)
    db.commit()
    return _buscar_aula(db, aula_id)


@router.delete("/{aula_id}", status_code=status.HTTP_204_NO_CONTENT)
def excluir_aula(
    aula_id: int,
    db: DbSession,
    colaborador: Colaborador,
):
    aula = _buscar_aula(db, aula_id)
    _exige_instrutor(aula, colaborador)
    db.delete(aula)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
