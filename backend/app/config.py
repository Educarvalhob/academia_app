"""Configuração central da API, lida de variáveis de ambiente.

Se existir um arquivo .env na pasta backend/, ele é carregado antes.
Veja .env.example para a lista de variáveis.
"""

import os
import warnings
from pathlib import Path

_ENV_FILE = Path(__file__).resolve().parent.parent / ".env"


def _carregar_env(caminho: Path) -> None:
    """Carrega pares CHAVE=valor do .env sem sobrescrever o ambiente."""
    if not caminho.exists():
        return
    for linha in caminho.read_text(encoding="utf-8").splitlines():
        linha = linha.strip()
        if not linha or linha.startswith("#") or "=" not in linha:
            continue
        chave, valor = linha.split("=", 1)
        os.environ.setdefault(chave.strip(), valor.strip().strip('"').strip("'"))


_carregar_env(_ENV_FILE)

_CHAVE_DEV = "chave-de-desenvolvimento-troque-no-env"

# "producao" endurece as regras abaixo; qualquer outro valor é desenvolvimento.
AMBIENTE = os.getenv("AMBIENTE", "desenvolvimento").strip().lower()
EM_PRODUCAO = AMBIENTE == "producao"

SECRET_KEY = os.getenv("SECRET_KEY", _CHAVE_DEV)
if SECRET_KEY == _CHAVE_DEV or len(SECRET_KEY) < 32:
    if EM_PRODUCAO:
        raise RuntimeError("Defina SECRET_KEY no ambiente com pelo menos 32 caracteres aleatórios.")
    warnings.warn("SECRET_KEY fraca ou ausente; usando só para desenvolvimento.", stacklevel=2)

ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES", "60"))


def _normalizar_url_banco(url: str) -> str:
    """Render e Railway entregam "postgres://..."; o SQLAlchemy usa o driver psycopg 3."""
    for prefixo in ("postgres://", "postgresql://"):
        if url.startswith(prefixo):
            return "postgresql+psycopg://" + url[len(prefixo) :]
    return url


DATABASE_URL = _normalizar_url_banco(os.getenv("DATABASE_URL", "sqlite:///./academia.db"))

# Origens do navegador liberadas no CORS, separadas por vírgula.
# Vazio: só localhost e 127.0.0.1 em qualquer porta (o `flutter run -d chrome`
# sobe numa porta aleatória). O app Android não passa por CORS.
CORS_ORIGINS = [o.strip() for o in os.getenv("CORS_ORIGINS", "").split(",") if o.strip()]
CORS_ORIGEM_LOCAL = r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"

if "*" in CORS_ORIGINS:
    if EM_PRODUCAO:
        raise RuntimeError('CORS_ORIGINS="*" não é permitido em produção.')
    warnings.warn('CORS_ORIGINS="*" libera qualquer site; use só para testes.', stacklevel=2)
