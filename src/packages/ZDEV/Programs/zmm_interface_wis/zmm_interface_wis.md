# ZMM_INTERFACE_WIS — Documento de Entendimento (AS-IS)

> Documento gerado a partir da análise estática de
> [`zmm_interface_wis.abap`](./zmm_interface_wis.abap) (4.953 linhas) e dos objetos de
> dicionário em `src/packages/ZDEV/DictionaryObjects/dictionary`.
>
> **Finalidade:** servir de base para a aplicação de melhorias e boas práticas de
> desenvolvimento ABAP. Este documento descreve o estado atual (AS-IS), sem propor
> alterações de comportamento.

---

## Sumário

1. [Identificação](#1-identificação)
2. [Objetivo de negócio](#2-objetivo-de-negócio)
3. [Arquitetura da integração](#3-arquitetura-da-integração)
4. [Modelo de dados](#4-modelo-de-dados)
5. [Entrada / tela de seleção](#5-entrada--tela-de-seleção)
6. [Fluxo de execução](#6-fluxo-de-execução)
7. [Regras de negócio detalhadas](#7-regras-de-negócio-detalhadas)
8. [Objetos chamados](#8-objetos-chamados)
9. [Estruturas internas principais](#9-estruturas-internas-principais)
10. [Tratamento de erros e logs](#10-tratamento-de-erros-e-logs)
11. [Pontos de atenção (AS-IS)](#11-pontos-de-atenção-as-is)
12. [Backlog de melhorias proposto](#12-backlog-de-melhorias-proposto)
13. [Informações pendentes (extrair do SAP ECC)](#13-informações-pendentes-extrair-do-sap-ecc)
14. [Glossário](#14-glossário)

---

## 1. Identificação

| Item | Valor |
|---|---|
| Programa | `ZMM_INTERFACE_WIS` |
| Tipo | Report clássico (`REPORT zmm_interface_wis MESSAGE-ID zmm`) |
| Package | `ZDEV` |
| Módulo funcional | MM / Recebimento de Mercadorias (Inbound) |
| Objetivo | Processar as quantidades conferidas no WIS (WMS) e conciliar com Remessa (VL) / Pedido de Compra (PO) / Contrato |
| Origem | Copyright 2014, @NETSHOES |
| Execução | Job em background (periódico) + execução manual pelo monitor de log (com `S_VBELN` preenchido) |
| Transações chamadas | `VL32N` (via BDC / `SAPMV50A`), BAPIs de PO / Contrato / Remessa |

### 1.1 Cabeçalho de modificações (histórico)

| Versão | Data | CH | Descrição |
|---|---|---|---|
| Criação | 21/07/2014 | — | Processamento dos dados conferidos pelo WIS |
| 0001 | 29/10/2014 | Perdas e Ganhos | Marcação de `gt_diff` (ganho/perda por item) |
| 0002 | 16/11/2017 | FI-1364 | Correções no processo de notas fiscais de entrada; rollback/log em `ZTBNFE026`; tratamento de retorno da BAPI de remessa |
| 0003 | 19/04/2018 | FI-1364 | Melhoria na lógica "avô → pai" (split do material em 4 partes) |
| 0004 | 09/05/2018 | Projeto NFe 4.0 | Tratativas DFAB (data de fabricação do lote) |

---

## 2. Objetivo de negócio

O WIS (WMS) confere fisicamente o material recebido. O SAP envia a remessa agendada
(`ZIMPRECEBHEADER` / `ZIMPRECEBITEM`) ao WIS, e o WIS devolve a **quantidade contada**
(`ZMENGECONT`). Este programa:

1. Lê as remessas com `ZSTATUSENVIOSAP = 'X'` e `ZSTATUSRETORNOSAP = ''` (pendentes de retorno);
2. Consulta o WIS (via classe `ZCL_INTERF_WIS`) para obter as quantidades contadas;
3. Ajusta a **remessa** (quantidade no item) — via `VL32N` (BDC) ou BAPI;
4. Ajusta o **pedido de compra** e o **contrato** quando a quantidade recebida difere da pedida
   (`BAPI_PO_CHANGE` / `BAPI_CONTRACT_CHANGE`);
5. Registra faltas/sobras (`ZTBNFE011`) e erros (`ZIMPLOG`, `ZTBNFE026`);
6. Devolve ao WIS/PI o resultado do processamento (`ZFNFE002` remoto + `update_wis_ob`);
7. Dispara a **movimentação de estoque** para o sistema de estoque (Freedom/Abacos) via `ZFMM020`;
8. Opcionalmente envia dados de recebimento ao **POF** (`ZTBMM154` / `ZTBMM154_ITEM` e `ZTBPRT038`).

---

## 3. Arquitetura da integração

```mermaid
flowchart LR
  subgraph WIS["WIS / WMS"]
    W1[Contagem física]
  end

  subgraph ECC["SAP ECC (ZDEV)"]
    P[ZMM_INTERFACE_WIS]
    H[(ZIMPRECEBHEADER)]
    I[(ZIMPRECEBITEM)]
    L[(ZIMPLOG)]
    D[(ZTBNFE011)]
    E[(ZTBNFE026)]
    M[(ZTBNFE038)]
    S[(ZTBNFE009)]
    POF[(ZTBMM154 / ZTBPRT038)]
  end

  subgraph NFEIN["Sistema NFE_IN (destino RFC - TVARVC ZNFE_IN_DESTINATION)"]
    F6[ZFNFE006 - assignment PO x XML]
    F2R[ZFNFE002 - atualiza fluxo PI]
  end

  subgraph ESTOQ["Sistema de Estoque (Freedom / Abacos)"]
    PR[Proxy ZESTOQ_CO_ESTOQUE_MOVIMENTACAO]
  end

  P -->|"ZCL_INTERF_WIS->ler_wis"| W1
  P -->|"ZCL_INTERF_WIS->update_wis_ob"| W1
  P <--> H
  P <--> I
  P --> L
  P --> D
  P --> E
  P --> M
  P --> S
  P --> POF
  P -->|"RFC DESTINATION"| F6
  P -->|"RFC DESTINATION"| F2R
  P -->|"ZFMM020 (local)"| PR
  P -->|"BDC VL32N / BAPI_INB_DELIVERY_CHANGE"| ECC
  P -->|"BAPI_PO_CHANGE / BAPI_CONTRACT_CHANGE"| ECC
```

### 3.1 Ponto-chave: nomes reutilizados entre sistemas

O mesmo nome de função é usado de duas formas distintas (local x remoto), o que é uma
armadilha importante para quem for dar manutenção:

| Objeto | Uso local | Uso remoto (`DESTINATION vl_destino`) |
|---|---|---|
| `ZFNFE002` | `I_EBELN/I_EBELP` → impostos (`E_IPI`, `E_C_IMPOSTO`, `E_ICMS_ST`, `E_PERC_RED`, …) — implementado em `src/.../zfnfe002/zfnfe002.abap` | Tabelas `T_RECEBIMENTO`, `T_ATUALIZAR`, `T_EXCLUIR`, `T_INCLUIR` → atualiza o fluxo no PI/GRC |
| `ZFNFE006` | retorna CFOP gratuito (`T_CFOP_GRAT`) — lê `TVARVC ZNFE_IN_CFOP_PED_GRAT` | Retorna o *assignment* PO↔XML (`T_ASSIGN`) e o XML (`T_SMUM_XMLTB`) |

---

## 4. Modelo de dados

### 4.1 Tabelas Z do processo

| Tabela | Descrição | Papel no programa |
|---|---|---|
| `ZIMPRECEBHEADER` | Cabeçalho de recebimento (SAP x WIS) | Fonte principal. `ZSTATUSENVIOSAP='X'` = enviado; `ZSTATUSRETORNOSAP='X'` = processado. `ZNFE10` = processo NFe 1.0; `ZRECEB_REAL` = remessa real (VL) quando há "remessa espelho"; `NOVO_POF` = dispara envio ao POF |
| `ZIMPRECEBITEM` | Itens de remessa (SAP x WIS) | `ZMENGE` = qtd agendada; `ZMENGECONT` = qtd contada no WIS; `NLOTE`, `DVAL`, `DFAB`, `DT_ADDROW`, `EAN_MASTER`, `QT_FALTANTE`, `QT_AVARIADA` |
| `ZIMPLOG` | Log de erros da interface SAP x WIS | Log por remessa (`ZRECEBIMENTO` + `ZLOGERRO` 120 char) |
| `ZTBNFE011` | Armazena informação para transferência de estoque | Faltas/sobras (`NFENUM/SERIE/CNPJ/EBELN/MATNR/MENGE/WERKS/LGORT/LOTE_FALTA`) |
| `ZTBNFE026` | Log de erros estorno recebimento retorno WIS | Log de mensagens de retorno das BAPIs (remessa e PO) |
| `ZTBNFE038` | Cadastro Fornecedor x Centro – Lote | Define se o recebimento usa **processo de lote** (controle de lote por fornecedor/centro) |
| `ZTBNFE009` | Determinação CST e CFOP | Atualizado com `PERC_RED` ao incluir novos itens no PO |
| `ZTBMM026` | Código de material por código de fornecedor | De/para `STCD1 + MATNR → MATNR_FORN` (material "pai") |
| `ZTBMM033` | Cadastro tipo de movimento – sistema estoque | De/para `BWART + BSART + WERKS → MTYPE/ALMOX/DIRECAO` |
| `ZTBMM034` | Log interface PI – sistema estoque | Payload enviado ao estoque (`ZFMM020`) |
| `ZTBMM154` / `ZTBMM154_ITEM` | Envio de dados do recebimento ao POF | Cabeçalho/Item do POF |
| `ZTBPRT038` | Confirmação recebimento POF – cabeçalho | `DATA_RECEB` atualizada com `DT_ADDROW` do WIS |
| `TVARVC` | Parâmetros | `ZNFE_IN_DESTINATION` (destino RFC), `ZLOTE_FALTANTE` (lote para faltas), `ZNFE_IN_CFOP_PED_GRAT` (usado em `ZFNFE006`) |

### 4.2 Tabelas SAP padrão

| Tabela | Uso |
|---|---|
| `LIKP` / `LIPS` | Remessa: fornecedor (`LIFNR`), centro (`WERKS`), pedido/item (`VGBEL`/`VGPOS`), material |
| `EKKO` / `EKPO` | Pedido de compra: `BSART`, `LIFNR`, `KNUMV`, `KONNR`/`KTPNR` (contrato), `MENGE`, `WERKS`, `LGORT`, `NETPR`, `PEINH` |
| `EKET` | Histórico de remessas do PO: `MENGE`, `WEMNG` → quantidade pendente |
| `KONV` | Condições (`KNUMV/KPOSN/KSCHL/KWERT`) — usado em `ITEM_MAIS` |
| `MSEG` / `MKPF` | Documento de material gerado pela remessa (base do envio ao estoque) |
| `MBEW` | Custo padrão (`STPRS`) para o payload de estoque |
| `LFA1` | CNPJ do fornecedor (`STCD1`) |
| `MARA` / `MARC` | Unidade (`MEINS`), controle de lote (`XCHPF`) |

---

## 5. Entrada / tela de seleção

```abap
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE text-s01.
SELECT-OPTIONS: s_vbeln FOR likp-vbeln.   " Recebimento
PARAMETERS    : p_idproc AS CHECKBOX.     " Ler WIS IdProcessado = 'S'
PARAMETERS    : p_teste  AS CHECKBOX MODIF ID m1.
SELECTION-SCREEN END OF BLOCK b1.
```

| Parâmetro | Efeito |
|---|---|
| `S_VBELN` | Vazio → seleciona **todos** os pendentes (`ZSTATUSENVIOSAP='X' AND ZSTATUSRETORNOSAP=''`). Preenchido → seleciona exatamente essas remessas (modo monitor de log / reprocessamento) |
| `P_IDPROC` | Define `VL_N = 'S'` (lê WIS com `IdProcessado='S'`, isto é, já processado no WIS) ou `'N'` |
| `P_TESTE` | Simula a leitura do WIS usando o próprio `ZIMPRECEBITEM` (`ZMENGE → ZMENGECONT`) e **não** chama o WIS. **Desabilitado quando `SY-SYSID = 'EP1'` (produção)** |

> A lógica de desabilitação do `P_TESTE` está no `INITIALIZATION` via `LOOP AT SCREEN`
> (`MODIF ID m1`), com `SY-SYSID` *hard-coded*.

---

## 6. Fluxo de execução

### 6.1 Preparação comum (`START-OF-SELECTION`)

1. Define `VL_N` conforme `P_IDPROC`.
2. Lê `TVARVC`: `ZNFE_IN_DESTINATION` → `VL_DESTINO`; `ZLOTE_FALTANTE` → `VL_LOTE_FALTANTE`.
3. Seleciona `ZIMPRECEBHEADER` (pendentes ou por `S_VBELN`). `CHECK sy-subrc = 0`.
4. **Bloqueia** cada header com `ENQUEUE_EZIMPRECEBHEADER` (modo `E`).
   > ⚠️ Se **qualquer** registro estiver bloqueado → `VL_EXIT = 'X'` e o programa **encerra inteiro**.
5. Seleciona `ZIMPRECEBITEM` (`FOR ALL ENTRIES` em `GT_HD`), remove `ZMENGE = 0`, ordena.
6. Converte materiais com `CONVERSION_EXIT_MATN1_INPUT`.
7. `CREATE OBJECT GO_WIS` (`ZCL_INTERF_WIS`).
8. Separa o universo de processamento:
   * `GT_HD` → recebimentos processados **no ECC** (`ZNFE10` vazio);
   * `GT_HD_NFE10` → recebimentos do fluxo **NFe 1.0** (`ZNFE10 = 'X'` **e** `ZRECEB_REAL` preenchido).

### 6.2 Fase A — recebimentos processados no ECC

```
PARA CADA header em GT_HD:
  ├─ ler_wis( 'IMP', idprocessado='S' )  → fallback ler_wis( 'MDI', 'S' )
  │    └─ exceção ZCX_INTERF_WIS → log TEXT-E01 e CONTINUE
  ├─ LIKP→LIFNR ; LIPS→WERKS
  ├─ SELECT ZTBNFE038 (LIFNR + WERKS)
  │
  ├─ [ZTBNFE038 ENCONTRADO] → processo de LOTE
  │    ├─ atualiza_zimprecebitem
  │    ├─ p/ cada item do WIS: incluir_item_lote( qtd_cont, NLOTE, DVAL, DFAB )
  │    ├─ itens que sobraram em GT_ITENS_AUX → falta com lote ZLOTE_FALTANTE
  │    ├─ BDC VL32N (SAPMV50A / OKCODE =WABU_T)
  │    └─ erro → ZIMPLOG ; sucesso → header.ZSTATUSRETORNOSAP='X',
  │              DELETE ZIMPLOG, COMMIT, envia_wis( remessa )
  │
  └─ [ZTBNFE038 NÃO ENCONTRADO] → conciliação por quantidade
       ├─ p/ cada item do WIS: se ZMENGECONT <> ZMENGE → GT_DIFF (ganho/perda, CH 0001)
       ├─ incluir_item( item, qtd )  → BDC sem lote
       ├─ BDC VL32N → mesmo tratamento de erro/sucesso
       └─ (ajustar_ganhos está COMENTADO — código morto desde a CH 0001)

MODIFY ZIMPLOG FROM TABLE GT_LOG. COMMIT WORK.
```

### 6.3 Fase B — recebimentos NFe 1.0

#### Pré-processamento (uma vez para todo o pacote)

1. `LIPS` por `ZRECEB_REAL` → `GT_LIPS`.
2. **Trava de reprocessamento:** se dois headers apontarem para o mesmo pedido (`TI_RECEB_PEDIDO`),
   o segundo é **removido** nesta execução (será processado na próxima).
3. `GT_LIPS_AUX` (único por `VGBEL`) → `EKPO` (`GT_EKPO`).
4. `EKPO` dos contratos (`KONNR`) → `GT_EKPO_BO`; `EKKO` → `TI_EKKO_BO`.
5. Para cada header: **RFC `ZFNFE006`** (`I_RECEBIMENTO = ZRECEB_REAL`) → `TI_ASSIGNED` (PO/item) + `TI_XML_DATA`.
   Para cada *assignment*: converte material, remove o 4º segmento (`SPLIT` em 4 partes,
   `CONCATENATE` 1..3) → `WA_PAI-MATNR_FORN` e alimenta `GT_PAI`
   (de/para CNPJ + material SAP → material fornecedor/pai).
   Também alimenta `GT_PAI` com todos os itens de `GT_ITENS`.
6. `EKKO` (`EBELN/KNUMV`) → `TI_EKKO`; `KONV` → `TI_KONV`; `EKET` → `TI_EKET` → `TI_ENTREGUE`
   (`QTD_PEN = MENGE - WEMNG`) e **sobrescreve `GT_EKPO-MENGE` com a quantidade pendente**.

#### Processamento por header

```
PARA CADA header em GT_HD_NFE10:
  ├─ SE P_TESTE = '' :
  │    ler_wis('FOR', VL_N) → ler_wis('FOR','S') → ler_wis('MDN', VL_N)
  │    se vazio → ler_wis('IMP', VL_N) → ler_wis('MDI', VL_N)
  │    exceção/vazio → log TEXT-E03 / TEXT-E04 + TI_RECEB_SEM_CONT + CONTINUE
  └─ SENÃO: lê ZIMPRECEBITEM e move ZMENGE → ZMENGECONT
  ├─ Validações:
  │    • quantidade fracionada (FRAC(ZMENGECONT)) → erro
  │    • Σ ZMENGECONT > Σ ZMENGE do recebimento → erro
  ├─ GT_RECEBIMENTO += header
  ├─ agrupa_materiais (por recebimento + material + lote)
  ├─ atualiza_zimprecebitem
  ├─ se NOVO_POF → enviar_informacoes_pof + f_atualizar_data_recebimento
  └─ GT_INT_AUX += GT_INT (após conversão MATN1)
```

#### Consolidação e conciliação

1. `GT_TOT_PAI` / `TI_TOT_LOTE`: total **enviado** por recebimento (`TOTAL_ORIG`).
2. Percorre `GT_INT_AUX` (retorno WIS) acumulando `TOTAL_RET`; materiais que **não** estavam
   em `GT_ITENS` vão para `GT_ITEM_MAIS`.
3. Para cada `GT_RECEBIMENTO`:
   * `BAPI_INB_DELIVERY_CHANGE` com `DLV_DEL='X'` → **exclui a remessa** antes de recriar;
   * `COMMIT` ou gravação de log em `ZTBNFE026` (ignorando `VL-302`);
   * `READ LIPS` → `SELECT EKKO BSART/LIFNR`:
     * `BSART = 'ZMP'` (importação) → **`processo_importacao`**;
     * `ZTBNFE038` **não cadastrado** → **conciliação via BAPI**;
     * `ZTBNFE038` cadastrado → **`processo_lote`**.
4. Conciliação via BAPI: compara `WA_TOT_PAI-TOTAL_ORIG` vs `TOTAL_RET` (3 cenários) e monta:
   * `TI_POITEM` / `TI_POITEMX` (+ `TI_POCOND` / `TI_POCONDX` — RB00 desconto, ZDSP frete, PBXX preço);
   * `TI_ITEM_BO` / `TI_ITEMX_BO` + `TI_EKKO_BO-KTWRT` (contrato);
   * `TI_ATUALIZAR`, `TI_EXCLUIR`, `TI_DIF`;
   * `PERFORM item_mais` (itens recebidos a mais).
5. Executa `BAPI_CONTRACT_CHANGE` e `BAPI_PO_CHANGE` com `BAPI_TRANSACTION_COMMIT` / `ROLLBACK`
   e log em `ZTBNFE026`.
6. Ao final do pacote: **RFC `ZFNFE002`** com `T_RECEBIMENTO` / `T_ATUALIZAR` / `T_EXCLUIR` / `T_INCLUIR`;
   para cada remessa confirmada → `ZSTATUSRETORNOSAP='X'` + `GO_WIS->UPDATE_WIS_OB`.
7. `DEQUEUE_EZIMPRECEBHEADER` para todos os headers (Fase A e B).

---

## 7. Regras de negócio detalhadas

### 7.1 Tipos de nota no WIS (`ZTPNOTA`)

| Código | Significado | Onde |
|---|---|---|
| `IMP` | Importação | Fase A e fallback Fase B |
| `MDI` | Importação Midway | Fase A e fallback Fase B |
| `FOR` | Nota Fiscal de Fornecedor | Fase B (principal) |
| `MDN` | Midway Nacional | Fase B |
| `ZIDPROCESSADO` | `'N'` = não processado / `'S'` = reprocessamento | parâmetro `P_IDPROC` |

### 7.2 Material fornecedor x material SAP (item "pai")

O WIS/XML trabalha com o código do fornecedor; o SAP, com o código interno.
`GT_PAI` (`ZTBMM026`) faz o de/para por `STCD1 (CNPJ) + MATNR → MATNR_FORN`.
O `MATNR_FORN` é derivado do material formatado removendo o **4º segmento**
(CH 0003: `SPLIT ... INTO 4` e concatena 1–3), agrupando variações "filhas" sob o mesmo "pai".
Essa chave é usada para consolidar totais enviados/recebidos e decidir sobras.

### 7.3 Processo de lote vs. conciliação (`ZTBNFE038`)

* **Fornecedor/Centro cadastrado em `ZTBNFE038`** → o recebimento exige controle de lote:
  a quantidade é lançada **por lote** via BDC `VL32N` (telas `4104 → 1000 → 0111 → 3000`),
  com `VFDAT` (validade) e `HSDAT` (fabricação, *default* = validade − 1080 dias — CH 0004).
  Itens sem contagem recebem o lote `ZLOTE_FALTANTE`.
* **Não cadastrado** → conciliação apenas por quantidade (BDC `LIPSD-G_LFIMG(01)` na Fase A;
  BAPI na Fase B).

### 7.4 Matriz de decisão do `FORM item_mais`

Executado para materiais que retornaram do WIS mas **não** estavam na remessa enviada.
Compara `TOTAL_ORIG` × `TOTAL_RET` do material "pai" e, em cada caso, se o material
**já existe** no pedido (`GT_EKPO`) ou **não existe**:

| Cenário | Material existe no PO | Ação |
|---|---|---|
| `ORIG = RET` | Sim | Atualiza qtd + RB00/ZDSP/PBXX replicando de um item do mesmo pai já enviado; `CONF_CTRL='0004'`; `TI_INCLUIR` |
| `ORIG = RET` | Não | Inclui **novo item** (`EBELP = MAX(EBELP)+10`), copia preço (PBXX), IVA/origem e depósito do item base; condições RB00/ZDSP em `TI_POCOND_ATU` (2ª passada da BAPI) |
| `ORIG > RET` | Sim | Rateia a quantidade faltante; se for o último item do pai gera `TI_DIF` (perda) |
| `ORIG > RET` | Não | Inclui novo item com a quantidade rateada; `TI_DIF` no último item |
| `ORIG < RET` | Sim | Limita a quantidade ao saldo disponível do pai; excedente ignorado |
| `ORIG < RET` | Não | Inclui novo item limitado ao saldo; excedente ignorado |

Sempre que possível o programa **replica** preço/condições de um item "irmão" já enviado
(`WA_ITENS_AUX`), garantindo consistência de valor no pedido.

### 7.5 Faltas, sobras e ajuste de pedido/contrato

* **Falta** (enviado > contado): grava `ZTBNFE011` com `MENGE = diferença`, `WERKS`, `LGORT` e
  `LOTE_FALTA` (quando o material é controlado por lote, via `MARC-XCHPF`).
* **Sobra** (contado > enviado): não gera `ZTBNFE011`; o excedente é absorvido pelo item "pai"
  ou incluído como novo item do pedido.
* **Quantidade do PO** é aumentada quando `EKPO-MENGE < qtd contada`:
  `nova_qtd = qtd_contada + EKET-WEMNG` (ou `qtd_pedido + dif` no caso de falta).
* **Contrato** (`KONNR/KTPNR`): `TARGET_QTY` / `RELORD_QTY` = `KTMNG + qtd_contada` e
  `EKKO-KTWRT` incrementado por `NETPR × qtd_contada`.
* `TI_POCOND` recalcula RB00 (desconto, invertido se positivo), ZDSP (frete) e PBXX (preço)
  via `ISAUTO_SIC_GET_PRICING_INFO`; `CHANGE_ID = 'I'` ou `'U'` conforme já exista em `KONV`.

### 7.6 Envio ao sistema de estoque (`FORM envia_wis` → `ZFMM020`)

1. `MKPF` por `LE_VBELN` (mais recente por `CPUDT`/`CPUTM`) → `MBLNR`/`MJAHR`/`BLDAT`/`BUDAT`.
2. `MSEG` do documento; `EKPO`; `MBEW` (custo padrão `STPRS`).
3. `EKKO` (`BSART`, `LIFNR`) → `LFA1-STCD1` (CNPJ).
4. De/para `ZTBMM033` (`BWART + BSART + WERKS → MTYPE/ALMOX/DIRECAO`);
   **se não encontrar, `EXIT`** (abandona o envio).
5. Monta `ZTBMM034` (CNPJ, NF/série de `LIKP-VERUR`, `MDATA`, `MATNR`, `CSTAND`, `LGMNG`,
   `CLIQUI = NETPR/PEINH`, `CBRUTO = (IPI + C.IMPOSTO + ICMS_ST)/MENGE` via `ZFNFE002` local).
6. `ZFMM020` → proxy `ZESTOQ_CO_ESTOQUE_MOVIMENTACAO->ESTOQUE_MOVIMENTACAO_OB`
   (o destino Freedom/Abacos é decidido dentro da `ZFMM020` via `ZFGR001`).

### 7.7 POF (`FORM enviar_informacoes_pof` / `f_atualizar_data_recebimento`)

Quando `ZIMPRECEBHEADER-NOVO_POF` está preenchido e ainda não existe registro para
`STCD1 + NFENUM + SERIES` em `ZTBMM154`, gera GUID (`GUID_CREATE`), cabeçalho
(`STATUS='A'`, `MSG='Aguardando envio'`) e itens com `ZMENGECONT`; depois atualiza
`ZTBPRT038-DATA_RECEB` com `DT_ADDROW` do primeiro item do WIS.

---

## 8. Objetos chamados

| Objeto | Tipo | Uso |
|---|---|---|
| `ZCL_INTERF_WIS` | Classe (fora do repositório) | `ler_wis`, `update_wis_ob`, tipo `zimprecebitem_t` |
| `ZCX_INTERF_WIS` | Exceção | Falha de comunicação/leitura do WIS |
| `ZIF_WISLEITURA_WIS_OB` | Estrutura | Payload de `update_wis_ob` |
| `ENQUEUE/DEQUEUE_EZIMPRECEBHEADER` | Lock object | Serialização por remessa |
| `CONVERSION_EXIT_MATN1_INPUT/OUTPUT` | Conversão | Material interno ↔ formato |
| `ZFNFE006` (remoto) | RFC | Assignment PO/XML + XML da NF |
| `ZFNFE002` (remoto) | RFC | Atualiza fluxo no PI/GRC |
| `ZFNFE002` (local) | FM | Impostos por item de PO |
| `ZFMM020` | FM | Proxy de movimentação de estoque |
| `ZFGR001` | FM | Parâmetro Freedom/Abacos (dentro da `ZFMM020`) |
| `ISAUTO_SIC_GET_PRICING_INFO` | FM | Condições de preço do PO |
| `BAPI_PO_CHANGE` | BAPI | Altera qtd/condições do PO |
| `BAPI_CONTRACT_CHANGE` | BAPI | Altera qtd/valor do contrato |
| `BAPI_INB_DELIVERY_CHANGE` | BAPI | Exclui (`DLV_DEL='X'`) a remessa |
| `BAPI_TRANSACTION_COMMIT/ROLLBACK` | BAPI | Controle de LUW |
| `CALL TRANSACTION 'VL32N'` | BDC | Altera quantidade/lote na remessa |
| `GUID_CREATE` | FM | GUID do POF |

### 8.1 FORMs internos

| FORM | Responsabilidade |
|---|---|
| `incluir_item` | BDC para incluir quantidade em item da remessa (sem lote) |
| `bdc` | Monta a tabela `BDCDATA` |
| `ajustar_ganhos` | **Não chamado** (código morto) — movimentação 701/702 para ganhos/perdas |
| `atualiza_zimprecebitem` | Atualiza `ZMENGECONT`/`DVAL`/`DT_ADDROW`; insere item inexistente; alimenta `GT_PAI` |
| `item_mais` | Trata materiais recebidos a mais (matriz da seção 7.4) |
| `envia_wis` | Envia movimentação ao sistema de estoque (`ZFMM020`) |
| `agrupa_materiais` | Agrupa retorno do WIS por recebimento + material + lote |
| `processo_importacao` | Conciliação para pedidos de importação (`BSART = 'ZMP'`) |
| `processo_lote` | Conciliação por lote (fornecedor/centro cadastrado em `ZTBNFE038`) |
| `incluir_item_lote` | BDC para lançar quantidade por lote com validade/fabricação |
| `f_grava_log_ztbnfe026` | Grava mensagens de erro de BAPI em `ZTBNFE026` |
| `enviar_informacoes_pof` | Gera dados do POF em `ZTBMM154`/`ZTBMM154_ITEM` |
| `f_atualizar_data_recebimento` | Atualiza `ZTBPRT038-DATA_RECEB` |

---

## 9. Estruturas internas principais

| Tipo | Conteúdo |
|---|---|
| `TY_ITEM` | `ZRECEBIMENTO, ZITEM, ZMATNR, ZMENGE, NLOTE` (remessa enviada) |
| `TY_ITEM_MAIS` | idem + `MATNR_FORN` (itens a mais) |
| `TY_RECEBIMENTO` | `RECEBIMENTO, ZNFENUM, ZSERIES, ZCNPJ, RECEB_REAL` |
| `TY_LIPS` | `VBELN, POSNR, MATNR, VGBEL, VGPOS` |
| `TY_EKPO` | `EBELN, EBELP, MATNR, WERKS, LGORT, MENGE, KONNR, KTPNR` |
| `TY_TOT_PAI` | `VBELN, MATNR_FORN, TOTAL_ORIG, TOTAL_RET` |
| `TY_TOT_LOTE` | `VBELN, MATNR, NLOTE, TOTAL_ORIG, TOTAL_RET` |
| `TY_INCLUIR` / `TY_INCLUIR_LOTE` | Payload de inclusão no PI (`QTD_PEDIDO`, `QTD_WIS`, `EBELN`, `EBELP`, `MATNR`, `FALTA`) |
| `TY_INT_AUX` | `INCLUDE STRUCTURE ZIMPRECEBITEM` + `MATNR_FORN` |
| `TY_MANIFESTO`, `TY_EAN`, `TY_MAT_LOTE`, `TY_ENTREGUE`, `TY_TOT_ATRIB`, `TY_ITEM_XML` | Estruturas auxiliares de apoio |

> O programa declara aproximadamente **180 variáveis globais** (tabelas internas, work areas,
> *flags* e contadores), a maioria reutilizada entre FORMs.

---

## 10. Tratamento de erros e logs

| Situação | Tratamento |
|---|---|
| Lock de remessa indisponível | `VL_EXIT='X'` → **encerra o programa inteiro** |
| Falha ao ler WIS | `ZIMPLOG` (`TEXT-E01`) na Fase A; `TEXT-E03`/`TEXT-E04` + `TI_RECEB_SEM_CONT` na Fase B |
| Quantidade fracionada | `ZIMPLOG`: "Quantidade contada com números decimais" |
| Contagem > agendado | `ZIMPLOG`: "Quantidade total contada maior que a quantidade total agendada" |
| Erro no BDC `VL32N` | `ZIMPLOG` com a mensagem do `BDCMSGCOLL` |
| Erro na BAPI de remessa / PO / contrato | `ZTBNFE026` (ignora `VL-302`) e `BAPI_TRANSACTION_ROLLBACK` |
| Faltas/sobras | `ZTBNFE011` |
| Sucesso | `ZSTATUSRETORNOSAP='X'`, exclusão do `ZIMPLOG`, `COMMIT`, `update_wis_ob` |

Text elements: `E01`–`E04`, `S01`. Message class: `ZMM`.

---

## 11. Pontos de atenção (AS-IS)

### 11.1 Robustez / corretude

1. **Lock global**: um único registro bloqueado aborta o processamento de **todos** os demais (`VL_EXIT`).
2. **`COMMIT WORK` dentro de laços** (`processo_lote`, `item_mais`, `envia_wis`,
   `atualiza_zimprecebitem`, `f_grava_log_ztbnfe026`) — granularidade de LUW inconsistente;
   BAPIs e BDC no mesmo fluxo.
3. **Mistura BDC + BAPI** para o mesmo objeto (remessa): `VL32N` (Fase A) vs
   `BAPI_INB_DELIVERY_CHANGE` (Fase B). BDC é frágil a mudanças de tela/idioma/OKCODE.
4. **`READ TABLE ... BINARY SEARCH` sobre tabelas não garantidamente ordenadas**
   (ex.: `GT_ITENS` após `DELETE`/`APPEND` em `ITEM_MAIS`).
5. **Efeitos colaterais**: `DELETE GT_ITENS INDEX sy-tabix` dentro de `LOOP AT GT_INT_AUX`
   altera a base usada depois para detectar faltantes.
6. **`sy-subrc` verificado após `ENDSELECT`/`AT END OF`** em pontos onde não reflete a seleção.
7. **`EXIT` em `LOOP AT TL_MSEG`** (`envia_wis`) quando não há de/para em `ZTBMM033` —
   abandona silenciosamente todos os itens restantes.
8. **`MODIFY ZTBMM154` sem `COMMIT` garantido** em caso de falha parcial do item
   (`ROLLBACK`, mas o header pode já ter sido gravado em outro LUW).
9. **Ausência de `AUTHORITY-CHECK`** e de validação de parâmetros de entrada.
10. **`p_teste` em produção** depende apenas de `SY-SYSID = 'EP1'` (*hard-coded*).

### 11.2 Manutenibilidade

11. **4.953 linhas em um único include**, 13 FORMs, ~180 globais; sem camadas.
12. **Bloco de precificação/condições duplicado 8×** (RB00/ZDSP/PBXX).
13. **FORMs dependem de globais e de field-symbols do escopo do laço**
    (`<hd>`, `<int>`, `<item>`, `WA_RECEBIMENTO`) — difícil testar isoladamente.
14. **Código morto**: `FORM ajustar_ganhos` (nunca chamado); declarações `TI_NF_DIG`,
    `WA_DIG_ITEM`, `TI_OUTPUT`, `VL_FORMATA`, `TI_MANIFESTO`, `TI_ZTBNFE013`, `R_STCD1`,
    `GT_LFA1`, `TI_POITEM_DET`, `TI_POCOND_DET`, `TI_RETURN_DET`, `TI_EKKO_KNUMV`,
    `VL_VOLTA_TELA`; trechos comentados (`-0002`, `-0003`).
15. **Literais mágicos**: `'BRL'`, `10000` (*price unit*), `'010'`/`'019'`/`'001'`, `'0004'`,
    `'DEIM'`, `'701'`/`'702'`, `'ZMP'`, `'EP1'`, `'000'`.
16. **Mensagens de log hard-coded em português** dentro do código (não usam message class).
17. **`SELECT *`** em `ZIMPRECEBHEADER`, `EKPO`, `EKKO`, `ZTBNFE038`, `ZTBMM154`, `ZTBPRT038`.
18. **`FOR ALL ENTRIES`** sem `CHECK itab[] IS NOT INITIAL` em vários pontos.
19. **`MOVE-CORRESPONDING`** e `COLLECT` com work areas globais (`WA_TOT_PAI`, `WA_TOT_LOTE`).
20. Encoding do fonte em ISO-8859-1 com acentos corrompidos em comentários.

---

## 12. Backlog de melhorias proposto

### P1 — Corretude e robustez (baixo risco de regressão, alto ganho)

1. Trocar o abort global por **skip + log** quando o lock falhar (processar as demais remessas).
2. Encapsular o tratamento de LUW: um `COMMIT` por remessa, `ROLLBACK` em caso de erro,
   `BAPI_TRANSACTION_COMMIT ... AND WAIT`.
3. Substituir `READ TABLE ... BINARY SEARCH` por acesso a tabelas **sortadas**
   (`SORT` explícito após cada `DELETE`/`APPEND`) ou `WITH KEY` sem `BINARY SEARCH`.
4. Remover `DELETE GT_ITENS` dentro do laço; trabalhar com uma cópia (`GT_ITENS_FALTANTES`).
5. Corrigir `sy-subrc` após `ENDSELECT`/`AT END OF`.
6. Trocar `EXIT` por `CONTINUE` + log em `envia_wis` quando faltar `ZTBMM033`.
7. Adicionar `AUTHORITY-CHECK` e validação de parâmetros.
8. Extrair `p_teste` para controle por `TVARVC`/perfil em vez de `SY-SYSID`.
9. `CHECK itab[] IS NOT INITIAL` antes de todo `FOR ALL ENTRIES`.
10. Substituir `SELECT *` por lista de campos.

### P2 — Design e legibilidade

11. **Extrair o bloco de precificação** (`ISAUTO_SIC_GET_PRICING_INFO` + RB00/ZDSP/PBXX)
    para um método único parametrizado.
12. **Quebrar o programa** em classes:
    * `ZCL_WIS_REC_READER` (leitura WIS + validações),
    * `ZCL_WIS_REC_DELIVERY` (ajuste de remessa/lote),
    * `ZCL_WIS_REC_PO` (conciliação PO/contrato),
    * `ZCL_WIS_REC_STOCK` (envio ao estoque),
    * `ZCL_WIS_REC_LOG` (`ZIMPLOG`/`ZTBNFE011`/`ZTBNFE026`).
13. Substituir literais por **constantes** (`ZIF_WIS_REC_C=>...`).
14. Remover **todo o código morto** e as declarações não utilizadas.
15. Eliminar dependência de field-symbols globais em FORMs (passar parâmetros explícitos).
16. Usar `VALUE #( )`, `NEW`, string templates, `REDUCE`/`FOR` para somatórios.
17. Mensagens de log via **message class** (novos textos em `ZMM`).

### P3 — Modernização

18. Substituir o BDC `VL32N` por **BAPI de remessa** (`BAPI_INB_DELIVERY_CHANGE` /
    `BAPI_OUTB_DELIVERY_CHANGE` com itens e lotes) — elimina as telas
    `SAPMV50A 4104/1000/0111/3000`.
19. Substituir `ZFNFE002`/`ZFNFE006` remotos por **proxies tipados** (SPROXY) com tratamento
    de `CX_AI_SYSTEM_FAULT`.
20. Criar **ABAP Unit** para a lógica pura: rateio `TOTAL_ORIG × TOTAL_RET`, matriz do
    `item_mais`, cálculo de `qtd_pen` e de `CBRUTO`.
21. Padronizar conversões de material em um único utilitário.
22. Documentar contratos das interfaces no próprio repositório (`docs/`).

---

## 13. Informações pendentes (extrair do SAP ECC)

Para completar o AS-IS e planejar as melhorias com segurança, é necessário obter:

| # | Objeto | Por quê |
|---|---|---|
| 1 | Código-fonte da classe **`ZCL_INTERF_WIS`** (métodos `LER_WIS`, `UPDATE_WIS_OB`, tipo `ZIMPRECEBITEM_T`) | É o coração da integração; não está no repositório |
| 2 | Definição da exceção **`ZCX_INTERF_WIS`** | Entender mensagens/categorias de erro |
| 3 | Conteúdo de **`TVARVC`**: `ZNFE_IN_DESTINATION`, `ZLOTE_FALTANTE`, `ZNFE_IN_CFOP_PED_GRAT` (valores em PRD/QAS) | Parametrização |
| 4 | Destino SM59 **NFE_IN** e assinatura das FMs **`ZFNFE002`/`ZFNFE006` no sistema destino** | Confirmar o duplo uso dos nomes |
| 5 | Registros de **`ZTBNFE038`** (fornecedor/centro) | Entender a abrangência do processo de lote |
| 6 | Text elements / **message class `ZMM`** | Padronizar logs |
| 7 | Programa/Job de agendamento e **monitor de log** que chama este report com `S_VBELN` | Fluxo operacional |
| 8 | Amostras de **`ZIMPRECEBHEADER`/`ZIMPRECEBITEM`** (1 caso lote, 1 caso NFe 1.0, 1 caso importação `ZMP`) | Criar testes de regressão |
| 9 | Se `ZFMM020` opera em modo **Freedom** ou **Abacos** em produção (`ZFGR001`) | Define o caminho de estoque |
| 10 | Se `BAPI_INB_DELIVERY_CHANGE` já é usada em outro ponto para ajuste de quantidade | Viabiliza substituir o BDC |

---

## 14. Glossário

| Termo | Significado |
|---|---|
| **WIS** | Warehouse Integration System (WMS) |
| **Remessa** | Documento de entrega de entrada (`LIKP`/`LIPS`, `VBELN`) |
| **Recebimento real** | `ZRECEB_REAL` — remessa efetiva no SAP quando o WIS cria uma remessa "espelho" |
| **Item pai / avô** | Material do fornecedor que agrupa variações (`MATNR_FORN`) |
| **Item a mais** | Material contado no WIS que não constava na remessa enviada |
| **POF** | Portal/Processo de Pedidos (envio do recebimento via `ZTBMM154`) |
| **GRC / NFE_IN** | Sistema destino das chamadas RFC de NF-e |
| **BDC** | Batch Data Communication (gravação de tela — usado no `VL32N`) |
| **LUW** | Logical Unit of Work (unidade de commit/rollback) |