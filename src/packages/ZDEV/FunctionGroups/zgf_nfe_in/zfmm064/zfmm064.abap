*======================================================================*
*            *      CONFIDENCIAL E PROPRIETÁRIO         *              *
*            *       COPYRIGHT 2016, @NETSHOES          *              *
*            *     TODOS OS DIREITOS RESERVADOS         *              *
*======================================================================*
*  Versão: 0001          | Data:07/08/2018    | CH: FI-1777            *
*  Autor: Luiz C.A.Cremm | Analista Funcional: Cristiano Bermar        *
*  Descrição:              Melhorias no Pagto de Royalties             *
*======================================================================*
FUNCTION zfmm064.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  TABLES
*"      T_ITEM STRUCTURE  ZESMM029
*"      T_BAPIRET2 TYPE  BAPIRETTAB
*"----------------------------------------------------------------------

  CLEAR: it_extdata[], wa_extdata, wa_item, wa_ekko.
  LOOP AT t_item INTO wa_item.

    CALL FUNCTION 'WCB_EKKO_SINGLE_READ'
      EXPORTING
        i_ebeln   = wa_item-ponumber
      IMPORTING
        e_ekko    = wa_ekko
      EXCEPTIONS
        not_found = 1
        OTHERS    = 2.

    MOVE : sy-mandt         TO wa_extdata-mandt,
           wa_item-ponumber TO wa_extdata-mblnr,
           wa_item-poitem   TO wa_extdata-zeile,
           wa_item-cprod    TO wa_extdata-matnr,
           wa_ekko-lifnr    TO wa_extdata-lifnr,
           sy-datum         TO wa_extdata-bldat.

    APPEND wa_extdata TO it_extdata.
  ENDLOOP.

  CLEAR it_bapiret2[].
  CALL FUNCTION 'ZFMM061'
    TABLES
      it_extdata  = it_extdata
      it_bapiret2 = it_bapiret2.

  " Carrega log de erro
  LOOP AT it_bapiret2 INTO wa_bapiret2.
    APPEND wa_bapiret2 TO t_bapiret2.
  ENDLOOP.

ENDFUNCTION.

----------------------------------------------------------------------------------

