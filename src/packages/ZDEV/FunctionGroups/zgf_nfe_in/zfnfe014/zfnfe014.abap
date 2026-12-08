FUNCTION zfnfe014.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     REFERENCE(I_EBELN) TYPE  EBELN
*"     REFERENCE(I_XML) TYPE  XSTRING
*"     REFERENCE(I_NFEID) TYPE  ZEDNFE007
*"  EXPORTING
*"     REFERENCE(E_EXCECAO) TYPE  ZTBNFE033
*"  TABLES
*"      T_PARC_PORTAL STRUCTURE  ZESNFE030
*"      T_LOG STRUCTURE  ZTBNFE031
*"      T_MSG TYPE  ZPTAL_STRING_TAB1
*"----------------------------------------------------------------------

  "0001 - Valor da Substituição Tributaria "0001 - CEGD - 25.10.2016
  "Se o WERKS for = 1800, 1801 ou 1807, o sistema precisa analisar se está preenchido a tag <vST> do XML.
  "Se sim, não permitir a confirmação de agendamento e aparecer uma mensagem de alerta informando que o XML não pode ser agendado.



  TYPES: BEGIN OF ty_parcelas,
        data  TYPE datum,
        valor TYPE p DECIMALS 4,
       END OF ty_parcelas.

  DATA: ti_xml_data     TYPE TABLE OF smum_xmltb,
        ti_return       TYPE TABLE OF bapiret2,
        wa_xml_data     TYPE smum_xmltb,
        vl_tot          TYPE p DECIMALS 4,
        ti_parcelas_xml TYPE TABLE OF ty_parcelas,
        wa_parcelas_xml TYPE ty_parcelas,
        ti_parcelas_po  TYPE TABLE OF ty_parcelas,
        wa_parcelas_po  TYPE ty_parcelas,
        wa_msg          TYPE string,
        vl_zterm        TYPE ekko-zterm,
        vl_lines_xml    TYPE i,
        vl_lines_po     TYPE i,
        ti_t052s        TYPE TABLE OF t052s,
        wa_t052s        TYPE t052s,
        ti_t052         TYPE TABLE OF t052,
        wa_t052         TYPE t052,
        vl_lifnr        TYPE ekko-lifnr,
        vl_serie(3)     TYPE c,
        vl_nnf(9)       TYPE c,
        ti_ztbprt022    TYPE TABLE OF ztbprt022,
        wa_ztbprt022    TYPE ztbprt022,
        wa_ztbnfe019    TYPE ztbnfe019,
        vl_zfbdt        TYPE bsid-zfbdt,
        vl_dhemi        TYPE bsid-zfbdt,
        vl_porc_parc    TYPE tvarvc-low,
        vl_porc_val     TYPE p DECIMALS 4,
        vl_limite       TYPE p DECIMALS 4,
        vl_formata      TYPE string,
        vl_formata_val  TYPE string,
        vl_formata_data TYPE string,
        vl_tabix_aux    TYPE string,
        vl_dif          TYPE p DECIMALS 4,
        vl_erro         TYPE c,
        vl_zbd1t        TYPE bsid-zbd1t,
        vl_zbd2t        TYPE bsid-zbd2t,
        vl_zbd3t        TYPE bsid-zbd3t,
        vl_shkzg        TYPE bsid-shkzg,
        vl_rebzg        TYPE bsid-rebzg,
        wa_parc_portal  TYPE zesnfe030,
        wa_log          TYPE ztbnfe031,
        vl_venc         TYPE string,
        vl_valor        TYPE string,
        vl_venc_po      TYPE string,
        vl_valor_po     TYPE string,
        vl_cont(1)      TYPE n,
        vl_log          TYPE c,
        vl_cfop(4)      TYPE c,
        ti_cfop_grat    TYPE TABLE OF tvarvc,
        wa_cfop_grat    TYPE tvarvc,
        wa_ztbnfe033    TYPE ztbnfe033,
        vl_werks        TYPE ekpo-werks,
        wa_ztbnfe034    TYPE ztbnfe034,
        vl_vst          TYPE p DECIMALS 2. "Valor da Substituição Tributaria

  CONSTANTS: cl_venc     TYPE string VALUE 'WA_LOG-VENCIMENTO#',
             cl_valor    TYPE string VALUE 'WA_LOG-VALOR#',
             cl_venc_po  TYPE string VALUE 'WA_LOG-VENCIMENTO#_PO',
             cl_valor_po TYPE string VALUE 'WA_LOG-VALOR#_PO'.

  FIELD-SYMBOLS: <fs_data>  TYPE sy-datum,
                 <fs_valor> TYPE ztbnfe031-valor1.

