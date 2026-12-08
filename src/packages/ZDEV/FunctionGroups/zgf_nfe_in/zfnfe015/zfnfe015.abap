FUNCTION zfnfe015.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_CNPJ) TYPE  STCD1
*"     VALUE(I_NFEID) TYPE  ZEDNFE007
*"     VALUE(I_EBELN) TYPE  EBELN
*"  EXPORTING
*"     VALUE(E_ERRO) TYPE  CHAR1
*"  TABLES
*"      T_ROMANEIO STRUCTURE  ZESNFE026
*"----------------------------------------------------------------------

****************************************************************************
* Tabelas Internas
****************************************************************************
****************************************************************************
* Work Areas
****************************************************************************
  DATA: wa_ztbnfe029 TYPE ztbnfe029.
****************************************************************************
* Variáveis
****************************************************************************
  DATA: vl_lifnr TYPE lfa1-lifnr.

****************************************************************************
* Inicio da logica principal
****************************************************************************
* Seleciona codigo do fornecedor
  SELECT SINGLE lifnr
  INTO vl_lifnr
  FROM lfa1
  WHERE stcd1 = i_cnpj.

  CHECK sy-subrc IS INITIAL.

* Seleciona registro na tabela ZTBNFE029 para saber  se o fornecedor esta ativo para romaneio
  SELECT SINGLE *
  INTO wa_ztbnfe029
  FROM ztbnfe029
  WHERE lifnr    = vl_lifnr AND
        romaneio <> ''.

  CHECK sy-subrc IS INITIAL.

* Seleciona romaneio
  SELECT nfeid ebeln ebelp contato_fornecedor telefone_fornecedor email_fornecedor data_entrega centro_entrega cnpj_netshoes
         n_ffornecedor fornecedor sku ean descricao_sku cor tamanho quantidade_maxima quantidade_xml codigo_sku_xml
  INTO TABLE t_romaneio
  FROM ztbnfe028
  WHERE nfeid = i_nfeid AND
        ebeln = i_ebeln.

* Fornecedor é obrigado a ter romaneio caso ele esteja ativo na tabela ZTBNFE028
  IF sy-subrc IS NOT INITIAL.
    e_erro = 'X'.
  ENDIF.
****************************************************************************
* Fim da logica principal
****************************************************************************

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

