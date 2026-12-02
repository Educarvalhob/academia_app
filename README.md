# Academia App

Projeto de TCC: app de academia com dois perfis.

- **Aluno:** vê os treinos montados para ele e o calendário de aulas, e se inscreve nas aulas.
- **Colaborador:** monta treinos para os alunos e agenda aulas.

| Pasta | O que é |
|---|---|
| [`backend/`](backend/README.md) | API em FastAPI + SQLite, login JWT, regras por perfil |
| [`frontend/`](frontend/README.md) | app em Flutter (Android e web) |
| [`docs/`](docs/) | [deploy e entrega](docs/deploy.md), [roteiro de teste manual](docs/roteiro-teste-manual.md), [roteiro da apresentação](docs/apresentacao.md), [conclusão e trabalhos futuros](docs/conclusao-e-trabalhos-futuros.md) |
| `scripts/` | `demo-local.ps1` (API na rede local) e `gerar-apk.ps1` (APK de release e cópia de segurança) |
| `render.yaml` | publicação da API + PostgreSQL no Render |

## Arquitetura

```
App Flutter (Android/Web)  --HTTP(S) + JWT-->  API FastAPI  --SQLAlchemy-->  SQLite (local) / PostgreSQL (produção)
```

- O app guarda o token no armazenamento seguro do aparelho e manda em cada chamada.
- A API confere o perfil (aluno ou colaborador) em cada rota.
- Detalhes em [`backend/README.md`](backend/README.md) e [`frontend/README.md`](frontend/README.md).

## Rodar rápido (Windows)

```powershell
# 1. API
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env      # troque a SECRET_KEY
python seed.py              # dados de demonstração
uvicorn app.main:app --reload --host 0.0.0.0

# 2. App (outro terminal)
cd frontend
flutter pub get
flutter run
```

Contas de demonstração, só para uso local (o `seed.py` recusa rodar em produção; lá a primeira conta é criada com `criar_colaborador.py`) (senha `senha123`): `carla@academia.com` (colaborador), `ana@academia.com`, `bruno@academia.com` e `diego@academia.com` (alunos).

## Instalar no celular

Veja [`docs/deploy.md`](docs/deploy.md). Resumo:

```powershell
.\scripts\gerar-apk.ps1 -ApiUrl https://<sua-api>.onrender.com   # API publicada
.\scripts\demo-local.ps1                                          # ou: API neste computador
```

## Testes

- API: `python -m pytest` no `backend/` (42 testes).
- App: `flutter test` no `frontend/` (42 testes).
- Manual: [`docs/roteiro-teste-manual.md`](docs/roteiro-teste-manual.md) (12 passos).
