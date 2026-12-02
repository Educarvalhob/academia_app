"""Testes da API: login, perfis e as regras de treinos e aulas."""

from datetime import datetime, timedelta

from jose import jwt

from app.config import ALGORITHM, SECRET_KEY

from .conftest import criar_usuario, entrar


def _treino(aluno_id: int, nome: str = "Treino A") -> dict:
    return {
        "nome": nome,
        "descricao": "Peito e tríceps",
        "aluno_id": aluno_id,
        "exercicios": [
            {"nome": "Supino reto", "series": 4, "repeticoes": "8-10", "descanso_seg": 90},
            {"nome": "Tríceps corda", "series": 3, "repeticoes": "12"},
        ],
    }


def _aula(**mudancas) -> dict:
    amanha = (datetime.now() + timedelta(days=1)).replace(hour=7, minute=0, second=0, microsecond=0)
    aula = {
        "nome": "Yoga Flow",
        "categoria": "Yoga",
        "data_hora": amanha.isoformat(),
        "duracao_min": 45,
        "local": "Sala 1",
        "vagas": 15,
    }
    aula.update(mudancas)
    return aula


# --- Login e cadastro --------------------------------------------------------


def test_login_devolve_token_com_perfil(client):
    uid = criar_usuario("Carla", "carla@teste.com", "colaborador")

    r = client.post("/auth/login", data={"username": "CARLA@teste.com", "password": "senha123"})

    assert r.status_code == 200
    corpo = r.json()
    assert corpo["tipo"] == "colaborador" and corpo["id"] == uid
    conteudo = jwt.decode(corpo["access_token"], SECRET_KEY, algorithms=[ALGORITHM])
    assert conteudo["sub"] == str(uid)
    validade = datetime.fromtimestamp(conteudo["exp"]) - datetime.now()
    assert timedelta(minutes=55) < validade <= timedelta(minutes=60)


def test_login_com_senha_errada_ou_email_inexistente_da_401(client):
    criar_usuario("Carla", "carla@teste.com", "colaborador")

    for email, senha in [("carla@teste.com", "errada123"), ("ninguem@teste.com", "senha123")]:
        r = client.post("/auth/login", data={"username": email, "password": senha})
        assert r.status_code == 401


def test_cadastro_publico_sempre_cria_aluno_e_valida_dados(client):
    novo = {"nome": "Diego", "email": "diego@teste.com", "senha": "senha123", "tipo": "colaborador"}

    r = client.post("/auth/registro", json=novo)
    assert r.status_code == 201
    assert r.json()["tipo"] == "aluno"
    assert "senha_hash" not in r.json()

    assert client.post("/auth/registro", json=novo).status_code == 409
    curta = {**novo, "email": "outro@teste.com", "senha": "123"}
    assert client.post("/auth/registro", json=curta).status_code == 422
    assert entrar(client, "diego@teste.com")


def test_rotas_protegidas_exigem_token_valido(client):
    criar_usuario("Ana", "ana@teste.com", "aluno")

    assert client.get("/treinos/meus").status_code == 401
    assert client.get("/auth/me", headers={"Authorization": "Bearer lixo"}).status_code == 401

    vencido = jwt.encode(
        {"sub": "1", "exp": datetime.now() - timedelta(minutes=1)},
        SECRET_KEY,
        algorithm=ALGORITHM,
    )
    r = client.get("/auth/me", headers={"Authorization": f"Bearer {vencido}"})
    assert r.status_code == 401


# --- Autorização por perfil -------------------------------------------------


def test_aluno_nao_acessa_rotas_de_colaborador(client, pessoas):
    ids, h = pessoas

    assert client.post("/treinos/", json=_treino(ids["ana"]), headers=h["ana"]).status_code == 403
    assert client.get("/treinos/", headers=h["ana"]).status_code == 403
    assert client.get("/usuarios/", headers=h["ana"]).status_code == 403
    assert client.post("/aulas/", json=_aula(), headers=h["ana"]).status_code == 403
    # E o colaborador não tem "meus treinos" de aluno.
    assert client.get("/treinos/meus", headers=h["carla"]).status_code == 403


def test_colaborador_cria_treino_e_so_o_aluno_dono_ve(client, pessoas):
    ids, h = pessoas

    r = client.post("/treinos/", json=_treino(ids["ana"]), headers=h["carla"])
    assert r.status_code == 201
    treino = r.json()
    assert treino["aluno_nome"] == "Ana" and treino["colaborador_nome"] == "Carla"
    assert [e["nome"] for e in treino["exercicios"]] == ["Supino reto", "Tríceps corda"]

    meus_ana = client.get("/treinos/meus", headers=h["ana"]).json()
    assert [t["id"] for t in meus_ana] == [treino["id"]]
    assert client.get("/treinos/meus", headers=h["bruno"]).json() == []
    assert client.get(f"/treinos/{treino['id']}", headers=h["bruno"]).status_code == 404
    assert client.get(f"/treinos/{treino['id']}", headers=h["ana"]).status_code == 200


