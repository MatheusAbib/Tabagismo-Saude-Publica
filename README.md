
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

A plataforma conecta pacientes, profissionais de enfermagem e Unidades de Pronto Atendimento (UPAs), centralizando informações cadastrais, clínicas e assistenciais relacionadas ao tratamento do tabagismo.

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
| **Enfermeira** | Gerenciar pacientes, turmas, matrículas, cronogramas e atendimentos clínicos vinculados à sua UPA. |
| **Administrador** | Gerenciar a plataforma, seus usuários, unidades, profissionais, indicadores e registros de auditoria. |

---

## 🛠️ Funcionalidades

### Cadastro, Autenticação e Perfil

- Cadastro com validação de CPF e e-mail.
- Login automático após o cadastro.
- Gerenciamento e complementação dos dados pessoais.
- Indicador de preenchimento do perfil.
- Recuperação de senha por e-mail integrada ao Brevo.
- Controle de acesso conforme o perfil do usuário.

### Teste de Fagerström

- Avaliação do nível de dependência à nicotina.
- Classificação da dependência de muito baixa a muito elevada.
- Armazenamento da pontuação e da data de realização.
- Consulta dos resultados durante o acompanhamento profissional.

### Matrículas e Turmas de Apoio

- Consulta das UPAs e turmas disponíveis.
- Controle de vagas e lista de espera automática.
- Identificação individual das matrículas por número.
- Validação dos dados cadastrais e das informações obrigatórias.
- Registro de escolaridade, medicamentos e comorbidades.
- Realização obrigatória do teste de Fagerström.
- Seleção de primeira e segunda opção de turma, conforme disponibilidade.
- Confirmação e cancelamento de matrículas.
- Identificação do responsável, da data e do motivo do cancelamento.
- Bloqueio de novas matrículas durante acompanhamentos assistenciais ativos.
- Encerramento de turmas com preservação do histórico de participação.

### Cronograma e Frequência

- Gerenciamento integrado de turmas, cronogramas e frequência.
- Cadastro e organização dos encontros com validação de datas e numeração.
- Identificação dos próximos encontros.
- Exclusão individual ou coletiva de encontros, respeitando os registros vinculados.
- Registro individual e coletivo de frequência.
- Registro de observações sobre a participação dos pacientes.
- Consulta e preservação do histórico de cronogramas e frequência.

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
- Início de novos ciclos, respeitando as regras de matrícula.
- Reabertura de acompanhamentos interrompidos mediante solicitação do paciente e aprovação profissional.
- Preservação do histórico de interrupções e reaberturas do mesmo ciclo assistencial.
- Identificação da origem da interrupção, distinguindo solicitações do paciente e decisões profissionais.
- Registro individualizado dos motivos apresentados pelo paciente e das justificativas profissionais.
- Validação da existência de outros ciclos ativos antes da reabertura.

### Pós-tratamento

Área destinada à continuidade do cuidado após a conclusão da turma, com foco na manutenção dos resultados e na prevenção de recaídas.

**Paciente:**

- Consulta da situação assistencial e da unidade responsável.
- Acesso ao histórico de atendimentos.
- Continuidade do registro de sintomas e das metas pessoais.
- Acesso aos materiais educativos e orientações profissionais.
- Consulta dos atendimentos agendados, realizados, cancelados e reagendados.
- Solicitação de novos atendimentos, com possibilidade de indicação de data e horário preferenciais.
- Cancelamento de atendimentos agendados mediante justificativa.
- Solicitação de encerramento do acompanhamento.
- Solicitação de reabertura de acompanhamentos interrompidos.
- Consulta da situação das solicitações e das justificativas profissionais.
- Recebimento de lembretes automáticos sobre os próximos atendimentos.

**Enfermeira:**

