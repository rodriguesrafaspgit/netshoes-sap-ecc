FUNCTION zfnfe006.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  TABLES
*"      T_CFOP_GRAT STRUCTURE  ZESNFE009
*"----------------------------------------------------------------------

************************************************************************
* Tabelas Internas
************************************************************************
  DATA: ti_tvarvc TYPE TABLE OF tvarvc.
************************************************************************
* Work Areas
************************************************************************
  DATA: wa_cfop_grat TYPE zesnfe009,
        wa_tvarvc    TYPE tvarvc.
************************************************************************
* Lógica Principal
************************************************************************
* Seleciona CFOP gratuito na TVARVC
  SELECT *
  INTO TABLE ti_tvarvc
  FROM tvarvc
  WHERE name = 'ZNFE_IN_CFOP_PED_GRAT'.

* Monta tabela com CFOP de pedidos gratuitos
  LOOP AT ti_tvarvc INTO wa_tvarvc.
    wa_cfop_grat-cfop_grat = wa_tvarvc-low.
    APPEND wa_cfop_grat TO t_cfop_grat.
    CLEAR wa_cfop_grat.
  ENDLOOP.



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

