const pool = require('../config/database');

async function obterRelatorio(upaId = null) {
  const params = upaId === null ? [] : [upaId];
  const filtro = upaId === null ? '' : ' AND a.upa_id = ?';
  const [ciclos] = await pool.execute(`SELECT a.id, a.usuario_id, a.upa_id, a.status, a.origem_interrupcao, u.sexo, u.idade, m.escolaridade, m.score_fagestrom
    FROM acompanhamentos a JOIN usuarios u ON u.id = a.usuario_id LEFT JOIN matriculas m ON m.id = a.matricula_id WHERE 1=1 ${filtro}
    ORDER BY CASE WHEN a.status IN ('em_tratamento','pos_tratamento') THEN 0 ELSE 1 END, a.id DESC`, params);
  const [registros] = await pool.execute(`SELECT p.acompanhamento_id, p.situacao_tabagismo, p.cigarros_por_dia, p.data_atendimento
    FROM prontuario_registros p JOIN acompanhamentos a ON a.id = p.acompanhamento_id
    WHERE p.upa_id = a.upa_id AND p.data_atendimento <= CURDATE() AND NOT EXISTS (SELECT 1 FROM prontuario_registros c WHERE c.registro_anterior_id = p.id) ${filtro}
    ORDER BY p.data_atendimento DESC, p.id DESC`, params);
  const [agendas] = await pool.execute(`SELECT a.upa_id, g.status, COUNT(*) total FROM agendamentos_pos_tratamento g JOIN acompanhamentos a ON a.id = g.acompanhamento_id WHERE 1=1 ${filtro} GROUP BY a.upa_id,g.status`, params);
  const [solicitacoes] = await pool.execute(`SELECT a.upa_id, s.tipo, s.status, COUNT(*) total FROM solicitacoes_pos_tratamento s JOIN acompanhamentos a ON a.id = s.acompanhamento_id WHERE 1=1 ${filtro} GROUP BY a.upa_id,s.tipo,s.status`, params);
  const [interrupcoes] = await pool.execute(`SELECT a.upa_id, i.origem_interrupcao, COUNT(*) total FROM interrupcoes_pos_tratamento i JOIN acompanhamentos a ON a.id = i.acompanhamento_id WHERE 1=1 ${filtro} GROUP BY a.upa_id,i.origem_interrupcao`, params);
  const porCiclo = new Map();
  for (const r of registros) {
    if (!porCiclo.has(r.acompanhamento_id)) porCiclo.set(r.acompanhamento_id, []);
    porCiclo.get(r.acompanhamento_id).push(r);
  }
  const resumo = pessoas => {
    const r = {total: pessoas.length, fumando:0, reduzindo:0, recaida:0, sem_fumar:0, sem_informacao:0, em_tratamento:0, pos_tratamento:0, encerrado:0, interrompido:0, pares_consumo:0, consumo_inicial:0, consumo_atual:0};
    for (const p of pessoas) {
      const hist = porCiclo.get(p.id) || [];
      const atual = hist[0];
      const estado = atual?.situacao_tabagismo;
      r[['fumando','reduzindo','recaida','sem_fumar'].includes(estado) ? estado : 'sem_informacao']++;
      if (['em_tratamento','pos_tratamento','encerrado','interrompido'].includes(p.status)) r[p.status]++;
      const primeiro = hist[hist.length-1];
      if (hist.length > 1 && primeiro.cigarros_por_dia != null && atual.cigarros_por_dia != null) {
        r.pares_consumo++; r.consumo_inicial += Number(primeiro.cigarros_por_dia); r.consumo_atual += Number(atual.cigarros_por_dia);
      }
    }
    r.fumantes = r.fumando + r.reduzindo + r.recaida;
    r.com_informacao = r.total - r.sem_informacao;
    r.percentual_sem_fumar = r.com_informacao ? 100*r.sem_fumar/r.com_informacao : null;
    r.fora_pos = r.total-r.pos_tratamento;
    r.media_inicial = r.pares_consumo ? r.consumo_inicial/r.pares_consumo : null;
    r.media_atual = r.pares_consumo ? r.consumo_atual/r.pares_consumo : null;
    return r;
  };
  const unicos = rows => [...new Map(rows.slice().reverse().map(p => [p.usuario_id,p])).values()];
  const grupos = (rows, chave) => {
    const mapa = new Map();
    for (const p of rows) { const k = chave(p); if (!mapa.has(k)) mapa.set(k,[]); mapa.get(k).push(p); }
    return [...mapa].map(([categoria, ps]) => ({categoria,...resumo(ps)}));
  };
  const idade = p => p.idade == null || Number(p.idade)<0 ? 'Não informado' : p.idade<18 ? '0-17' : p.idade<30 ? '18-29' : p.idade<45 ? '30-44' : p.idade<60 ? '45-59' : '60 ou mais';
  const dependencia = p => p.score_fagestrom == null || Number(p.score_fagestrom)<0 || Number(p.score_fagestrom)>10 ? 'Não informado' : p.score_fagestrom<=2 ? 'Muito baixa' : p.score_fagestrom<=4 ? 'Baixa' : p.score_fagestrom<=5 ? 'Média' : p.score_fagestrom<=7 ? 'Elevada' : 'Muito elevada';
  const pessoas = unicos(ciclos);
  const resultado = {geral:resumo(pessoas), pos:resumo(pessoas.filter(p=>p.status==='pos_tratamento')), sexo:grupos(pessoas,p=>String(p.sexo||'Não informado')), idade:grupos(pessoas,idade), escolaridade:grupos(pessoas,p=>String(p.escolaridade||'Não informado')), dependencia:grupos(pessoas,dependencia), agendas, solicitacoes, interrupcoes, por_unidade:[]};
  if (upaId === null) {
    const [unidades] = await pool.execute('SELECT id, nome FROM upas ORDER BY nome');
    resultado.por_unidade = unidades.map(u=>({categoria:u.nome,...resumo(unicos(ciclos.filter(p=>p.upa_id===u.id)))}));
  }
  return resultado;
}
module.exports = { obterRelatorio };