- Identificação dos pacientes em pós-tratamento.
- Registro de atendimentos sem necessidade de matrícula ativa.
- Monitoramento da evolução clínica.
- Encerramento ou interrupção do acompanhamento.
- Agendamento e reagendamento de atendimentos individuais.
- Controle da disponibilidade de horários dos profissionais.
- Cancelamento de agendamentos mediante justificativa.
- Registro de comparecimento e não comparecimento aos atendimentos.
- Vinculação dos atendimentos realizados aos respectivos registros de prontuário.
- Gerenciamento das solicitações de novos atendimentos, encerramento e reabertura.
- Aprovação ou recusa das solicitações mediante justificativa profissional.
- Consulta do histórico de agendamentos e solicitações.
- Reabertura de ciclos assistenciais interrompidos, respeitando as regras de acompanhamento.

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
- Vínculos com ciclo assistencial, matrícula, turma e encontro.
- Situação atual em relação ao tabagismo.
- Quantidade de cigarros consumidos por dia.
- Sintomas e observações clínicas.
- Orientações e encaminhamentos.

Os registros podem ser corrigidos mediante justificativa, preservando o conteúdo original e o histórico das alterações.

A plataforma permite consultar registros de ciclos ativos e finalizados, respeitando os vínculos assistenciais e as permissões de acesso.

O prontuário também disponibiliza:

- Histórico de interrupções e reaberturas dos ciclos assistenciais.
- Identificação da data e do profissional responsável pela interrupção.
- Identificação da origem da interrupção, quando registrada.
- Consulta do motivo apresentado pelo paciente e da justificativa profissional.
- Vinculação dos registros clínicos aos agendamentos de pós-tratamento.
- Preservação das informações de interrupções anteriores após a reabertura do acompanhamento.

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

Os registros são apresentados em gráficos que permitem acompanhar a evolução dos sintomas ao longo do tempo.

### Metas Personalizadas

Criação e gerenciamento de metas individuais relacionadas à cessação do tabagismo, com validação das informações fornecidas pelo paciente.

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

### Gestão de Enfermagem

- Gerenciamento unificado de pacientes, matrículas e acompanhamentos.
- Pesquisa por nome, e-mail, CPF e número da matrícula.
- Filtros por turma e situação cadastral ou assistencial.
- Gerenciamento de turmas, cronogramas e frequência.
- Identificação de turmas com e sem participantes.
- Ficha individual com informações cadastrais, clínicas e assistenciais.
- Consulta dos históricos de matrículas, cancelamentos, atendimentos e frequência.
- Gerenciamento dos ciclos assistenciais.
- Monitoramento dos indicadores da unidade.
- Gerenciamento dos agendamentos individuais de pós-tratamento.
- Centralização das solicitações assistenciais dos pacientes.
- Consulta do histórico de agendamentos, cancelamentos, interrupções e reaberturas.
- Identificação das solicitações pendentes de avaliação profissional.

### Gestão Administrativa

- Gerenciamento de usuários e profissionais de enfermagem.
- Cadastro e gerenciamento de UPAs.
- Gestão de turmas, matrículas e cronogramas.
- Consulta de informações cadastrais e indicadores.
- Controle e auditoria das operações administrativas.
- Monitoramento global das unidades vinculadas à plataforma.

### Notificações

Sistema interno de notificações relacionadas a:

- Matrículas e atualizações das turmas.
- Atendimentos clínicos e atualizações do prontuário.
- Alterações na situação assistencial.
- Registros diários de sintomas.
- Realização do teste de Fagerström.
- Definição e atualização de metas.
- Confirmação de acesso à plataforma.
- Agendamento, reagendamento e cancelamento de atendimentos de pós-tratamento.
- Solicitações de novos atendimentos, encerramento e reabertura.
- Aprovação, recusa e atualização das solicitações assistenciais.
- Reabertura de acompanhamentos interrompidos.
- Lembretes automáticos de atendimentos previstos para o dia seguinte.

Os lembretes de pós-tratamento são processados periodicamente pelo backend, com controle de envio para evitar notificações duplicadas.

O sistema também apresenta notificações visuais temporárias de sucesso, aviso e erro.

### Interface e Experiência do Usuário

- Interface responsiva para computadores, tablets e dispositivos móveis.
- Padronização visual dos modais e componentes de interação.
- Painéis laterais para consulta e gerenciamento de informações.
- Validação dinâmica de formulários.
- Pesquisa, filtros e indicadores nas áreas de gerenciamento.
- Estados de carregamento e retorno visual das operações.

---

## 📈 Dashboards, Indicadores e Relatórios

A plataforma disponibiliza painéis adaptados às responsabilidades de cada perfil de usuário.

### Paciente

