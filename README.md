# 🚭 Desfumo

> **O lugar onde o fumo deixa de existir**

![Flutter](https://img.shields.io/badge/Flutter-3.19-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-20.x-339933?logo=node.js&logoColor=white)
![Express.js](https://img.shields.io/badge/Express.js-4.x-000000?logo=express&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-ES6+-F7DF1E?logo=javascript&logoColor=black)
![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?logo=mysql&logoColor=white)
![DigitalOcean](https://img.shields.io/badge/DigitalOcean-VPS-0080FF?logo=digitalocean&logoColor=white)
![Vercel](https://img.shields.io/badge/Vercel-Deploy-000000?logo=vercel&logoColor=white)
![Brevo](https://img.shields.io/badge/Brevo-Email_Transacional-0B996E?logoColor=white)

---

## 📋 Sobre o Projeto

O **Desfumo** é uma plataforma web desenvolvida para auxiliar pessoas que desejam parar de fumar, oferecendo acompanhamento estruturado, suporte profissional e recursos educacionais.

A plataforma conecta **usuários**, **enfermeiras** e **Unidades de Pronto Atendimento (UPAs)** em um ambiente digital que facilita o monitoramento da evolução dos pacientes durante programas de cessação do tabagismo.

Além do acompanhamento clínico, o sistema oferece ferramentas para registro diário de sintomas, definição de metas, controle de frequência em grupos de apoio, relatórios gerenciais e indicadores estatísticos.

A plataforma também disponibiliza prontuários clínicos individuais, histórico de atendimentos, acompanhamento das orientações profissionais, auditoria de operações administrativas e recuperação de senha por e-mail.

> Acesse o projeto online: (https://desfumo.vercel.app/)

---

## 📚 Documentação do Projeto

Todos os artefatos utilizados durante o desenvolvimento estão disponíveis na pasta [`/documentos`](./documentos).

| Documento | Descrição | Arquivo |
|---|---|---|
| **Documentação ABNT** | Documento principal do projeto | [Abrir PDF](./documentos/Desfumo.pdf) |
| **BPMN** | Fluxo dos processos do sistema | [Abrir PDF](./documentos/BPMN.pdf) |
| **DOD & Board Visual** | Quadro visual do projeto | [Abrir PDF](./documentos/DOD_BoardVisual.pdf) |
| **User Stories & Product Backlog** | Histórias de usuário e backlog do produto | [Abrir PDF](./documentos/user_stories_product_backlog.pdf) |
| **Métricas de Fluxo** | Indicadores de fluxo | [Abrir PDF](./documentos/MetricasFluxo.pdf) |
| **Performance Ágil** | Indicadores ágeis do projeto | [Abrir PDF](./documentos/PerformanceAgil.pdf) |
| **Apresentação Canva** | Slides da apresentação final | [Abrir PDF](./documentos/Desfumo_Apresentacao.pdf) |

## 🎯 Objetivo

Promover o combate ao tabagismo através de uma solução digital capaz de:

- ✅ Facilitar o acompanhamento dos pacientes
- ✅ Auxiliar profissionais de saúde no monitoramento
- ✅ Centralizar informações e históricos
- ✅ Disponibilizar materiais educativos
- ✅ Gerar relatórios e indicadores de desempenho
- ✅ Incentivar a permanência do paciente no tratamento
- ✅ Preservar o histórico clínico individual dos pacientes
- ✅ Facilitar o acesso dos pacientes às orientações profissionais
- ✅ Promover a rastreabilidade das operações administrativas e clínicas

### 🌎 Alinhamento com os Objetivos de Desenvolvimento Sustentável

Este projeto está alinhado ao **ODS 3 – Saúde e Bem-Estar**, contribuindo para a promoção da saúde e para a redução dos impactos causados pelo tabagismo por meio do uso da tecnologia.

---

## 👥 Perfis de Usuário

### 👤 Usuário Comum (Paciente)

O usuário é a pessoa que deseja abandonar o tabagismo.

**Funcionalidades:**
- Cadastro simplificado com validação de CPF e e-mail
- Login automático após a realização do cadastro
- Login e recuperação de senha por e-mail
- Gerenciamento e complementação dos dados cadastrais
- Indicador de preenchimento do perfil
- Teste de Fagerström com salvamento do resultado e data de realização
- Matrícula em turmas de apoio com lista de espera automática
- Registro diário de sintomas (ansiedade, irritabilidade, insônia, etc.)
- Definição de metas personalizadas (data de parada, dias meta, valor da carteira)
- Acompanhamento da evolução através de gráficos interativos
- Biblioteca de materiais educativos (PDFs, vídeos e links)
- Visualização do cronograma de aulas
- Gerenciamento de matrículas com histórico completo
- Consulta detalhada da frequência nos encontros
- Acesso ao histórico de atendimentos clínicos
- Visualização das orientações e encaminhamentos registrados pelas enfermeiras
- Consulta de registros clínicos anteriores e suas correções
- Recebimento de notificações sobre atividades e atualizações do tratamento
- Dashboard com estatísticas pessoais e informações sobre o tratamento

---

### 👩‍⚕️ Enfermeira

Profissional responsável pelo acompanhamento dos pacientes vinculados à sua UPA.

**Funcionalidades:**
- Dashboard da unidade com indicadores de desempenho
- Visualização dos pacientes cadastrados com filtros por status
- Controle de frequência das turmas com registro de presenças em lote
- Registro de observações semanais dos pacientes
- Gestão de cronogramas de aulas
- Numeração automática dos encontros com validação de duplicidade
- Encerramento de turmas com geração de histórico
- Emissão de relatórios em PDF
- Acompanhamento da evolução dos pacientes com gráficos
- Ficha individual do paciente organizada em seções
- Consulta detalhada do histórico de frequência
- Gerenciamento do prontuário clínico individual
- Registro de avaliações iniciais, acompanhamentos e atendimentos individuais
- Registro da situação atual do paciente em relação ao tabagismo
- Registro de sintomas, observações, orientações e encaminhamentos
- Correção de registros clínicos com preservação do histórico original
- Consulta de atendimentos anteriores
- Registro clínico de encerramento e pós-tratamento
- Recuperação de senha por e-mail

---

### 👨‍💼 Administrador

Responsável pela gestão global da plataforma.

**Funcionalidades:**
- Dashboard geral do sistema com métricas e indicadores
- Gestão de usuários (visualização, edição e detalhes)
- Gestão de enfermeiras (criação, edição e exclusão)
- Gestão de UPAs (criação, edição e exclusão com turmas)
- Gestão de turmas e cronogramas
- Controle de matrículas
- Relatórios administrativos em PDF
- Estatísticas gerais da plataforma
- Indicadores demográficos e de saúde dos pacientes
- Painel de auditoria das operações do sistema
- Consulta do histórico de ações administrativas e profissionais
- Filtros de auditoria por responsável, perfil, UPA, ação, resultado e período
- Indicadores estatísticos dos registros de auditoria
- Visualização detalhada das operações registradas
- Recuperação de senha por e-mail

---

## 🔐 Credenciais para Demonstração

### Administrador

O acesso administrativo é disponibilizado mediante credenciais autorizadas pelo responsável pela plataforma.

### Enfermeira

O acesso profissional é disponibilizado mediante cadastro e vinculação a uma Unidade de Pronto Atendimento (UPA).

> ℹ️ Para testar o fluxo de paciente, basta realizar um novo cadastro pela tela inicial.

---

## 🛠️ Principais Funcionalidades

### Cadastro e Gerenciamento de Perfil

O sistema oferece um fluxo simplificado de cadastro e gerenciamento das informações pessoais:

- Cadastro com informações essenciais
- Validação de CPF e e-mail
- Login automático após o cadastro
- Complementação posterior dos dados pessoais
- Indicador de preenchimento do perfil
- Avisos sobre informações cadastrais pendentes
- Atualização dos dados pessoais

### Recuperação de Senha

Sistema de recuperação de acesso integrado ao serviço de e-mails transacionais Brevo:

- Solicitação de recuperação através do e-mail cadastrado
- Envio de link individual para redefinição de senha
- Token de recuperação com validade de 30 minutos
- Armazenamento do hash do token no banco de dados
- Utilização única do token de recuperação
- Invalidação de tokens anteriores após a redefinição
- Validação dos requisitos da nova senha
- Confirmação da nova senha
- Limitação de solicitações de recuperação
- Mensagens genéricas para evitar a exposição de contas cadastradas

### Teste de Fagerström

Avalia o nível de dependência à nicotina e classifica o paciente conforme sua pontuação (Muito Baixa a Muito Elevada).

O sistema armazena o resultado e a data de realização do teste, permitindo a consulta dessas informações durante o acompanhamento do paciente.

### Sistema de Matrículas

- Controle de vagas disponíveis
- Lista de espera automática
- Cancelamento de matrícula
- Histórico de participação
- Confirmação de matrícula por enfermeira

### Registro Diário de Sintomas

Permite registrar diariamente:

- Ansiedade
- Irritabilidade
- Insônia
- Fome
- Vontade de fumar
- Dificuldade de concentração
- Observações adicionais
- Gráfico de evolução dos sintomas

### Metas Personalizadas

O usuário pode definir:

- Data em que parou de fumar
- Quantidade de dias de meta
- Valor gasto mensalmente com cigarros

O sistema calcula automaticamente:

- Tempo sem fumar
- Economia acumulada
- Progresso da meta

### Controle de Frequência

Permite o acompanhamento da participação dos pacientes nos encontros das turmas de apoio:

- Registro individual e em lote das presenças
- Registro de faltas e observações
- Consulta do histórico de participação
- Indicadores de frequência
- Visualização detalhada dos encontros
- Consulta de frequência pelo próprio paciente
- Acompanhamento da situação do paciente durante o tratamento

### Gestão de Cronogramas

Permite a organização dos encontros realizados pelas turmas:

- Cadastro e gerenciamento dos encontros
- Numeração automática das aulas
- Validação de duplicidade na numeração dos encontros
- Organização dos encontros por turma
- Visualização do cronograma pelos pacientes
- Identificação dos próximos encontros

### Prontuário Clínico Individual

Permite que as enfermeiras registrem e acompanhem o histórico clínico dos pacientes durante o tratamento.

**Tipos de atendimento:**

- Avaliação inicial
- Acompanhamento
- Atendimento individual
- Encerramento
- Pós-tratamento

**Informações registradas:**

- Data do atendimento
- Profissional responsável
- Unidade de atendimento
- Turma e matrícula vinculadas
- Situação atual em relação ao tabagismo
- Quantidade de cigarros consumidos por dia
- Sintomas apresentados
- Observações clínicas
- Orientações profissionais
- Encaminhamentos

O prontuário permite a correção de registros mediante justificativa, preservando o conteúdo original e o histórico das alterações realizadas.

Os registros clínicos permanecem disponíveis mesmo após o encerramento das turmas, permitindo a continuidade do acompanhamento do paciente.

### Meu Acompanhamento

Área destinada à consulta do histórico clínico pelo próprio paciente:

- Visualização dos atendimentos realizados
- Identificação do profissional responsável
- Identificação da unidade de atendimento
- Consulta das observações clínicas
- Visualização das orientações e encaminhamentos
- Consulta da situação registrada em relação ao tabagismo
- Histórico de registros anteriores e correções
- Indicadores de quantidade de atendimentos
- Identificação do último atendimento realizado

### Biblioteca de Recursos

Disponibiliza materiais de apoio como:

- PDFs educativos (Guia Prático)
- Vídeos informativos
- Sites especializados
- Conteúdos produzidos pelo Ministério da Saúde

### Notificações

Sistema interno de alertas para:

- Confirmação de matrícula
- Lembretes de registros diários
- Atualizações importantes
- Avisos sobre turmas
- Registro de novos atendimentos clínicos
- Atualizações no prontuário
- Confirmação de acesso à plataforma
- Realização do teste de Fagerström
- Definição e atualização de metas
- Marcação de todas como lidas

A plataforma também disponibiliza notificações visuais temporárias para confirmação de operações, mensagens de sucesso, avisos e erros.

### Auditoria

Sistema de rastreamento de operações realizadas por administradores e enfermeiras.

**Informações registradas:**

- Identificação do responsável pela operação
- Perfil de acesso do responsável
- Unidade de atendimento vinculada
- Tipo de ação realizada
- Entidade afetada pela operação
- Descrição da atividade
- Data e horário da operação
- Resultado da operação (sucesso, falha ou acesso negado)

**Funcionalidades do painel de auditoria:**

- Consulta dos registros de atividades
- Pesquisa por informações da operação
- Filtros por perfil e responsável
- Filtros por UPA e tipo de ação
- Filtros por resultado e período
- Indicadores de atividades registradas
- Paginação dos resultados
- Visualização detalhada dos registros

### Relatórios

Exportação de relatórios em PDF contendo:

- Frequência dos participantes
- Evolução dos sintomas
- Estatísticas das UPAs
- Indicadores gerais do sistema
- Dashboard completo da enfermeira
- Dashboard administrativo

---

## 📊 Estrutura Geral do Banco de Dados

O banco de dados foi projetado para gerenciar o programa de combate ao tabagismo, permitindo o controle de pacientes, profissionais de saúde, turmas de acompanhamento, frequência, sintomas, notificações, prontuários clínicos, auditoria e recuperação de acesso.

| Tabela | Descrição |
|---------|------------|
| **usuarios** | Armazena os dados cadastrais, informações dos pacientes participantes do programa e o resultado e a data de realização do teste de Fagerström. |
| **enfermeiros** | Contém os dados dos profissionais responsáveis pelo acompanhamento dos pacientes. |
| **upas** | Registra as Unidades de Pronto Atendimento (UPAs) vinculadas ao sistema. |
| **turmas** | Representa os grupos de apoio e tratamento disponibilizados pelas UPAs. |
| **matriculas** | Controla a inscrição dos usuários nas turmas disponíveis. |
| **cronograma** | Armazena as datas e informações dos encontros planejados para cada turma. |
| **presencas** | Registra a participação dos pacientes nos encontros e atividades das turmas. |
| **sintomas_diarios** | Permite o acompanhamento diário dos sintomas relatados pelos usuários durante o tratamento. |
| **notificacoes** | Gerencia mensagens, lembretes e comunicados enviados aos pacientes. |
| **turmas_concluidas** | Mantém o histórico das turmas que finalizaram suas atividades. |
| **alunos_concluidos** | Armazena o histórico dos pacientes que concluíram o programa em uma turma encerrada. |
| **prontuario_registros** | Armazena os registros clínicos individuais, atendimentos, observações, orientações, encaminhamentos e histórico de correções. |
| **auditoria** | Registra as operações auditadas realizadas por administradores e enfermeiras, incluindo responsável, ação, entidade, resultado e data. |
| **recuperacao_senha** | Armazena os hashes dos tokens de recuperação de senha, identificação das contas, prazos de validade e informações de utilização. |

---

## 🔗 Principais Relacionamentos

- Uma **UPA** pode possuir várias **turmas** e **enfermeiros**.
- Um **usuário** pode realizar uma ou mais **matrículas**.
- Uma **turma** pode possuir diversos usuários matriculados.
- Cada **matrícula** pode registrar várias **presenças**.
- Cada **usuário** pode registrar diversos **sintomas diários**.
- Cada **usuário** pode receber múltiplas **notificações**.
- Cada **turma** possui um **cronograma** com seus encontros planejados.
- As tabelas **turmas_concluidas** e **alunos_concluidos** preservam o histórico do programa após seu encerramento.
- Cada **usuário** pode possuir múltiplos **registros de prontuário**.
- Cada **enfermeiro** pode realizar diversos **registros de prontuário**.
- Um **registro de prontuário** pode estar vinculado a uma UPA, matrícula, turma e encontro do cronograma.
- Um **registro de prontuário** pode referenciar um registro anterior, preservando o histórico de correções.
- Os registros de **auditoria** identificam os administradores ou enfermeiros responsáveis pelas operações registradas.
- Cada conta de **usuário** ou **enfermeiro** pode possuir registros de recuperação de senha, com controle de validade e utilização.

---

## 🚀 Tecnologias Utilizadas

### Frontend

- Flutter Web 3.19
- Dart 3.x
- Material Design
- Widgets Personalizados
- Provider (Gerenciamento de estado)
- Shared Preferences (Armazenamento local)
- fl_chart (Gráficos interativos)
- pdf & printing (Geração de PDFs)

### Backend

- Node.js 20.x
- Express.js 4.x
- JWT Authentication
- REST API
- Bcryptjs (Hash de senhas)
- MySQL2 (Driver MySQL)
- Dotenv (Variáveis de ambiente)
- Node.js Crypto (Geração e hash de tokens de recuperação)
- Brevo API (Envio de e-mails transacionais)

### Banco de Dados

- MySQL 8.0

### Infraestrutura

- Ubuntu Server
- DigitalOcean VPS
- PM2 (Gerenciamento de processos)
- Vercel (Deploy do Frontend)
- Brevo (Serviço de e-mails transacionais)

---

## 📈 Indicadores e Monitoramento

A plataforma disponibiliza dashboards para acompanhamento e monitoramento dos principais indicadores do sistema:

- Quantidade de usuários cadastrados
- Quantidade de enfermeiras
- Total de UPAs
- Matrículas realizadas
- Taxa de comparecimento
- Evolução dos pacientes
- Distribuição demográfica
- Relatórios estatísticos
- Indicadores de desempenho por UPA
- Indicadores de dependência à nicotina
- Indicadores individuais de frequência
- Progresso das metas pessoais
- Economia acumulada com a cessação do tabagismo
- Quantidade de atendimentos clínicos por paciente
- Histórico e data do último atendimento
- Quantidade de operações registradas na auditoria
- Quantidade de atividades registradas no dia
- Distribuição das operações entre administradores e enfermeiras

---