* Seleciona CFOP gratuito na TVARVC
  SELECT *
  INTO TABLE ti_cfop_grat
  FROM tvarvc
  WHERE name = 'ZNFE_IN_CFOP_PED_GRAT'.

* Seleciona parametro de limite de tolerancia(porcentagem) das parcelas na STVARV
  SELECT SINGLE low
  INTO vl_porc_parc
  FROM tvarvc
  WHERE name = 'ZNFE_IN_PORCENTAGEM_PARCELAS'.

  TRANSLATE vl_porc_parc USING ',.'.
  vl_porc_val = vl_porc_parc.

  CALL FUNCTION 'SMUM_XML_PARSE'
    EXPORTING
      xml_input = i_xml
    TABLES
      xml_table = ti_xml_data
      return    = ti_return.

* Monta tabela com data e valor das parcelas
  LOOP AT ti_xml_data INTO wa_xml_data.
    CASE wa_xml_data-cname.
      WHEN 'serie'.
        vl_serie = wa_xml_data-cvalue.
        SHIFT vl_serie LEFT DELETING LEADING '0'.
        IF vl_serie IS INITIAL.
          vl_serie = '0'.
        ENDIF.
      WHEN 'nNF'.
        vl_nnf = wa_xml_data-cvalue.
        SHIFT vl_nnf RIGHT DELETING TRAILING space.
        TRANSLATE vl_nnf USING ' 0'.
      WHEN 'vNF'.
        vl_tot = wa_xml_data-cvalue.
      WHEN 'dVenc'.
        TRANSLATE wa_xml_data-cvalue USING '- '.
        CONDENSE wa_xml_data-cvalue NO-GAPS.
        wa_parcelas_xml-data = wa_xml_data-cvalue.
      WHEN 'vDup'.
        wa_parcelas_xml-valor = wa_xml_data-cvalue.
        APPEND wa_parcelas_xml TO ti_parcelas_xml.
        CLEAR wa_parcelas_xml.
      WHEN 'dEmi'.
        TRANSLATE wa_xml_data-cvalue USING '- '.
        CONDENSE wa_xml_data-cvalue NO-GAPS.
        vl_dhemi = wa_xml_data-cvalue.
      WHEN 'dhEmi'.
        TRANSLATE wa_xml_data-cvalue USING '- '.
        CONDENSE wa_xml_data-cvalue NO-GAPS.
        vl_dhemi = wa_xml_data-cvalue.
      WHEN 'CFOP'.
        vl_cfop = wa_xml_data-cvalue.
      WHEN 'vST'. "0001
        vl_vst = wa_xml_data-cvalue.   "0001
    ENDCASE.
  ENDLOOP.

* Se cfop é de bonificação, nao valida parcelas
  READ TABLE ti_cfop_grat INTO wa_cfop_grat WITH KEY low = vl_cfop.
  CHECK sy-subrc IS NOT INITIAL.

  DELETE t_parc_portal WHERE vencimento IS INITIAL OR
                             valor      IS INITIAL.

* Verifica se nota fiscal e pedido estao cadastrados na exceção de notas para vencimento
  SELECT SINGLE *
  INTO wa_ztbnfe033
  FROM ztbnfe033
  WHERE nfeid = i_nfeid AND
        ebeln = i_ebeln.
* Se esta cadastrado na tabela, então apaga a tabela ti_parcelas_xml para forçar a pegar as informações
* vindas do portal
  IF sy-subrc IS INITIAL.
    REFRESH: ti_parcelas_xml[].
  ENDIF.

* Seleciona condição de pagamento do pedido
  SELECT SINGLE lifnr zterm
  INTO (vl_lifnr, vl_zterm)
  FROM ekko
  WHERE ebeln = i_ebeln.

  IF vl_zterm IS INITIAL.
    wa_msg = 'Pedido sem condição de pagamento'.
    APPEND wa_msg TO t_msg.
    RETURN.
  ENDIF.

