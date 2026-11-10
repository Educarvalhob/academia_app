# Academia App (Flutter)

App do aluno e do colaborador. Fala com a API do `backend/`.

- **Aluno:** vê os próprios treinos e o calendário de aulas.
- **Colaborador:** cadastra, edita e exclui treinos para os alunos e aulas no calendário.

## Como rodar

Precisa do Flutter 3.35 ou mais novo e da API rodando (veja `backend/README.md`).

```powershell
cd frontend
flutter pub get
flutter run                     # emulador Android: usa http://10.0.2.2:8000
flutter run -d chrome           # navegador: usa http://127.0.0.1:8000
```

Para outro endereço da API (ex.: celular físico na mesma rede Wi-Fi, ou API hospedada):

```powershell
flutter run --dart-define=API_URL=http://192.168.0.10:8000
flutter build apk --dart-define=API_URL=https://minha-api.exemplo.com
```

No celular físico, suba a API com `--host 0.0.0.0` e use o IP do computador.

## Testes

```powershell
flutter analyze
flutter test        # 33 testes: cliente HTTP, sessão, telas do aluno e do colaborador
```

## Organização de `lib/`

| Pasta | Conteúdo |
|---|---|
| `core/` | endereço da API, cliente HTTP com mensagens de erro em português, tema e formatos de data |
| `models/` | `Usuario`, `Sessao`, `Treino`, `Exercicio`, `Aula` |
| `services/` | chamadas à API por assunto e o armazenamento seguro da sessão |
| `controllers/` | estado com `provider`: login e listas (com exclusão otimista) |
| `screens/` | login, cadastro, abas do aluno (`aluno/`), do colaborador (`colaborador/`) e calendário |
| `widgets/` | cards, formulários, estados de carregando, vazio e erro |

A sessão (token e perfil) fica no `flutter_secure_storage`. Se a API responder 401 (token vencido), o app volta para o login com o aviso "Sua sessão expirou".
