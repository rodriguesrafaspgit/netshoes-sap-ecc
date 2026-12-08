FUNCTION zfnfe010.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_CNPJ) TYPE  STCD1
*"  EXPORTING
*"     VALUE(E_ATIVO) TYPE  CHAR1
*"     VALUE(E_EXISTE) TYPE  CHAR1
*"     VALUE(E_VUNCOM) TYPE  CHAR1
*"----------------------------------------------------------------------

  DATA: vl_lifnr        TYPE lfa1-lifnr,
        vl_lifnr_vuncom TYPE lfa1-lifnr,
        wa_ztbnfe029    TYPE ztbnfe029.

  SELECT SINGLE lifnr
  INTO vl_lifnr
  FROM lfa1
  WHERE stcd1 = i_cnpj.

  CHECK sy-subrc IS INITIAL.

  SELECT SINGLE ativo
  INTO e_ativo
  FROM ztbnfe021
  WHERE lifnr = vl_lifnr.

  IF sy-subrc IS INITIAL.
    e_existe = 'X'.
  ENDIF.

  SELECT SINGLE lifnr
  INTO vl_lifnr_vuncom
  FROM ztbnfe030
  WHERE lifnr = vl_lifnr.

  IF sy-subrc IS NOT INITIAL.
    e_vuncom = 'X'.
  ENDIF.

* Verifica se fornecedor esta cadastrado e ativo para romaneio
  SELECT SINGLE *
  INTO wa_ztbnfe029
  FROM ztbnfe029
  WHERE lifnr = vl_lifnr.

  IF wa_ztbnfe029-romaneio IS NOT INITIAL.
    e_existe = 'X'.
    CLEAR e_ativo.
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

