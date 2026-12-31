# Central fiscal Brilhart — integração direta com SEFIN Nacional

Atualizado em 31/12/2026. O Flutter depende das Cloud Functions do **repositório [Tdk17/BancoBrilhart](https://github.com/Tdk17/BancoBrilhart)**. A documentação de implantação, configuração privada, perfis tributários, certificado e homologação está no arquivo `cloud/FISCAL_DEPLOY.md` do backend. O diretório `cloud/` que existe neste repositório Flutter contém a implementação histórica Focus e seus testes; **não implante esse diretório no Back4App e não use o exemplo Focus para novas emissões**. O backend BancoBrilhart é a única fonte de implantação fiscal.

## Fluxo
1. Produção → serviço concluído → Emitir / consultar NFS-e, ou central de Notas fiscais.
2. Selecionar serviço e perfil fiscal aprovado, conferir tomador, endereço, competência e local da prestação.
3. A revisão vem do backend e só pode ser enviada com o hash da revisão; o servidor usa valor do serviço cadastrado.
4. A SEFIN recebe a DPS assinada pelo servidor via mTLS, leiaute 1.02. Notas de homologação não têm validade fiscal. O resultado só se torna autorizado com retorno oficial verificável pelo backend.
5. Consultar situação; se o XML autorizado estiver arquivado, baixar XML. Chave de acesso e cópia para consulta ficam na nota. Em caso de cancelamento confirmado, baixar o XML do evento.
6. Cancelar exige um motivo fiscal (erro de emissão, serviço não prestado ou outros) e justificativa. Não reenviar uma tentativa incerta. Registro antigo Focus permanece histórico, nunca convertido automaticamente.

A API governamental de geração de DANFSe em PDF foi suspensa em 03/08/2026. O XML autorizado é o documento fiscal. Esta entrega não inventa um DANFSe: a impressão local de acordo com a NT008 é uma etapa adicional. Para notas antigas Focus, a interface mantém PDF se o backend disponibilizar.

## Contrato compatível
As rotas de Cloud Functions permanecem `v1-fiscal-config-get`, `-services-list`, `-invoices-list`, `-invoices-preview`, `-invoices-issue`, `-invoices-refresh`, `-invoices-cancel`, `-invoices-download`.
Campos novos enviados/recebidos:
- config: `provider: sefin`, `layoutVersion: 1.02`, `ready` e pendências.
- invoice: `provider`, `accessKey`, `canDownloadCancellationXml`, `eventsUnconfirmed`. O XML e a assinatura não são expostos na lista.
- cancel: `reasonCode` (1, 2 ou 9) e `reason`.
- download: `kind: cancel_xml` para evento confirmado, `xml` para NFS-e autorizada.

O Flutter jamais recebe o certificado, chave privada, senha, token ou payload bruto. Configuração e permissões são validadas no servidor. A lista continua compatível com a implantação anterior enquanto a troca é preparada, mas o novo backend deve ser implantado antes de habilitar a SEFIN. GitHub Pages publica somente o frontend.

## Teste
`flutter test test/fiscal_page_test.dart` (SDK Flutter atual do projeto): tela bloqueada sem configuração, tratamento da chave, motivo fiscal obrigatório e XML do cancelamento usando respostas simuladas. Não emite notas reais. Após PRs e Cloud Code, realizar homologação ponta a ponta com o CNPJ e certificado autorizados.

Fontes: [Documentação técnica NFS-e](https://www.gov.br/nfse/pt-br/biblioteca/documentacao-tecnica/documentacao-atual) • [NT008 DANFSe v1.03](https://www.gov.br/nfse/pt-br/biblioteca/documentacao-tecnica/rtc/nt-008-se-cgnfse-danfse-v1-03.pdf).