def test_treino_so_pode_ser_para_aluno_existente(client, pessoas):
    ids, h = pessoas

    for destino in (9999, ids["rui"]):
        r = client.post("/treinos/", json=_treino(destino), headers=h["carla"])
        assert r.status_code == 404
        assert r.json()["detail"] == "Aluno não encontrado."


def test_so_o_autor_edita_ou_exclui_o_treino(client, pessoas):
    ids, h = pessoas
    tid = client.post("/treinos/", json=_treino(ids["ana"]), headers=h["carla"]).json()["id"]

    editado = _treino(ids["ana"], nome="Treino B")
    del editado["aluno_id"]
    assert client.put(f"/treinos/{tid}", json=editado, headers=h["rui"]).status_code == 403
    assert client.delete(f"/treinos/{tid}", headers=h["rui"]).status_code == 403

    r = client.put(f"/treinos/{tid}", json=editado, headers=h["carla"])
    assert r.status_code == 200
    assert r.json()["nome"] == "Treino B" and r.json()["aluno_nome"] == "Ana"

    assert client.delete(f"/treinos/{tid}", headers=h["carla"]).status_code == 204
    assert client.get(f"/treinos/{tid}", headers=h["carla"]).status_code == 404


def test_edicao_nao_troca_o_aluno_do_treino(client, pessoas):
    ids, h = pessoas
    tid = client.post("/treinos/", json=_treino(ids["ana"]), headers=h["carla"]).json()["id"]

    # O aluno é definido na criação: mandar aluno_id na edição é recusado.
    outro_aluno = _treino(ids["bruno"], nome="Treino B")
    r = client.put(f"/treinos/{tid}", json=outro_aluno, headers=h["carla"])
    assert r.status_code == 422
    treino = client.get(f"/treinos/{tid}", headers=h["carla"]).json()
    assert treino["nome"] == "Treino A" and treino["aluno_nome"] == "Ana"
    assert client.get("/treinos/meus", headers=h["bruno"]).json() == []


def test_aulas_listadas_por_todos_e_alteradas_so_pelo_instrutor(client, pessoas):
    _, h = pessoas

    r = client.post("/aulas/", json=_aula(), headers=h["carla"])
    assert r.status_code == 201
    aula = r.json()
    assert aula["instrutor_nome"] == "Carla"
    url = f"/aulas/{aula['id']}"

    assert [a["id"] for a in client.get("/aulas/", headers=h["ana"]).json()] == [aula["id"]]
    assert client.put(url, json=_aula(vagas=5), headers=h["rui"]).status_code == 403
    assert client.delete(url, headers=h["rui"]).status_code == 403
    assert client.put(url, json=_aula(vagas=5), headers=h["carla"]).json()["vagas"] == 5
    assert client.delete(url, headers=h["carla"]).status_code == 204


def test_descanso_e_um_inteiro_de_segundos(client, pessoas):
    ids, h = pessoas
    r = client.post("/treinos/", json=_treino(ids["ana"]), headers=h["carla"])
    assert [e["descanso_seg"] for e in r.json()["exercicios"]] == [90, None]

    for descanso in ("60s", -1, 601):
        treino = _treino(ids["ana"])
        treino["exercicios"][0]["descanso_seg"] = descanso
        r = client.post("/treinos/", json=treino, headers=h["carla"])
        assert r.status_code == 422, descanso


def test_categoria_da_aula_so_aceita_a_enumeracao(client, pessoas):
    _, h = pessoas
    r = client.post("/aulas/", json=_aula(categoria="Natação"), headers=h["carla"])
    assert r.status_code == 201
    assert r.json()["categoria"] == "Natação"

    for categoria in ("Zumba", "yoga", ""):
        r = client.post("/aulas/", json=_aula(categoria=categoria), headers=h["carla"])
        assert r.status_code == 422, categoria


def test_filtro_de_datas_das_aulas(client, pessoas):
    _, h = pessoas
    hoje = datetime.now().date()
    ontem = (datetime.now() - timedelta(days=1)).replace(microsecond=0)
    antiga = _aula(nome="Antiga", data_hora=ontem.isoformat())
    client.post("/aulas/", json=antiga, headers=h["carla"])
    client.post("/aulas/", json=_aula(nome="Futura"), headers=h["carla"])

    r = client.get("/aulas/", params={"de": hoje.isoformat()}, headers=h["ana"])
    assert [a["nome"] for a in r.json()] == ["Futura"]

    invertido = {"de": hoje.isoformat(), "ate": (hoje - timedelta(days=2)).isoformat()}
    assert client.get("/aulas/", params=invertido, headers=h["ana"]).status_code == 422


# --- CORS -------------------------------------------------------------------


def test_cors_libera_localhost_e_bloqueia_outros_sites(client):
    pre = {"Access-Control-Request-Method": "GET"}

    local = client.options("/aulas/", headers={**pre, "Origin": "http://localhost:53712"})
    assert local.headers.get("access-control-allow-origin") == "http://localhost:53712"

    estranho = client.options("/aulas/", headers={**pre, "Origin": "https://site-malicioso.com"})
    assert "access-control-allow-origin" not in estranho.headers
