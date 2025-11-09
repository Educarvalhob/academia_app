from pydantic import BaseModel, EmailStr


# ---------- USUÁRIOS ----------
class UsuarioBase(BaseModel):
    nome: str
    email: EmailStr
    tipo: str

class UsuarioCreate(UsuarioBase):
    senha: str

class UsuarioOut(UsuarioBase):
    id: int
    class Config:
        orm_mode = True


# ---------- ATIVIDADES ----------
class AtividadeBase(BaseModel):
    nome: str
    descricao: str | None = None

class AtividadeCreate(AtividadeBase):
    pass

class AtividadeOut(AtividadeBase):
    id: int
    class Config:
        orm_mode = True


# ---------- TREINOS ----------
class TreinoBase(BaseModel):
    repeticoes: int
    series: int

class TreinoCreate(TreinoBase):
    aluno_id: int
    atividade_id: int

class TreinoOut(TreinoBase):
    id: int
    aluno_id: int
    atividade_id: int
    class Config:
        orm_mode = True


# ---------- LOGIN ----------
class Login(BaseModel):
    email: str
    senha: str