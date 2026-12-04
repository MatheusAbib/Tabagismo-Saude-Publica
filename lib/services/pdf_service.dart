import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfService {
  static const _azul = PdfColor.fromInt(0xFF426E8C);
  static const _texto = PdfColor.fromInt(0xFF222222);
  static const _cinza = PdfColor.fromInt(0xFF555555);
  static const _borda = PdfColor.fromInt(0xFFD0D0D0);
  static const _fundo = PdfColor.fromInt(0xFFF2F2F2);

  static const _situacoes = <String, String>{
    'em_tratamento': 'Em tratamento',
    'pos_tratamento': 'Em pós-tratamento',
    'encerrado': 'Encerrados',
    'interrompido': 'Interrompidos',
  };

  static const _categorias = <String, String>{
    'fumando': 'Fumando',
    'reduzindo': 'Reduzindo',
    'sem_fumar': 'Sem fumar',
    'recaida': 'Recaída',
    'nao_informado': 'Não informado',
    'sem_registro': 'Sem registro',
  };

  static Future<void> gerarRelatorioDashboard(
    Map<String, dynamic> dados,
    String nomeEnfermeira,
    String nomeUPA,
  ) {
    return _gerar(
      stats: dados,
      responsavel: nomeEnfermeira,
      unidade: nomeUPA,
      administrador: false,
    );
  }

  static Future<void> gerarRelatorioDashboardCompleto(
    Map<String, dynamic> stats,
    Map<String, dynamic> evolucao,
    String nomeEnfermeira,
    String nomeUPA, {
    String? cpfResponsavel,
  }) {
    return _gerar(
      stats: stats,
      responsavel: nomeEnfermeira,
      unidade: nomeUPA,
      administrador: false,
      cpfResponsavel: cpfResponsavel,
    );
  }

  static Future<void> gerarRelatorioAdminDashboardCompleto(
    Map<String, dynamic> stats,
    Map<String, dynamic> evolucao,
    String nomeAdmin,
  ) {
    return _gerar(
      stats: stats,
      responsavel: nomeAdmin,
      unidade: 'Todas as unidades',
      administrador: true,
    );
  }

  static Map<String, dynamic> _map(dynamic value) {
    return value is Map ? Map<String, dynamic>.from(value) : {};
  }

  static List<Map<String, dynamic>> _lista(dynamic value) {
    return value is List ? value.whereType<Map>().map(_map).toList() : [];
  }

  static String _valor(dynamic value) {
    return value == null ? 'N/D' : value.toString();
  }

  static String _decimal(dynamic value) {
    final numero = double.tryParse('$value');

    return numero == null
        ? 'N/D'
        : numero.toStringAsFixed(1).replaceAll('.', ',');
  }

  static String _formatarCpf(String? cpf) {
    final numeros = (cpf ?? '').replaceAll(RegExp(r'\D'), '');

    if (numeros.length != 11) {
      return 'Não informado';
    }

    return '${numeros.substring(0, 3)}.${numeros.substring(3, 6)}.${numeros.substring(6, 9)}-${numeros.substring(9, 11)}';
  }

  static String _dois(int value) {
    return value.toString().padLeft(2, '0');
  }

  static String _data(DateTime data) {
    return '${_dois(data.day)}/${_dois(data.month)}/${data.year} '
        '${_dois(data.hour)}:${_dois(data.minute)}';
  }

  static String _mes(dynamic value) {
    final texto = _valor(value);
    final partes = texto.split('-');

    if (partes.length == 2 && partes[0].length == 4) {
      return '${partes[1]}/${partes[0]}';
    }

    return texto;
  }

  static pw.Widget _paragrafo(String texto) {
    return pw.Text(
      texto,
      style: const pw.TextStyle(fontSize: 9, color: _cinza, lineSpacing: 3),
    );
  }

  static pw.Widget _titulo(String texto) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 18, bottom: 9),
      child: pw.Text(
        texto,
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
          color: _texto,
        ),
      ),
    );
  }

  static pw.Widget _celula(
    String texto, {
    bool cabecalho = false,
    bool numerico = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 7),
      child: pw.Text(
        texto,
        textAlign: numerico ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 9,
          color: _texto,
          fontWeight: cabecalho ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _tabela(
    List<String> cabecalhos,
    List<List<String>> linhas, {
    double primeiraColuna = 2.6,
  }) {
    return pw.Table(
      border: pw.TableBorder(
        top: const pw.BorderSide(color: _borda, width: 0.5),
        bottom: const pw.BorderSide(color: _borda, width: 0.5),
        horizontalInside: const pw.BorderSide(color: _borda, width: 0.4),
      ),
      columnWidths: {
        0: pw.FlexColumnWidth(primeiraColuna),
        for (int i = 1; i < cabecalhos.length; i++)
          i: const pw.FlexColumnWidth(1),
      },
      children: [
        pw.TableRow(
          repeat: true,
          decoration: const pw.BoxDecoration(color: _fundo),
          children: [
            for (int i = 0; i < cabecalhos.length; i++)
              _celula(cabecalhos[i], cabecalho: true, numerico: i > 0),
          ],
        ),
        for (final linha in linhas)
          pw.TableRow(
            children: [
              for (int i = 0; i < linha.length; i++)
                _celula(linha[i], numerico: i > 0),
            ],
          ),
      ],
    );
  }

  static pw.Widget _indicadores(
    Map<String, dynamic> dados,
    Map<String, String> campos,
  ) {
    return _tabela(
      ['Indicador', 'Valor'],
      campos.entries.map((item) {
        return [item.value, _valor(dados[item.key])];
      }).toList(),
      primeiraColuna: 4,
    );
  }

  static pw.Widget _distribuicao(dynamic dados, String campo, String titulo) {
    final registros = _lista(dados);

    if (dados == null) {
      return _paragrafo('Informações indisponíveis.');
    }

    if (registros.isEmpty) {
      return _paragrafo('Nenhum registro encontrado.');
    }

    return _tabela(
      [titulo, 'Quantidade'],
      registros.map((item) {
        final categoria = item[campo]?.toString().trim();

        return [
          categoria == null || categoria.isEmpty ? 'Não informado' : categoria,
          _valor(item['total']),
        ];
      }).toList(),
    );
  }

  static pw.Widget _situacaoClinica(Map<String, dynamic> distribuicao) {
    if (distribuicao.isEmpty) {
      return _paragrafo('Indicadores clínicos indisponíveis.');
    }

    return _tabela(
      [
        'Situação clínica',
        'Tratamento',
        'Pós-trat.',
        'Encerrados',
        'Interromp.',
      ],
      [
        for (final categoria in _categorias.entries)
          [
            categoria.value,
            for (final situacao in _situacoes.keys)
              _valor(_map(distribuicao[situacao])[categoria.key]),
          ],
        [
          'Total de ciclos',
          for (final situacao in _situacoes.keys)
            _valor(_map(distribuicao[situacao])['total']),
        ],
        [
          'Com informação clínica',
          for (final situacao in _situacoes.keys)
            _valor(_map(distribuicao[situacao])['com_informacao']),
        ],
        [
          'Percentual sem fumar',
          for (final situacao in _situacoes.keys)
            _map(distribuicao[situacao])['percentual_sem_fumar'] == null
                ? 'N/D'
                : '${_decimal(_map(distribuicao[situacao])['percentual_sem_fumar'])}%',
        ],
      ],
      primeiraColuna: 2.2,
    );
  }

  static pw.Widget _mensalClinico(dynamic dados) {
    final registros = _lista(dados);

    if (dados == null) {
      return _paragrafo('Informações indisponíveis.');
    }

    if (registros.isEmpty) {
      return _paragrafo('Nenhum atendimento registrado no período.');
    }

    return _tabela(
      [
        'Mês',
        'Fumando',
        'Reduzindo',
        'Sem fumar',
        'Recaída',
        'Não inf.',
        'Total',
      ],
      registros.map((item) {
        return [
          _mes(item['mes']),
          _valor(item['fumando']),
          _valor(item['reduzindo']),
          _valor(item['sem_fumar']),
          _valor(item['recaida']),
          _valor(item['nao_informado']),
          _valor(item['total']),
        ];
      }).toList(),
      primeiraColuna: 1.1,
    );
  }

  static pw.Widget _comparativoUPAs(dynamic dados) {
    final unidades = _lista(dados);

    if (dados == null) {
      return _paragrafo('Comparativo indisponível.');
    }

    if (unidades.isEmpty) {
      return _paragrafo('Nenhuma unidade cadastrada.');
    }

    return _tabela(
      [
        'Unidade',
        'Pac.',
        'Trat.',
        'Pós',
        'Enc.',
        'Int.',
        'Atend.',
        'Base',
        'Sem fumar',
      ],
      unidades.map((item) {
        final percentual = item['percentual_sem_fumar'];

        return [
          _valor(item['upa_nome']),
          _valor(item['pacientes']),
          _valor(item['em_tratamento']),
          _valor(item['pos_tratamento']),
          _valor(item['encerrados']),
          _valor(item['interrompidos']),
          _valor(item['atendimentos']),
          _valor(item['com_informacao']),
          percentual == null ? 'N/D' : '${_decimal(percentual)}%',
        ];
      }).toList(),
      primeiraColuna: 3.5,
    );
  }

  static pw.Widget _quadroPessoas(dynamic dados) {
    final r = _map(dados);
    if (r.isEmpty) return _paragrafo('Informações indisponíveis.');
    return _indicadores(r, {
      'total': 'Pacientes distintos',
      'fumantes': 'Total com consumo de tabaco registrado',
      'fumando': 'Fumando',
      'reduzindo': 'Reduzindo o consumo',
      'recaida': 'Recaída registrada',
      'sem_fumar': 'Sem fumar',
      'sem_informacao': 'Sem situação clínica informada',
      'com_informacao': 'Base clínica conhecida',
      'em_tratamento': 'Em tratamento',
      'pos_tratamento': 'Em pós-tratamento',
      'fora_pos': 'Fora do pós-tratamento',
      'encerrado': 'Encerrados',
      'interrompido': 'Interrompidos',
    });
  }

  static pw.Widget _cruzamento(dynamic dados, String titulo) {
    return _tabela(
      [
        titulo,
        'Total',
        'Fumantes',
        'Sem fumar',
        'Sem info.',
        'Trat.',
        'Pós',
        'Recaída',
      ],
      _lista(dados)
          .map(
            (r) => [
              for (final k in [
                'categoria',
                'total',
                'fumantes',
                'sem_fumar',
                'sem_informacao',
                'em_tratamento',
                'pos_tratamento',
                'recaida',
              ])
                _valor(r[k]),
            ],
          )
          .toList(),
      primeiraColuna: 2.5,
    );
  }

  static pw.Widget _eventos(
    dynamic dados,
    List<String> chaves,
    List<String> titulos,
  ) {
    final totais = <String, int>{};
    for (final r in _lista(dados)) {
      final chave = chaves.map((k) => _valor(r[k])).join(' / ');
      totais[chave] =
          (totais[chave] ?? 0) + (int.tryParse('${r['total']}') ?? 0);
    }
    return _tabela(
      titulos,
      totais.entries.map((e) => [e.key, '${e.value}']).toList(),
    );
  }

  static Future<void> _gerar({
    required Map<String, dynamic> stats,
    required String responsavel,
    required String unidade,
    required bool administrador,
    String? cpfResponsavel,
  }) async {
    final pdf = pw.Document();
    final agora = DateTime.now();

    final relatorio = _map(stats['relatorioClinico']);
    if (relatorio.isEmpty)
      throw StateError(
        'Indicadores clínicos indisponíveis. Atualize os dados do painel.',
      );
    final indicadores = _map(stats['indicadoresAssistenciais']);
    final acompanhamentos = _map(indicadores['acompanhamentos']);
    final atendimentos = _map(indicadores['atendimentos']);
    final clinica = _map(stats['evolucaoClinica']);
    final distribuicao = _map(clinica['por_situacao_assistencial']);

    final abrangencia = administrador
        ? 'Todas as unidades'
        : unidade.trim().isNotEmpty
        ? unidade
        : (stats['upaNome'] ??
                  stats['nomeUPA'] ??
                  stats['upa_nome'] ??
                  'Unidade vinculada à enfermagem')
              .toString();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 34, 40, 34),
        maxPages: 100,
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _borda, width: 0.7)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'DESFUMO',
                style: pw.TextStyle(
                  fontSize: 15,
                  color: _azul,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Programa de apoio ao tabagismo',
                style: const pw.TextStyle(fontSize: 9, color: _cinza),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 9),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _borda, width: 0.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Desfumo | Uso institucional',
                style: const pw.TextStyle(fontSize: 8, color: _cinza),
              ),
              pw.Text(
                'Página ${context.pageNumber} de ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8, color: _cinza),
              ),
            ],
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 20),
          pw.Text(
            'Relatório técnico de indicadores',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
              color: _texto,
            ),
          ),
          pw.SizedBox(height: 5),
          _paragrafo(
            administrador
                ? 'Relatório administrativo consolidado'
                : 'Relatório assistencial da unidade',
          ),
          pw.SizedBox(height: 14),
          _paragrafo('Responsável: $responsavel'),
          if (!administrador)
            _paragrafo('CPF: ${_formatarCpf(cpfResponsavel)}'),
          _paragrafo('Abrangência: $abrangencia'),
          _paragrafo('Emissão: ${_data(agora)}'),
          _titulo('1. Indicadores gerais'),
          _indicadores(
            stats,
            administrador
                ? {
                    'totalUsuarios': 'Usuários cadastrados',
                    'totalEnfermeiras': 'Profissionais de enfermagem',
                    'totalMatriculas': 'Matrículas',
                    'totalUPAs': 'Unidades de atendimento',
                  }
                : {
                    'totalUsuarios': 'Usuários da unidade',
                    'totalEmEspera': 'Matrículas em espera',
                    'totalMatriculados': 'Matrículas confirmadas',
                    'totalCancelados': 'Matrículas canceladas',
                  },
          ),
          _titulo('1.1. Situação clínica e assistencial por pessoa'),
          _quadroPessoas(relatorio['geral']),
          _paragrafo(
            'Percentual sem fumar entre pacientes com informação clínica: ${_decimal(_map(relatorio['geral'])['percentual_sem_fumar'])}% (N/D quando não há base).',
          ),
          _titulo('1.2. Pós-tratamento'),
          _quadroPessoas(relatorio['pos']),
          _titulo('1.3. Consumo de cigarros por dia'),
          _tabela(
            ['Indicador', 'Valor'],
            [
              [
                'Pacientes com duas avaliações de consumo',
                _valor(_map(relatorio['geral'])['pares_consumo']),
              ],
              [
                'Média na primeira avaliação',
                _decimal(_map(relatorio['geral'])['media_inicial']),
              ],
              [
                'Média na última avaliação',
                _decimal(_map(relatorio['geral'])['media_atual']),
              ],
            ],
          ),
          _titulo('1.4. Perfil por sexo/gênero cadastrado'),
          _cruzamento(relatorio['sexo'], 'Sexo cadastrado'),
          _titulo('1.5. Perfil por faixa etária'),
          _cruzamento(relatorio['idade'], 'Faixa etária'),
          _titulo('1.6. Escolaridade e dependência à nicotina'),
          _cruzamento(relatorio['escolaridade'], 'Escolaridade'),
          pw.SizedBox(height: 8),
          _cruzamento(relatorio['dependencia'], 'Fagerström'),
          _titulo('1.7. Agendamentos de pós-tratamento'),
          _eventos(
            relatorio['agendas'],
            ['status'],
            ['Situação', 'Quantidade'],
          ),
          _titulo('1.8. Solicitações de pós-tratamento'),
          _eventos(
            relatorio['solicitacoes'],
            ['tipo', 'status'],
            ['Tipo / situação', 'Quantidade'],
          ),
          _titulo('1.9. Interrupções históricas de ciclos reabertos'),
          _eventos(
            relatorio['interrupcoes'],
            ['origem_interrupcao'],
            ['Origem', 'Quantidade'],
          ),
          if (administrador) ...[
            _titulo('1.10. Situação clínica por unidade'),
            _cruzamento(relatorio['por_unidade'], 'Unidade'),
          ],
          _paragrafo(
            'Base acumulada até a emissão: pacientes com ciclo assistencial. Seleciona-se um ciclo por pessoa, priorizando o ativo e depois o maior identificador. A situação clínica corresponde ao último registro válido desse ciclo. Fumantes inclui fumando, reduzindo e recaída. Recaída é a situação registrada, não uma incidência longitudinal. Os totais por unidade podem incluir a mesma pessoa em unidades diferentes.',
          ),
          _titulo('2. Acompanhamento assistencial'),
          _indicadores(acompanhamentos, {
            'total': 'Total de ciclos de acompanhamento',
            'pacientes': 'Pacientes distintos acompanhados',
            'em_tratamento': 'Em tratamento',
            'pos_tratamento': 'Em pós-tratamento',
            'encerrados': 'Acompanhamentos encerrados',
            'interrompidos': 'Acompanhamentos interrompidos',
          }),
          _titulo('3. Atendimentos registrados'),
          _indicadores(atendimentos, {
            'total': 'Total de atendimentos',
            'pacientes_atendidos': 'Pacientes distintos atendidos',
            'pos_tratamento': 'Atendimentos de pós-tratamento',
            'sem_vinculo': 'Atendimentos sem vínculo assistencial',
          }),
          _titulo('4. Situação clínica por acompanhamento'),
          _situacaoClinica(distribuicao),
          pw.SizedBox(height: 7),
          _paragrafo(
            'Classificação baseada no último registro clínico válido '
            'de cada ciclo de acompanhamento.',
          ),
          _titulo('5. Registros clínicos mensais'),
          _mensalClinico(clinica['registros_clinicos_mensais']),
          pw.SizedBox(height: 7),
          _paragrafo(
            'Período: mês corrente e onze meses anteriores. '
            'A tabela contabiliza atendimentos, não pacientes distintos.',
          ),
          _titulo('6. Perfil demográfico'),
          _indicadores(stats, {
            'maiores18': 'Maiores de 18 anos',
            'menores18': 'Menores de 18 anos',
          }),
          _titulo('6.1. Distribuição por sexo'),
          _distribuicao(stats['distribuicaoSexo'], 'sexo', 'Sexo'),
          _titulo('6.2. Escolaridade'),
          _distribuicao(
            stats['distribuicaoEscolaridade'],
            'escolaridade',
            'Escolaridade',
          ),
          _titulo('7. Indicadores de saúde'),
          _tabela(
            ['Indicador', 'Valor'],
            [
              ['Usuários com câncer', _valor(stats['usuariosComCancer'])],
              [
                'Usuários com doença cardiovascular',
                _valor(stats['usuariosComCardiovascular']),
              ],
              [
                'Pontuação média de Fagerström',
                _decimal(stats['mediaScoreFagestrom']),
              ],
            ],
            primeiraColuna: 4,
          ),
          _titulo('8. Matrículas por ano'),
          _tabela(
            ['Ano', 'Quantidade'],
            _lista(stats['matriculasPorAno']).map((item) {
              return [_valor(item['ano']), _valor(item['total'])];
            }).toList(),
          ),
          if (_lista(stats['matriculasPorAno']).isEmpty)
            _paragrafo('Nenhum dado mensal disponível.'),
          if (administrador) ...[
            _titulo('9. Comparativo por unidade'),
            _comparativoUPAs(stats['comparativoUPAs']),
            pw.SizedBox(height: 8),
            _paragrafo(
              'Pac.: pacientes distintos; Trat.: ciclos em tratamento; '
              'Pós: ciclos em pós-tratamento; Enc.: ciclos encerrados; '
              'Int.: ciclos interrompidos; Atend.: atendimentos válidos; '
              'Base: ciclos com informação clínica disponível.',
            ),
            pw.SizedBox(height: 6),
            _paragrafo(
              'O percentual sem fumar utiliza a base clínica como '
              'denominador. Pacientes atendidos em unidades diferentes '
              'podem ser contabilizados em mais de uma unidade.',
            ),
          ],
          _titulo(
            administrador
                ? '10. Notas metodológicas'
                : '9. Notas metodológicas',
          ),
          _paragrafo(
            '1. Os indicadores assistenciais contabilizam ciclos de '
            'acompanhamento. Uma pessoa pode possuir mais de um ciclo '
            'ao longo do tempo.',
          ),
          pw.SizedBox(height: 6),
          _paragrafo(
            '2. Os totais de pacientes distintos contabilizam cada '
            'pessoa uma única vez dentro da abrangência do relatório.',
          ),
          pw.SizedBox(height: 6),
          _paragrafo(
            '3. Os registros substituídos por correções não integram '
            'a contagem de atendimentos válidos.',
          ),
          pw.SizedBox(height: 6),
          _paragrafo(
            '4. O percentual sem fumar considera exclusivamente '
            'acompanhamentos com situação clínica informada. '
            'Não representa uma taxa de sucesso terapêutico.',
          ),
          pw.SizedBox(height: 6),
          _paragrafo(
            '5. A conclusão de uma turma e o encerramento assistencial '
            'não comprovam, isoladamente, a cessação do tabagismo.',
          ),
          pw.SizedBox(height: 6),
          _paragrafo(
            '6. N/D significa informação indisponível. '
            'O valor zero representa ausência de ocorrências '
            'quando o indicador está disponível.',
          ),
          pw.SizedBox(height: 6),
          _paragrafo(
            '7. Fonte: registros administrativos e assistenciais '
            'do sistema Desfumo.',
          ),
        ],
      ),
    );

    final tipo = administrador ? 'administrativo' : 'assistencial';
    final dataArquivo =
        '${agora.year}-${_dois(agora.month)}-${_dois(agora.day)}';

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'desfumo_relatorio_${tipo}_$dataArquivo.pdf',
    );
  }
}