* Verifica se fornecedor esta cadastrado na exceção de fornecedores para vencimento
  SELECT SINGLE *
  INTO wa_ztbnfe034
  FROM ztbnfe034
  WHERE lifnr = vl_lifnr.
* Se esta cadastrado na tabela, então apaga a tabela ti_parcelas_xml para forçar a pegar as informações
* vindas do portal
  IF sy-subrc IS INITIAL.
    REFRESH: ti_parcelas_xml[].
  ENDIF.

  IF ti_parcelas_xml[] IS INITIAL AND
     t_parc_portal[]   IS INITIAL.
    IF wa_ztbnfe033 IS INITIAL.
      wa_msg = 'XML sem informação da condição de pagamento'.
    ELSE.
      wa_msg = 'Falta informação dos vencimentos do pagamento'.
    ENDIF.
    APPEND wa_msg TO t_msg.
    RETURN.
  ELSEIF ti_parcelas_xml[] IS INITIAL AND
         t_parc_portal[]   IS NOT INITIAL.
    LOOP AT t_parc_portal INTO wa_parc_portal.
      wa_parcelas_xml-data  = wa_parc_portal-vencimento.
      wa_parcelas_xml-valor = wa_parc_portal-valor.
      APPEND wa_parcelas_xml TO ti_parcelas_xml.
      CLEAR wa_parcelas_xml.
    ENDLOOP.
  ENDIF.

* Seleciona centro
  SELECT SINGLE werks
  INTO vl_werks
  FROM ekpo
  WHERE ebeln = i_ebeln.

* Primeiro, seleciona a condição de pagamento na tabela que contém registros de parcelamento, se não encontrar na tabela T052S, significa que é
* parcela única
  SELECT *
  INTO TABLE ti_t052s
  FROM t052s
  WHERE zterm = vl_zterm.

  IF sy-subrc IS NOT INITIAL.
    SELECT *
    INTO TABLE ti_t052
    FROM t052
    WHERE zterm = vl_zterm.
  ELSE.
    SELECT *
    INTO TABLE ti_t052
    FROM t052
    FOR ALL ENTRIES IN ti_t052s
    WHERE zterm = ti_t052s-ratzt.
  ENDIF.

* Seleciona informação do fornecedor para saber se considera data do agendamento ou a data de emissão como base
  SELECT SINGLE *
  INTO wa_ztbnfe019
  FROM ztbnfe019
  WHERE lifnr = vl_lifnr.

"  IF wa_ztbnfe019-ativo IS NOT INITIAL.
  IF wa_ztbnfe019-ativo IS INITIAL. "NSAP-764
    SELECT *
    INTO TABLE ti_ztbprt022
    FROM ztbprt022
    WHERE ebeln  = i_ebeln  AND
          nfenum = vl_nnf   AND
          series = vl_serie.

    IF sy-subrc IS INITIAL.
      SORT ti_ztbprt022 BY cdpre DESCENDING.
      READ TABLE ti_ztbprt022 INTO wa_ztbprt022 INDEX 1.
      vl_zfbdt = wa_ztbprt022-dtpre.
    ELSE.
      vl_zfbdt = vl_dhemi.
    ENDIF.
  ELSE.
    vl_zfbdt = vl_dhemi.
  ENDIF.

* Monta tabela com data e valores das parcelas do pedido
  LOOP AT ti_t052 INTO wa_t052.
* Retorna vencimento

    vl_zbd1t = wa_t052-ztag1.

    CALL FUNCTION 'NET_DUE_DATE_GET'
      EXPORTING
        i_zfbdt = vl_zfbdt
        i_zbd1t = vl_zbd1t
        i_zbd2t = vl_zbd2t
        i_zbd3t = vl_zbd3t
        i_shkzg = vl_shkzg
        i_rebzg = vl_rebzg
        i_koart = 'K'
      IMPORTING
        e_faedt = wa_parcelas_po-data.

