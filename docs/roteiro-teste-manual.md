# Roteiro de teste manual

Passo a passo para conferir o app de ponta a ponta antes de uma entrega ou apresentação. Leva uns 15 minutos.

**Preparação**

1. No `backend/`, rode `python seed.py` (apaga e recria o banco com os dados de demonstração).
2. Suba a API: `uvicorn app.main:app --reload --host 0.0.0.0`.
3. Abra o app (emulador Android, celular ou `flutter run -d chrome`), apontando para a API (veja o `frontend/README.md`).

Senha de todas as contas: `senha123`.

| # | Passo | Resultado esperado | OK |
|---|---|---|---|
| 1 | Na tela de login, entre com `ana@academia.com` e a senha `errada` | Mensagem "E-mail ou senha inválidos." e continua no login | |
| 2 | Entre com `ana@academia.com` / `senha123` | Abre "Meus Treinos" com "Olá, Ana Souza!" e o "Treino A - Superiores" com 4 exercícios | |
| 3 | Vá à aba **Calendário** | Aulas a partir de hoje, agrupadas por dia, com horário, local, instrutor e vagas disponíveis. Cada aula tem o botão **Inscrever-se**, sem editar ou excluir | |
| 3a | Na **Yoga Matinal** (14 de 15 vagas), toque em **Inscrever-se** | Aviso de inscrição feita, selo "✓ Inscrito" e "13 vagas disponíveis de 15". Toque em **Cancelar inscrição** e confirme: volta para 14 | |
| 4 | Feche o app por completo e abra de novo | Entra direto na conta da Ana, sem pedir login | |
| 5 | Toque em **Sair** e confirme | Volta para o login | |
| 6 | Toque em "Cadastre-se" e tente senhas diferentes nos dois campos | Mensagem "As senhas não coincidem." | |
| 7 | Cadastre um aluno novo (nome, e-mail novo, senha de 6+ caracteres) | Entra logado como aluno, com a mensagem "Nenhum treino cadastrado ainda." | |
| 8 | Saia e entre como `carla@academia.com` | Abre "Área do Colaborador" com o formulário e a lista de treinos cadastrados | |
| 9 | Clique em "Cadastrar treino" sem preencher nada | Aparecem as mensagens dos campos obrigatórios e nada é enviado | |
| 10 | Crie um treino para o aluno do passo 7, com 2 exercícios | A lista rola até o treino novo e aparece o aviso de sucesso. Edite a descrição: o card muda | |
| 11 | No **Calendário**, cadastre uma aula para amanhã às 18:00; depois edite as vagas e exclua (confirmando) | A aula aparece no dia certo, o card mostra as vagas novas e some após a exclusão | |
| 12 | Saia, entre como o aluno do passo 7 e puxe a tela para baixo em "Meus Treinos" | O treino criado no passo 10 aparece, com a descrição editada e "Por: Carla Mendes" | |

**Extras (se der tempo)**

- Com o app aberto, desligue a API e puxe a tela para atualizar: aparece o aviso de sem conexão e os dados já carregados continuam na tela.
- No Swagger (`/docs`), entre como aluno e tente `POST /treinos`: resposta 403.
- Como colaboradora, crie uma aula com 1 vaga. Inscreva um aluno e, com outro aluno, veja o card "Aula lotada" com o botão travado.
- Defina `ACCESS_TOKEN_EXPIRE_MINUTES=1` no `.env`, reinicie a API, entre no app e espere 1 minuto: a próxima ação volta para o login com "Sua sessão expirou. Entre novamente."
