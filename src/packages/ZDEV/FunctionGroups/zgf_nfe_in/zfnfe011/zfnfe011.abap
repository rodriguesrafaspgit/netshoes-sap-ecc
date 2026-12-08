FUNCTION zfnfe011.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_CNPJ) TYPE  STCD1
*"     VALUE(I_NFEID) TYPE  ZEDNFE007
*"  TABLES
*"      T_ITEM STRUCTURE  ZESNFE011 OPTIONAL
*"      T_ASSIGN STRUCTURE  ZESNFE012 OPTIONAL
*"      T_ITENS_XML STRUCTURE  ZESNFE001 OPTIONAL
*"      T_INNFEIT STRUCTURE  ZESNFE022 OPTIONAL
*"  CHANGING
*"     VALUE(W_ITEM) TYPE  ZESNFE011 OPTIONAL
*"     VALUE(W_ASSIGN) TYPE  ZESNFE012 OPTIONAL
*"     VALUE(W_ITENS_XML) TYPE  ZESNFE001 OPTIONAL
*"----------------------------------------------------------------------

  DATA: vl_lifnr     TYPE lfa1-lifnr,
        ti_ztbnfe024 TYPE TABLE OF ztbnfe024,
        wa_ztbnfe024 TYPE ztbnfe024,
        wa_item      TYPE zesnfe011,
        wa_assign    TYPE zesnfe012,
        wa_itens_xml TYPE zesnfe001,
        wa_innfeit   TYPE zesnfe022,
        vl_ebeln     TYPE ekpo-ebeln,
        ti_ekpo      TYPE TABLE OF ekpo,
        wa_ekpo      TYPE ekpo,
        vl_tabix     TYPE sy-tabix,
        vl_qtd_xml   TYPE ekpo-menge,
        vl_menge     TYPE ekpo-menge,
        vl_result    TYPE p DECIMALS 4.

* Seleciona fornecedor
  SELECT SINGLE lifnr
  INTO vl_lifnr
  FROM lfa1
  WHERE stcd1 = i_cnpj.

  CHECK sy-subrc IS INITIAL.

* Seleciona de x para de UM
  SELECT *
  INTO TABLE ti_ztbnfe024
  FROM ztbnfe024
  WHERE lifnr = vl_lifnr.

  CHECK sy-subrc IS INITIAL.

* Seleciona pedido relacionado a chave da nf
  SELECT SINGLE ebeln
  INTO vl_ebeln
  FROM ztbnfe001
  WHERE nfeid = i_nfeid.

  CHECK sy-subrc IS INITIAL.

* Seleciona itens do pedido
  SELECT *
  INTO TABLE ti_ekpo
  FROM ekpo
  WHERE ebeln = vl_ebeln.


* Alteração item a item (Validate)
  IF w_item IS NOT INITIAL.
    TRANSLATE w_item-ucom TO UPPER CASE.
    READ TABLE ti_ztbnfe024 INTO wa_ztbnfe024 WITH KEY umf = w_item-ucom.
    IF sy-subrc IS INITIAL.
      READ TABLE ti_ekpo INTO wa_ekpo WITH KEY ebeln = w_item-ponumber
                                               ebelp = w_item-poitem.
      IF sy-subrc IS INITIAL.
        vl_qtd_xml = w_item-qcom.
        CALL FUNCTION 'MD_CONVERT_MATERIAL_UNIT'
          EXPORTING
            i_matnr              = wa_ekpo-matnr
            i_in_me              = wa_ztbnfe024-meins
            i_out_me             = wa_ekpo-meins
            i_menge              = vl_qtd_xml
          IMPORTING
            e_menge              = vl_menge
          EXCEPTIONS
            error_in_application = 1
            error                = 2
            OTHERS               = 3.
        IF sy-subrc IS INITIAL.
* Altera ITEM
          w_item-qcom = vl_menge.
          w_item-ucom = wa_ekpo-meins.
* Altera ASSIGN
          w_assign-nfeitquan = vl_menge.
          w_assign-nfeituom  = wa_ekpo-meins.
* Altera ITEM XML
          wa_itens_xml-qcom   = vl_menge.
          vl_result = w_item-vprod / vl_menge.
          wa_itens_xml-vuncom = vl_result.
        ENDIF.
      ENDIF.
    ENDIF.
  ENDIF.

