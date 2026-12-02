from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, EmailStr, Field

from .models import CategoriaAula

TipoUsuario = Literal["aluno", "colaborador"]


class Entrada(BaseModel):
    """Base dos schemas de entrada: tira espaços das pontas dos textos."""

    model_config = ConfigDict(str_strip_whitespace=True)


class Saida(BaseModel):
    """Base dos schemas de resposta: lê direto dos objetos do SQLAlchemy."""

    model_config = ConfigDict(from_attributes=True)


# ---------- USUÁRIOS ----------
class RegistroIn(Entrada):
    """Cadastro público: sempre cria um aluno."""

    nome: str = Field(min_length=1, max_length=120)
    email: EmailStr
    senha: str = Field(min_length=6, max_length=72)


class UsuarioCreate(RegistroIn):
    """Criação feita por um colaborador: pode escolher o tipo."""

    tipo: TipoUsuario = "aluno"


class UsuarioOut(Saida):
    id: int
    nome: str
    email: EmailStr
    tipo: TipoUsuario
    criado_em: datetime


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    id: int
    nome: str
    tipo: TipoUsuario


# ---------- TREINOS ----------
class ExercicioIn(Entrada):
    nome: str = Field(min_length=1, max_length=120)
    series: int = Field(ge=1, le=20)
    repeticoes: str = Field(min_length=1, max_length=20, examples=["8-12"])
    descanso_seg: int | None = Field(default=None, ge=0, le=600, examples=[60])


class ExercicioOut(Saida):
    id: int
    nome: str
    series: int
    repeticoes: str
    descanso_seg: int | None
    ordem: int


class TreinoCreate(Entrada):
    nome: str = Field(min_length=1, max_length=120)
    descricao: str | None = None
    aluno_id: int
    exercicios: list[ExercicioIn] = Field(default_factory=list)


class TreinoUpdate(Entrada):
    """Edição de treino: o aluno é definido na criação e não muda."""

    # Recusa campos a mais, então enviar aluno_id na edição dá 422.
    model_config = ConfigDict(str_strip_whitespace=True, extra="forbid")

    nome: str = Field(min_length=1, max_length=120)
    descricao: str | None = None
    exercicios: list[ExercicioIn] = Field(default_factory=list)


class TreinoOut(Saida):
    id: int
    nome: str
    descricao: str | None
    aluno_id: int
    aluno_nome: str
    colaborador_id: int
    colaborador_nome: str
    criado_em: datetime
    exercicios: list[ExercicioOut]


# ---------- AULAS ----------
class AulaCreate(Entrada):
    nome: str = Field(min_length=1, max_length=120)
    descricao: str | None = None
    categoria: CategoriaAula = Field(examples=["Yoga"])
    data_hora: datetime = Field(examples=["2026-11-17T18:30:00"])
    duracao_min: int = Field(ge=1, le=600)
    local: str = Field(min_length=1, max_length=120)
    vagas: int = Field(ge=1, le=1000)


class AulaOut(Saida):
    id: int
    nome: str
    descricao: str | None
    categoria: CategoriaAula
    data_hora: datetime
    duracao_min: int
    local: str
    vagas: int
    instrutor_id: int
    instrutor_nome: str
    inscritos: int
    vagas_restantes: int
    # Se o usuário logado está inscrito (sempre false para colaborador).
    inscrito: bool = False
