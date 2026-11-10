from datetime import datetime

from sqlalchemy import Column, DateTime, ForeignKey, Integer, String, Text
from sqlalchemy.orm import relationship

from .database import Base

TIPOS_USUARIO = ("aluno", "colaborador")


class Usuario(Base):
    __tablename__ = "usuarios"

    id = Column(Integer, primary_key=True, index=True)
    nome = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    senha_hash = Column(String, nullable=False)
    tipo = Column(String, nullable=False)  # "aluno" ou "colaborador"
    criado_em = Column(DateTime, nullable=False, default=datetime.now)

    treinos_como_aluno = relationship(
        "Treino", back_populates="aluno", foreign_keys="Treino.aluno_id"
    )
    treinos_como_colaborador = relationship(
        "Treino", back_populates="colaborador", foreign_keys="Treino.colaborador_id"
    )
    aulas = relationship("Aula", back_populates="instrutor")


class Treino(Base):
    __tablename__ = "treinos"

    id = Column(Integer, primary_key=True, index=True)
    nome = Column(String, nullable=False)
    descricao = Column(Text, nullable=True)
    aluno_id = Column(Integer, ForeignKey("usuarios.id"), nullable=False, index=True)
    colaborador_id = Column(Integer, ForeignKey("usuarios.id"), nullable=False, index=True)
    criado_em = Column(DateTime, nullable=False, default=datetime.now)

    aluno = relationship("Usuario", foreign_keys=[aluno_id], back_populates="treinos_como_aluno")
    colaborador = relationship(
        "Usuario", foreign_keys=[colaborador_id], back_populates="treinos_como_colaborador"
    )
    exercicios = relationship(
        "Exercicio",
        back_populates="treino",
        cascade="all, delete-orphan",
        order_by="Exercicio.ordem",
    )

    # Nomes prontos para a resposta da API (o front não precisa de outra chamada).
    @property
    def aluno_nome(self) -> str:
        return self.aluno.nome

    @property
    def colaborador_nome(self) -> str:
        return self.colaborador.nome


class Exercicio(Base):
    __tablename__ = "exercicios"

    id = Column(Integer, primary_key=True, index=True)
    treino_id = Column(
        Integer, ForeignKey("treinos.id", ondelete="CASCADE"), nullable=False, index=True
    )
    nome = Column(String, nullable=False)
    series = Column(Integer, nullable=False)
    repeticoes = Column(String, nullable=False)  # texto, ex.: "8-12"
    descanso = Column(String, nullable=True)  # texto, ex.: "60s"
    ordem = Column(Integer, nullable=False, default=0)

    treino = relationship("Treino", back_populates="exercicios")


class Aula(Base):
    __tablename__ = "aulas"

    id = Column(Integer, primary_key=True, index=True)
    nome = Column(String, nullable=False)
    descricao = Column(Text, nullable=True)
    categoria = Column(String, nullable=False)
    data_hora = Column(DateTime, nullable=False, index=True)
    duracao_min = Column(Integer, nullable=False)
    local = Column(String, nullable=False)
    vagas = Column(Integer, nullable=False)
    instrutor_id = Column(Integer, ForeignKey("usuarios.id"), nullable=False, index=True)

    instrutor = relationship("Usuario", back_populates="aulas")

    @property
    def instrutor_nome(self) -> str:
        return self.instrutor.nome
