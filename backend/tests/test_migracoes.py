"""Atualização de um banco criado antes de descanso e categoria mudarem de tipo."""

import pytest
from sqlalchemy import create_engine, inspect, text

from app.migracoes import atualizar_esquema, descanso_em_segundos


@pytest.mark.parametrize(
    ("antigo", "segundos"),
    [
        ("60s", 60),
        ("90", 90),
        ("1min", 60),
        ("1min30s", 90),
        ("2 min", 120),
        ("", None),
        (None, None),
        ("até a falha", None),
    ],
)
def test_descanso_em_texto_vira_segundos(antigo, segundos):
    assert descanso_em_segundos(antigo) == segundos


def test_banco_antigo_e_atualizado_e_rodar_de_novo_nao_muda_nada(tmp_path):
    engine = create_engine(f"sqlite:///{(tmp_path / 'antigo.db').as_posix()}")
    with engine.begin() as con:
        con.execute(text("CREATE TABLE exercicios (id INTEGER PRIMARY KEY, descanso VARCHAR)"))
        con.execute(text("CREATE TABLE aulas (id INTEGER PRIMARY KEY, categoria VARCHAR)"))
        con.execute(text("INSERT INTO exercicios VALUES (1, '60s'), (2, NULL), (3, 'livre')"))
        con.execute(text("INSERT INTO aulas VALUES (1, 'yoga'), (2, 'natacao'), (3, 'zumba')"))

    for _ in range(2):
        atualizar_esquema(engine)
        colunas = {c["name"] for c in inspect(engine).get_columns("exercicios")}
        assert "descanso" not in colunas and "descanso_seg" in colunas
        with engine.connect() as con:
            descansos = con.execute(text("SELECT descanso_seg FROM exercicios ORDER BY id"))
            categorias = con.execute(text("SELECT categoria FROM aulas ORDER BY id"))
            assert [d for (d,) in descansos] == [60, None, None]
            assert [c for (c,) in categorias] == ["Yoga", "Natação", "Funcional"]
