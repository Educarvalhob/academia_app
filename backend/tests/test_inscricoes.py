"""Inscrição de alunos em aulas: vagas restantes, lotação e regras de perfil."""

from datetime import datetime, timedelta

from .conftest import criar_usuario, entrar
from .test_api import _aula


def _criar_aula(client, headers, **mudancas) -> int:
    r = client.post("/aulas/", json=_aula(**mudancas), headers=headers)
    assert r.status_code == 201, r.text
    return r.json()["id"]


def test_inscricao_diminui_as_vagas_e_cancelar_devolve(client, pessoas):
    _, h = pessoas
    aula_id = _criar_aula(client, h["carla"], vagas=3)
    url = f"/aulas/{aula_id}/inscricao"

    r = client.post(url, headers=h["ana"])
    assert r.status_code == 200, r.text
    aula = r.json()
    assert (aula["vagas"], aula["inscritos"], aula["vagas_restantes"]) == (3, 1, 2)
    assert aula["inscrito"] is True

    # Cada um vê o próprio estado na lista; o total é o mesmo para todos.
    da_ana = client.get("/aulas/", headers=h["ana"]).json()[0]
    do_bruno = client.get("/aulas/", headers=h["bruno"]).json()[0]
    da_carla = client.get(f"/aulas/{aula_id}", headers=h["carla"]).json()
    assert (da_ana["inscrito"], do_bruno["inscrito"], da_carla["inscrito"]) == (True, False, False)
    assert (
        da_ana["vagas_restantes"] == do_bruno["vagas_restantes"] == da_carla["vagas_restantes"] == 2
    )

    r = client.delete(url, headers=h["ana"])
    assert r.status_code == 200
    assert (r.json()["vagas_restantes"], r.json()["inscrito"]) == (3, False)
    assert client.delete(url, headers=h["ana"]).status_code == 404


def test_nao_inscreve_duas_vezes_nem_em_aula_lotada(client, pessoas):
    _, h = pessoas
    url = f"/aulas/{_criar_aula(client, h['carla'], vagas=1)}/inscricao"

    assert client.post(url, headers=h["ana"]).status_code == 200
    repetida = client.post(url, headers=h["ana"])
    assert repetida.status_code == 409
    assert "já está inscrito" in repetida.json()["detail"]

    lotada = client.post(url, headers=h["bruno"])
    assert lotada.status_code == 409
    assert lotada.json()["detail"] == "Essa aula está lotada."

    # Quando a Ana sai, a vaga volta e o Bruno consegue entrar.
    client.delete(url, headers=h["ana"])
    assert client.post(url, headers=h["bruno"]).json()["vagas_restantes"] == 0


def test_so_aluno_se_inscreve_e_aula_precisa_existir(client, pessoas):
    _, h = pessoas
    url = f"/aulas/{_criar_aula(client, h['carla'])}/inscricao"

    assert client.post(url).status_code == 401
    assert client.post(url, headers=h["carla"]).status_code == 403
    assert client.delete(url, headers=h["rui"]).status_code == 403
    assert client.post("/aulas/9999/inscricao", headers=h["ana"]).status_code == 404


def test_aula_que_ja_comecou_nao_aceita_inscricao(client, pessoas):
    _, h = pessoas
    passou = (datetime.now() - timedelta(hours=1)).replace(microsecond=0)
    url = f"/aulas/{_criar_aula(client, h['carla'], data_hora=passou.isoformat())}/inscricao"

    r = client.post(url, headers=h["ana"])
    assert r.status_code == 409
    assert "já começou" in r.json()["detail"]


def test_instrutor_nao_reduz_vagas_abaixo_dos_inscritos(client, pessoas):
    _, h = pessoas
    aula_id = _criar_aula(client, h["carla"], vagas=5)
    for nome in ("ana", "bruno"):
        client.post(f"/aulas/{aula_id}/inscricao", headers=h[nome])

    r = client.put(f"/aulas/{aula_id}", json=_aula(vagas=1), headers=h["carla"])
    assert r.status_code == 422
    r = client.put(f"/aulas/{aula_id}", json=_aula(vagas=2), headers=h["carla"])
    assert (r.json()["vagas"], r.json()["vagas_restantes"]) == (2, 0)


def test_excluir_aula_apaga_as_inscricoes(client, pessoas):
    _, h = pessoas
    aula_id = _criar_aula(client, h["carla"])
    client.post(f"/aulas/{aula_id}/inscricao", headers=h["ana"])

    assert client.delete(f"/aulas/{aula_id}", headers=h["carla"]).status_code == 204
    # Uma aula nova pode reaproveitar o id no SQLite; ela começa sem inscritos.
    nova = client.get(f"/aulas/{_criar_aula(client, h['carla'])}", headers=h["ana"]).json()
    assert (nova["inscritos"], nova["inscrito"]) == (0, False)


def test_lotacao_com_varios_alunos(client, pessoas):
    _, h = pessoas
    url = f"/aulas/{_criar_aula(client, h['carla'], vagas=2)}/inscricao"
    for i in range(3):
        criar_usuario(f"Aluno {i}", f"aluno{i}@teste.com", "aluno")
    respostas = [client.post(url, headers=entrar(client, f"aluno{i}@teste.com")) for i in range(3)]

    assert [r.status_code for r in respostas] == [200, 200, 409]
    assert respostas[1].json()["vagas_restantes"] == 0
