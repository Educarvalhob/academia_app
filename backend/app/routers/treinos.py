from fastapi import APIRouter, HTTPException, Response, status
from sqlalchemy.orm import Session, joinedload, selectinload

from .. import models, schemas
from ..auth import Aluno, Colaborador, UsuarioLogado
from ..database import DbSession

router = APIRouter(prefix="/treinos", tags=["Treinos"])


def _query_treinos(db: Session):
    # Carrega aluno, colaborador e exercícios junto, para evitar uma consulta por treino.
    return db.query(models.Treino).options(
        joinedload(models.Treino.aluno),
        joinedload(models.Treino.colaborador),
        selectinload(models.Treino.exercicios),
    )


def _buscar_treino(db: Session, treino_id: int) -> models.Treino:
    treino = _query_treinos(db).filter(models.Treino.id == treino_id).first()
    if treino is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Treino não encontrado.")
    return treino


def _validar_aluno(db: Session, aluno_id: int) -> None:
    aluno = db.get(models.Usuario, aluno_id)
    if aluno is None or aluno.tipo != "aluno":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Aluno não encontrado.")


def _montar_exercicios(exercicios: list[schemas.ExercicioIn]) -> list[models.Exercicio]:
    # A ordem dos exercícios é a ordem em que chegaram na lista.
    return [models.Exercicio(**ex.model_dump(), ordem=i) for i, ex in enumerate(exercicios)]


def _exige_autor(treino: models.Treino, usuario: models.Usuario) -> None:
    if treino.colaborador_id != usuario.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Só o colaborador que criou o treino pode alterá-lo.",
        )


@router.post("/", response_model=schemas.TreinoOut, status_code=status.HTTP_201_CREATED)
def criar_treino(
    dados: schemas.TreinoCreate,
    db: DbSession,
    colaborador: Colaborador,
):
    _validar_aluno(db, dados.aluno_id)
    treino = models.Treino(
        nome=dados.nome,
        descricao=dados.descricao,
        aluno_id=dados.aluno_id,
        colaborador_id=colaborador.id,
        exercicios=_montar_exercicios(dados.exercicios),
    )
    db.add(treino)
    db.commit()
    return _buscar_treino(db, treino.id)


@router.get("/meus", response_model=list[schemas.TreinoOut])
def meus_treinos(db: DbSession, aluno: Aluno):
    """Treinos do aluno logado, mais recentes primeiro."""
    return (
        _query_treinos(db)
        .filter(models.Treino.aluno_id == aluno.id)
        .order_by(models.Treino.criado_em.desc())
        .all()
    )


@router.get("/", response_model=list[schemas.TreinoOut])
def listar_treinos(
    db: DbSession,
    _: Colaborador,
    aluno_id: int | None = None,
):
    """Todos os treinos (colaborador). Use `?aluno_id=` para filtrar."""
    query = _query_treinos(db)
    if aluno_id is not None:
        query = query.filter(models.Treino.aluno_id == aluno_id)
    return query.order_by(models.Treino.criado_em.desc()).all()


@router.get("/{treino_id}", response_model=schemas.TreinoOut)
def obter_treino(
    treino_id: int,
    db: DbSession,
    usuario: UsuarioLogado,
):
    treino = _buscar_treino(db, treino_id)
    if usuario.tipo == "aluno" and treino.aluno_id != usuario.id:
        # Para o aluno, treino de outra pessoa é tratado como inexistente.
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Treino não encontrado.")
    return treino


@router.put("/{treino_id}", response_model=schemas.TreinoOut)
def atualizar_treino(
    treino_id: int,
    dados: schemas.TreinoCreate,
    db: DbSession,
    colaborador: Colaborador,
):
    """Substitui o treino inteiro, inclusive a lista de exercícios."""
    treino = _buscar_treino(db, treino_id)
    _exige_autor(treino, colaborador)
    _validar_aluno(db, dados.aluno_id)

    treino.nome = dados.nome
    treino.descricao = dados.descricao
    treino.aluno_id = dados.aluno_id
    treino.exercicios = _montar_exercicios(dados.exercicios)
    db.commit()
    db.expire_all()
    return _buscar_treino(db, treino_id)


@router.delete("/{treino_id}", status_code=status.HTTP_204_NO_CONTENT)
def excluir_treino(
    treino_id: int,
    db: DbSession,
    colaborador: Colaborador,
):
    treino = _buscar_treino(db, treino_id)
    _exige_autor(treino, colaborador)
    db.delete(treino)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
