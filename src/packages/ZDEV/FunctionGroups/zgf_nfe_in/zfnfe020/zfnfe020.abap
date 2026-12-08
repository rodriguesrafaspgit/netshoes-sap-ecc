*======================================================================*
*            *      CONFIDENCIAL E PROPRIETÁRIO         *              *
*            *       COPYRIGHT 2015, @NETSHOES          *              *
*            *     TODOS OS DIREITOS RESERVADOS         *              *
*======================================================================*
*  Versão: 0000(Criação) | Data: 11/05/2018 | CH:  Projeto NFe 4.0     *
*  Autor: Zoreck         | Analista Funcional: Vitor Altomare          *
*  Descrição: Função para busca de referência e calculo de percentual  *
*             de devolução na NFe                                      *
*======================================================================*
* Modificações                                                         *
*======================================================================*

FUNCTION zfnfe020.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     REFERENCE(IS_DOC) TYPE  J_1BNFDOC
*"     REFERENCE(IS_LIN) TYPE  J_1BNFLIN OPTIONAL
*"     REFERENCE(IT_TAX) TYPE  J_1BNFSTX_TAB OPTIONAL
*"  EXPORTING
*"     REFERENCE(OUT_REF) TYPE  J1B_NF_XML_B12_TAB
*"     REFERENCE(OUT_LIN) TYPE  J_1BNFLIN
*"     REFERENCE(OUT_INFCOMP) TYPE  J1B_NF_XML_BADI_HEADER-INFCOMP
*"----------------------------------------------------------------------

* Types
  TYPES:
    BEGIN OF ty_itens_nota_fiscal,
    docnum   TYPE j_1bnflin-docnum,
    itmnum   TYPE j_1bnflin-itmnum,
    refkey   TYPE j_1bnflin-refkey,
    refitm   TYPE j_1bnflin-refitm,
    END OF ty_itens_nota_fiscal .

  TYPES:
    BEGIN OF ty_documentos_miro,
    belnr    TYPE rseg-belnr,
    gjahr    TYPE rseg-gjahr,
    buzei    TYPE rseg-buzei,
    ebeln    TYPE rseg-ebeln,
    ebelp    TYPE rseg-ebelp,
    END OF ty_documentos_miro .

  TYPES:
    BEGIN OF ty_itens_pedidos,
    ebeln    TYPE ekpo-ebeln,
    ebelp    TYPE ekpo-ebelp,
    afnam    TYPE ekpo-afnam,
    END OF ty_itens_pedidos .

  TYPES:
    BEGIN OF ty_nfe_origem,
    nfnum9   TYPE j_1bnfe_active-nfnum9,
    serie    TYPE j_1bnfe_active-serie,
    END OF ty_nfe_origem .

  TYPES:
    BEGIN OF ty_documentos_nota_fiscal,
    docnum  TYPE j_1bnfdoc-docnum,
    END OF ty_documentos_nota_fiscal .

  TYPES:
    BEGIN OF ty_itens_ref_nota_fiscal,
    docnum  TYPE j_1bnflin-docnum,
    itmnum  TYPE j_1bnflin-itmnum,
    matnr   TYPE j_1bnflin-matnr,
    END OF ty_itens_ref_nota_fiscal.

* Tabelas Internas
  DATA: tl_itens_nota_fiscal      TYPE STANDARD TABLE OF ty_itens_nota_fiscal,
        tl_documentos_miro        TYPE STANDARD TABLE OF ty_documentos_miro,
        tl_itens_pedidos          TYPE STANDARD TABLE OF ty_itens_pedidos,
        tl_nfe_origem             TYPE STANDARD TABLE OF ty_nfe_origem,
        tl_documentos_nota_fiscal TYPE STANDARD TABLE OF ty_documentos_nota_fiscal,
        tl_itens_ref_nota_fiscal  TYPE STANDARD TABLE OF ty_itens_ref_nota_fiscal,
        tl_chave_notas_fiscais    TYPE STANDARD TABLE OF j_1bnfe_active,
        tl_lin_func               TYPE j_1bnflin_tab.

* Estruturas
  DATA: el_chave_nota_fiscal      TYPE j_1b_nfe_access_key.
  DATA: el_lin_ref                TYPE ty_itens_ref_nota_fiscal.
  DATA: el_xmlr                   TYPE j1b_nf_xml_b12.

* FIELD-SYMBOLS
  FIELD-SYMBOLS: <itens_nota_fiscal>      TYPE ty_itens_nota_fiscal,
                 <documentos_miro>        TYPE ty_documentos_miro,
                 <itens_pedidos>          TYPE ty_itens_pedidos,
                 <nfe_origem>             TYPE ty_nfe_origem,
                 <chave_notas_fiscais>    TYPE j_1bnfe_active.

