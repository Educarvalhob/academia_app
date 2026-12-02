from datetime import date, datetime, time, timedelta, timezone
from typing import Annotated

from fastapi import APIRouter, HTTPException, Query, Response, status
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, joinedload, selectinload

from .. import models, schemas
from ..auth import Aluno, Colaborador, UsuarioLogado
from ..database import DbSession

router = APIRouter(prefix="/aulas", tags=["Aulas"])

# Os horários das aulas são guardados no horário da academia, sem fuso. O servidor
# (Render) roda em UTC, então "agora" é calculado no horário de Brasília, que não
# tem horário de verão desde 2019.
FUSO_ACADEMIA = timezone(timedelta(hours=-3))


def agora_na_academia() -> datetime:
    return datetime.now(FUSO_ACADEMIA).replace(tzinfo=None)


def _carregar_dados():
    return (joinedload(models.Aula.instrutor), selectinload(models.Aula.inscricoes))


def _buscar_aula(db: Session, aula_id: int) -> models.Aula:
    aula = (
        db.query(models.Aula)
        .options(*_carregar_dados())
        .filter(models.Aula.id == aula_id)
        .execution_options(populate_existing=True)
        .first()
    )
    if aula is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Aula não encontrada.")
    return aula


def _saida(aula: models.Aula, usuario: models.Usuario) -> schemas.AulaOut:
    """Monta a resposta com o campo `inscrito`, que depende de quem pergunta."""
    inscrito = any(i.aluno_id == usuario.id for i in aula.inscricoes)
    return schemas.AulaOut.model_validate(aula).model_copy(update={"inscrito": inscrito})


def _exige_aula_futura(aula: models.Aula, acao: str) -> None:
    if aula.data_hora <= agora_na_academia():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Essa aula já começou; não dá mais para {acao}.",
        )


def _exige_instrutor(aula: models.Aula, usuario: models.Usuario) -> None:
    if aula.instrutor_id != usuario.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Só o instrutor da aula pode alterá-la.",
        )


@router.get("/", response_model=list[schemas.AulaOut])
def listar_aulas(
    db: DbSession,
    usuario: UsuarioLogado,
    de: Annotated[date | None, Query(description="Data inicial (AAAA-MM-DD), inclusiva")] = None,
    ate: Annotated[date | None, Query(description="Data final (AAAA-MM-DD), inclusiva")] = None,
):
    """Calendário de aulas em ordem cronológica. Aberto a qualquer usuário logado."""
    if de and ate and de > ate:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="A data inicial deve ser anterior ou igual à final.",
        )
    query = db.query(models.Aula).options(*_carregar_dados())
    if de:
        query = query.filter(models.Aula.data_hora >= datetime.combine(de, time.min))
    if ate:
        query = query.filter(
            models.Aula.data_hora < datetime.combine(ate + timedelta(days=1), time.min)
        )
    return [_saida(a, usuario) for a in query.order_by(models.Aula.data_hora).all()]


@router.get("/{aula_id}", response_model=schemas.AulaOut)
def obter_aula(
    aula_id: int,
    db: DbSession,
    usuario: UsuarioLogado,
):
    return _saida(_buscar_aula(db, aula_id), usuario)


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
    return _saida(_buscar_aula(db, aula.id), colaborador)


@router.put("/{aula_id}", response_model=schemas.AulaOut)
def atualizar_aula(
    aula_id: int,
    dados: schemas.AulaCreate,
    db: DbSession,
    colaborador: Colaborador,
):
    aula = _buscar_aula(db, aula_id)
    _exige_instrutor(aula, colaborador)
    if dados.vagas < aula.inscritos:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=(
                f"A aula já tem {aula.inscritos} inscritos; as vagas não podem ser menos que isso."
            ),
        )
    for campo, valor in dados.model_dump().items():
        setattr(aula, campo, valor)
    db.commit()
    return _saida(_buscar_aula(db, aula_id), colaborador)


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


@router.post("/{aula_id}/inscricao", response_model=schemas.AulaOut)
def inscrever(
    aula_id: int,
    db: DbSession,
    aluno: Aluno,
):
    """Inscreve o aluno logado. A resposta traz as vagas restantes já atualizadas."""
    # No PostgreSQL, trava a linha da aula até o commit: dois alunos disputando a
    # última vaga são atendidos um de cada vez.
    aula = db.query(models.Aula).filter(models.Aula.id == aula_id).with_for_update().first()
    if aula is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Aula não encontrada.")
    _exige_aula_futura(aula, "se inscrever")
    if any(i.aluno_id == aluno.id for i in aula.inscricoes):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT, detail="Você já está inscrito nessa aula."
        )
    if aula.inscritos >= aula.vagas:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Essa aula está lotada.")

    db.add(models.Inscricao(aula_id=aula.id, aluno_id=aluno.id))
    try:
        db.commit()
    except IntegrityError:
        # Dois cliques quase juntos: o segundo bate na restrição de unicidade.
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT, detail="Você já está inscrito nessa aula."
        ) from None
    return _saida(_buscar_aula(db, aula_id), aluno)


@router.delete("/{aula_id}/inscricao", response_model=schemas.AulaOut)
def cancelar_inscricao(
    aula_id: int,
    db: DbSession,
    aluno: Aluno,
):
    """Cancela a inscrição do aluno logado e devolve a vaga."""
    aula = _buscar_aula(db, aula_id)
    inscricao = next((i for i in aula.inscricoes if i.aluno_id == aluno.id), None)
    if inscricao is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Você não está inscrito nessa aula."
        )
    _exige_aula_futura(aula, "cancelar a inscrição")
    db.delete(inscricao)
    db.commit()
    return _saida(_buscar_aula(db, aula_id), aluno)