* Alteração da XML ITEM (Assign)
  IF t_itens_xml[] IS NOT INITIAL.
    LOOP AT t_itens_xml INTO wa_itens_xml.
      vl_tabix = sy-tabix.
      TRANSLATE wa_itens_xml-ucom TO UPPER CASE.
      READ TABLE ti_ztbnfe024 INTO wa_ztbnfe024 WITH KEY umf = wa_itens_xml-ucom.
      CHECK sy-subrc IS INITIAL.
      READ TABLE t_item INTO wa_item WITH KEY cprod = wa_itens_xml-cprod.
      CHECK sy-subrc IS INITIAL.
      READ TABLE ti_ekpo INTO wa_ekpo WITH KEY ebeln = wa_item-ponumber
                                               ebelp = wa_item-poitem.
      CHECK sy-subrc IS INITIAL.
      vl_qtd_xml = wa_itens_xml-qcom.
      CALL FUNCTION 'MD_CONVERT_MATERIAL_UNIT'
        EXPORTING
          i_matnr              = wa_ekpo-matnr
          i_in_me              = wa_ztbnfe024-meins
          i_out_me             = wa_ekpo-meins
          i_menge              = vl_qtd_xml
        IMPORTING
          e_menge              = vl_menge
        EXCEPTIONS
          error_in_application = 1
          error                = 2
          OTHERS               = 3.
      CHECK sy-subrc IS INITIAL.
* Altera ITEM XML
      wa_itens_xml-qcom   = vl_menge.
      vl_result = wa_itens_xml-vprod / vl_menge.
      wa_itens_xml-vuncom = vl_result.
      MODIFY t_itens_xml FROM wa_itens_xml INDEX vl_tabix.
    ENDLOOP.
  ENDIF.

* Alteração CT_INNFEIT (MIRO)
  IF t_innfeit[] IS NOT INITIAL.
    LOOP AT t_innfeit INTO wa_innfeit.
      vl_tabix = sy-tabix.
      TRANSLATE wa_innfeit-ucom TO UPPER CASE.
      READ TABLE ti_ztbnfe024 INTO wa_ztbnfe024 WITH KEY umf = wa_innfeit-ucom.
      CHECK sy-subrc IS INITIAL.
      TRANSLATE wa_innfeit-cprod TO UPPER CASE.
      SHIFT wa_innfeit-cprod LEFT DELETING LEADING '0'.
      READ TABLE t_item INTO wa_item WITH KEY cprod = wa_innfeit-cprod.
      CHECK sy-subrc IS INITIAL.
      READ TABLE ti_ekpo INTO wa_ekpo WITH KEY ebeln = wa_item-ponumber
                                               ebelp = wa_item-poitem.
      CHECK sy-subrc IS INITIAL.
      vl_qtd_xml = wa_innfeit-qcom_v20.
      CALL FUNCTION 'MD_CONVERT_MATERIAL_UNIT'
        EXPORTING
          i_matnr              = wa_ekpo-matnr
          i_in_me              = wa_ztbnfe024-meins
          i_out_me             = wa_ekpo-meins
          i_menge              = vl_qtd_xml
        IMPORTING
          e_menge              = vl_menge
        EXCEPTIONS
          error_in_application = 1
          error                = 2
          OTHERS               = 3.
      CHECK sy-subrc IS INITIAL.
      wa_innfeit-qcom_v20    = vl_menge.
      wa_innfeit-qcom        = vl_menge.
      wa_innfeit-qtrib       = vl_menge.
      wa_innfeit-qtrib_v20   = vl_menge.
      vl_result = wa_innfeit-vprod / vl_menge.
      wa_innfeit-vuncom      = vl_result.
      wa_innfeit-vuntrib     = vl_result.
      wa_innfeit-utrib       = wa_ekpo-meins.
      wa_innfeit-ucom        = wa_ekpo-meins.
      wa_innfeit-vuncom_v20  = vl_result.
      wa_innfeit-vuntrib_v20 = vl_result.
      MODIFY t_innfeit FROM wa_innfeit INDEX vl_tabix.
    ENDLOOP.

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

