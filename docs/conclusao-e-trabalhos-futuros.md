# Conclusão, limitações e trabalhos futuros

Rascunho para o capítulo final do relatório (seção 10 do plano: "Lista Won't e Could da seção 8").

## O que foi entregue

- **Login e cadastro.** O cadastro público cria sempre um aluno.
- **Dois perfis com autorização no servidor:**
  - o aluno vê os próprios treinos e o calendário;
  - o colaborador cria, edita e exclui treinos para os alunos e aulas no calendário.
- **Interface fiel ao Figma:**
  - datas em português;
  - cores por categoria;
  - estados de vazio, erro e carregando;
  - puxar para atualizar;
  - layout em duas colunas a partir de 600 px.
- **Sessão persistente e segura** (`flutter_secure_storage`), com expiração em 60 minutos.
- **Testes automáticos** da API (11) e do app (33), e roteiro manual de 12 passos.
- **Formas de rodar:**
  - API pronta para hospedagem (Render + PostgreSQL);
  - APK de release;
  - plano B na rede local.

Itens que o plano marcava como "Could" e foram entregues: edição e exclusão de treinos e aulas, e o filtro de aulas por período.

## Limitações

- **Sem migrations.** Mudanças no modelo exigem recriar o banco com o `seed.py`.
- **Sem limite de tentativas de login.** Um atacante pode testar senhas em sequência.
- **Inscrição em aulas não existe.** O número de vagas é informativo; o aluno não reserva lugar.
- **Exclusão de aluno não é tratada no app.** Não há tela de gerenciamento de usuários.
- **APK assinado com chave de debug.** Serve para instalação direta, não para a Play Store.
- **Hospedagem gratuita.** O serviço hiberna sem uso e a primeira resposta é lenta.
- **Sem modo offline.** Sem conexão, o app mostra só o que já tinha carregado.

## Trabalhos futuros

| Item | Por que vale a pena |
|---|---|
| Inscrição em aulas com controle de vagas | O Figma já mostra as vagas; é o próximo passo natural do calendário |
| Histórico de treinos concluídos e evolução de carga | Dá ao aluno e ao professor uma visão de progresso |
| Notificações push (aula amanhã, treino novo) | Reduz a necessidade de abrir o app para conferir |
| Limite de tentativas de login (ex.: `slowapi`) | Protege contra força bruta |
| Migrations com Alembic | Permite evoluir o banco sem perder dados |
| Busca de alunos e gerenciamento de usuários | Necessário quando a academia tiver muitos alunos |
| Modo escuro | Conforto visual |
| Publicação na Play Store | Exige chave de assinatura própria e política de privacidade |
| Fora do escopo do TCC | Chat, pagamentos e integração com catraca |
