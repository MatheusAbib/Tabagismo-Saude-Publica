const https = require('https');

async function enviarEmail(destinatario, assunto, htmlContent) {
  const apiKey = process.env.BREVO_API_KEY;
  const remetente = process.env.BREVO_SENDER_EMAIL;

  if (!apiKey || !remetente) {
    throw new Error('Brevo não configurado');
  }

  const payload = JSON.stringify({
    sender: {
      name: process.env.BREVO_SENDER_NAME || 'Desfumo',
      email: remetente
    },
    to: [{ email: destinatario }],
    subject: assunto,
    htmlContent
  });

  return new Promise((resolve, reject) => {
    const request = https.request({
      hostname: 'api.brevo.com',
      path: '/v3/smtp/email',
      method: 'POST',
      headers: {
        'api-key': apiKey,
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(payload)
      }
    }, response => {
      response.resume();

      response.on('end', () => {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          resolve();
        } else {
          reject(new Error(`Brevo HTTP ${response.statusCode}`));
        }
      });

      response.on('error', reject);
    });

    request.setTimeout(15000, () => {
      request.destroy(new Error('Tempo limite do Brevo excedido'));
    });

    request.on('error', reject);
    request.end(payload);
  });
}

async function enviarRecuperacaoSenha(email, token) {
  const url = new URL(process.env.FRONTEND_URL);
  url.hash = '';
  url.search = '';
  url.searchParams.set('recuperarSenha', token);

  const link = url.toString().replace(/&/g, '&amp;').replace(/"/g, '&quot;');

  const html = `
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
</head>
<body style="margin:0;background:#FAF8F3;font-family:Arial,sans-serif;color:#333333;">
<table role="presentation" width="100%" cellspacing="0" cellpadding="0">
<tr>
<td align="center" style="padding:32px 16px;">
<table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:560px;background:#FFFDF9;border:1px solid #E4E0D6;border-radius:20px;overflow:hidden;">
<tr>
<td style="background:#426E8C;padding:30px;color:#FFFFFF;">
<div style="font-size:34px;font-weight:bold;letter-spacing:-1px;">DESFUMO</div>
<div style="font-size:13px;margin-top:6px;">Programa de combate ao tabagismo</div>
</td>
</tr>
<tr>
<td style="padding:32px;">
<div style="font-size:11px;font-weight:bold;letter-spacing:2px;color:#426E8C;">SEGURANÇA DA CONTA</div>
<h1 style="font-size:26px;line-height:1.3;margin:12px 0 20px;">Redefinição de senha</h1>
<p style="font-size:15px;line-height:1.7;color:#667078;">Recebemos uma solicitação para redefinir a senha da sua conta no Desfumo.</p>
<p style="font-size:15px;line-height:1.7;color:#667078;">Utilize o botão abaixo para cadastrar uma nova senha.</p>
<table role="presentation" cellspacing="0" cellpadding="0" style="margin:26px 0;">
<tr>
<td bgcolor="#426E8C" style="border-radius:10px;">
<a href="${link}" style="display:inline-block;padding:16px 26px;color:#FFFFFF;text-decoration:none;font-size:14px;font-weight:bold;">Redefinir minha senha</a>
</td>
</tr>
</table>
<div style="background:#E1EDF6;border-radius:10px;padding:16px;font-size:13px;line-height:1.6;color:#355C78;">
Este link é válido por 30 minutos e pode ser utilizado apenas uma vez.
</div>
<p style="font-size:13px;line-height:1.7;color:#667078;margin-top:24px;">Se você não solicitou a recuperação de senha, ignore este e-mail. Sua senha permanecerá inalterada.</p>
</td>
</tr>
<tr>
<td style="padding:22px 32px;border-top:1px solid #E4E0D6;color:#667078;font-size:12px;line-height:1.6;">
<strong style="color:#333333;">Desfumo</strong><br>
Mensagem automática. Não responda a este e-mail.
</td>
</tr>
</table>
</td>
</tr>
</table>
</body>
</html>`;

  await enviarEmail(email, 'Redefinição de senha — Desfumo', html);
}

module.exports = { enviarRecuperacaoSenha };