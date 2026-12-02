# Roteiro da apresentação

Baseado na seção 10 do plano. Tempo sugerido: 15 minutos.

## Antes de começar

- Abra o `/docs` da API (ou rode `.\scripts\demo-local.ps1`) uns 10 minutos antes.
- Deixe dois aparelhos prontos: celular com o APK logado como **aluno** (`ana@academia.com`) e emulador ou segundo celular logado como **colaborador** (`carla@academia.com`). Senha de ambos: `senha123`.
- Tenha o vídeo da demonstração aberto, caso a rede falhe.

## 1. Problema (1 min)

Academias controlam treinos e horários de aula em papel, planilhas ou mensagens. O aluno não sabe onde está o treino atual, e o professor repete a mesma informação várias vezes.

## 2. Solução: demonstração ao vivo (6 min)

1. **Colaborador:** mostre a aba "Cadastrar Treinos". Crie um treino para a Ana com 2 exercícios. A lista rola até o treino novo.
2. **Aluno:** no outro aparelho, puxe a tela de "Meus Treinos" para baixo. O treino aparece com o nome da Carla.
3. **Colaborador:** no Calendário, cadastre uma aula para amanhã.
4. **Aluno:** abra o Calendário: a aula aparece no dia certo, com cor da categoria.
5. **Segurança na prática:** no Swagger, entre como aluno e tente criar um treino: resposta **403**.

## 3. Arquitetura (2 min)

```
App Flutter (Android/Web)  --HTTPS + JWT-->  API FastAPI  --SQLAlchemy-->  SQLite / PostgreSQL
  provider + ChangeNotifier                  perfis checados                   create_all + seed
  flutter_secure_storage                     em cada rota
```

Decisões para comentar:
- **JWT com 60 minutos**, guardado no armazenamento seguro do aparelho. Com o token vencido, o app volta ao login sozinho.
- **Dois perfis** (aluno e colaborador) checados no servidor, não só escondidos na tela. O cadastro público só cria aluno.
- **Treino como agregado:** o treino e seus exercícios são salvos e apagados juntos.
- **Vagas calculadas, não decrementadas:** a aula guarda a capacidade e as vagas restantes saem da contagem de inscrições. Assim cancelar devolve a vaga sem risco de o número sair do lugar, e a disputa pela última vaga é resolvida travando a linha da aula.
- **Sem Alembic:** corte consciente de escopo; o banco é criado pelo `create_all` e populado pelo `seed.py`.

## 4. Qualidade (2 min)

- 42 testes automáticos da API (`pytest`) cobrindo login, perfis, regras de treino e aula, inscrições e CORS.
- 42 testes do app (`flutter test`): cliente HTTP, sessão, telas, formulários e inscrição.
- `ruff` e `flutter analyze` sem avisos.
- Roteiro manual de 12 passos executado com o APK final.
- Segurança: bcrypt, segredos fora do código, CORS fechado, travas de produção.

## 5. Limitações e próximos passos (2 min)

Veja [`conclusao-e-trabalhos-futuros.md`](conclusao-e-trabalhos-futuros.md). Destaques: notificações, histórico de evolução e limite de tentativas de login.

## Perguntas prováveis da banca

| Pergunta | Resposta curta |
|---|---|
| Por que não guardar o perfil só no app? | O app pode ser alterado; quem decide é a API, que confere o perfil em cada rota. |
| E se o token vazar? | Ele vale só 60 minutos e não contém a senha. |
| Por que SQLite? | Simples para desenvolver. Em produção usa PostgreSQL só trocando a `DATABASE_URL`. |
| Por que `provider`? | É o gerenciador de estado recomendado para começar, simples de explicar e testar. |
| O que acontece sem internet? | O app mostra o aviso de conexão e mantém na tela o que já tinha carregado. |