* Calcula valor conforme porcentagem da parcela
    READ TABLE ti_t052s INTO wa_t052s WITH KEY ratzt = wa_t052-zterm.
    IF sy-subrc IS NOT INITIAL.
      wa_parcelas_po-valor = vl_tot.
    ELSE.
      wa_parcelas_po-valor = vl_tot * ( wa_t052s-ratpz / 100 ).
    ENDIF.

    APPEND wa_parcelas_po TO ti_parcelas_po.
    CLEAR: wa_parcelas_po,
           wa_t052s.
  ENDLOOP.

* Calcula limite de tolerancia conforme cadastro na STVARV
  IF vl_porc_val IS NOT INITIAL.
    vl_limite = vl_tot * ( vl_porc_val / 100 ).
  ENDIF.

* Ordena tabelas por data
  SORT: ti_parcelas_xml BY data,
        ti_parcelas_po  BY data.

* Valida se numero de parcelas do xml é igual ao do pedido no SAP
  DESCRIBE TABLE: ti_parcelas_xml LINES vl_lines_xml,
                  ti_parcelas_po  LINES vl_lines_po.

  IF vl_lines_xml <> vl_lines_po.
    wa_msg = 'Número de parcelas do XML diverge do pedido'.
    APPEND wa_msg TO t_msg.
    CLEAR wa_msg.
    vl_erro = 'X'.
  ENDIF.

  IF vl_erro IS INITIAL.
* Caso o numero de parcelas forem iguais, valida valores e datas de cada uma
    LOOP AT ti_parcelas_xml INTO wa_parcelas_xml.
      READ TABLE ti_parcelas_po INTO wa_parcelas_po INDEX sy-tabix.
      vl_venc     = cl_venc.
      vl_valor    = cl_valor.
      vl_venc_po  = cl_venc_po.
      vl_valor_po = cl_valor_po.

      vl_tabix_aux = sy-tabix.
* Monta log (independente se houve erro ou nao)
      vl_cont = vl_cont + 1.
      wa_log-ebeln          = i_ebeln.
      wa_log-nfeid          = i_nfeid.
      wa_log-nfenum         = vl_nnf.
      wa_log-series         = vl_serie.
      wa_log-lifnr          = vl_lifnr.
      wa_log-zterm          = vl_zterm.
      wa_log-data_agenda    = sy-datum.
      wa_log-werks          = vl_werks.
      REPLACE '#' IN: vl_venc  WITH vl_cont,
                      vl_valor WITH vl_cont.
      ASSIGN (vl_venc) TO <fs_data>.
      IF <fs_data> IS ASSIGNED.
        <fs_data> = wa_parcelas_xml-data.
      ENDIF.
      ASSIGN (vl_valor) TO <fs_valor>.
      IF <fs_valor> IS ASSIGNED.
        <fs_valor> = wa_parcelas_xml-valor.
      ENDIF.

      UNASSIGN: <fs_data>, <fs_valor>.

      REPLACE '#' IN: vl_venc_po  WITH vl_cont,
                      vl_valor_po WITH vl_cont.
      ASSIGN (vl_venc_po) TO <fs_data>.
      IF <fs_data> IS ASSIGNED.
        <fs_data> = wa_parcelas_po-data.
      ENDIF.
      ASSIGN (vl_valor_po) TO <fs_valor>.
      IF <fs_valor> IS ASSIGNED.
        <fs_valor> = wa_parcelas_po-valor.
      ENDIF.

      UNASSIGN: <fs_data>, <fs_valor>.

* Valida data
*      IF wa_parcelas_xml-data <> wa_parcelas_po-data.
      IF wa_parcelas_xml-data < wa_parcelas_po-data.
*        CONCATENATE 'Parcela:' vl_tabix_aux '-' 'Data da parcela no XML divergente do pedido' INTO wa_msg SEPARATED BY space.
        CONCATENATE 'Parcela:' vl_tabix_aux '-' 'Data da parcela no XML menor que do pedido' INTO wa_msg SEPARATED BY space.
        APPEND wa_msg TO t_msg.
        CLEAR wa_msg.
        vl_erro = 'X'.
* Preenche variavel vl_log para no final da função não apagar a tabela de log montada acima
      ELSEIF wa_parcelas_xml-data > wa_parcelas_po-data.
        vl_log = 'X'.
      ENDIF.
* Valida valor
*      CHECK vl_limite IS NOT INITIAL.
      IF wa_parcelas_xml-valor <> wa_parcelas_po-valor.
