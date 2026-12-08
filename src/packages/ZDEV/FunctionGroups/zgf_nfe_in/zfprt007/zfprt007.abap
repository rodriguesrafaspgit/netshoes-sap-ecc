FUNCTION zfprt007.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_DANFE) TYPE  CHAR44
*"  EXPORTING
*"     VALUE(E_HEADER) LIKE  ZTBPRT038 STRUCTURE  ZTBPRT038
*"  TABLES
*"      T_ITENS STRUCTURE  ZTBPRT038_ITEM
*"----------------------------------------------------------------------

  SELECT SINGLE *
    INTO e_header
    FROM ztbprt038
    WHERE danfe_chave EQ i_danfe.
  IF sy-subrc EQ 0.
    SELECT *
      INTO TABLE t_itens
      FROM ztbprt038_item
      WHERE danfe_chave EQ i_danfe.
  ENDIF.

ENDFUNCTION.

----------------------------------------------------------------------------------

