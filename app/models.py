from sqlalchemy import Column, Integer, String, ForeignKey
from sqlalchemy.orm import relationship
from .database import Base


class Usuario(Base):
    __tablename__ = "usuarios"

    id = Column(Integer, primary_key=True, index=True)
    nome = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    senha = Column(String, nullable=False)
    tipo = Column(String, nullable=False)  # aluno, colaborador, admin

    treinos = relationship("Treino", back_populates="aluno")


class Atividade(Base):
    __tablename__ = "atividades"

    id = Column(Integer, primary_key=True, index=True)
    nome = Column(String, nullable=False)
    descricao = Column(String, nullable=True)

    treinos = relationship("Treino", back_populates="atividade")


class Treino(Base):
    __tablename__ = "treinos"

    id = Column(Integer, primary_key=True, index=True)
    aluno_id = Column(Integer, ForeignKey("usuarios.id"))
    atividade_id = Column(Integer, ForeignKey("atividades.id"))
    repeticoes = Column(Integer, nullable=False)
    series = Column(Integer, nullable=False)

    aluno = relationship("Usuario", back_populates="treinos")
    atividade = relationship("Atividade", back_populates="treinos")