* Valida se a diferença entre os valores é maior que a tolerância
        vl_dif = wa_parcelas_xml-valor - wa_parcelas_po-valor.
        IF vl_dif < 0.
          vl_dif = vl_dif * ( -1 ).
        ENDIF.
        IF vl_dif > vl_limite.
          CONCATENATE 'Parcela:' vl_tabix_aux '-' 'Valor da parcela no XML divergente do pedido' INTO wa_msg SEPARATED BY space.
          APPEND wa_msg TO t_msg.
          CLEAR wa_msg.
          vl_erro = 'X'.
        ENDIF.
      ENDIF.
    ENDLOOP.
    APPEND wa_log TO t_log.
    MOVE-CORRESPONDING wa_log TO e_excecao.
    CLEAR wa_log.
  ENDIF.

  IF vl_erro IS NOT INITIAL.
*** XML
    vl_formata = vl_lines_xml.
    CONCATENATE 'XML =' vl_formata INTO wa_msg SEPARATED BY space.
    CONCATENATE wa_msg 'X' INTO wa_msg.
    APPEND wa_msg TO t_msg.
    CLEAR wa_msg.
    LOOP AT ti_parcelas_xml INTO wa_parcelas_xml.
      vl_tabix_aux = sy-tabix.
      vl_formata_val = wa_parcelas_xml-valor.
      TRANSLATE vl_formata_val USING '.,'.
      CONCATENATE wa_parcelas_xml-data+6(2) '/' wa_parcelas_xml-data+4(2) '/' wa_parcelas_xml-data(4) INTO vl_formata_data.
      CONCATENATE vl_tabix_aux '-' 'Valor:' vl_formata_val '/' 'Data Venc.:' vl_formata_data INTO wa_msg SEPARATED BY space.
      APPEND wa_msg TO t_msg.
      CLEAR: wa_msg, vl_formata_val, vl_formata_data.
    ENDLOOP.
*** Pedido
    vl_formata = vl_lines_po.
    CONCATENATE 'Pedido =' vl_formata INTO wa_msg SEPARATED BY space.
    CONCATENATE wa_msg 'X' INTO wa_msg.
    APPEND wa_msg TO t_msg.
    CLEAR wa_msg.
    LOOP AT ti_parcelas_po INTO wa_parcelas_po.
      vl_tabix_aux = sy-tabix.
      vl_formata_val = wa_parcelas_po-valor.
      TRANSLATE vl_formata_val USING '.,'.
      CONCATENATE wa_parcelas_po-data+6(2) '/' wa_parcelas_po-data+4(2) '/' wa_parcelas_po-data(4) INTO vl_formata_data.
      CONCATENATE vl_tabix_aux '-' 'Valor:' vl_formata_val '/' 'Data Venc.:' vl_formata_data INTO wa_msg SEPARATED BY space.
      APPEND wa_msg TO t_msg.
      CLEAR: wa_msg, vl_formata_val, vl_formata_data.
    ENDLOOP.
    REFRESH t_log[].
  ENDIF.

  IF vl_log IS INITIAL.
* Apaga tabela de log (só grava se houve alguma data de parcela no xml maior q no pedido)
    REFRESH t_log[].
  ENDIF.

  IF wa_ztbnfe033 IS INITIAL.
    CLEAR e_excecao.
  ELSE.
    e_excecao-nfeid = wa_ztbnfe033-nfeid.
    e_excecao-ebeln = wa_ztbnfe033-ebeln.
    e_excecao-erdat = wa_ztbnfe033-erdat.
    e_excecao-ernam = wa_ztbnfe033-ernam.
  ENDIF.

  "0001 - Bloqueio de Tributação Regime especial CDs
  IF vl_werks EQ '1800' OR vl_werks EQ '1801' OR vl_werks = '1807'
  OR vl_werks EQ '1600' OR vl_werks EQ '1601' OR vl_werks = '1607'.
    IF vl_vst NE 0.
      CLEAR wa_msg.
      concatenate 'A Filial informada é detentora de regime especial'
      'e a Nota fiscal está em desacordo a este regime,'
      'para mais detalhes verificar o manual fiscal na aba informativo' into wa_msg
      SEPARATED BY SPACE.
      APPEND wa_msg TO t_msg.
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