- Situação assistencial atual.
- Informações sobre matrículas e próximos encontros.
- Frequência nas turmas.
- Resultado do teste de Fagerström.
- Evolução dos sintomas.
- Progresso das metas e economia estimada.
- Histórico de atendimentos clínicos.
- Informações sobre os próximos atendimentos de pós-tratamento.
- Consulta das solicitações assistenciais e suas respectivas situações.

### Enfermeira e Administrador

- Quantidade de pacientes, matrículas e turmas.
- Indicadores demográficos e de dependência à nicotina.
- Taxa de comparecimento aos encontros.
- Indicadores dos ciclos assistenciais.
- Distribuição dos acompanhamentos por situação.
- Quantidade e distribuição mensal dos atendimentos clínicos.
- Evolução clínica dos pacientes.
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
- Recuperação de senha com tokens temporários e de utilização única.
- Armazenamento do hash dos tokens de recuperação.
- Preservação da integridade dos registros clínicos e assistenciais.
- Proteção dos cronogramas vinculados a registros clínicos e de frequência.
- Rastreabilidade dos cancelamentos de matrículas.
- Controle de acesso aos agendamentos e solicitações conforme os vínculos assistenciais.
- Validação de conflitos de horários nos agendamentos.
- Preservação do histórico de cancelamentos e reagendamentos.
- Identificação dos responsáveis pelas decisões assistenciais.
- Preservação dos motivos e justificativas de interrupções anteriores.
- Controle de duplicidade no envio de lembretes automáticos.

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
| `matriculas` | Inscrições, situações e informações de cancelamento das matrículas. |
| `acompanhamentos` | Ciclos assistenciais, situações, datas, justificativas, origem da interrupção e vínculo com solicitações de encerramento. |
| `cronograma` | Encontros planejados e históricos das turmas. |
| `presencas` | Registros de frequência e observações dos encontros. |
| `sintomas_diarios` | Registros diários dos sintomas relatados pelos pacientes. |
| `notificacoes` | Mensagens, alertas e comunicados. |
| `turmas_concluidas` | Histórico das turmas encerradas. |
| `alunos_concluidos` | Histórico de participação dos pacientes nas turmas encerradas. |
| `prontuario_registros` | Atendimentos clínicos, orientações, encaminhamentos e correções. |
| `auditoria` | Histórico das operações auditadas. |
| `recuperacao_senha` | Hashes dos tokens de recuperação, validade e controle de utilização. |
| `agendamentos_pos_tratamento` | Agendamentos individuais, horários, situações, cancelamentos, reagendamentos, vínculos com prontuários e controle de lembretes. |
| `solicitacoes_pos_tratamento` | Solicitações de novos atendimentos, encerramento e reabertura, com motivos, situações e justificativas profissionais. |
| `interrupcoes_pos_tratamento` | Histórico das interrupções dos ciclos assistenciais reabertos, incluindo motivos, profissionais, origem e solicitações relacionadas. |

### Principais Relacionamentos

- Uma UPA pode possuir várias turmas, profissionais e acompanhamentos assistenciais.
- Um usuário pode possuir diversas matrículas e ciclos assistenciais ao longo do tempo.
- Uma matrícula pode originar um ciclo assistencial e possuir registros de frequência.
- Uma turma pode possuir diversos encontros em seu cronograma.
- Um acompanhamento pode possuir diversos registros de prontuário.
- Um acompanhamento pode permanecer ativo após o encerramento da turma de origem.
- Um profissional pode realizar diversos atendimentos clínicos.
- Um registro clínico pode referenciar um registro anterior para preservar o histórico de correções.
- As turmas encerradas preservam os vínculos históricos com matrículas, cronogramas e acompanhamentos.
- Um acompanhamento pode possuir diversos agendamentos de pós-tratamento.
- Um agendamento pode estar vinculado a um profissional e a um registro de prontuário.
- Um agendamento pode referenciar um agendamento anterior, preservando o histórico de reagendamentos.
- Um acompanhamento pode possuir diversas solicitações de pós-tratamento.
- Uma solicitação de novo atendimento pode estar vinculada ao agendamento correspondente.
- Um acompanhamento pode possuir diversos registros históricos de interrupção.
- Cada registro histórico de interrupção está vinculado à solicitação de reabertura correspondente.
- As interrupções podem manter a referência à solicitação de encerramento que as originou.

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
