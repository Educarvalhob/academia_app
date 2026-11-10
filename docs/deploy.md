# Deploy e entrega

Dois caminhos. O **A** é o do plano (API pública, app funciona em qualquer rede). O **B** é o plano B para o dia da banca, se a hospedagem falhar ou não houver tempo.

## Caminho A: API publicada no Render

O repositório já tem o [`render.yaml`](../render.yaml), que cria a API e um PostgreSQL de uma vez.

1. Suba o repositório para o GitHub.
2. Crie uma conta em [render.com](https://render.com) e confira os limites atuais do plano gratuito:
   - o serviço hiberna depois de um tempo sem uso;
   - o banco gratuito tem prazo de validade.
3. No painel: **New > Blueprint**, escolha o repositório e confirme. O Render:
   - instala o `requirements.txt` e gera uma `SECRET_KEY` aleatória;
   - liga a API ao PostgreSQL pela `DATABASE_URL` (o código converte `postgres://` sozinho);
   - na primeira subida, roda `python seed.py --se-vazio`, que cria as contas de demonstração só se o banco estiver vazio;
   - sobe com `AMBIENTE=producao`, então a API recusa chave fraca ou CORS aberto.
4. Abra `https://<seu-servico>.onrender.com/docs` e faça login com `carla@academia.com` / `senha123`.
5. Gere o APK apontando para essa URL:
   ```powershell
   .\scripts\gerar-apk.ps1 -ApiUrl https://<seu-servico>.onrender.com
   ```
   Com uma URL `https://`, o APK bloqueia HTTP sem criptografia.

**No dia da apresentação:** abra o `/docs` uns 10 minutos antes para "acordar" o serviço. A primeira resposta depois de hibernar pode levar perto de um minuto.

## Caminho B: API no computador, celular na mesma rede

1. Na raiz do projeto:
   ```powershell
   .\scripts\demo-local.ps1
   ```
   Ele mostra a URL da API (ex.: `http://192.168.0.7:8000`) e deixa a API rodando.
2. No celular, ligado ao **mesmo Wi-Fi**, abra `<URL>/docs` no navegador. Se não abrir, permita o Python no Firewall do Windows para redes privadas.
3. Em outro terminal, gere o APK com a URL mostrada:
   ```powershell
   .\scripts\gerar-apk.ps1 -ApiUrl http://192.168.0.7:8000
   ```
4. Copie o `.apk` de `entrega/<data>/` para o celular e instale. O Android vai pedir para permitir a instalação de fontes desconhecidas.

O IP do computador pode mudar de uma rede para outra (casa, faculdade). Se mudar, gere o APK de novo com o IP novo.

## O que fica guardado

Cada execução do `gerar-apk.ps1` cria `entrega/<data>/` (fora do git) com:
- o APK;
- uma cópia do `academia.db`;
- um `LEIA-ME.txt` com a URL usada e as contas de demonstração.

## Checklist de entrega (seção 7 do plano)

- [ ] API publicada com `/docs` acessível e banco com dados de demonstração
- [ ] APK instalado em pelo menos um celular físico e testado fora da rede de casa
- [ ] Contas de demonstração anotadas: `carla@academia.com` (colaborador) e `ana@academia.com` (aluno), senha `senha123`
- [x] README na raiz com arquitetura, como rodar e como testar
- [ ] Cópia local do banco e do APK (`entrega/`), caso a hospedagem esteja fora do ar
- [ ] Roteiro manual ([`roteiro-teste-manual.md`](roteiro-teste-manual.md)) executado com o APK final
- [ ] Vídeo curto da demonstração gravado como plano B
