FUNCTION zfnfe007.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_NNF) TYPE  CHAR9
*"     VALUE(I_SERIE) TYPE  CHAR3
*"     VALUE(I_CNPJ) TYPE  CHAR16
*"  EXPORTING
*"     VALUE(E_PROCESSADO) TYPE  CHAR1
*"----------------------------------------------------------------------

  DATA: vl_lifnr     TYPE lfa1-lifnr,
        wa_ztbnfe013 TYPE ztbnfe013.

* Seleciona numero do fornecedor
  SELECT SINGLE lifnr
  INTO vl_lifnr
  FROM lfa1
  WHERE stcd1 = i_cnpj.


  SELECT SINGLE *
  INTO wa_ztbnfe013
  FROM ztbnfe013
  WHERE nfenum = i_nnf    AND
        series = i_serie  AND
        lifnr  = vl_lifnr AND
        ebeln <> ''.

  IF sy-subrc IS INITIAL.
    e_processado = 'X'.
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

