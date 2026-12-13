# Checklist de entrega e critérios de aceite

**Atualizado em:** 13/12/2026  
**Branch de referência:** `main`

Este checklist separa apresentação pública, validação técnica e prontidão de release. Só marque um item como concluído quando houver arquivo, registro ou evidência verificável no repositório.

## 1. Apresentação pública

| ID | Critério de aceite | Evidência exigida | Estado |
|---|---|---|---|
| P01 | README apresenta objetivo, arquitetura, funcionamento e limitações sem alegações não comprovadas | `README.md` revisado | Concluído |
| P02 | Sete fotografias existem e estão referenciadas | Arquivos em `evidencias/fotos/` e links relativos | Publicadas; conferência visual final pendente |
| P03 | Vídeo público não expõe vozes de terceiros | MP4 derivado publicado e FFprobe sem stream de áudio | Pendente |
| P04 | Inventário corresponde aos arquivos publicados | `docs/inventario-midias.md` comparado à árvore Git | Conferido em 13/12/2026: 7 JPEGs e nenhum MP4 na branch |
| P05 | Equipe e atribuições não são inventadas | Cadastro institucional citado; atribuições não confirmadas omitidas | Concluído |
| P06 | Evidências existentes não são sobrescritas acidentalmente durante publicação | Script compara SHA-256 em colisões de nome, rejeita nomes duplicados no ZIP e interrompe se o conteúdo divergir | Revisão estática atualizada em 13/12/2026: valida caminhos do ZIP antes da extração, rejeita traversal/absolutos/streams alternativos/links simbólicos e arquivos fora de JPEG/MP4; compara SHA-256 e não sobrescreve conteúdo divergente. A implementação foi reescrita integralmente após detecção de corrupção/duplicação; agora também limita entradas e bytes descompactados, rejeita colisões de caminhos, valida assinatura JPEG, confere hash após cópia e tenta rollback antes do commit. Execução PowerShell pendente |

## 2. Firmware e documentação técnica

| ID | Critério de aceite | Evidência exigida | Estado |
|---|---|---|---|
| T01 | Firmware corresponde à versão aprovada pela equipe | Confirmação dos responsáveis | Pendente |
| T02 | Pinos, polaridades e parâmetros documentados correspondem ao código | Revisão cruzada README, hardware-base e firmware | Revisão estática realizada; confirmação física pendente |
| T03 | Limitações e riscos estão registrados | Revisão do firmware e decisões D01–D05 | Documentado |
| T04 | Decisões D01–D05 registradas/aprovadas antes de fechar hardware e mudança funcional | Registro com opção, responsável e data; D05 exige identificação física dos componentes e conexões | Pendente |
| T05 | Diagrama elétrico corresponde à montagem real | Modelos, tensões, correntes, bornes, fontes, conexões e proteções | Pendente; SVG atual é apenas lógico e foi explicitamente sinalizado como preliminar |
| T06 | Firmware compila para Arduino UNO | Log, versão da IDE/core e biblioteca DHT | Não executado |
| T07 | Ensaios T01–T14 têm resultados rastreáveis | Planilha, logs, fotos e identificação do setup | Não executado |
| T08 | Simulação Proteus reproduzível, se exigida | Projeto .pdsprj, versão, modelos, firmware e capturas | Arquivo não fornecido; não executado |

## 3. Segurança e privacidade

- [x] MP4 original com vozes de terceiros removido da branch pública.
- [ ] Original mantido sob guarda privada pela equipe.
- [ ] Derivado sem áudio verificado com FFprobe antes da publicação.
- [ ] Alimentação da bomba, corrente, tensão, relé, isolamento e proteção confirmados antes de energizar.
- [x] Esquema lógico identificado como preliminar e não utilizável como instrução elétrica definitiva.

## 4. Critérios para versão 1.0.0

A **entrega documental/apresentacional 1.0.0** só pode ser considerada quando P01–P05 estiverem concluídos, incluindo vídeo derivado ou decisão formal da equipe de não publicar vídeo.

A **versão tecnicamente validada 1.0.0** exige também T01–T07 concluídos e pendências de segurança resolvidas. Proteus (T08) só é obrigatório se a equipe/professor exigir simulação.

Não criar tag nem declarar validação técnica enquanto os critérios correspondentes estiverem pendentes. Ausência de equipamento, arquivo original, ambiente de compilação ou aprovação é bloqueio, não resultado presumido.

## 5. Próximas ações

1. Equipe disponibiliza o vídeo original em canal privado para gerar e verificar a cópia sem áudio.
2. Responsáveis confirmam o firmware aprovado e respondem D01–D05.
3. Equipe registra identificação elétrica e executa ensaios com dados brutos.
4. Conferir links, inventário, arquivos e evidências após cada atualização.
5. Avaliar tag e texto final de release somente após os gates.
