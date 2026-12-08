FUNCTION ZFGR001.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     REFERENCE(I_NAME) TYPE  TVARVC-NAME
*"     REFERENCE(I_TYPE) TYPE  TVARVC-TYPE
*"  EXPORTING
*"     REFERENCE(E_ERRO) TYPE  FLAG
*"     REFERENCE(T_PARAMETROS) TYPE  TRG_CHAR60
*"----------------------------------------------------------------------
  CONSTANTS:
        c_tvatvc    LIKE dd02l-tabname VALUE 'TVARVC',
        c_delimiter TYPE c             VALUE '|'.

  DATA: l_options   LIKE rfc_db_opt  OCCURS 0 WITH HEADER LINE,
        l_fields    LIKE rfc_db_fld  OCCURS 0 WITH HEADER LINE,
        l_data      LIKE tab512      OCCURS 0 WITH HEADER LINE,
        lw_param    TYPE srg_char60.

  DATA: l_mand      TYPE tvarvc-mandt,
        l_name      TYPE tvarvc-name,
        l_type      TYPE tvarvc-type,
        l_numb      TYPE tvarvc-numb,
        l_lim       TYPE c.

  REFRESH t_parametros.

  DATA: tl_tvarvc TYPE TABLE OF tvarvc,
        wl_tvarvc LIKE LINE OF tl_tvarvc.

  REFRESH tl_tvarvc.
  SELECT * FROM tvarvc INTO TABLE tl_tvarvc WHERE name = i_name
                                              AND type = i_type.
  LOOP AT tl_tvarvc INTO wl_tvarvc.

    CHECK wl_tvarvc-low  NE space
       OR wl_tvarvc-high NE space.
    CHECK ( wl_tvarvc-type EQ 'P' )
       OR ( wl_tvarvc-type EQ 'S' AND wl_tvarvc-sign NE ' ' AND
       wl_tvarvc-opti NE '  ').

    CLEAR lw_param.
    lw_param-sign   = wl_tvarvc-sign.
    lw_param-option = wl_tvarvc-opti.
    lw_param-low    = wl_tvarvc-low.
    lw_param-high   = wl_tvarvc-high.
    APPEND lw_param TO t_parametros.
  ENDLOOP.

*  CALL FUNCTION 'RFC_READ_TABLE'
*    EXPORTING
*      query_table          = c_tvatvc
*      delimiter            = c_delimiter
*      no_data              = space
*      rowskips             = 0
*      rowcount             = 0
*    TABLES
*      OPTIONS              = l_options
*      fields               = l_fields
*      data                 = l_data
*    EXCEPTIONS
*      table_not_available  = 1
*      table_without_data   = 2
*      option_not_valid     = 3
*      field_not_valid      = 4
*      not_authorized       = 5
*      data_buffer_exceeded = 6
*      OTHERS               = 7.
*
*  IF sy-subrc <> 0.
*    e_erro = 'X'.
*  ELSE.
*    LOOP AT l_data.
*      CLEAR lw_param.
*      SPLIT l_data AT c_delimiter
*            INTO  l_mand
*                  l_name
*                  l_type
*                  l_numb
*                  lw_param-sign
*                  lw_param-option
*                  lw_param-low
*                  lw_param-high
*                  l_lim.
*
*      CHECK lw_param-low  NE space
*         OR lw_param-high NE space.
*      CHECK ( l_type EQ 'P' )
*         OR ( l_type EQ 'S' AND lw_param-sign NE ' ' AND
*         lw_param-option NE '  ').
*
**      CHECK t_parametros-sign NE ' ' .
**      CHECK t_parametros-option NE '  '.
*
*      IF l_name EQ i_name AND l_type EQ i_type.
*        APPEND lw_param TO t_parametros.
*      ENDIF.
**      clear t_parametros.
*    ENDLOOP.
*  ENDIF.

ENDFUNCTION.


*Messages
*----------------------------------------------------------
*
* Message class: 00
*398   & & & &

----------------------------------------------------------------------------------

