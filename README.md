# front_semob-scs
Front-end Flutter do SEMOB-SCS (dashboards de transporte municipal).

## Como rodar

```bash
flutter pub get
flutter run -d chrome --web-port 8080
```

Para executar como aplicativo desktop no Linux (requer Flutter com suporte a
Linux desktop e GTK 3 instalado):

```bash
flutter config --enable-linux-desktop
flutter run -d linux
```

Em desenvolvimento, o front usa a API em `http://localhost:8000/api/v1`.
Para outro endereço, use `--dart-define=SEMOB_API_URL=<url-da-api>/api/v1`.
Antes de entrar, inicie o MongoDB e a API, e cadastre uma conta pelo endpoint
`POST /api/v1/users` (documentado em `http://localhost:8000/docs`).
O login chama `POST /auth/login` e mantém o token somente em memória. O botão
`Sair`, a troca de senha e uma resposta 401 encerram a sessão e retornam à tela
de entrada. Para o emulador Android, execute com
`--dart-define=SEMOB_API_URL=http://10.0.2.2:8000/api/v1`; em um aparelho físico,
use o endereço IP acessível do computador. A recuperação de senha usa código
de seis dígitos enviado por SMTP; configure as variáveis SMTP no backend.

## Estrutura da lib

```
lib/
 ├─ main.dart                       entrada por sessão + troca de páginas
 ├─ models/
 │   ├─ dados_mes.dart              todos os números de um mês (+ ocorrências por linha)
 │   ├─ linha_resumo.dart           linha, km e viagens
 │   ├─ faixa_fcv.dart              faixa horária: programadas x realizadas
 │   ├─ alerta.dart                 ocorrência (gravidade e status)
 │   ├─ relatorio.dart              relatório gerado e tipos de relatório
 │   └─ periodo_api.dart            parâmetros de data usados nos endpoints
 ├─ services/
 │   ├─ api_semob.dart               cliente HTTP, autenticação e token
 │   ├─ dados_paineis_api.dart       contratos dos painéis com o backend
 │   ├─ arquivos/                   salvar/baixar arquivo (web e desktop)
 │   ├─ mock_relatorios.dart        catálogo de tipos e formatos de relatório
 │   ├─ tema_service.dart           tema claro/escuro
 │   └─ formatadores.dart           formatação pt-BR, semanas e datas
 ├─ widgets/
 │   ├─ navbar.dart                 menu lateral (SideNavbar)
 │   ├─ app_theme.dart              cores e tema claro/escuro
 │   ├─ common.dart                 cards, KPIs, filtro e grades responsivas
 │   ├─ tabela.dart                 tabela que ocupa toda a largura do card
 │   └─ charts.dart                 gráficos (linha, barras, rosca) com eixo 0..máx
 └─ pages/
     ├─ login.dart                  autenticação na API
     ├─ dashboard_geral.dart
     ├─ operacao_frota.dart
     ├─ analise_passageiros.dart
     ├─ indicadores_financeiros.dart
     ├─ alertas_operacionais.dart
     ├─ relatorios_gerenciais.dart
     └─ configuracoes.dart          tema claro/escuro, nome e senha
```

Dependências principais: `http` (API), `fl_chart` (gráficos) e `web`
(download no navegador). As telas de relatórios usam geração e download do backend.


