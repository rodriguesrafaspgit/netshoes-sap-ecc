FUNCTION zfmm020.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     REFERENCE(I_ENVIA) TYPE  CHAR1 OPTIONAL
*"     REFERENCE(I_REENVIA) TYPE  CHAR1 OPTIONAL
*"     REFERENCE(I_BLOQUEADO) TYPE  CHAR1 OPTIONAL
*"  TABLES
*"      T_ZTBMM034 STRUCTURE  ZTBMM034
*"----------------------------------------------------------------------
*  Versão: 0001          | Data: 06/04/2018    | CH: XXXXXXX           *
*  Autor: Rafael Silva   | Analista Funcional: Rafael Silva            *
*  Descrição: Estorno da entrada da mercadoria quando efetuada pela    *
*  MIGO ou MBST.                                                       *
*======================================================================*

  DATA: o_proxy_est_mov        TYPE REF TO zestoq_co_estoque_movimentacao.

  DATA: tl_output              TYPE zestoq_gerar_movimentacao_est2,
        tl_input               TYPE zestoq_gerar_movimentacao_est1.

  DATA: tl_itens               TYPE zestoq_item_movimentacao_d_tab,
        tl_ztbmm034_upd        TYPE TABLE OF ztbmm034.


  DATA: wa_movimentacao        TYPE zestoq_movimentacao_dto,
        wa_itens               TYPE zestoq_item_movimentacao_dto,
        wa_ztbmm034            TYPE ztbmm034.
*        wa_status_mensagem     TYPE zestoq_resposta_dto.

  DATA: vl_exception           TYPE char1,
*        vl_status_integr       TYPE ztbmm034-status_integr,
*        vl_erromsg             TYPE ztbmm034-erromsg,
        vl_time                TYPE sy-uzeit.

*...Utilizados para envio ao freedom
  DATA:
    tl_parametros TYPE trg_char60,
    wl_parametros TYPE srg_char60,
    vl_legado(1)  TYPE c.

*======================================================================*
  CHECK: ( i_envia IS INITIAL AND i_reenvia IS NOT INITIAL ) OR
         ( i_envia IS NOT INITIAL AND i_reenvia IS INITIAL ).

  CHECK: t_ztbmm034[] IS NOT INITIAL.

*...Busca na tabela de constantes para qual sistema enviar - ABACOS ou FREEDOM
*...Em caso de abacos mantem o processo atual
  CALL FUNCTION 'ZFGR001'
    EXPORTING
      i_name       = 'ZFMM020'
      i_type       = 'P'
    IMPORTING
      t_parametros = tl_parametros.

  READ TABLE tl_parametros INTO wl_parametros
                           INDEX 1.

  IF wl_parametros IS INITIAL.
    vl_legado = 'A'.
  ELSE.
    vl_legado = wl_parametros-low(1).
  ENDIF.

  CASE vl_legado.
    WHEN 'F'.
*...Altera o envio para Freedom
      PERFORM
        f_envia_freedom
          USING
            t_ztbmm034[]
            i_envia
            i_reenvia
            i_bloqueado.

    WHEN 'A'.

      "Insere na tabela Z, antes do envio da interface PI
      "STATUS_INTEGR = '' - Inicializado
      IF i_envia IS NOT INITIAL.
* TGS - Inicio Alteração 1 - 18/08/2015 - Ajuste trava pré venda
*    MODIFY ztbmm034 FROM TABLE t_ztbmm034.
*    COMMIT WORK AND WAIT.
        IF i_bloqueado IS NOT INITIAL.
          wa_ztbmm034-status_integr = 'P'.
          MODIFY t_ztbmm034 FROM wa_ztbmm034 TRANSPORTING status_integr WHERE mblnr <> ''.
          MODIFY ztbmm034 FROM TABLE t_ztbmm034.
          COMMIT WORK AND WAIT.
          RETURN.
        ELSE.
          MODIFY ztbmm034 FROM TABLE t_ztbmm034.
          COMMIT WORK AND WAIT.
        ENDIF.
* TGS - Fim Alteração 1 - 18/08/2015 - Ajuste trava pré venda
      ENDIF.

      SORT t_ztbmm034 BY mblnr.

      LOOP AT t_ztbmm034 INTO wa_ztbmm034.

        wa_movimentacao-identificador_unico = wa_ztbmm034-mblnr.
        wa_movimentacao-ano_referencia      = wa_ztbmm034-mjahr.
        wa_movimentacao-cnpj_fornecedor     = wa_ztbmm034-cnpj.
        wa_movimentacao-numero_nota         = wa_ztbmm034-nfenum.
        wa_movimentacao-serie               = wa_ztbmm034-series.

        CLEAR: wa_itens.

        wa_itens-id_tipo_movimentacao   = wa_ztbmm034-mtype.
        wa_itens-id_almoxarifado        = wa_ztbmm034-almox.
        wa_itens-data_movimenatacao     = wa_ztbmm034-mdata.
        CONVERT DATE wa_ztbmm034-mdata TIME vl_time
                    INTO TIME STAMP wa_itens-data_movimenatacao
                    TIME ZONE 'BRAZIL' .

*    wa_itens-sku                    = wa_ztbmm034-matnr.
        PERFORM f_convert_matnr_output USING wa_ztbmm034-matnr
                                       CHANGING wa_itens-sku.

        wa_itens-direcao                = wa_ztbmm034-direcao.
*    wa_itens-xxxxx                  = wa_ztbmm034-nfdate.
        wa_itens-quantidade_movimentada = wa_ztbmm034-lgmng.
*    wa_itens-xxxxx                  = wa_ztbmm034-cstand.
        wa_itens-custo_liquido          = wa_ztbmm034-cliqui.
        wa_itens-custo_bruto            = wa_ztbmm034-cbruto.

        APPEND wa_itens TO tl_itens.

        "Armazena itens selecionados para atualização da tabela Z
        APPEND wa_ztbmm034 TO tl_ztbmm034_upd.

*----------------------------------------------------------------------*
*   DISPARA INTERFACE PARA CADA DOC. DE MATERIAL
*----------------------------------------------------------------------*
        AT END OF mblnr.

          wa_movimentacao-itens[] = tl_itens[].
          tl_output-gerar_movimentacao_estoque-movimentacao = wa_movimentacao.

          CREATE OBJECT o_proxy_est_mov.

          TRY.
              CALL METHOD o_proxy_est_mov->estoque_movimentacao_ob
                EXPORTING
                  output = tl_output
                IMPORTING
                  input  = tl_input.

            CATCH cx_ai_system_fault .
              vl_exception = 'X'.
          ENDTRY.

          PERFORM f_atualiza_status  TABLES tl_ztbmm034_upd
                                      USING i_envia
                                            i_reenvia
                                            tl_input
                                            wa_ztbmm034-mblnr
                                            vl_exception.

          REFRESH: tl_itens[],
                   tl_ztbmm034_upd[].

          CLEAR: tl_input,
                 tl_output.

        ENDAT.

      ENDLOOP.

  ENDCASE.

ENDFUNCTION.

----------------------------------------------------------------------------------

