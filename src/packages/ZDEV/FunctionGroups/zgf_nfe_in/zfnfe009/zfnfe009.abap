*======================================================================*
*            *      CONFIDENCIAL E PROPRIETÁRIO         *              *
*            *       COPYRIGHT 2014, @NETSHOES          *              *
*            *     TODOS OS DIREITOS RESERVADOS         *              *
*======================================================================*
* Modificações                                                         *
*======================================================================*
*  Versão: 0001              | Data: 19/04/2018    | CH: FI-1364       *
*  Autor: Rafael R./Vitor A. | Analista Funcional: Vítor Altomare      *
*  Descrição: Melhoria no processo de lógica do processamento de avô   *
*             para pai.                                                *
*======================================================================*
FUNCTION zfnfe009.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  TABLES
*"      T_PAI STRUCTURE  ZESNFE018
*"----------------------------------------------------------------------

  TYPES: BEGIN OF ty_ekpo,
          ebeln TYPE ekpo-ebeln,
          ebelp TYPE ekpo-ebelp,
          matnr TYPE ekpo-matnr,
         END OF ty_ekpo.

  DATA: ti_ekpo   TYPE TABLE OF ty_ekpo,
        wa_ekpo   TYPE          ty_ekpo,
        wa_pai    TYPE          zesnfe018,
        vl_tabix  TYPE          sy-tabix,
        vl_split1 TYPE          string,
        vl_split2 TYPE          string,
        vl_split3 TYPE          string,
        vl_split4 TYPE          string.                     " +0001

  READ TABLE t_pai INTO wa_pai INDEX 1.

  SELECT ebeln ebelp matnr
  INTO TABLE ti_ekpo
  FROM ekpo
  WHERE ebeln = wa_pai-ebeln.

  LOOP AT t_pai INTO wa_pai.
    vl_tabix = sy-tabix.
    READ TABLE ti_ekpo INTO wa_ekpo WITH KEY ebeln = wa_pai-ebeln
                                             ebelp = wa_pai-ebelp.
    CHECK sy-subrc IS INITIAL.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
      EXPORTING
        input  = wa_ekpo-matnr
      IMPORTING
        output = wa_ekpo-matnr.

*    SPLIT wa_ekpo-matnr AT '-' INTO vl_split1 vl_split2 vl_split3.           " -0001
*    CONCATENATE vl_split1 vl_split2 INTO wa_pai-mat_pai SEPARATED BY '-'.    " -0001

    SPLIT wa_ekpo-matnr AT '-' INTO vl_split1 vl_split2 vl_split3 vl_split4. " +0001
    CONCATENATE vl_split1 vl_split2 vl_split3 INTO wa_pai-mat_pai SEPARATED BY '-'. " +0001

    MODIFY t_pai FROM wa_pai INDEX vl_tabix TRANSPORTING mat_pai.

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

