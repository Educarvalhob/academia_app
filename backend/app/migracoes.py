"""Leva um banco criado por uma versão anterior ao modelo atual.

O projeto não usa Alembic: o create_all cria as tabelas que faltam, mas não
altera as que já existem. A função atualizar_esquema faz os ajustes que o
modelo pediu desde então e não muda nada num banco que já está atualizado.
"""

import logging
import re
import unicodedata

from sqlalchemy import inspect, text
from sqlalchemy.engine import Engine

from .models import CategoriaAula

log = logging.getLogger("uvicorn.error")


def descanso_em_segundos(texto: str | None) -> int | None:
    """Converte o descanso antigo, em texto, para segundos.

    "60s" -> 60, "90" -> 90, "1min" -> 60, "1min30s" -> 90.
    Vazio ou ilegível -> None.
    """
    t = (texto or "").strip().lower().replace(" ", "")
    m = re.fullmatch(r"(?:(\d+)(?:min|m))?(?:(\d+)(?:s|seg)?)?", t)
    if not t or m is None or not (m.group(1) or m.group(2)):
        return None
    return int(m.group(1) or 0) * 60 + int(m.group(2) or 0)


def _simplificar(texto: str) -> str:
    sem_acento = unicodedata.normalize("NFD", texto)
    return "".join(c for c in sem_acento if unicodedata.category(c) != "Mn").strip().lower()


def categoria_da_lista(texto: str | None) -> CategoriaAula | None:
    """Acha a categoria da enumeração ignorando maiúsculas e acentos ("natacao" -> Natação)."""
    alvo = _simplificar(texto or "")
    return next((c for c in CategoriaAula if _simplificar(c.value) == alvo), None)


def atualizar_esquema(engine: Engine) -> None:
    tabelas = inspect(engine).get_table_names()
    with engine.begin() as con:
        if "exercicios" in tabelas:
            colunas = {c["name"] for c in inspect(con).get_columns("exercicios")}
            if "descanso" in colunas and "descanso_seg" not in colunas:
                # Descanso deixou de ser texto ("60s") e passou a ser um inteiro de segundos.
                con.execute(text("ALTER TABLE exercicios ADD COLUMN descanso_seg INTEGER"))
                for id_, antigo in con.execute(text("SELECT id, descanso FROM exercicios")).all():
                    segundos = descanso_em_segundos(antigo)
                    if antigo and segundos is None:
                        log.warning(
                            "Exercício %s: descanso %r não é número; ficou vazio.", id_, antigo
                        )
                    con.execute(
                        text("UPDATE exercicios SET descanso_seg = :s WHERE id = :i"),
                        {"s": segundos, "i": id_},
                    )
                con.execute(text("ALTER TABLE exercicios DROP COLUMN descanso"))

        if "aulas" in tabelas:
            # Categoria passou a ser uma enumeração: "yoga" vira "Yoga".
            for id_, antiga in con.execute(text("SELECT id, categoria FROM aulas")).all():
                nova = categoria_da_lista(antiga)
                if nova is None:
                    nova = CategoriaAula.FUNCIONAL
                    log.warning(
                        "Aula %s: categoria %r fora da lista; virou Funcional.", id_, antiga
                    )
                if antiga != nova.value:
                    con.execute(
                        text("UPDATE aulas SET categoria = :c WHERE id = :i"),
                        {"c": nova.value, "i": id_},
                    )
