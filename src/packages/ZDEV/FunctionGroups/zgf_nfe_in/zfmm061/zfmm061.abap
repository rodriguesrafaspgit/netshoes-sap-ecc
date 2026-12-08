FUNCTION zfmm061.
*"----------------------------------------------------------------------
*"*"Módulo função atualização:
*"
*"*"Interface local:
*"  TABLES
*"      IT_EXTDATA STRUCTURE  ZSTMM052
*"      IT_BAPIRET2 TYPE  BAPIRET2_T
*"----------------------------------------------------------------------
*  Versão: 0000(Criação)    | Data: 17/07/2018    | CH: FI-1777        *
*  Autor: Luiz.C.A.Cremm    | Analista Funcional: Cristiano Bermar     *
*  Descrição: Melhorias no processo de pgto de Royalties               *
*======================================================================*
  " Busca parametros
  CALL FUNCTION 'ZFGR001'
    EXPORTING
      i_name       = 'ZMM_ROYALTIES_AEDAT'
      i_type       = 'P'
    IMPORTING
      t_parametros = tl_aedat.
  READ TABLE tl_aedat INTO v_aedat INDEX 1.
** Consiste datas dos itens conforme parametro
  CLEAR v_ok.
  LOOP AT it_extdata INTO wa_extdata WHERE bldat GE v_aedat-low.
    MOVE 'S' TO v_ok. " Sim tratar
    EXIT.
  ENDLOOP.

  IF NOT v_ok IS INITIAL.
    " Valida se a planta foi inserida corretamente
    CLEAR : it_bapiret2[], v_ok.
    LOOP AT it_extdata INTO wa_extdata.
      CLEAR v_ok.
      IF wa_extdata-matnr IS INITIAL.
        CONTINUE.
      ENDIF.
      IF sy-uname EQ 'RFC_NFE'.
        " Busca fornecedor pelo GRC.
        SELECT SINGLE lifnr INTO wa_extdata-lifnr
        FROM   ekko
        WHERE  ebeln EQ wa_extdata-mblnr.
        " Busca material pelo GRC.
        SELECT SINGLE matnr INTO wa_extdata-matnr
        FROM   ekpo
        WHERE  ebeln EQ wa_extdata-mblnr
        AND    ebelp EQ wa_extdata-zeile.
      ENDIF.
      " Busca material.
      CLEAR v_brand_id.
      SELECT SINGLE brand_id INTO v_brand_id
      FROM mara
      WHERE matnr EQ wa_extdata-matnr.
      IF NOT sy-subrc IS INITIAL.
        MOVE 'E' TO v_ok. " Erro do Material
      ELSE.
        " Valida Marca do Material p/ Royaties
        CLEAR wa_ztbmm078.
        SELECT SINGLE * INTO wa_ztbmm078
        FROM  ztbmm078
        WHERE brand_id EQ v_brand_id
          AND dt_ini <= sy-datum
          AND dt_fim >= sy-datum.

*        IF  sy-subrc IS INITIAL AND sy-datum BETWEEN wa_ztbmm078-dt_ini AND wa_ztbmm078-dt_fim.
        IF  sy-subrc IS INITIAL.
         "IF sy-tcode EQ 'MIRO' OR sy-tcode EQ 'ZMM019' OR sy-tcode EQ 'ZTMM240'.
          IF sy-tcode EQ 'ZMM019' OR sy-tcode EQ 'ZTMM240'.
            CLEAR v_ok.
            PERFORM trata_material USING wa_extdata-matnr v_matnr.
            CONCATENATE 'SKU' v_matnr 'MARCA' v_brand_id 'COM ROYALTIES ATIVO' INTO v_msg1 SEPARATED BY space.
            v_msg2 = 'UTILIZAR A TRANSAÇÃO ZTMM042'.
            v_msg3 = 'PARA O PROCESSO DE DEVOLUÇÃO'.
            it_bapiret2-type        = 'E'.
            it_bapiret2-id          = 'ZNFE_MSG'.
            it_bapiret2-number      = '000'.
            it_bapiret2-message_v1  = v_msg1.
            it_bapiret2-message_v2  = v_msg2.
            it_bapiret2-message_v3  = v_msg3.
            it_bapiret2-message_v4  = v_msg4.
            APPEND it_bapiret2.
          ELSE.
            " Valida Material/Marca
            CLEAR wa_ztbmm071.
            SELECT SINGLE * INTO wa_ztbmm071
            FROM   ztbmm071
            WHERE  matnr    EQ wa_extdata-matnr
            AND    forn_fat EQ wa_extdata-lifnr
            AND    pendente EQ ' '.
            IF NOT sy-subrc IS INITIAL.
              MOVE 'E' TO v_ok. " Erro na validação
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.
      CHECK NOT v_ok IS INITIAL.
      PERFORM trata_material USING wa_extdata-matnr v_matnr.
      CONCATENATE 'OC/IT-' wa_extdata-mblnr '-' wa_extdata-zeile INTO v_msg1 SEPARATED BY space.
      CONCATENATE '/SKU'   v_matnr                               INTO v_msg2 SEPARATED BY space.
      CONCATENATE '/FORN_FAT' wa_extdata-lifnr                   INTO v_msg3 SEPARATED BY space.
      MOVE        '- Royalties não previsto/liberado.'           TO   v_msg4.
      it_bapiret2-type        = 'E'.
      it_bapiret2-id          = 'ZNFE_MSG'.
      it_bapiret2-number      = '000'.
      it_bapiret2-message_v1  = v_msg1.
      it_bapiret2-message_v2  = v_msg2.
      it_bapiret2-message_v3  = v_msg3.
      it_bapiret2-message_v4  = v_msg4.
      APPEND it_bapiret2.
    ENDLOOP.
  ENDIF.

ENDFUNCTION.

----------------------------------------------------------------------------------

