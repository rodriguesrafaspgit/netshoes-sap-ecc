FUNCTION zfnfe016.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_CNPJ) TYPE  STCD1
*"     VALUE(I_NFEID) TYPE  ZEDNFE007
*"     VALUE(I_EBELN) TYPE  EBELN
*"  EXPORTING
*"     VALUE(E_ERRO) TYPE  CHAR100
*"  TABLES
*"      T_MASTER STRUCTURE  ZESMM023 OPTIONAL
*"----------------------------------------------------------------------
****************************************************************************
* Tipos
****************************************************************************
  TYPES: BEGIN OF ty_ekpo,
          ebeln TYPE ekpo-ebeln,
          ebelp TYPE ekpo-ebelp,
          matnr TYPE ekpo-matnr,
         END OF ty_ekpo,

         BEGIN OF ty_mara,
          matnr TYPE mara-matnr,
          groes TYPE mara-groes,
         END OF ty_mara.
****************************************************************************
* Tabelas
****************************************************************************
  DATA: t_ztbmm026 TYPE TABLE OF ztbmm026,
        t_ekpo     TYPE TABLE OF ty_ekpo,
        t_mara     TYPE TABLE OF ty_mara.
****************************************************************************
* Workarea
****************************************************************************
  DATA: w_ztbmm104 TYPE ztbmm104,
        w_ztbmm026 TYPE ztbmm026,
        w_ekpo     TYPE ty_ekpo,
        w_mara     TYPE ty_mara,
        w_master   TYPE zesmm023.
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

* Seleciona fornecedor cadastrado para caixa master
  SELECT SINGLE *
  INTO w_ztbmm104
  FROM ztbmm104
  WHERE lifnr = vl_lifnr.

  CHECK sy-subrc IS INITIAL.

* Seleciona itens caixa master
  SELECT nfeid matnr_forn ean ean_master quantidade
  INTO TABLE t_master
  FROM ztbmm105
  WHERE nfeid = i_nfeid.

* Valida se fornecedor é obrigado a informar caixa master
  IF w_ztbmm104-caixa_master = '1' AND
     t_master[] IS INITIAL.
    e_erro = 'Fornecedor obrigatório informar caixa master para esta NF'.
    RETURN.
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

