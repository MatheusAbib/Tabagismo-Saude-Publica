
# 🚭 Desfumo

> **O lugar onde o fumo deixa de existir**

![Flutter](https://img.shields.io/badge/Flutter-Web-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-339933?logo=node.js&logoColor=white)
![Express.js](https://img.shields.io/badge/Express.js-000000?logo=express&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-ES6+-F7DF1E?logo=javascript&logoColor=black)
![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?logo=mysql&logoColor=white)
![DigitalOcean](https://img.shields.io/badge/DigitalOcean-VPS-0080FF?logo=digitalocean&logoColor=white)
![Vercel](https://img.shields.io/badge/Vercel-Deploy-000000?logo=vercel&logoColor=white)
![Brevo](https://img.shields.io/badge/Brevo-Email_Transacional-0B996E?logoColor=white)

---

## 📋 Sobre o Projeto

O **Desfumo** é uma plataforma web desenvolvida para auxiliar pessoas que desejam parar de fumar, oferecendo acompanhamento assistencial, suporte profissional e recursos educativos.

A plataforma conecta pacientes, profissionais de enfermagem e Unidades de Pronto Atendimento (UPAs), centralizando informações relacionadas ao tratamento do tabagismo.

O sistema contempla todo o ciclo assistencial, desde a matrícula em turmas de apoio até o pós-tratamento, permitindo a continuidade do cuidado, o monitoramento da evolução clínica e a preservação do histórico individual dos pacientes.

> **Acesse o projeto:** (https://desfumo.vercel.app/)

---

## 🎯 Objetivo

Promover o combate ao tabagismo por meio de uma solução digital capaz de:

- Facilitar o acompanhamento dos pacientes durante e após o tratamento.
- Auxiliar profissionais de saúde no monitoramento da evolução clínica.
- Centralizar informações cadastrais, assistenciais e gerenciais.
- Incentivar a adesão ao tratamento e a prevenção de recaídas.
- Disponibilizar ferramentas de autocuidado e materiais educativos.
- Preservar o histórico clínico e a rastreabilidade das operações.
- Apoiar a tomada de decisões por meio de indicadores e relatórios.

### 🌎 Alinhamento com os Objetivos de Desenvolvimento Sustentável

O projeto está alinhado ao **ODS 3 – Saúde e Bem-Estar**, contribuindo para a promoção da saúde e a redução dos impactos causados pelo tabagismo por meio da tecnologia.

---

## 👥 Perfis de Usuário

| Perfil | Responsabilidade |
|---|---|
| **Paciente** | Participar do programa, acompanhar sua trajetória assistencial e utilizar as ferramentas de autocuidado. |
| **Enfermeira** | Gerenciar turmas, matrículas, atendimentos clínicos e acompanhamentos dos pacientes vinculados à sua UPA. |
| **Administrador** | Gerenciar a plataforma, seus usuários, unidades, profissionais, indicadores e registros de auditoria. |

---

## 🛠️ Funcionalidades

### Cadastro, Autenticação e Perfil

- Cadastro simplificado com validação de CPF e e-mail.
- Login automático após o cadastro.
- Gerenciamento e complementação dos dados pessoais.
- Indicador de preenchimento do perfil e avisos de informações pendentes.
- Recuperação de senha por e-mail integrada ao Brevo.
- Controle de acesso conforme o perfil do usuário.

### Teste de Fagerström

- Avaliação do nível de dependência à nicotina.
- Classificação da dependência de muito baixa a muito elevada.
- Armazenamento da pontuação e da data de realização.
- Consulta do resultado durante o acompanhamento profissional.

### Matrículas e Turmas de Apoio

- Consulta das UPAs e turmas disponíveis.
- Controle de vagas e lista de espera automática.
- Validação obrigatória dos dados cadastrais antes da matrícula.
- Preenchimento de informações sobre escolaridade, medicamentos e comorbidades.
- Realização obrigatória do teste de Fagerström.
- Seleção de primeira e segunda opção de turma, conforme disponibilidade.
- Confirmação e cancelamento de matrículas.
- Bloqueio de novas matrículas durante acompanhamentos assistenciais ativos.
- Encerramento de turmas com preservação do histórico de participação.

### Cronograma e Frequência

- Cadastro e gerenciamento dos encontros das turmas.
- Numeração automática das aulas com validação de duplicidade.
- Identificação dos próximos encontros.
- Registro individual e em lote de presenças, faltas e observações.
- Consulta detalhada da frequência pelos pacientes e profissionais.
- Preservação dos cronogramas e registros de frequência das turmas encerradas.

### Acompanhamento Assistencial

Organização da trajetória do paciente em ciclos individuais, vinculados à unidade responsável pelo atendimento.

| Situação | Descrição |
|---|---|
| **Em tratamento** | Acompanhamento ativo iniciado a partir da confirmação da matrícula. |
| **Pós-tratamento** | Continuidade do acompanhamento após a conclusão da turma de origem. |
| **Encerrado** | Ciclo assistencial finalizado mediante registro profissional. |
| **Interrompido** | Ciclo assistencial interrompido, com registro da justificativa e preservação do histórico. |

O sistema permite:

- Gerenciamento dos ciclos assistenciais.
- Registro das datas de início, transição e encerramento.
- Vinculação dos atendimentos clínicos ao ciclo correspondente.
- Transição para o pós-tratamento após a conclusão da turma.
- Encerramento ou interrupção mediante justificativa profissional.
- Consulta da trajetória assistencial e dos ciclos anteriores.
- Início de novos ciclos após a finalização do acompanhamento anterior, respeitando as regras de matrícula.

### Pós-tratamento

Área destinada à continuidade do cuidado após a conclusão da turma, com foco na manutenção dos resultados e na prevenção de recaídas.

**Paciente:**

- Acesso à área exclusiva de pós-tratamento.
- Identificação da unidade responsável pelo acompanhamento.
- Consulta dos atendimentos e da trajetória assistencial.
- Continuidade do registro de sintomas e das metas pessoais.
- Acesso aos materiais educativos e orientações profissionais.

**Enfermeira:**

- Identificação dos pacientes em pós-tratamento.
- Registro de atendimentos sem necessidade de matrícula ativa.
- Monitoramento da situação clínica do paciente.
- Encerramento ou interrupção do acompanhamento.

### Prontuário Clínico Individual

Registro e consulta das informações clínicas dos pacientes durante todo o ciclo assistencial.

**Tipos de atendimento:**

- Avaliação inicial.
- Acompanhamento.
- Atendimento individual.
- Encerramento.
- Pós-tratamento.

**Informações registradas:**

- Data, profissional e unidade de atendimento.
- Ciclo assistencial e vínculos com matrícula, turma e encontro, quando aplicáveis.
- Situação atual em relação ao tabagismo.
- Quantidade de cigarros consumidos por dia.
- Sintomas e observações clínicas.
- Orientações e encaminhamentos.

Os registros podem ser corrigidos mediante justificativa, preservando o conteúdo original e o histórico das alterações.

A área **Meus atendimentos** permite ao paciente consultar seus registros clínicos, orientações, encaminhamentos e histórico de correções.

### Registro Diário de Sintomas

Monitoramento diário dos sintomas relacionados à cessação do tabagismo:

- Ansiedade.
- Irritabilidade.
- Insônia.
- Fome.
- Vontade de fumar.
- Dificuldade de concentração.
- Observações adicionais.

Os registros são apresentados em gráficos que permitem acompanhar sua evolução ao longo do tempo.

### Metas Personalizadas

O paciente pode configurar sua data de parada, prazo da meta, quantidade de cigarros consumidos por dia e valor da carteira de cigarros.

A plataforma calcula e apresenta:

- Tempo sem fumar.
- Progresso da meta.
- Prazo restante.
- Quantidade estimada de cigarros evitados.
- Economia financeira estimada.

### Biblioteca de Recursos

Disponibilização de materiais educativos e de apoio ao tratamento:

- Guias e documentos em PDF.
- Vídeos informativos.
- Sites especializados.
- Conteúdos produzidos pelo Ministério da Saúde.
- Orientações para prevenção de recaídas.

### Gestão Administrativa

- Gerenciamento de usuários e profissionais de enfermagem.
- Cadastro e gerenciamento de UPAs.
- Gestão de turmas, matrículas e cronogramas.
- Consulta de informações cadastrais e indicadores.
- Controle das operações administrativas.
- Monitoramento global das unidades vinculadas à plataforma.

### Gestão de Enfermagem

- Consulta dos pacientes vinculados à unidade.
- Filtros por situação assistencial.
- Gerenciamento das matrículas e turmas.
- Ficha individual do paciente organizada em seções.
- Consulta dos históricos clínico, assistencial e de frequência.
- Gerenciamento dos atendimentos e acompanhamentos.
- Monitoramento dos indicadores da unidade.

### Notificações

Sistema interno de notificações relacionadas a:

- Matrículas e atualizações das turmas.
- Atendimentos clínicos e atualizações do prontuário.
- Alterações na situação assistencial.
- Registros diários de sintomas.
- Realização do teste de Fagerström.
- Definição e atualização de metas.
- Confirmação de acesso à plataforma.

O sistema também apresenta notificações visuais temporárias de sucesso, aviso e erro.

---

## 📈 Dashboards, Indicadores e Relatórios

A plataforma disponibiliza painéis adaptados às responsabilidades de cada perfil de usuário.

### Paciente

- Situação assistencial atual.
- Informações sobre matrículas e próximos encontros.
- Frequência nas turmas.
- Resultado e data do teste de Fagerström.
- Evolução dos sintomas.
- Progresso das metas e economia estimada.
- Histórico de atendimentos clínicos.

### Enfermeira e Administrador

- Quantidade de pacientes e matrículas.
- Indicadores demográficos e de dependência à nicotina.
- Taxa de comparecimento aos encontros.
- Total de ciclos assistenciais.
- Quantidade de pacientes acompanhados.
- Distribuição dos acompanhamentos por situação assistencial.
- Quantidade de atendimentos clínicos válidos.
- Distribuição mensal dos atendimentos.
- Evolução clínica conforme o último registro válido de cada ciclo.
- Identificação de acompanhamentos sem avaliação clínica registrada.

A enfermeira possui acesso aos indicadores de sua unidade, enquanto o administrador possui uma visão consolidada da plataforma e acesso ao comparativo entre UPAs.

### Relatórios em PDF

Exportação de relatórios contendo indicadores assistenciais, estatísticas, informações de frequência e evolução clínica, respeitando as permissões de cada perfil.

---

## 🔐 Segurança e Auditoria

### Segurança e Controle de Acesso

- Autenticação baseada em JWT.
- Armazenamento de senhas com hash BCrypt.
- Validação de dados no frontend e backend.
- Controle de permissões por perfil de usuário.
- Restrição de acesso profissional aos dados da unidade vinculada.
- Limitação de solicitações de autenticação e recuperação de senha.
- Configuração de origens autorizadas por CORS.
- Proteção das credenciais por variáveis de ambiente.
- Recuperação de senha com tokens individuais, temporários e de utilização única.
- Armazenamento do hash dos tokens de recuperação.
- Preservação da integridade dos registros históricos.

### Auditoria

Rastreamento das operações auditadas realizadas por administradores e enfermeiras, registrando:

- Identificação e perfil do responsável.
- Unidade vinculada.
- Ação realizada e entidade afetada.
- Descrição da operação.
- Data e horário.
- Resultado da operação.

O painel administrativo de auditoria disponibiliza pesquisa, filtros, paginação, indicadores e visualização detalhada dos registros.

---

## 📊 Banco de Dados

O banco de dados relacional centraliza as informações cadastrais, operacionais, clínicas e assistenciais da plataforma.

### Principais Tabelas

| Tabela | Descrição |
|---|---|
| `usuarios` | Dados cadastrais, metas pessoais e resultados do teste de Fagerström. |
| `enfermeiros` | Profissionais responsáveis pelo acompanhamento dos pacientes. |
| `upas` | Unidades de atendimento vinculadas à plataforma. |
| `turmas` | Grupos de apoio disponibilizados pelas unidades. |
| `matriculas` | Inscrições dos pacientes nas turmas. |
| `acompanhamentos` | Ciclos assistenciais, situações, datas e justificativas de encerramento. |
| `cronograma` | Encontros planejados e históricos das turmas. |
| `presencas` | Registros de frequência e observações dos encontros. |
| `sintomas_diarios` | Registros diários dos sintomas relatados pelos pacientes. |
| `notificacoes` | Mensagens, alertas e comunicados. |
| `turmas_concluidas` | Histórico das turmas encerradas. |
| `alunos_concluidos` | Histórico de participação dos pacientes nas turmas encerradas. |
| `prontuario_registros` | Atendimentos clínicos, orientações, encaminhamentos e correções. |
| `auditoria` | Histórico das operações auditadas. |
| `recuperacao_senha` | Hashes dos tokens de recuperação, validade e controle de utilização. |

### Principais Relacionamentos

- Uma UPA pode possuir várias turmas, profissionais e acompanhamentos assistenciais.
- Um usuário pode possuir diversas matrículas e ciclos assistenciais ao longo do tempo.
- Uma matrícula pode originar um ciclo assistencial.
- Uma matrícula pode possuir diversos registros de frequência.
- Uma turma pode possuir diversos encontros em seu cronograma.
- Um acompanhamento pode possuir diversos registros de prontuário.
- Um acompanhamento pode permanecer ativo após o encerramento da turma de origem.
- Um profissional pode realizar diversos atendimentos clínicos.
- Um registro clínico pode referenciar um registro anterior para preservar o histórico de correções.
- As turmas encerradas preservam os vínculos históricos com matrículas, cronogramas e acompanhamentos.

---

## 🚀 Tecnologias Utilizadas

| Camada | Tecnologias |
|---|---|
| **Frontend** | Flutter Web, Dart, Material Design |
| **Gerenciamento de estado** | Provider |
| **Armazenamento local** | Shared Preferences |
| **Gráficos** | fl_chart |
| **Geração de relatórios** | pdf, printing |
| **Backend** | Node.js, Express.js, JavaScript |
| **Comunicação** | REST API |
| **Autenticação e segurança** | JWT, Bcryptjs, Node.js Crypto |
| **Banco de dados** | MySQL, MySQL2 |
| **Configuração de ambiente** | Dotenv |
| **E-mails transacionais** | Brevo API |
| **Infraestrutura** | Ubuntu Server, DigitalOcean VPS, PM2 |
| **Publicação do frontend** | Vercel |

---

## 📚 Documentação do Projeto

Os artefatos utilizados durante o desenvolvimento estão disponíveis na pasta [`/documentos`](./documentos).

| Documento | Descrição | Arquivo |
|---|---|---|
| **Documentação ABNT** | Documento principal do projeto | [Abrir PDF](./documentos/Desfumo.pdf) |
| **BPMN** | Fluxo dos processos do sistema | [Abrir PDF](./documentos/BPMN.pdf) |
| **DOD & Board Visual** | Quadro visual do projeto | [Abrir PDF](./documentos/DOD_BoardVisual.pdf) |
| **User Stories & Product Backlog** | Histórias de usuário e backlog do produto | [Abrir PDF](./documentos/user_stories_product_backlog.pdf) |
| **Métricas de Fluxo** | Indicadores de fluxo | [Abrir PDF](./documentos/MetricasFluxo.pdf) |
| **Performance Ágil** | Indicadores ágeis do projeto | [Abrir PDF](./documentos/PerformanceAgil.pdf) |
| **Apresentação Canva** | Slides da apresentação final | [Abrir PDF](./documentos/Desfumo_Apresentacao.pdf) |

---

## 🔑 Acesso à Plataforma

- **Paciente:** cadastro disponível diretamente na plataforma.
- **Enfermeira:** acesso mediante cadastro profissional e vinculação a uma UPA.
- **Administrador:** acesso mediante credenciais autorizadas pelo responsável pela plataforma.

---