* Variáveis
  DATA: vl_numero_nfe             TYPE char13.


  "Para notas fiscais de devolução, é necessário enviar no cabeçalho do XML, a chave das NF-e
  "de entrada do produto que está sendo devolvido.
  "No processo manual executado via transação ZTMM042, o número das notas fiscais (9 posições) é gravado no campo
  "requisitante (AFNAM) do item do pedido de devolução.

  "Além disso, com a entrada da NFe 4.0 é necessário preencher o % da devolução

  "Busca itens da nota fiscal.
  SELECT docnum
         itmnum
         refkey
         refitm
    FROM j_1bnflin
    INTO TABLE tl_itens_nota_fiscal
   WHERE docnum EQ is_doc-docnum.

  DELETE tl_itens_nota_fiscal WHERE refkey IS INITIAL.

  IF tl_itens_nota_fiscal[] IS INITIAL.

    "Busca itens dos documentos fiscais gerados pelo processamentos da MIRO.
    SELECT belnr
           gjahr
           buzei
           ebeln
           ebelp
      FROM rseg
      INTO TABLE tl_documentos_miro
     WHERE belnr EQ is_doc-belnr
       AND gjahr EQ is_doc-gjahr.

  ELSE.

    LOOP AT tl_itens_nota_fiscal ASSIGNING <itens_nota_fiscal>.

      APPEND INITIAL LINE TO tl_documentos_miro ASSIGNING <documentos_miro>.

      <documentos_miro>-belnr = <itens_nota_fiscal>-refkey(10).
      <documentos_miro>-gjahr = <itens_nota_fiscal>-refkey+10(5).
      <documentos_miro>-buzei = <itens_nota_fiscal>-refitm.

    ENDLOOP.

    "Busca itens dos documentos fiscais gerados pelo processamentos da MIRO.
    "Notas fiscais emitidas pela J1B1N, o documento da MIRO está no campo BELNR
    SELECT belnr
           gjahr
           buzei
           ebeln
           ebelp
      FROM rseg
      INTO TABLE tl_documentos_miro
       FOR ALL ENTRIES IN tl_documentos_miro
     WHERE belnr EQ tl_documentos_miro-belnr
       AND gjahr EQ tl_documentos_miro-gjahr
       AND buzei EQ tl_documentos_miro-buzei.

  ENDIF.

  IF NOT tl_documentos_miro[] IS INITIAL.

    "Mantém apenas uma ocorrência de cada pedido/item.
    SORT tl_documentos_miro BY ebeln
                               ebelp.

    DELETE ADJACENT DUPLICATES FROM tl_documentos_miro COMPARING ebeln
                                                                 ebelp.
    "Busca itens do(s) pedido(s).
    SELECT ebeln
           ebelp
           afnam
      FROM ekpo
      INTO TABLE tl_itens_pedidos
       FOR ALL ENTRIES IN tl_documentos_miro
     WHERE ebeln EQ tl_documentos_miro-ebeln
       AND ebelp EQ tl_documentos_miro-ebelp.

    IF sy-subrc IS INITIAL.

      "O campo AFNAM do item de pedido foi utilizado para armazenar o número
      "da nota fiscal da compra do material que está sendo devolvido.
      LOOP AT tl_itens_pedidos ASSIGNING <itens_pedidos>.

        APPEND INITIAL LINE TO tl_nfe_origem ASSIGNING <nfe_origem>.

        <nfe_origem>-nfnum9 =  <itens_pedidos>-afnam(9).
        <nfe_origem>-serie  =  <itens_pedidos>-afnam+9(3).

        CLEAR vl_numero_nfe.                                " +0007

        CONCATENATE <itens_pedidos>-afnam(9)                " +0007
                    <itens_pedidos>-afnam+9(3)              " +0007
               INTO vl_numero_nfe SEPARATED BY '-'.         " +0007

        SHIFT vl_numero_nfe LEFT DELETING LEADING '0'.      " +0007
        "No primeiro registro, insere a descrição do texto.                    " +0007
        IF sy-tabix EQ 1.                                   " +0007
          CONCATENATE 'Devolução Fornecedor - Devolução Ref. Sua NF:' " +0007
                      vl_numero_nfe
                      out_infcomp                           " +0007
                 INTO out_infcomp SEPARATED BY space.       " +0007
        else.                                              " +0007

        CONCATENATE out_infcomp                             " +0007
                    '/'                                     " +0007
                    vl_numero_nfe                           " +0007
               INTO out_infcomp SEPARATED BY space.         " +0007
        endif.
      ENDLOOP.

      "Busca o DOCNUM da nota fiscal.
      SELECT docnum
        FROM j_1bnfdoc
        INTO TABLE tl_documentos_nota_fiscal
         FOR ALL ENTRIES IN tl_nfe_origem
       WHERE nftype EQ 'YA'
         AND direct EQ '1' "Entrada.
         AND series EQ tl_nfe_origem-serie
         AND parid  EQ is_doc-parid
         AND cancel EQ space
         AND nfenum EQ tl_nfe_origem-nfnum9.

      IF sy-subrc NE 0.
        SELECT docnum
          FROM j_1bnfdoc
          INTO TABLE tl_documentos_nota_fiscal
           FOR ALL ENTRIES IN tl_nfe_origem
         WHERE nftype EQ 'YA'
           AND direct EQ '1' "Entrada.
           AND series EQ tl_nfe_origem-serie
           AND cancel EQ space
           AND nfenum EQ tl_nfe_origem-nfnum9.
      ENDIF.

      IF NOT tl_documentos_nota_fiscal IS INITIAL.
        SELECT docnum
               itmnum
               matnr
          FROM j_1bnflin
          INTO TABLE tl_itens_ref_nota_fiscal
           FOR ALL ENTRIES IN tl_documentos_nota_fiscal
         WHERE docnum EQ tl_documentos_nota_fiscal-docnum.
      ENDIF.

      IF sy-subrc IS INITIAL.

        "Busca os dados para composição da chave de acesso.
        SELECT *
           FROM j_1bnfe_active
           INTO TABLE tl_chave_notas_fiscais
            FOR ALL ENTRIES IN tl_documentos_nota_fiscal
          WHERE docnum EQ tl_documentos_nota_fiscal-docnum.

        IF sy-subrc IS INITIAL.

          out_lin = is_lin.

          READ TABLE tl_itens_ref_nota_fiscal INTO el_lin_ref WITH KEY matnr = out_lin-matnr.
          IF sy-subrc = 0.

            out_lin-docref = el_lin_ref-docnum.
            out_lin-itmref = el_lin_ref-itmnum.

            APPEND out_lin TO tl_lin_func.
          ENDIF.

          CALL FUNCTION 'J_1B_NFE_CALC_IPI_RETURN'
            EXPORTING
              is_header  = is_doc
              it_item    = tl_lin_func
              it_tax     = it_tax
              iv_xmlvers = is_doc-xmlvers
              iv_finnfe  = '4'
            IMPORTING
              et_item    = tl_lin_func.

          IF sy-subrc EQ 0.
            READ TABLE tl_lin_func INTO out_lin INDEX 1.
          ENDIF.

          SORT tl_chave_notas_fiscais BY docnum.

          LOOP AT tl_chave_notas_fiscais ASSIGNING <chave_notas_fiscais>.

            MOVE-CORRESPONDING <chave_notas_fiscais> TO el_chave_nota_fiscal.

            el_xmlr-docnum     = is_doc-docnum.
            el_xmlr-b12_refnfe = el_chave_nota_fiscal.
            el_xmlr-b20_nnf    = el_chave_nota_fiscal-nfnum9.
            el_xmlr-b20_cuf    = el_chave_nota_fiscal-regio.
            el_xmlr-b20_serie  = el_chave_nota_fiscal-serie.

            APPEND el_xmlr TO out_ref.

          ENDLOOP.

        ENDIF.

      ENDIF.

    ENDIF.

  ENDIF.

ENDFUNCTION.

*Text elements
*----------------------------------------------------------
* T01 Dev.Ref.NF


*Messages
*----------------------------------------------------------
*
* Message class: ZNFE_MSG
*007   Pedido: & Item: & - Base de ST Diferente. XML: & Pedido: &
*012   Material: & - Não foi possível determinar IVA. Pedido: & Item: & NCM: &
*013   Mat: & - Não foi possível alterar IVA ou NCM .Pedido: & Item: & NCM: &
*014   Pedido: & Item: & - Alíquota de ICMS Diferente. XML: & Pedido: &
*015   Pedido: & Item: & - Base de ICMS Diferente. XML: & Pedido: &
*016   Pedido: & Item: & - Alíquota de IPI Diferente. XML: & Pedido: &
*019   Pedido: & Item: & - Alíquota Interna Diferente. XML: & Pedido: &
*020   Material: & - Não foi possível Alterar Valor. Pedido: & Item: & NCM: &
*021   Material: & - Não foi possível Alterar Origem. Pedido: & Item: & NCM: &
*023   Pedido de Bonificação & criado incorretamente
*049   Erro interno. Pedido &1. Exception: &2.

----------------------------------------------------------------------------------

