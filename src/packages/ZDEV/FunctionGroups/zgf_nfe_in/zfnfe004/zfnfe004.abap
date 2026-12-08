FUNCTION zfnfe004.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_ZTBNFE001) TYPE  ZTBNFE001 OPTIONAL
*"  TABLES
*"      T_ZTBNFE002 STRUCTURE  ZESNFE005
*"----------------------------------------------------------------------

  DATA: ti_ztbnfe002     TYPE TABLE OF ztbnfe002,
        wa_ztbnfe002     TYPE ztbnfe002,
        wa_ztbnfe002_aux TYPE zesnfe005.

  IF i_ztbnfe001 IS NOT INITIAL.
    MODIFY ztbnfe001 FROM i_ztbnfe001.
  ENDIF.

  IF t_ztbnfe002[] IS NOT INITIAL.
    LOOP AT t_ztbnfe002 INTO wa_ztbnfe002_aux.
      wa_ztbnfe002-nfeid       = wa_ztbnfe002_aux-nfeid.
      wa_ztbnfe002-item        = wa_ztbnfe002_aux-item.
      wa_ztbnfe002-data        = wa_ztbnfe002_aux-data.
      wa_ztbnfe002-hora        = wa_ztbnfe002_aux-hora.
      wa_ztbnfe002-mat_forn    = wa_ztbnfe002_aux-mat_forn.
      wa_ztbnfe002-mat_sap     = wa_ztbnfe002_aux-mat_sap.
      wa_ztbnfe002-erro        = wa_ztbnfe002_aux-erro.
      wa_ztbnfe002-msg         = wa_ztbnfe002_aux-msg.
      wa_ztbnfe002-log_enviado = wa_ztbnfe002_aux-log_enviado.
      APPEND wa_ztbnfe002 TO ti_ztbnfe002.
      CLEAR wa_ztbnfe002.
    ENDLOOP.
    MODIFY ztbnfe002 FROM TABLE ti_ztbnfe002.
  ENDIF.

  COMMIT WORK AND WAIT.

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

