# Academia API (backend)

API em FastAPI + SQLite para o Academia App: login JWT, dois perfis (`aluno` e `colaborador`), treinos com exercícios e calendário de aulas.

## Como rodar

```powershell
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env   # depois troque a SECRET_KEY
python seed.py           # APAGA e recria o banco com dados de demonstração
                         # (python seed.py --se-vazio só popula se não houver usuários)
uvicorn app.main:app --reload --host 0.0.0.0
```

Documentação interativa: http://127.0.0.1:8000/docs. Use o botão **Authorize** com o e-mail no campo `username`.

## Variáveis de ambiente (`.env`)

| Variável | Padrão | Uso |
|---|---|---|
| `SECRET_KEY` | chave de desenvolvimento (com aviso) | assinatura dos tokens JWT |
| `DATABASE_URL` | `sqlite:///./academia.db` | banco de dados; aceita `postgres://...` ou `postgresql://...` (driver psycopg 3) |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | `60` | validade do token |
| `CORS_ORIGINS` | vazio = só `localhost`/`127.0.0.1` | origens do navegador liberadas, separadas por vírgula |
| `AMBIENTE` | `desenvolvimento` | com `producao`, a API não sobe com chave fraca (menos de 32 caracteres) nem com `CORS_ORIGINS=*` |

## Testes e qualidade

```powershell
pip install -r requirements-dev.txt
python -m pytest           # 42 testes da API, num banco temporário (não toca no academia.db)
python -m ruff check .     # lint
python -m ruff format .    # formatação
```

Os testes cobrem:
- login: token com `sub`, perfil e validade de 60 min;
- senha errada;
- cadastro público, que sempre cria aluno;
- e-mail repetido;
- token ausente, inválido ou vencido;
- aluno barrado nas rotas de colaborador;
- aluno vendo só os próprios treinos;
- treino só para aluno existente;
- edição e exclusão só pelo autor;
- as mesmas regras nas aulas;
- inscrição em aulas: vagas restantes, aula lotada, inscrição repetida e aula que já começou;
- filtro de datas;
- CORS.

O roteiro de teste manual do app fica em [`../docs/roteiro-teste-manual.md`](../docs/roteiro-teste-manual.md).

## Segurança

- Senhas guardadas com bcrypt; a resposta da API nunca traz o hash.
- Token JWT assinado com `SECRET_KEY` (só no `.env`, fora do git), válido por 60 minutos. Com o token vencido a API responde 401 e o app volta para o login.
- Senha de 6 a 72 caracteres (72 é o limite do bcrypt).
- Perfil checado no servidor em cada rota, não só escondido no app.
- CORS fechado por padrão; em produção, liste as origens em `CORS_ORIGINS`.
- Fora do escopo (corte do plano): limite de tentativas de login.

## Contas de demonstração (criadas pelo `seed.py`, só em desenvolvimento)

O `seed.py` se recusa a rodar com `AMBIENTE=producao`, porque cria contas com senha pública. Em produção, crie o primeiro colaborador com `python criar_colaborador.py --nome "Maria Silva" --email maria@academia.com` (a senha é pedida sem aparecer na tela) ou pelas variáveis `COLABORADOR_NOME`, `COLABORADOR_EMAIL` e `COLABORADOR_SENHA`, como faz o `render.yaml`.

Senha de todas: `senha123`

| Perfil | E-mail |
|---|---|
| Colaborador | carla@academia.com |
| Aluno | ana@academia.com, bruno@academia.com, diego@academia.com |

## Modelo de dados

- `usuarios`: id, nome, email (único), senha_hash, tipo (`aluno` ou `colaborador`), criado_em
- `treinos`: id, nome, descricao, aluno_id, colaborador_id, criado_em
- `exercicios`: id, treino_id, nome, series, repeticoes (texto, ex. "8-12"), descanso_seg (inteiro, segundos de descanso), ordem. Removidos junto com o treino.
- `aulas`: id, nome, descricao, categoria (uma de: Yoga, Spinning, CrossFit, Pilates, Funcional, Natação, Musculação, Dança), data_hora, duracao_min, local, vagas, instrutor_id

Não há migrations (Alembic ficou fora do escopo): o banco é criado com `create_all`. Se o modelo mudar, rode `python seed.py` de novo (apaga e recria tudo).

## Endpoints

| Rota | Aluno | Colaborador |
|---|---|---|
| `POST /auth/login` (form: `username`, `password`) | público | público |
| `POST /auth/registro` | público, sempre cria aluno | público, sempre cria aluno |
| `GET /auth/me` | sim | sim |
| `GET /usuarios?tipo=aluno` | 403 | lista usuários |
| `POST /usuarios` | 403 | cria aluno ou colaborador |
| `GET /treinos/meus` | seus treinos | 403 |
| `GET /treinos?aluno_id=` | 403 | todos os treinos, filtro opcional |
| `GET /treinos/{id}` | só o próprio | qualquer um |
| `POST /treinos` | 403 | cria (com lista de exercícios) |
| `PUT /treinos/{id}`, `DELETE /treinos/{id}` | 403 | só os que criou |
| `GET /aulas?de=AAAA-MM-DD&ate=AAAA-MM-DD` | sim | sim |
| `GET /aulas/{id}` | sim | sim |
| `POST /aulas` | 403 | cria (instrutor = usuário logado) |
| `PUT /aulas/{id}`, `DELETE /aulas/{id}` | 403 | só as que é instrutor; as vagas não podem ficar abaixo dos inscritos |
| `POST /aulas/{id}/inscricao` | inscreve a si mesmo | 403 |
| `DELETE /aulas/{id}/inscricao` | cancela a própria inscrição | 403 |

### Inscrição em aulas

- `vagas` é a capacidade cadastrada pelo instrutor e não muda com as inscrições.
- Cada aula traz `inscritos`, `vagas_restantes` (capacidade menos inscritos) e `inscrito` (se o usuário logado está inscrito).
- Inscrever e cancelar devolvem a aula já com as vagas atualizadas.
- Regras: um aluno se inscreve uma vez por aula; não dá para entrar numa aula lotada nem se inscrever ou cancelar depois que a aula começou (horário de Brasília).
- No PostgreSQL, a linha da aula fica travada durante a inscrição, então dois alunos disputando a última vaga não passam os dois.
- Excluir a aula apaga as inscrições dela.

### Erros

| Código | Quando |
|---|---|
| 401 | sem token, token inválido ou expirado, login errado |
| 403 | perfil sem permissão, ou alterar treino/aula de outro colaborador |
| 404 | treino, aula ou aluno não encontrado |
| 409 | e-mail já cadastrado; aula lotada, inscrição repetida ou aula que já começou |
| 422 | dados inválidos (senha com menos de 6 caracteres, vagas menor que 1 ou menor que os inscritos, período invertido, etc.) |

### Exemplo: criar treino

```json
POST /treinos
{
  "nome": "Treino A",
  "descricao": "Superiores",
  "aluno_id": 2,
  "exercicios": [
    {"nome": "Supino reto", "series": 4, "repeticoes": "8-12", "descanso_seg": 90}
  ]
}
```

A resposta traz `aluno_nome`, `colaborador_nome` e os exercícios em ordem, para o app não precisar de outra chamada.
