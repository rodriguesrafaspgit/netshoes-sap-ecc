FUNCTION zfnfe012.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     REFERENCE(I_EBELN) TYPE  EBELN
*"     REFERENCE(I_EBELP) TYPE  EBELP
*"     REFERENCE(I_LIFNR) TYPE  LIFNR
*"  CHANGING
*"     REFERENCE(W_ITEM_CALC) TYPE  ZESNFE021
*"----------------------------------------------------------------------

  DATA: wa_ztbnfe024 TYPE ztbnfe024,
        wa_ekpo      TYPE ekpo,
        vl_qtd_xml   TYPE ekpo-menge,
        vl_menge     TYPE ekpo-menge.

* Seleciona de x para de UM
  SELECT SINGLE *
  INTO wa_ztbnfe024
  FROM ztbnfe024
  WHERE lifnr = i_lifnr AND
        umf   = w_item_calc-ucom.

  CHECK sy-subrc IS INITIAL.

  SELECT SINGLE *
  INTO wa_ekpo
  FROM ekpo
  WHERE ebeln = i_ebeln AND
        ebelp = i_ebelp.

  CHECK sy-subrc IS INITIAL.

  vl_qtd_xml = w_item_calc-qcom.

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

  w_item_calc-qcom = vl_menge.
  w_item_calc-vuncom = w_item_calc-vuncom / ( vl_menge / vl_qtd_xml ).

  CLEAR: vl_qtd_xml, vl_menge.

  IF w_item_calc-qtd_falta IS NOT INITIAL.
    vl_qtd_xml = w_item_calc-qtd_falta.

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

    w_item_calc-qtd_falta = vl_menge.
  ENDIF.

  CLEAR: vl_qtd_xml, vl_menge.

  IF w_item_calc-qtd_sobra IS NOT INITIAL.
    vl_qtd_xml = w_item_calc-qtd_sobra.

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

    w_item_calc-qtd_sobra = vl_menge.
  ENDIF.

  w_item_calc-ucom = wa_ekpo-meins.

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

