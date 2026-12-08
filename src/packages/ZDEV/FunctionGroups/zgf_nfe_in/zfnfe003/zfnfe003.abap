FUNCTION zfnfe003.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_NFEID) TYPE  ZEDNFE007
*"     VALUE(I_SUB_CONT) TYPE  CHAR1
*"     VALUE(I_UF) TYPE  CHAR2
*"     VALUE(I_SIMPLES) TYPE  CHAR1
*"  TABLES
*"      T_ITENS_XML STRUCTURE  ZESNFE001
*"      T_CST STRUCTURE  ZTBNFE009
*"      T_RETURN STRUCTURE  BAPIRET2
*"----------------------------------------------------------------------
*  Versão: 0001          | Data:09/8/2018     | CH: FI - 1777          *
*  Autor: Luiz C.A.Cremm | Analista Funcional: Cristiano Bermar        *
*  Descrição:              Melhorias no Pagto de Royalties             *
*======================================================================*
*  Versão: 0002          | Data: 28/05/2019     | CH:                  *
*  Autor: Rafael Menezes | Analista Funcional: Vitor Altomare          *
*  Descrição: Inclusão de tratativa de exception para                  *
*             cl_alv_table_create=>create_dynamic_table                *
*======================================================================*

*======================================================================*
* Declarações para seleção dinamica do CEST
*======================================================================*
  DATA: fieldcat    TYPE lvc_t_fcat,
        r_fieldcat  LIKE LINE OF fieldcat,
        d_reference TYPE REF TO data.

  FIELD-SYMBOLS: <table>    TYPE STANDARD TABLE,
                 <wa_table> TYPE ANY,
                 <value>    TYPE ANY.

  TYPES: BEGIN OF ty_select,
           line TYPE fieldname,
         END OF ty_select.

  DATA: t_campos   TYPE TABLE OF ty_select WITH HEADER LINE,
        t_tables   TYPE TABLE OF ty_select WITH HEADER LINE,
        t_where    TYPE TABLE OF ty_select WITH HEADER LINE,
        vl_matnr   TYPE string VALUE 'MATNR'.


*======================================================================*
* Types
*======================================================================*
  TYPES: BEGIN OF ty_itens,
          ebeln      TYPE ekpo-ebeln,
          ebelp      TYPE ekpo-ebelp,
          matnr      TYPE ekpo-matnr,
          menge      TYPE ekpo-menge,
          netwr      TYPE ekpo-netwr,
          mwskz      TYPE ekpo-mwskz,
          j_1bnbm    TYPE ekpo-j_1bnbm,
          j_1bmatuse TYPE ekpo-j_1bmatuse,
          j_1bmatorg TYPE ekpo-j_1bmatorg,
         END OF ty_itens,

         BEGIN OF ty_ekko,
           ebeln TYPE ekko-ebeln,
           bsart TYPE ekko-bsart,
           knumv TYPE ekko-knumv,
           unsez TYPE ekko-unsez,
         END OF ty_ekko,

         BEGIN OF ty_konv,
           knumv TYPE konv-knumv,
           kposn TYPE konv-kposn,
           kschl TYPE konv-kschl,
         END OF ty_konv,

         BEGIN OF ty_mara,
           matnr TYPE mara-matnr,
           groes TYPE mara-groes,
         END OF ty_mara,

         BEGIN OF ty_item_roy,                              " +0001
             ebeln      TYPE ebeln,                         " +0001
             ebelp      TYPE ebelp,                         " +0001
             cprod      TYPE zednfe002 ,                    " +0001
           END OF ty_item_roy.                              " +0001

*======================================================================*
* Tabelas Internas
*======================================================================*
  DATA: ti_impostos    TYPE TABLE OF ztb_cod_impostos,
        ti_cfop        TYPE TABLE OF tvarvc,
        ti_cfop_grat   TYPE TABLE OF tvarvc,
        ti_cfop_st_ant TYPE TABLE OF tvarvc,
        ti_itens       TYPE TABLE OF ty_itens,
        ti_ekko        TYPE TABLE OF ty_ekko,
        ti_ekko_knumv  TYPE TABLE OF ty_ekko,
        ti_itens_r0    TYPE TABLE OF ty_itens,
        ti_mara        TYPE TABLE OF ty_mara,
        ti_return      TYPE TABLE OF bapiret2,
        ti_poitem      TYPE TABLE OF  bapimepoitem,
        ti_poitemx     TYPE TABLE OF bapimepoitemx,
        ti_log         TYPE TABLE OF ztbnfe003,
        ti_pocond      TYPE TABLE OF bapimepocond,
        ti_pocondx     TYPE TABLE OF bapimepocondx,
        ti_konv        TYPE TABLE OF ty_konv,
        ti_ztbnfe005   TYPE TABLE OF ztbnfe005,
        ti_pedidos     TYPE TABLE OF zesnfe001,
        ti_ztbmm038    TYPE TABLE OF ztbmm038,
        ti_ztbnfe014   TYPE TABLE OF ztbnfe014,
        ti_cfop_imp    TYPE TABLE OF zesnfe009,
        ti_ztbnfe037   TYPE TABLE OF ztbnfe037,
        ti_ztbnfe039   TYPE TABLE OF ztbnfe039,
        t_item_roy     TYPE TABLE OF ty_item_roy,           " +0001
        t_return_roy   TYPE TABLE OF bapiret2.

*======================================================================*
* Workareas
*======================================================================*
  DATA: wa_imposto     TYPE ztb_cod_impostos,
        wa_cfop        TYPE tvarvc,
        wa_cfop_grat   TYPE tvarvc,
        wa_itens_xml   TYPE zesnfe001,
        wa_itens       TYPE ty_itens,
        wa_itens_r0    TYPE ty_itens,
        wa_return	     TYPE bapiret2,
        wa_return_roy  TYPE bapiret2,
        wa_return_e    TYPE bapiret2,
        wa_poitem	     TYPE bapimepoitem,
        wa_poitemx     TYPE bapimepoitemx,
        wa_ekko        TYPE ty_ekko,
        wa_log         TYPE ztbnfe003,
        wa_poheader	   TYPE	bapimepoheader,
        wa_poheaderx   TYPE	bapimepoheaderx,
        wa_pocond      TYPE bapimepocond,
        wa_pocondx     TYPE bapimepocondx,
        wa_konv        TYPE ty_konv,
        wa_ztbnfe005   TYPE ztbnfe005,
*        wa_j_1btxic2   TYPE j_1btxic2,
        wa_ztbmm038    TYPE ztbmm038,
        wa_cst         TYPE ztbnfe009,
        wa_ztbnfe014   TYPE ztbnfe014,
        wa_cfop_st_ant TYPE tvarvc,
        wa_cfop_imp    TYPE zesnfe009,
        wa_ztbnfe037   TYPE ztbnfe037,
        wa_ztbnfe039   TYPE ztbnfe039,
        wa_mara        TYPE ty_mara,
        wa_pedidos     TYPE zesnfe001,                      " +0001
        wa_item_roy    TYPE ty_item_roy.                    " +0001

*======================================================================*
* Variáveis
*======================================================================*
  DATA: vl_icms          TYPE c,
        vl_ipi           TYPE c,
        vl_pis           TYPE c,
        vl_cofins        TYPE c,
        vl_icst          TYPE c,
        vl_icst_pago     TYPE c,
        vl_icms_cst(3)   TYPE c,
        vl_cbs           TYPE c,
        vl_ibse          TYPE c,
        vl_ibsm          TYPE c,
        vl_cfop          TYPE tvarvc-low,
        vl_tabix         TYPE sy-tabix,
        vl_erro          TYPE c,
        vl_purchaseorder TYPE	bapimepoheader-po_number,
        vl_data          TYPE sy-datum,
        vl_hora          TYPE sy-uzeit,
        vl_ipi_val       TYPE komv-kbetr,
        vl_s_imposto     TYPE komv-kwert,
        vl_c_imposto     TYPE komv-kwert,
        vl_dif_aliqt     TYPE komv-kbetr,
        vl_perc_icms     TYPE komv-kbetr,
        vl_perc_ipi      TYPE komv-kbetr,
        vl_aliq_cofins   TYPE komv-kbetr,
        vl_aliq_pis      TYPE komv-kbetr,
        vl_icms_st       TYPE komv-kwert,
        vl_vuncom        TYPE zesnfe001-vuncom,
        vl_vprod         TYPE komv-kwert,
        vl_iss           TYPE komv-kbetr,
        vl_bas_icms      TYPE komv-kwert,
        vl_bas_ipi       TYPE komv-kwert,
        vl_bas_st        TYPE komv-kwert,
        vl_mva_st        TYPE komv-kbetr,
        vl_aliq_int      TYPE komv-kbetr,
        vl_linha(2)      TYPE n,
        vl_unsez         TYPE ekko-unsez,
        vl_calc_porc     TYPE zesnfe001-vuncom,
        vl_calc_icms     TYPE zesnfe001-vuncom,
        vl_calc_porc_4   TYPE p DECIMALS 4,
        vl_result_4      TYPE p DECIMALS 4,
        vl_tot_imp_4     TYPE p DECIMALS 4,
        vl_tot_imp       TYPE zesnfe001-vuncom,
        vl_formata       TYPE string,
        vl_split1        TYPE string,
        vl_split2        TYPE string,
        vl_tolerancia    TYPE tvarvc-low,
        vl_limite_tol    TYPE komv-kwert,
        vl_dif           TYPE komv-kwert,
        vl_data_inv      TYPE j_1btxst3-validfrom,
        vl_data_agenda   TYPE ztbnfe003-data_agendamento,
        vl_nnf           TYPE ztbprt022-nfenum,
        vl_serie         TYPE ztbprt022-series,
        vl_perc_red      TYPE komv-kbetr,
        vl_cest_dinamico TYPE tvarv-low,
        vl_exclui_icms   TYPE tvarv-low,
        vl_exclui_icms_data TYPE tvarv-low,
        vl_tabela        TYPE string,
        vl_campo         TYPE string,
        vl_pedido_grat   TYPE c,
        vl_sku           TYPE mara-matnr,
        vl_message       TYPE bapi_msg.

*======================================================================*
* Ranges
*======================================================================*
  RANGES: r_origem FOR ekpo-j_1bmatorg.

  " Verifica se CFOP é de pedido gratuito, se for, retorna função
  " sem executar validações e alterações no pedido
  SELECT * INTO TABLE ti_cfop_grat FROM tvarvc
           WHERE name = 'ZNFE_IN_CFOP_PED_GRAT'.

  " Seleciona CFOP de ST Antecipada
  SELECT * INTO TABLE ti_cfop_st_ant FROM tvarvc
           WHERE name = 'ZNFE_CFOP_ST_ANTECIPADA'.

  " Seleciona tabela e campo para select dinamico CEST
  SELECT SINGLE low INTO vl_cest_dinamico FROM tvarvc
                    WHERE name = 'ZNFE_IN_CEST_SELECT_DINAMICO'.
  SPLIT vl_cest_dinamico AT '-' INTO vl_tabela vl_campo.

  " Excluir valor de ICMS da base de PIS e COFINS
  SELECT SINGLE low  INTO vl_exclui_icms FROM tvarvc
                     WHERE name = 'ZRSI_EXCLUDE_ICMS_BASE_MM'.

  " Excluir valor de ICMS da base de PIS e COFINS - Data
  SELECT SINGLE low INTO vl_exclui_icms_data FROM tvarvc
                    WHERE name = 'ZRSI_EXCL_ICMS_BASE_DT_MM'.

  " Seleciona CFOP de importação
  CALL FUNCTION 'ZFNFE013'
    TABLES
      t_cfop_imp = ti_cfop_imp.

  " Se o CFOP for de importação retorno uma chamada vazia
  LOOP AT ti_cfop_imp INTO wa_cfop_imp.
    READ TABLE t_itens_xml INTO wa_itens_xml
                           WITH KEY cfop = wa_cfop_imp-cfop_grat.
    IF sy-subrc IS INITIAL.
      RETURN.
    ENDIF.
  ENDLOOP.

  CLEAR vl_pedido_grat.
  LOOP AT t_itens_xml INTO wa_itens_xml.

    READ TABLE ti_cfop_grat INTO wa_cfop_grat WITH KEY low = wa_itens_xml-cfop.
    IF sy-subrc IS INITIAL.

      vl_pedido_grat = 'X'.
      ti_pedidos[] = t_itens_xml[].
      SORT ti_pedidos BY ebeln.
      DELETE ADJACENT DUPLICATES FROM ti_pedidos COMPARING ebeln.

      IF ti_pedidos[] IS NOT INITIAL.

        SELECT ebeln ebelp matnr menge netwr mwskz j_1bnbm j_1bmatuse j_1bmatorg
               INTO TABLE ti_itens FROM ekpo
               FOR ALL ENTRIES IN ti_pedidos
               WHERE ebeln = ti_pedidos-ebeln.

        DELETE ti_itens WHERE netwr IS INITIAL.

        IF ti_itens[] IS NOT INITIAL.

          SELECT SINGLE dtpre nfenum series
                 INTO (vl_data_agenda, vl_nnf, vl_serie)
                 FROM ztbprt022 WHERE nfeid = i_nfeid.

          vl_data = sy-datum.
          vl_hora = sy-uzeit.

          READ TABLE ti_itens INTO wa_itens INDEX 1.

          " Log de erro - retorno
          wa_return-type       = 'E'.
          wa_return-id         = 'ZNFE_MSG'.
          wa_return-number     = 034.
          wa_return-message_v1 = wa_itens-ebeln.
          APPEND wa_return TO t_return.
          CLEAR wa_return.

          " Log de erro - tabela
          wa_log-nfeid    = i_nfeid.
          wa_log-data     = vl_data.
          wa_log-hora     = vl_hora.
          wa_log-linha    = 1.
          wa_log-ebeln    = wa_itens-ebeln.
          wa_log-nnf      = vl_nnf.
          wa_log-serie    = vl_serie.
          wa_log-data_agendamento = vl_data_agenda.
          wa_log-erro     = 'X'.
          MESSAGE e023(znfe_msg) INTO wa_log-msg WITH wa_itens-ebeln.
          APPEND wa_log TO ti_log.
          CLEAR wa_log.

          PERFORM f_grava_log_validacao TABLES ti_log
                                         USING i_nfeid.

*          DELETE FROM ztbnfe003 WHERE nfeid = i_nfeid.
*          COMMIT WORK.
*          MODIFY ztbnfe003 FROM wa_log.
*          COMMIT WORK.

          RETURN.
        ENDIF.
      ENDIF.
    ENDIF.
  ENDLOOP.

*======================================================================*
* Lógica Principal
*======================================================================*
  IF i_sub_cont IS INITIAL. " Processo Normal

    vl_data = sy-datum.
    vl_hora = sy-uzeit.

    " Seleciona data de agendamento
    SELECT SINGLE dtpre nfenum series INTO (vl_data_agenda, vl_nnf, vl_serie)
           FROM ztbprt022 WHERE nfeid = i_nfeid.

    ti_pedidos[] = t_itens_xml[].
    SORT ti_pedidos BY ebeln.
    DELETE ADJACENT DUPLICATES FROM ti_pedidos COMPARING ebeln.

    " Seleciona de x para CFOP
    SELECT * FROM ztbnfe005 INTO TABLE ti_ztbnfe005 .

    " Código de Imposto para cálculo do IPI
    SELECT * FROM tvarvc INTO TABLE ti_cfop
             WHERE name = 'ZFMCOMPRAS_CFOP'.

    " Seleciona Limite de Tolerancia por Item
    SELECT SINGLE low INTO vl_tolerancia FROM tvarvc
           WHERE name = 'ZNFE_IN_TOLERANCIA_ITEM'.

    TRANSLATE vl_tolerancia USING ',.'.
    vl_limite_tol = vl_tolerancia.

    " Carregar tabela com os impostos
    SELECT * FROM ztb_cod_impostos INTO TABLE ti_impostos
             WHERE direcao = 1. " Entrada

    " Seleciona itens do pedido, valor, IVA e Origem do Material
    IF ti_pedidos[] IS NOT INITIAL.
      SELECT ebeln ebelp matnr menge netwr mwskz j_1bnbm j_1bmatuse j_1bmatorg
             INTO TABLE ti_itens FROM ekpo
             FOR ALL ENTRIES IN ti_pedidos
             WHERE ebeln = ti_pedidos-ebeln.

      SELECT ebeln bsart knumv unsez
             INTO TABLE ti_ekko FROM ekko
             FOR ALL ENTRIES IN ti_pedidos
             WHERE ebeln = ti_pedidos-ebeln.

      IF NOT ti_itens[] IS INITIAL.
        SELECT matnr groes
          INTO TABLE ti_mara
          FROM mara
          FOR ALL ENTRIES IN ti_itens
          WHERE matnr EQ ti_itens-matnr.
      ENDIF.
    ENDIF.

    ti_ekko_knumv[] = ti_ekko[].
    SORT ti_ekko_knumv BY knumv.
    DELETE ADJACENT DUPLICATES FROM ti_ekko_knumv COMPARING knumv.

    IF ti_ekko_knumv[] IS NOT INITIAL.
      SELECT knumv kposn kschl INTO TABLE ti_konv
             FROM konv FOR ALL ENTRIES IN ti_ekko_knumv
             WHERE knumv = ti_ekko_knumv-knumv.
    ENDIF.

    SORT ti_itens BY ebeln ebelp.

    " Seleciona CEST
    IF vl_tabela IS NOT INITIAL.
      " Material
      r_fieldcat-fieldname = 'MATNR'.
      r_fieldcat-ref_field = 'MATNR'.
      r_fieldcat-ref_table = vl_tabela.
      APPEND r_fieldcat TO fieldcat.

      " CEST
      " Esse campo é carregado do parâmetro ZNFE_IN_CEST_SELECT_DINAMICO
      r_fieldcat-fieldname = vl_campo.
      r_fieldcat-ref_field = vl_campo.
      r_fieldcat-ref_table = vl_tabela.
      APPEND r_fieldcat TO fieldcat.

      " Método Estático que cria a tabela interna do tipo do fieldcat
      " Esse método está sendo "emprestado" da classe de ALV, só para
      " a montagem da tabela interna de maneira dinâmica
      CALL METHOD cl_alv_table_create=>create_dynamic_table
        EXPORTING
          it_fieldcatalog           = fieldcat
        IMPORTING
          ep_table                  = d_reference
        EXCEPTIONS
          generate_subpool_dir_full = 1
          OTHERS                    = 2.

      IF sy-subrc <> 0.
        " Log de erro - retorno
        wa_return-type       = 'E'.
        wa_return-id         = 'ZNFE_MSG'.
        wa_return-number     = 049.
        wa_return-message_v1 = wa_itens-ebeln.
        wa_return-message_v2 = 'generate_subpool_dir_full'.
        APPEND wa_return TO t_return.
        CLEAR wa_return.

        " Log de erro - tabela
        wa_log-nfeid    = i_nfeid.
        wa_log-data     = vl_data.
        wa_log-hora     = vl_hora.
        wa_log-linha    = 1.
        wa_log-ebeln    = wa_itens-ebeln.
        wa_log-nnf      = vl_nnf.
        wa_log-serie    = vl_serie.
        wa_log-data_agendamento = vl_data_agenda.
        wa_log-erro     = 'X'.
        MESSAGE e049(znfe_msg) INTO wa_log-msg WITH wa_itens-ebeln 'generate_subpool_dir_full'.
        APPEND wa_log TO ti_log.
        CLEAR wa_log.
        PERFORM f_grava_log_validacao TABLES ti_log
                                       USING i_nfeid.

*        DELETE FROM ztbnfe003 WHERE nfeid = i_nfeid.
*        COMMIT WORK.
*        MODIFY ztbnfe003 FROM wa_log.
*        COMMIT WORK.
        RETURN.
      ELSE.
        ASSIGN d_reference->* TO <table>.
      ENDIF.

      " Monta tabela com os Campos que serão selecionados
      LOOP AT fieldcat INTO r_fieldcat  .
        t_campos-line = r_fieldcat-fieldname.
        APPEND t_campos.
      ENDLOOP.

      " Tabela onde será feito o Select
      t_tables-line = vl_tabela.

      " Cláusula Where do Select
      " O where é sempre com MATNR
      LOOP AT ti_itens INTO wa_itens.
        CONCATENATE '''' wa_itens-matnr '''' INTO vl_formata.
        CONCATENATE 'MATNR' '=' vl_formata INTO t_where-line SEPARATED BY space.
        APPEND t_where.
        AT LAST.
          EXIT.
        ENDAT.
        t_where-line = 'OR'.
        APPEND t_where.
      ENDLOOP.
      CLEAR wa_itens.

      " Select Dinâmico
      SELECT (t_campos)
       INTO TABLE <table>
       FROM (t_tables-line)
       WHERE (t_where).
    ENDIF.

    " Seleciona CEST
    " Verifica se deve alterar CST e CFOP - Inicio
    IF i_uf = 'SP'.

      CONCATENATE sy-datum+6(2) sy-datum+4(2) sy-datum(4) INTO vl_formata.

      CALL FUNCTION 'CONVERSION_EXIT_INVDT_INPUT'
        EXPORTING
          input  = vl_formata
        IMPORTING
          output = vl_data_inv.

      SELECT * INTO TABLE ti_ztbmm038 FROM ztbmm038
               WHERE strib = 'X'.

      LOOP AT t_itens_xml INTO wa_itens_xml WHERE ( icms_cst = '00' OR
                                                    icms_cst = '10' OR
                                                    icms_cst = '20' OR
                                                    icms_cst = '70').

        vl_tabix = sy-tabix.
        READ TABLE ti_cfop_st_ant INTO wa_cfop_st_ant
                                  WITH KEY low = wa_itens_xml-cfop.

        CHECK sy-subrc IS INITIAL.

        READ TABLE ti_itens INTO wa_itens
                            WITH KEY ebeln = wa_itens_xml-ebeln
                                     ebelp = wa_itens_xml-ebelp
                                     BINARY SEARCH.
        CHECK sy-subrc IS INITIAL.

        READ TABLE ti_ztbmm038 INTO wa_ztbmm038
                               WITH KEY matnr = wa_itens-matnr.
        CHECK sy-subrc IS INITIAL.

        wa_itens_xml-icms_cst = '60'.

        IF wa_itens_xml-cfop(1) = '5'.
          wa_itens_xml-cfop = '5405'.
        ELSEIF wa_itens_xml-cfop(1) = '6'.
          wa_itens_xml-cfop = '6405'.
        ENDIF.

        MODIFY t_itens_xml FROM wa_itens_xml INDEX vl_tabix TRANSPORTING icms_cst cfop.

        READ TABLE t_cst INTO wa_cst WITH KEY ebeln = wa_itens_xml-ebeln
                                              ebelp = wa_itens_xml-ebelp.
        vl_tabix = sy-tabix.
        CHECK sy-subrc IS INITIAL.

        wa_cst-cst_icms = '60'.
        wa_cst-cfop     = wa_itens_xml-cfop.
        MODIFY t_cst FROM wa_cst INDEX vl_tabix TRANSPORTING cst_icms cfop.
      ENDLOOP.
    ENDIF.

    LOOP AT t_itens_xml INTO wa_itens_xml.
      CLEAR: wa_return,
             wa_log,
             wa_imposto,
             vl_erro,
             vl_icms_cst,
             vl_icst,
             vl_icst_pago,
             vl_icms,
             vl_ipi,
             vl_cfop,
             vl_pis,
             vl_cofins,
             wa_itens,
             wa_ztbnfe005.

      vl_tabix = sy-tabix.
      READ TABLE ti_itens INTO wa_itens
                          WITH KEY ebeln = wa_itens_xml-ebeln
                                   ebelp = wa_itens_xml-ebelp.

      READ TABLE ti_ztbnfe005 INTO wa_ztbnfe005
                              WITH KEY xcfop  = wa_itens_xml-cfop
                                       matuse = wa_itens-j_1bmatuse.

      IF sy-subrc IS NOT INITIAL.
        READ TABLE ti_ztbnfe005 INTO wa_ztbnfe005 WITH KEY xcfop  = wa_itens_xml-cfop
                                                           matuse = ''.
      ENDIF.

      TRANSLATE wa_ztbnfe005-cfop USING '/ '.
      CONDENSE wa_ztbnfe005-cfop NO-GAPS.

      " Verificar se os grupos de campos por impostos estão preenchidos
      WRITE wa_itens_xml-icms_cst TO vl_icms_cst.
      IF vl_icms_cst = '10' OR vl_icms_cst = '70' OR vl_icms_cst = '30'.
        vl_icst = 'X'.
      ENDIF.
      IF vl_icms_cst = '60'.
        vl_icst_pago = 'X'.
      ENDIF.

      IF NOT wa_itens_xml-base_icms IS INITIAL OR
         NOT wa_itens_xml-aliq_icms IS INITIAL OR
         NOT wa_itens_xml-val_icms  IS INITIAL.

        IF wa_itens_xml-base_icms IS INITIAL.
          vl_erro = 'X'.
        ENDIF.

        IF  wa_itens_xml-aliq_icms IS INITIAL AND
            wa_itens_xml-base_icms IS INITIAL.
          vl_erro = 'X'.
        ENDIF.

        IF wa_itens_xml-val_icms  IS INITIAL AND
           wa_itens_xml-base_icms IS INITIAL.
          vl_erro = 'X'.
        ENDIF.

        IF vl_erro IS INITIAL AND
           vl_icst_pago IS INITIAL.
          vl_icms = 'X'.
        ENDIF.

        IF NOT vl_icms                IS INITIAL AND
           NOT wa_itens_xml-base_icms IS INITIAL AND
               wa_itens_xml-aliq_icms IS INITIAL AND
               wa_itens_xml-val_icms  IS INITIAL.
          CLEAR vl_icms.
        ENDIF.
      ENDIF.

      IF NOT wa_itens_xml-aliq_ipi IS INITIAL OR
         NOT wa_itens_xml-val_ipi  IS INITIAL.
        IF wa_itens_xml-base_ipi   IS INITIAL.
          vl_erro = 'X'.
        ENDIF.
        IF wa_itens_xml-aliq_ipi IS INITIAL.
          vl_erro = 'X'.
        ENDIF.
        IF wa_itens_xml-val_ipi IS INITIAL.
          vl_erro = 'X'.
        ENDIF.

        IF vl_erro IS INITIAL.
          vl_ipi = 'X'.
        ENDIF.
      ENDIF.

      CLEAR: wa_cfop, vl_cfop.
      IF NOT wa_ztbnfe005-cfop IS INITIAL.
        vl_cfop = wa_ztbnfe005-cfop.
        READ TABLE ti_cfop INTO wa_cfop WITH KEY low = vl_cfop.
        IF sy-subrc IS INITIAL.
          vl_pis    = 'X'.
          vl_cofins = 'X'.
        ENDIF.
      ENDIF.

      IF wa_itens_xml-val_pis IS INITIAL.
        CLEAR vl_pis.

      ENDIF.
      IF wa_itens_xml-val_cofins IS INITIAL.
        CLEAR vl_cofins.
      ENDIF.

      IF NOT wa_itens_xml-val_cbs IS INITIAL.
        vl_cbs = 'X'.
      ENDIF.

      IF NOT wa_itens_xml-val_ibse IS INITIAL.
        vl_ibse = 'X'.
      ENDIF.

      IF NOT wa_itens_xml-val_ibsm IS INITIAL.
        vl_ibsm = 'X'.
      ENDIF.

      " Retira creditos de PIS/COFINS para brindes
      CLEAR wa_ekko.
      READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_itens-ebeln.
      IF wa_ekko-bsart EQ 'ZBRC'.
        CLEAR: vl_pis, vl_cofins.
      ENDIF.

      " Se for simples nacional, sempre determina codigo de imposto com ICMS
      IF i_simples IS NOT INITIAL.
        vl_icms = 'X'.
      ENDIF.

      READ TABLE ti_impostos INTO wa_imposto WITH KEY icms      = vl_icms
                                                      icst      = vl_icst
                                                      icst_pago = vl_icst_pago
                                                      ipi       = vl_ipi
                                                      pis       = vl_pis
                                                      cofins    = vl_cofins
                                                      cbs       = vl_cbs
                                                      ibse      = vl_ibse
                                                      ibsm      = vl_ibsm.

      IF NOT sy-subrc IS INITIAL.
        " Log de erro - retorno
        wa_return-type       = 'E'.
        wa_return-id         = 'ZNFE_MSG'.
        wa_return-number     = 012.
        wa_return-message_v1 = wa_itens_xml-cprod.
        wa_return-message_v2 = wa_itens_xml-ebeln.
        wa_return-message_v3 = wa_itens_xml-ebelp.
        wa_return-message_v4 = wa_itens_xml-ncm.
        APPEND wa_return TO t_return.
        CLEAR wa_return.

        " Log de erro - tabela
        wa_log-nfeid    = i_nfeid.
        wa_log-mat_forn = wa_itens_xml-cprod.
        wa_log-data     = vl_data.
        wa_log-hora     = vl_hora.
        wa_log-linha    = 1.
        wa_log-ebeln    = wa_itens_xml-ebeln.
        wa_log-ebelp    = wa_itens_xml-ebelp.
        wa_log-ncm      = wa_itens_xml-ncm.
        wa_log-nnf      = vl_nnf.
        wa_log-serie    = vl_serie.
        wa_log-data_agendamento = vl_data_agenda.
        wa_log-erro     = 'X'.
        MESSAGE e012(znfe_msg) INTO wa_log-msg
                               WITH wa_itens_xml-cprod
                                    wa_itens_xml-ebeln
                                    wa_itens_xml-ebelp
                                    wa_itens_xml-ncm.
        APPEND wa_log TO ti_log.
        CLEAR wa_log.

        CONTINUE.
      ELSE.
        wa_itens_xml-mwskz = wa_imposto-mwskz.
      ENDIF.

      MODIFY t_itens_xml FROM wa_itens_xml INDEX vl_tabix TRANSPORTING mwskz.

      " Monta tabela de divergencias de CEST
      UNASSIGN: <wa_table>, <value>.
      READ TABLE <table> ASSIGNING <wa_table> WITH KEY (vl_matnr) = wa_itens-matnr.
      IF sy-subrc IS INITIAL.
        CONCATENATE '<WA_TABLE>-' vl_campo INTO vl_formata.
        ASSIGN (vl_formata) TO <value>.
        CHECK <value> IS ASSIGNED.
        IF <value> <> wa_itens_xml-cest.
          wa_ztbnfe037-matnr          = wa_itens-matnr.
          wa_ztbnfe037-data           = vl_data.
          wa_ztbnfe037-cest_cadastro  = <value>.
          wa_ztbnfe037-cest_xml       = wa_itens_xml-cest.
          APPEND wa_ztbnfe037 TO ti_ztbnfe037.
          CLEAR wa_ztbnfe037.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " Log de erro - tabela
    IF ti_log[] IS NOT INITIAL.
      PERFORM f_grava_log_validacao TABLES ti_log
                                     USING i_nfeid.
*      DELETE FROM ztbnfe003 WHERE nfeid = i_nfeid.
*      COMMIT WORK.
*      MODIFY ztbnfe003 FROM TABLE ti_log.
*      COMMIT WORK.
      RETURN.
    ENDIF.

    " Se origem do material no pedido for diferente do xml, atualiza pedido
    CLEAR vl_purchaseorder.
    LOOP AT t_itens_xml INTO wa_itens_xml.
      READ TABLE ti_itens INTO wa_itens WITH KEY ebeln = wa_itens_xml-ebeln
                                                 ebelp = wa_itens_xml-ebelp.

      CHECK sy-subrc IS INITIAL AND
            wa_itens-j_1bmatorg <> wa_itens_xml-origem.

      wa_ztbnfe039-matnr        = wa_itens-matnr.
      wa_ztbnfe039-data         = sy-datum.
      wa_ztbnfe039-ori_original = wa_itens-j_1bmatorg.
      wa_ztbnfe039-ori_novo     = wa_itens_xml-origem.
      APPEND wa_ztbnfe039 TO ti_ztbnfe039.

      vl_purchaseorder = wa_itens-ebeln.
      wa_poitem-po_item    = wa_itens-ebelp.
      wa_poitem-mat_origin = wa_itens_xml-origem.
      wa_poitem-conf_ctrl  = '0004'.
      wa_poitem-delete_ind = space.
      APPEND wa_poitem TO ti_poitem.
      CLEAR wa_poitem.

      wa_poitemx-po_item    = wa_itens-ebelp.
      wa_poitemx-mat_origin = 'X'.
      wa_poitemx-conf_ctrl  = 'X'.
      wa_poitemx-delete_ind = 'X'.
      APPEND wa_poitemx TO ti_poitemx.
      CLEAR wa_poitemx.
    ENDLOOP.

    " Grava log de modificação da origem de material no pedido
    IF ti_ztbnfe039 IS NOT INITIAL.
      MODIFY ztbnfe039 FROM TABLE ti_ztbnfe039.
      REFRESH: ti_ztbnfe039.
    ENDIF.

    IF vl_purchaseorder IS NOT INITIAL.
      CALL FUNCTION 'BAPI_PO_CHANGE'
        EXPORTING
          purchaseorder = vl_purchaseorder
        TABLES
          return        = ti_return
          poitem        = ti_poitem
          poitemx       = ti_poitemx.

      " Verifica se deu erro
      DELETE ti_return WHERE type <> 'E'.
      IF ti_return[] IS INITIAL.
        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
          EXPORTING
            wait = 'X'.
      ELSE.
        LOOP AT ti_return INTO wa_return.
          TRY.
              CLEAR vl_message.
              zclgr004=>convert_messages(
                EXPORTING
                  in_msgid   = wa_return-id
                  in_msgno   = wa_return-number
                  in_msgv1   = wa_return-message_v1
                  in_msgv2   = wa_return-message_v2
                  in_msgv3   = wa_return-message_v3
                  in_msgv4   = wa_return-message_v4
                CHANGING
                  ot_message = vl_message ).
              IF NOT vl_message IS INITIAL.
                " Log de erro - retorno
                CLEAR wa_return.
                wa_return-type       = 'E'.
                wa_return-id         = 'ZNFE_MSG'.
                wa_return-number     = 000.
                wa_return-message_v1 = vl_message.
                APPEND wa_return TO t_return.
                CLEAR wa_return.

                " Log de erro - tabela
                wa_log-nfeid    = i_nfeid.
                wa_log-mat_forn = wa_itens_xml-cprod.
                wa_log-data     = vl_data.
                wa_log-hora     = vl_hora.
                wa_log-linha    = 1.
                wa_log-ebeln    = wa_itens_xml-ebeln.
                wa_log-ebelp    = wa_itens_xml-ebelp.
                wa_log-ncm      = wa_itens_xml-ncm.
                wa_log-nnf      = vl_nnf.
                wa_log-serie    = vl_serie.
                wa_log-data_agendamento = vl_data_agenda.
                wa_log-erro     = 'X'.
                MESSAGE e021(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-cprod
                                                            wa_itens_xml-ebeln
                                                            wa_itens_xml-ebelp
                                                            wa_itens_xml-ncm.
                APPEND wa_log TO ti_log.
                CLEAR wa_log.


              ENDIF.
            CATCH zcx_gr001 .
              LOOP AT ti_poitem INTO wa_poitem.
                READ TABLE t_itens_xml INTO wa_itens_xml WITH KEY ebeln = vl_purchaseorder
                                                                  ebelp = wa_poitem-po_item.
                IF sy-subrc IS INITIAL.
                  " Log de erro - retorno
                  wa_return-type       = 'E'.
                  wa_return-id         = 'ZNFE_MSG'.
                  wa_return-number     = 032.
                  wa_return-message_v1 = wa_itens_xml-cprod.
                  wa_return-message_v2 = wa_itens_xml-ebeln.
                  wa_return-message_v3 = wa_itens_xml-ebelp.
                  wa_return-message_v4 = wa_itens_xml-ncm.
                  APPEND wa_return TO t_return.
                  CLEAR wa_return.

                  " Log de erro - tabela
                  wa_log-nfeid    = i_nfeid.
                  wa_log-mat_forn = wa_itens_xml-cprod.
                  wa_log-data     = vl_data.
                  wa_log-hora     = vl_hora.
                  wa_log-linha    = 1.
                  wa_log-ebeln    = wa_itens_xml-ebeln.
                  wa_log-ebelp    = wa_itens_xml-ebelp.
                  wa_log-ncm      = wa_itens_xml-ncm.
                  wa_log-nnf      = vl_nnf.
                  wa_log-serie    = vl_serie.
                  wa_log-data_agendamento = vl_data_agenda.
                  wa_log-erro     = 'X'.
                  MESSAGE e021(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-cprod
                                                              wa_itens_xml-ebeln
                                                              wa_itens_xml-ebelp
                                                              wa_itens_xml-ncm.
                  APPEND wa_log TO ti_log.
                  CLEAR wa_log.
                ENDIF.
              ENDLOOP.
          ENDTRY.
        ENDLOOP.

        vl_erro = 'X'.
      ENDIF.
    ENDIF.

    IF ti_log[] IS NOT INITIAL.
      PERFORM f_grava_log_validacao TABLES ti_log
                                     USING i_nfeid.
*      DELETE FROM ztbnfe003 WHERE nfeid = i_nfeid.
*      COMMIT WORK.
*      MODIFY ztbnfe003 FROM TABLE ti_log.
*      COMMIT WORK.

      RETURN.
    ENDIF.

    REFRESH: ti_return[],
             ti_poitem[],
             ti_poitemx[].
    CLEAR vl_purchaseorder.

    " Separa itens com IVA = R0
    ti_itens_r0[] = ti_itens[].
    DELETE ti_itens_r0 WHERE mwskz <> 'R0'.

    " Se existirem itens com IVA = R0, entao usa bapi para alterar o IVA conforme determinado na lógica acima
    LOOP AT ti_itens_r0 INTO wa_itens_r0.
      READ TABLE t_itens_xml INTO wa_itens_xml WITH KEY ebeln = wa_itens_r0-ebeln
                                                        ebelp = wa_itens_r0-ebelp.
      CHECK sy-subrc IS INITIAL.
      vl_purchaseorder   = wa_itens_r0-ebeln.

      wa_poitem-po_item  = wa_itens_r0-ebelp.
      wa_poitem-tax_code = wa_itens_xml-mwskz.
      wa_poitem-bras_nbm = wa_itens_xml-ncm.
      wa_poitem-conf_ctrl  = '0004'.
      wa_poitem-delete_ind = space.

      " Grava Log de alteração de NCM
      IF wa_itens_r0-j_1bnbm <> wa_itens_xml-ncm.
        wa_ztbnfe014-matnr        = wa_itens_r0-matnr.
        wa_ztbnfe014-data         = vl_data.
        wa_ztbnfe014-ncm_original = wa_itens_r0-j_1bnbm.
        wa_ztbnfe014-ncm_novo     = wa_itens_xml-ncm.
        APPEND wa_ztbnfe014 TO ti_ztbnfe014.
        CLEAR wa_ztbnfe014.
      ENDIF.
      APPEND wa_poitem TO ti_poitem.
      CLEAR wa_poitem.

      wa_poitemx-po_item   = wa_itens_r0-ebelp.
      wa_poitemx-tax_code  = 'X'.
      wa_poitemx-bras_nbm  = 'X'.
      wa_poitemx-conf_ctrl = 'X'.
      wa_poitemx-delete_ind = 'X'.
      APPEND wa_poitemx TO ti_poitemx.
      CLEAR wa_poitemx.
    ENDLOOP.

    CLEAR vl_erro.

    IF vl_purchaseorder IS NOT INITIAL.
      CALL FUNCTION 'BAPI_PO_CHANGE'
        EXPORTING
          purchaseorder = vl_purchaseorder
        TABLES
          return        = ti_return
          poitem        = ti_poitem
          poitemx       = ti_poitemx.

      DELETE ti_return WHERE type <> 'E'.
      IF ti_return[] IS INITIAL.
        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
          EXPORTING
            wait = 'X'.
      ELSE.
        SORT ti_return BY type id number message message_v1.
        DELETE ADJACENT DUPLICATES FROM ti_return COMPARING type id number message message_v1.
        " NCM não cadastrado no SAP
        READ TABLE ti_return INTO wa_return_e WITH KEY type = 'E'
                                                       id = '8B'
                                                       number = '329'.
        IF sy-subrc EQ 0.
          " Log de erro - retorno
          wa_return-type       = 'E'.
          wa_return-id         = 'ZNFE_MSG'.
          wa_return-number     = 039.
          wa_return-message_v1 = wa_return_e-message_v1.
          wa_return-message_v2 = wa_return_e-message_v2.
          wa_return-message_v3 = wa_return_e-message_v3.
          wa_return-message_v4 = wa_return_e-message_v4.
          APPEND wa_return TO t_return.
          CLEAR wa_return.
        ELSE.
          LOOP AT ti_return INTO wa_return.
            TRY.
                CLEAR vl_message.
                zclgr004=>convert_messages(
                  EXPORTING
                    in_msgid   = wa_return-id
                    in_msgno   = wa_return-number
                    in_msgv1   = wa_return-message_v1
                    in_msgv2   = wa_return-message_v2
                    in_msgv3   = wa_return-message_v3
                    in_msgv4   = wa_return-message_v4
                  CHANGING
                    ot_message = vl_message ).
                IF NOT vl_message IS INITIAL.
                  " Log de erro - retorno
                  CLEAR wa_return.
                  wa_return-type       = 'E'.
                  wa_return-id         = 'ZNFE_MSG'.
                  wa_return-number     = 000.
                  wa_return-message_v1 = vl_message.
                  APPEND wa_return TO t_return.
                  CLEAR wa_return.

                  " Log de erro - tabela
                  wa_log-nfeid    = i_nfeid.
                  wa_log-mat_forn = wa_itens_xml-cprod.
                  wa_log-data     = vl_data.
                  wa_log-hora     = vl_hora.
                  wa_log-linha    = 1.
                  wa_log-ebeln    = wa_itens_xml-ebeln.
                  wa_log-ebelp    = wa_itens_xml-ebelp.
                  wa_log-ncm      = wa_itens_xml-ncm.
                  wa_log-nnf      = vl_nnf.
                  wa_log-serie    = vl_serie.
                  wa_log-data_agendamento = vl_data_agenda.
                  wa_log-erro     = 'X'.
                  MESSAGE e013(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-cprod wa_itens_xml-ebeln wa_itens_xml-ebelp wa_itens_xml-ncm.
                  APPEND wa_log TO ti_log.
                  CLEAR wa_log.

                ENDIF.
              CATCH zcx_gr001 .
                LOOP AT ti_poitem INTO wa_poitem.
                  READ TABLE t_itens_xml INTO wa_itens_xml WITH KEY ebeln = vl_purchaseorder
                                                                    ebelp = wa_poitem-po_item.
                  IF sy-subrc IS INITIAL.
                    " Log de erro - retorno
                    wa_return-type       = 'E'.
                    wa_return-id         = 'ZNFE_MSG'.
                    wa_return-number     = 013.
                    wa_return-message_v1 = wa_itens_xml-cprod.
                    wa_return-message_v2 = wa_itens_xml-ebeln.
                    wa_return-message_v3 = wa_itens_xml-ebelp.
                    wa_return-message_v4 = wa_itens_xml-ncm.
                    APPEND wa_return TO t_return.
                    CLEAR wa_return.

                    " Log de erro - tabela
                    wa_log-nfeid    = i_nfeid.
                    wa_log-mat_forn = wa_itens_xml-cprod.
                    wa_log-data     = vl_data.
                    wa_log-hora     = vl_hora.
                    wa_log-linha    = 1.
                    wa_log-ebeln    = wa_itens_xml-ebeln.
                    wa_log-ebelp    = wa_itens_xml-ebelp.
                    wa_log-ncm      = wa_itens_xml-ncm.
                    wa_log-nnf      = vl_nnf.
                    wa_log-serie    = vl_serie.
                    wa_log-data_agendamento = vl_data_agenda.
                    wa_log-erro     = 'X'.
                    MESSAGE e013(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-cprod wa_itens_xml-ebeln wa_itens_xml-ebelp wa_itens_xml-ncm.
                    APPEND wa_log TO ti_log.
                    CLEAR wa_log.
                  ENDIF.
                ENDLOOP.
            ENDTRY.
          ENDLOOP.
        ENDIF.
        vl_erro = 'X'.
      ENDIF.
    ENDIF.

    IF ti_log[] IS NOT INITIAL.
      PERFORM f_grava_log_validacao TABLES ti_log
                                     USING i_nfeid.
*      DELETE FROM ztbnfe003 WHERE nfeid = i_nfeid.
*      COMMIT WORK.
*      MODIFY ztbnfe003 FROM TABLE ti_log.
*      COMMIT WORK.
      RETURN.
    ELSE.
      " Atualiza log de alteração de NCM
      IF ti_ztbnfe014[] IS NOT INITIAL.
        MODIFY ztbnfe014 FROM TABLE ti_ztbnfe014.
        REFRESH: ti_ztbnfe014[].
      ENDIF.
    ENDIF.

    " Seleciona novamente os itens agora com os IVAS atualizados
    REFRESH: ti_itens[],
             ti_return[],
             ti_poitem[],
             ti_poitemx[],
             ti_pocond[],
             ti_pocondx[].
    CLEAR vl_purchaseorder.

    IF ti_pedidos[] IS NOT INITIAL.
      SELECT ebeln ebelp matnr menge netwr mwskz j_1bnbm j_1bmatuse j_1bmatorg
             INTO TABLE ti_itens FROM ekpo
             FOR ALL ENTRIES IN ti_pedidos
             WHERE ebeln = ti_pedidos-ebeln.
    ENDIF.

    " Valida valores de impostos, depois, valida valor liquido e altera no pedido quando no xml for menor
    LOOP AT t_itens_xml INTO wa_itens_xml.
      CLEAR: vl_linha,
             wa_return,
             wa_log,
             wa_itens,
             vl_vuncom.

      " Mantem valor original do VUNCOM
      vl_vuncom = wa_itens_xml-vuncom * 10000.
      vl_vprod  = wa_itens_xml-vprod.

      READ TABLE ti_itens INTO wa_itens WITH KEY ebeln = wa_itens_xml-ebeln
                                                 ebelp = wa_itens_xml-ebelp.

      CLEAR: vl_perc_icms,
             vl_aliq_cofins,
             vl_aliq_pis,
             vl_perc_red.

      CALL FUNCTION 'ZFNFE002'
        EXPORTING
          i_ebeln       = wa_itens-ebeln
          i_ebelp       = wa_itens-ebelp
        IMPORTING
          e_perc_icms   = vl_perc_icms
          e_perc_ipi    = vl_perc_ipi
          e_aliq_cofins = vl_aliq_cofins
          e_aliq_pis    = vl_aliq_pis
          e_perc_red    = vl_perc_red.

      " Verifica se o novo IVA deduz ICMS, PIS e COFINS
      READ TABLE ti_impostos INTO wa_imposto WITH KEY mwskz = wa_itens-mwskz.
      IF sy-subrc IS INITIAL.
        IF wa_imposto-icms IS NOT INITIAL OR
           wa_imposto-icst_pago IS NOT INITIAL.
          wa_itens_xml-vuncom = wa_itens_xml-vuncom - ( wa_itens_xml-val_icms / wa_itens_xml-qcom ).
          IF wa_itens_xml-icms_cst = '51'."Diferimento
            wa_itens_xml-vprod  = wa_itens_xml-vprod - wa_itens_xml-val_icms.
          ELSE.
            wa_itens_xml-vprod  = wa_itens_xml-vprod - ( vl_vprod * ( ( vl_perc_red / 100 ) * ( vl_perc_icms / 100 ) ) ).
          ENDIF.
        ENDIF.
        IF wa_imposto-pis IS NOT INITIAL.
          IF vl_exclui_icms IS INITIAL.
            wa_itens_xml-vuncom = wa_itens_xml-vuncom - ( wa_itens_xml-val_pis / wa_itens_xml-qcom ).
*          wa_itens_xml-vprod  = wa_itens_xml-vprod - wa_itens_xml-val_icms.
            wa_itens_xml-vprod  = wa_itens_xml-vprod - ( vl_vprod * ( vl_aliq_pis / 100 ) ).
          ELSE.
            wa_itens_xml-vuncom = wa_itens_xml-vuncom - ( wa_itens_xml-val_pis / wa_itens_xml-qcom ).
*          wa_itens_xml-vprod  = wa_itens_xml-vprod - wa_itens_xml-val_icms.
            IF wa_itens_xml-icms_cst = '51'."Diferimento
              wa_itens_xml-vprod  = wa_itens_xml-vprod - ( ( vl_vprod - wa_itens_xml-val_icms + wa_itens_xml-val_ipi  ) * ( vl_aliq_pis / 100 ) ).
            ELSE.
              wa_itens_xml-vprod  = wa_itens_xml-vprod - ( ( vl_vprod - ( vl_vprod * ( ( vl_perc_red / 100 ) * ( vl_perc_icms / 100 ) ) + wa_itens_xml-val_ipi ) ) * ( vl_aliq_pis / 100 ) ).
            ENDIF.
          ENDIF.
        ENDIF.
        IF wa_imposto-cofins IS NOT INITIAL.
          IF vl_exclui_icms IS INITIAL.
            wa_itens_xml-vuncom = wa_itens_xml-vuncom - ( wa_itens_xml-val_cofins / wa_itens_xml-qcom ).
*          wa_itens_xml-vprod  = wa_itens_xml-vprod - wa_itens_xml-val_icms.
            wa_itens_xml-vprod  = wa_itens_xml-vprod - ( vl_vprod * ( vl_aliq_cofins / 100 ) ).
          ELSE.
            wa_itens_xml-vuncom = wa_itens_xml-vuncom - ( wa_itens_xml-val_cofins / wa_itens_xml-qcom ).
*          wa_itens_xml-vprod  = wa_itens_xml-vprod - wa_itens_xml-val_icms.
            IF wa_itens_xml-icms_cst = '51'."Diferimento
              wa_itens_xml-vprod  = wa_itens_xml-vprod - ( ( vl_vprod - wa_itens_xml-val_icms + wa_itens_xml-val_ipi ) * ( vl_aliq_cofins / 100 ) ).
            ELSE.
              wa_itens_xml-vprod  = wa_itens_xml-vprod - ( ( vl_vprod - ( vl_vprod * ( ( vl_perc_red / 100 ) * ( vl_perc_icms / 100 ) ) + wa_itens_xml-val_ipi  ) ) * ( vl_aliq_cofins / 100 ) ).
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.
      wa_itens_xml-vprod  = wa_itens_xml-vprod - wa_itens_xml-vdesc.
      " Verifica se valor líquido do xml é menor que no pedido, se for, altera o valor liquido no pedido
      wa_itens-netwr = ( wa_itens-netwr / wa_itens-menge ) * wa_itens_xml-qcom.
      IF wa_itens_xml-vprod <> wa_itens-netwr.

        CLEAR: wa_ekko, vl_tot_imp.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_itens-ebeln.
        IF wa_ekko-unsez IS INITIAL.
          vl_unsez = 'X'.
        ELSE.
          CLEAR vl_unsez.
        ENDIF.

        vl_purchaseorder = wa_itens-ebeln.

        wa_poheader-our_ref  = vl_unsez.
        wa_poheaderx-our_ref = 'X'.

        IF wa_imposto-icms IS NOT INITIAL OR
           wa_imposto-icst_pago IS NOT INITIAL.
          IF wa_itens_xml-icms_cst = '51'."Diferimento
            vl_calc_porc =  vl_vuncom * ( ( ( vl_perc_red * 10000 ) / 1000000 ) *
                                          ( ( vl_perc_icms * 10000 ) / 1000000 ) *
                                          ( ( ( 100 - wa_itens_xml-aliq_icms_dif ) * 10000 ) / 1000000 ) ).
          ELSE.
            vl_calc_porc =  vl_vuncom * ( ( ( vl_perc_red * 10000 ) / 1000000 ) * ( ( vl_perc_icms * 10000 ) / 1000000 ) ).
          ENDIF.
          vl_calc_icms = vl_calc_porc. "Guardar valor do ICMS
          vl_tot_imp = vl_tot_imp + vl_calc_porc.
        ENDIF.

        IF wa_imposto-pis IS NOT INITIAL.
          IF vl_exclui_icms IS INITIAL.
            vl_calc_porc = vl_vuncom * ( ( vl_aliq_pis * 10000 ) / 1000000 ).
          ELSE.
*            vl_calc_ipi = vl_vuncom * ( ( vl_perc_ipi * 10000 ) / 1000000 ).
            vl_calc_porc = ( vl_vuncom - vl_calc_icms ) * ( ( vl_aliq_pis * 10000 ) / 1000000 ).
          ENDIF.
          vl_tot_imp = vl_tot_imp + vl_calc_porc.
        ENDIF.

        IF wa_imposto-cofins IS NOT INITIAL.
          IF vl_exclui_icms IS INITIAL.
            vl_calc_porc = vl_vuncom * ( ( vl_aliq_cofins * 10000 ) / 1000000 ).
          ELSE.
*            vl_calc_ipi = vl_vuncom * ( ( vl_perc_ipi * 10000 ) / 1000000 ).
            vl_calc_porc = ( vl_vuncom - vl_calc_icms ) * ( ( vl_aliq_cofins * 10000 ) / 1000000 ).
          ENDIF.
          vl_tot_imp = vl_tot_imp + vl_calc_porc.
        ENDIF.

        " Atualização da PBXX
        READ TABLE ti_konv WITH KEY knumv = wa_ekko-knumv
                                    kposn = wa_itens_xml-ebelp
                                    kschl = 'PBXX'
                                    TRANSPORTING NO FIELDS.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = wa_itens_xml-ebelp.
          wa_pocond-cond_st_no   = '001'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'PBXX'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = vl_vuncom - vl_tot_imp.
          wa_pocond-cond_p_unt   = 10000.
          wa_pocond-change_id    = 'U'.
          APPEND wa_pocond TO ti_pocond.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = wa_itens_xml-ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '001'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-cond_p_unt    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND wa_pocondx TO ti_pocondx.
          CLEAR wa_pocondx.
        ENDIF.

        " Atualização da PB00
        READ TABLE ti_konv WITH KEY knumv = wa_ekko-knumv
                                    kposn = wa_itens_xml-ebelp
                                    kschl = 'PB00'
                                    TRANSPORTING NO FIELDS.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = wa_itens_xml-ebelp.
          wa_pocond-cond_st_no   = '001'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'PB00'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = vl_vuncom - vl_tot_imp.
          wa_pocond-cond_p_unt   = 10000.
          wa_pocond-change_id    = 'U'.
          APPEND wa_pocond TO ti_pocond.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = wa_itens_xml-ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '001'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-cond_p_unt    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND wa_pocondx TO ti_pocondx.
          CLEAR wa_pocondx.
        ENDIF.

        wa_poitem-po_item    = wa_itens_xml-ebelp.
        wa_poitem-conf_ctrl  = '0004'.
        wa_poitem-delete_ind = space.
        APPEND wa_poitem TO ti_poitem.
        CLEAR wa_poitem.

        wa_poitemx-po_item    = wa_itens_xml-ebelp.
        wa_poitemx-conf_ctrl  = 'X'.
        wa_poitemx-delete_ind = 'X'.
        APPEND wa_poitemx TO ti_poitemx.
        CLEAR wa_poitemx.

      ENDIF.

      " Inclui Condição de desconto no Pedido
      IF wa_itens_xml-vdesc IS NOT INITIAL.
        CLEAR: wa_ekko, vl_tot_imp_4, vl_result_4, vl_split1, vl_split2.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_itens-ebeln.
        IF wa_ekko-unsez IS INITIAL.
          vl_unsez = 'X'.
        ELSE.
          CLEAR vl_unsez.
        ENDIF.

        vl_purchaseorder = wa_itens-ebeln.

        wa_poheader-our_ref  = vl_unsez.
        wa_poheaderx-our_ref = 'X'.

        IF wa_imposto-icms IS NOT INITIAL OR
           wa_imposto-icst_pago IS NOT INITIAL.
          vl_calc_porc_4 = ( wa_itens_xml-vdesc / wa_itens_xml-qcom ) * ( ( vl_perc_red / 100 ) * ( vl_perc_icms / 100 ) ).
          vl_tot_imp_4 = vl_tot_imp_4 + vl_calc_porc_4.
          vl_calc_icms = vl_calc_porc_4. "Guardar valor do ICMS
        ENDIF.

        IF wa_imposto-pis IS NOT INITIAL.
          IF vl_exclui_icms IS INITIAL.
            vl_calc_porc_4 = ( wa_itens_xml-vdesc / wa_itens_xml-qcom ) * ( vl_aliq_pis / 100 ).
          ELSE.
            vl_calc_porc_4 = ( wa_itens_xml-vdesc / wa_itens_xml-qcom  - vl_calc_icms ) * ( vl_aliq_pis / 100 ).
          ENDIF.
          vl_tot_imp_4 = vl_tot_imp_4 + vl_calc_porc_4.
        ENDIF.

        IF wa_imposto-cofins IS NOT INITIAL.
          IF vl_exclui_icms IS INITIAL.
            vl_calc_porc_4 = ( wa_itens_xml-vdesc / wa_itens_xml-qcom ) * ( vl_aliq_cofins / 100 ).
          ELSE.
            vl_calc_porc_4 = ( wa_itens_xml-vdesc / wa_itens_xml-qcom - vl_calc_icms ) * ( vl_aliq_cofins / 100 ).
          ENDIF.
          vl_tot_imp_4 = vl_tot_imp_4 + vl_calc_porc_4.
        ENDIF.

        wa_pocond-itm_number   = wa_itens_xml-ebelp.
        wa_pocond-cond_st_no   = '010'.
        wa_pocond-condition_no = wa_ekko-knumv.
        wa_pocond-cond_type    = 'RB00'.
        wa_pocond-currency     = 'BRL'.
        vl_result_4 = ( ( wa_itens_xml-vdesc / wa_itens_xml-qcom ) - vl_tot_imp_4 ) * wa_itens-menge.
        vl_formata = vl_result_4.
        SPLIT vl_formata AT '.' INTO vl_split1 vl_split2.
        SHIFT: vl_split1 LEFT DELETING LEADING space,
               vl_split2 LEFT DELETING LEADING space.
        CONCATENATE vl_split1 '.' vl_split2(2) INTO vl_formata.
        wa_pocond-cond_value = vl_formata.

        wa_pocond-cond_value = wa_pocond-cond_value * -1.

        READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                 kposn = wa_itens_xml-ebelp
                                                 kschl = 'RB00'.
        IF sy-subrc IS INITIAL.
          wa_pocond-change_id = 'U'.
        ELSE.
          wa_pocond-change_id = 'I'.
        ENDIF.

        APPEND wa_pocond TO ti_pocond.
        CLEAR wa_pocond.

        wa_pocondx-itm_number    = wa_itens_xml-ebelp.
        wa_pocondx-itm_numberx   = 'X'.
        wa_pocondx-cond_st_no    = '010'.
        wa_pocondx-condition_no  = wa_ekko-knumv.
        wa_pocondx-cond_type     = 'X'.
        wa_pocondx-cond_value    = 'X'.
        wa_pocondx-currency      = 'X'.
        wa_pocondx-change_id     = 'X'.
        APPEND wa_pocondx TO ti_pocondx.
        CLEAR wa_pocondx.

      ENDIF.

      " Inclui Condição de Frete no Pedido
      IF wa_itens_xml-vfrete IS NOT INITIAL.

        CLEAR: wa_ekko, vl_tot_imp.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_itens-ebeln.
        IF wa_ekko-unsez IS INITIAL.
          vl_unsez = 'X'.
        ELSE.
          CLEAR vl_unsez.
        ENDIF.

        vl_purchaseorder = wa_itens-ebeln.

        wa_poheader-our_ref  = vl_unsez.
        wa_poheaderx-our_ref = 'X'.

        IF wa_imposto-icms IS NOT INITIAL OR
           wa_imposto-icst_pago IS NOT INITIAL.
          vl_calc_porc = ( wa_itens_xml-vfrete / wa_itens_xml-qcom ) * ( ( vl_perc_red / 100 ) * ( vl_perc_icms / 100 ) ).
          vl_tot_imp = vl_tot_imp + vl_calc_porc.
          vl_calc_icms = vl_calc_porc. "Guardar valor do ICMS
        ENDIF.

        IF wa_imposto-pis IS NOT INITIAL.
          IF vl_exclui_icms IS INITIAL.
            vl_calc_porc = ( wa_itens_xml-vfrete / wa_itens_xml-qcom ) * ( vl_aliq_pis / 100 ).
          ELSE.
            vl_calc_porc = ( wa_itens_xml-vfrete / wa_itens_xml-qcom - vl_calc_icms ) * ( vl_aliq_pis / 100 ).
          ENDIF.
          vl_tot_imp = vl_tot_imp + vl_calc_porc.
        ENDIF.

        IF wa_imposto-cofins IS NOT INITIAL.
          IF vl_exclui_icms IS INITIAL.
            vl_calc_porc = ( wa_itens_xml-vfrete / wa_itens_xml-qcom ) * ( vl_aliq_cofins / 100 ).
          ELSE.
            vl_calc_porc = ( wa_itens_xml-vfrete / wa_itens_xml-qcom - vl_calc_icms ) * ( vl_aliq_cofins / 100 ).
          ENDIF.
          vl_tot_imp = vl_tot_imp + vl_calc_porc.
        ENDIF.

        wa_pocond-itm_number   = wa_itens_xml-ebelp.
        wa_pocond-cond_st_no   = '019'.
        wa_pocond-condition_no = wa_ekko-knumv.
        wa_pocond-cond_type    = 'ZDSP'.
        wa_pocond-currency     = 'BRL'.
        wa_pocond-cond_value   = ( ( wa_itens_xml-vfrete / wa_itens_xml-qcom ) - vl_tot_imp ) * wa_itens-menge.
        READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                 kposn = wa_itens_xml-ebelp
                                                 kschl = 'ZDSP'.
        IF sy-subrc IS INITIAL.
          wa_pocond-change_id = 'U'.
        ELSE.
          wa_pocond-change_id = 'I'.
        ENDIF.

        APPEND wa_pocond TO ti_pocond.
        CLEAR wa_pocond.

        wa_pocondx-itm_number    = wa_itens_xml-ebelp.
        wa_pocondx-itm_numberx   = 'X'.
        wa_pocondx-cond_st_no    = '010'.
        wa_pocondx-condition_no  = wa_ekko-knumv.
        wa_pocondx-cond_type     = 'X'.
        wa_pocondx-cond_value    = 'X'.
        wa_pocondx-currency      = 'X'.
        wa_pocondx-change_id     = 'X'.
        APPEND wa_pocondx TO ti_pocondx.
        CLEAR wa_pocondx.

      ENDIF.

      " Inclui condição de diferimento
      IF wa_itens_xml-val_icms_dif IS NOT INITIAL.
        CLEAR: wa_ekko, vl_tot_imp.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_itens-ebeln.
        IF wa_ekko-unsez IS INITIAL.
          vl_unsez = 'X'.
        ELSE.
          CLEAR vl_unsez.
        ENDIF.

        vl_purchaseorder = wa_itens-ebeln.

        wa_poheader-our_ref  = vl_unsez.
        wa_poheaderx-our_ref = 'X'.

        wa_pocond-itm_number   = wa_itens_xml-ebelp.
        wa_pocond-cond_st_no   = '020'.
        wa_pocond-condition_no = wa_ekko-knumv.
        wa_pocond-cond_type    = 'ZDIF'.
        wa_pocond-currency     = 'BRL'.
        wa_pocond-cond_value   = ( wa_itens_xml-val_icms_dif / wa_itens_xml-qcom )  * wa_itens-menge.
        READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                 kposn = wa_itens_xml-ebelp
                                                 kschl = 'ZDIF'.
        IF sy-subrc IS INITIAL.
          wa_pocond-change_id = 'U'.
        ELSE.
          wa_pocond-change_id = 'I'.
        ENDIF.

        APPEND wa_pocond TO ti_pocond.
        CLEAR wa_pocond.

        wa_pocondx-itm_number    = wa_itens_xml-ebelp.
        wa_pocondx-itm_numberx   = 'X'.
        wa_pocondx-cond_st_no    = '020'.
        wa_pocondx-condition_no  = wa_ekko-knumv.
        wa_pocondx-cond_type     = 'X'.
        wa_pocondx-cond_value    = 'X'.
        wa_pocondx-currency      = 'X'.
        wa_pocondx-change_id     = 'X'.
        APPEND wa_pocondx TO ti_pocondx.
        CLEAR wa_pocondx.

      ENDIF.

      "Inclui condição de % diferimento
      IF wa_itens_xml-aliq_icms_dif IS NOT INITIAL.

        CLEAR: wa_ekko, vl_tot_imp.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_itens-ebeln.
        IF wa_ekko-unsez IS INITIAL.
          vl_unsez = 'X'.
        ELSE.
          CLEAR vl_unsez.
        ENDIF.

        vl_purchaseorder = wa_itens-ebeln.

        wa_poheader-our_ref  = vl_unsez.
        wa_poheaderx-our_ref = 'X'.

        wa_pocond-itm_number   = wa_itens_xml-ebelp.
        wa_pocond-cond_st_no   = '030'.
        wa_pocond-condition_no = wa_ekko-knumv.
        wa_pocond-cond_type    = 'ZPDI'.
        wa_pocond-currency     = 'BRL'.
        wa_pocond-cond_value   = wa_itens_xml-aliq_icms_dif * 10.
        READ TABLE ti_konv WITH KEY knumv = wa_ekko-knumv
                                    kposn = wa_itens_xml-ebelp
                                    kschl = 'ZPDI'
                                    TRANSPORTING NO FIELDS.
        IF sy-subrc IS INITIAL.
          wa_pocond-change_id = 'U'.
        ELSE.
          wa_pocond-change_id = 'I'.
        ENDIF.

        APPEND wa_pocond TO ti_pocond.
        CLEAR wa_pocond.

        wa_pocondx-itm_number    = wa_itens_xml-ebelp.
        wa_pocondx-itm_numberx   = 'X'.
        wa_pocondx-cond_st_no    = '030'.
        wa_pocondx-condition_no  = wa_ekko-knumv.
        wa_pocondx-cond_type     = 'X'.
        wa_pocondx-cond_value    = 'X'.
        wa_pocondx-currency      = 'X'.
        wa_pocondx-change_id     = 'X'.
        APPEND wa_pocondx TO ti_pocondx.
        CLEAR wa_pocondx.

      ENDIF.

    ENDLOOP.

    IF vl_purchaseorder IS NOT INITIAL.
      CALL FUNCTION 'BAPI_PO_CHANGE'
        EXPORTING
          purchaseorder = vl_purchaseorder
          poheader      = wa_poheader
          poheaderx     = wa_poheaderx
        TABLES
          return        = ti_return
          poitem        = ti_poitem
          poitemx       = ti_poitemx
          pocond        = ti_pocond
          pocondx       = ti_pocondx.

      DELETE ti_return WHERE type <> 'E'.
      IF ti_return[] IS INITIAL.
        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
          EXPORTING
            wait = 'X'.
      ELSE.
        LOOP AT ti_return INTO wa_return.
          TRY.
              CLEAR vl_message.
              zclgr004=>convert_messages(
                EXPORTING
                  in_msgid   = wa_return-id
                  in_msgno   = wa_return-number
                  in_msgv1   = wa_return-message_v1
                  in_msgv2   = wa_return-message_v2
                  in_msgv3   = wa_return-message_v3
                  in_msgv4   = wa_return-message_v4
                CHANGING
                  ot_message = vl_message ).
              IF NOT vl_message IS INITIAL.
                " Log de erro - retorno
                CLEAR wa_return.
                wa_return-type       = 'E'.
                wa_return-id         = 'ZNFE_MSG'.
                wa_return-number     = 000.
                wa_return-message_v1 = vl_message.
                APPEND wa_return TO t_return.
                CLEAR wa_return.

                " Log de erro - tabela
                wa_log-nfeid    = i_nfeid.
                wa_log-mat_forn = wa_itens_xml-cprod.
                wa_log-data     = vl_data.
                wa_log-hora     = vl_hora.
                wa_log-linha    = 1.
                wa_log-ebeln    = wa_itens_xml-ebeln.
                wa_log-ebelp    = wa_itens_xml-ebelp.
                wa_log-ncm      = wa_itens_xml-ncm.
                wa_log-nnf      = vl_nnf.
                wa_log-serie    = vl_serie.
                wa_log-data_agendamento = vl_data_agenda.
                wa_log-erro     = 'X'.
                MESSAGE e020(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-cprod wa_itens_xml-ebeln wa_itens_xml-ebelp wa_itens_xml-ncm.
                APPEND wa_log TO ti_log.
                CLEAR wa_log.
              ENDIF.
            CATCH zcx_gr001 .
              LOOP AT ti_poitem INTO wa_poitem.
                READ TABLE t_itens_xml INTO wa_itens_xml WITH KEY ebeln = vl_purchaseorder
                                                                  ebelp = wa_poitem-po_item.
                IF sy-subrc IS INITIAL.
                  " Log de erro - retorno
                  wa_return-type       = 'E'.
                  wa_return-id         = 'ZNFE_MSG'.
                  wa_return-number     = 020.
                  wa_return-message_v1 = wa_itens_xml-cprod.
                  wa_return-message_v2 = wa_itens_xml-ebeln.
                  wa_return-message_v3 = wa_itens_xml-ebelp.
                  wa_return-message_v4 = wa_itens_xml-ncm.
                  APPEND wa_return TO t_return.
                  CLEAR wa_return.

                  " Log de erro - tabela
                  wa_log-nfeid    = i_nfeid.
                  wa_log-mat_forn = wa_itens_xml-cprod.
                  wa_log-data     = vl_data.
                  wa_log-hora     = vl_hora.
                  wa_log-linha    = 1.
                  wa_log-ebeln    = wa_itens_xml-ebeln.
                  wa_log-ebelp    = wa_itens_xml-ebelp.
                  wa_log-ncm      = wa_itens_xml-ncm.
                  wa_log-nnf      = vl_nnf.
                  wa_log-serie    = vl_serie.
                  wa_log-data_agendamento = vl_data_agenda.
                  wa_log-erro     = 'X'.
                  MESSAGE e020(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-cprod wa_itens_xml-ebeln wa_itens_xml-ebelp wa_itens_xml-ncm.
                  APPEND wa_log TO ti_log.
                  CLEAR wa_log.
                ENDIF.
              ENDLOOP.
          ENDTRY.
        ENDLOOP.
        vl_erro = 'X'.
      ENDIF.
    ENDIF.

    IF ti_log[] IS NOT INITIAL.
      PERFORM f_grava_log_validacao TABLES ti_log
                                     USING i_nfeid.
*      DELETE FROM ztbnfe003 WHERE nfeid = i_nfeid.
*      COMMIT WORK.
*      MODIFY ztbnfe003 FROM TABLE ti_log.
*      COMMIT WORK.
      RETURN.
    ENDIF.

    " Executa Ultima Validação - Impostos
    " Seleciona novamente os itens agora com os IVAS atualizados
    REFRESH: ti_itens[],
            ti_return[],
            ti_poitem[],
            ti_poitemx[].
    CLEAR vl_purchaseorder.

    IF ti_pedidos[] IS NOT INITIAL.
      SELECT ebeln ebelp matnr menge netwr mwskz j_1bnbm j_1bmatuse j_1bmatorg
             INTO TABLE ti_itens FROM ekpo
             FOR ALL ENTRIES IN ti_pedidos
             WHERE ebeln = ti_pedidos-ebeln.
    ENDIF.

    IF vl_pedido_grat IS INITIAL.
      " Valida valores de impostos
      LOOP AT t_itens_xml INTO wa_itens_xml.
        CLEAR: vl_linha, wa_return, wa_log, wa_itens, vl_sku.
        READ TABLE ti_itens INTO wa_itens WITH KEY ebeln = wa_itens_xml-ebeln
                                                   ebelp = wa_itens_xml-ebelp.

        CHECK sy-subrc IS INITIAL.

        CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
          EXPORTING
            input  = wa_itens-matnr
          IMPORTING
            output = vl_sku.

        READ TABLE ti_mara INTO wa_mara WITH KEY matnr = wa_itens-matnr.

        CLEAR: vl_s_imposto,
               vl_c_imposto,
               vl_dif_aliqt,
               vl_perc_icms,
               vl_perc_ipi,
               vl_icms_st,
               vl_iss,
               vl_bas_icms,
               vl_bas_ipi,
               vl_mva_st,
               vl_aliq_int,
               vl_bas_st,
               vl_perc_red.

        CALL FUNCTION 'ZFNFE002'
          EXPORTING
            i_ebeln     = wa_itens-ebeln
            i_ebelp     = wa_itens-ebelp
          IMPORTING
          e_ipi       = vl_ipi_val
*        e_icms      = vl_icms
            e_s_imposto = vl_s_imposto
            e_c_imposto = vl_c_imposto
            e_dif_aliqt = vl_dif_aliqt
            e_perc_icms = vl_perc_icms
            e_perc_ipi  = vl_perc_ipi
            e_icms_st   = vl_icms_st
*        e_pis       = vl_pis
*        e_cofins    = vl_cofins
            e_iss       = vl_iss
            e_bas_icms  = vl_bas_icms
            e_bas_ipi   = vl_bas_ipi
            e_mva_st    = vl_mva_st
            e_aliq_int  = vl_aliq_int
            e_bas_st    = vl_bas_st
            e_perc_red  = vl_perc_red.

        CLEAR wa_cst.
        READ TABLE t_cst INTO wa_cst WITH KEY ebeln = wa_itens-ebeln
                                              ebelp = wa_itens-ebelp.
        IF sy-subrc IS INITIAL.
          wa_cst-perc_red = vl_perc_red.
          MODIFY t_cst FROM wa_cst INDEX sy-tabix.
        ENDIF.

        " Le tabela de impostos para saber qual se deve validar
        CLEAR wa_imposto.
        READ TABLE ti_impostos INTO wa_imposto WITH KEY mwskz = wa_itens-mwskz.

        " Valida ICMS apenas se não for Simples Nacional
        IF ( wa_imposto-icms IS NOT INITIAL OR
             wa_imposto-icst_pago IS NOT INITIAL ) AND
             i_simples IS INITIAL.

          " Valida Alíquota de ICMS
          IF vl_perc_icms <> wa_itens_xml-aliq_icms.

            " Log de erro - retorno
            wa_return-type       = 'E'.
            wa_return-id         = 'ZNFE_MSG'.
            wa_return-number     = 014.
            wa_return-message_v1 = wa_itens_xml-ebeln.
            CONCATENATE wa_return-message_v1 'Item:' wa_itens_xml-ebelp INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE wa_return-message_v1 'NCM:'  wa_itens_xml-ncm   INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE 'SKU:' vl_sku
                        'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
*            wa_return-message_v2 = wa_itens_xml-ebelp.
*            CONCATENATE wa_return-message_v2 'NCM:' wa_itens_xml-ncm INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'SKU:' vl_sku           INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
            wa_return-message_v3 = wa_itens_xml-aliq_icms.
            wa_return-message_v4 = vl_perc_icms.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING '0',
                   wa_return-message_v4 LEFT DELETING LEADING '0'.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING space,
                   wa_return-message_v4 LEFT DELETING LEADING space.
            APPEND wa_return TO t_return.
            vl_linha = vl_linha + 1.

            " Log de erro - tabela
            wa_log-nfeid    = i_nfeid.
            wa_log-mat_forn = wa_itens_xml-cprod.
            wa_log-data     = vl_data.
            wa_log-hora     = vl_hora.
            wa_log-linha    = vl_linha.
            wa_log-ebeln    = wa_itens_xml-ebeln.
            wa_log-ebelp    = wa_itens_xml-ebelp.
            wa_log-ncm      = wa_itens_xml-ncm.
            wa_log-nnf      = vl_nnf.
            wa_log-serie    = vl_serie.
            wa_log-data_agendamento = vl_data_agenda.
            wa_log-erro     = 'X'.
            MESSAGE e014(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-ebeln wa_return-message_v2 wa_return-message_v3 wa_return-message_v4.
            APPEND wa_log TO ti_log.
            CLEAR: wa_log, wa_return.
            vl_erro = 'X'.

          ENDIF.

          " Valida Base de ICMS
          vl_dif = ( ( vl_bas_icms / wa_itens-menge ) * wa_itens_xml-qcom ) - wa_itens_xml-base_icms.
          IF vl_dif < 0.
            vl_dif = vl_dif * -1.
          ENDIF.
          IF vl_bas_icms <> wa_itens_xml-base_icms AND
             vl_dif > vl_limite_tol.

            " Log de erro - retorno
            wa_return-type       = 'E'.
            wa_return-id         = 'ZNFE_MSG'.
            wa_return-number     = 015.
            wa_return-message_v1 = wa_itens_xml-ebeln.
            CONCATENATE wa_return-message_v1 'Item:' wa_itens_xml-ebelp INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE wa_return-message_v1 'NCM:'  wa_itens_xml-ncm   INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE 'SKU:' vl_sku
                        'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
*            wa_return-message_v2 = wa_itens_xml-ebelp.
*            CONCATENATE wa_return-message_v2 'NCM:' wa_itens_xml-ncm INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'SKU:' vl_sku           INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
            wa_return-message_v3 = wa_itens_xml-base_icms.
            vl_bas_icms = ( vl_bas_icms / wa_itens-menge ) * wa_itens_xml-qcom.
            wa_return-message_v4 = vl_bas_icms.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING '0',
                   wa_return-message_v4 LEFT DELETING LEADING '0'.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING space,
                   wa_return-message_v4 LEFT DELETING LEADING space.
            APPEND wa_return TO t_return.

            vl_linha = vl_linha + 1.

            " Log de erro - tabela
            wa_log-nfeid    = i_nfeid.
            wa_log-mat_forn = wa_itens_xml-cprod.
            wa_log-data     = vl_data.
            wa_log-hora     = vl_hora.
            wa_log-linha    = vl_linha.
            wa_log-ebeln    = wa_itens_xml-ebeln.
            wa_log-ebelp    = wa_itens_xml-ebelp.
            wa_log-ncm      = wa_itens_xml-ncm.
            wa_log-nnf      = vl_nnf.
            wa_log-serie    = vl_serie.
            wa_log-data_agendamento = vl_data_agenda.
            wa_log-erro     = 'X'.
            MESSAGE e015(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-ebeln wa_return-message_v2 wa_return-message_v3 wa_return-message_v4.
            APPEND wa_log TO ti_log.
            CLEAR: wa_log, wa_return.

            vl_erro = 'X'.

          ENDIF.

        ENDIF.

        IF wa_imposto-ipi IS NOT INITIAL.
          " Valida Valor de IPI
          vl_dif = ( ( vl_ipi_val / wa_itens-menge ) * wa_itens_xml-qcom ) - wa_itens_xml-val_ipi.
          IF vl_dif < 0.
            vl_dif = vl_dif * -1.
          ENDIF.
          IF vl_ipi_val <> wa_itens_xml-val_ipi AND
             vl_dif > vl_limite_tol.

            " Log de erro - retorno
            wa_return-type       = 'E'.
            wa_return-id         = 'ZNFE_MSG'.
            wa_return-number     = 044.
            wa_return-message_v1 = wa_itens_xml-ebeln.
            CONCATENATE wa_return-message_v1 'Item:' wa_itens_xml-ebelp INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE wa_return-message_v1 'NCM:'  wa_itens_xml-ncm   INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE 'SKU:' vl_sku
                        'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
*            wa_return-message_v2 = wa_itens_xml-ebelp.
*            CONCATENATE wa_return-message_v2 'NCM:' wa_itens_xml-ncm INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'SKU:' vl_sku           INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
            wa_return-message_v3 = wa_itens_xml-val_ipi.
            vl_ipi_val = ( vl_ipi_val / wa_itens-menge ) * wa_itens_xml-qcom.
            wa_return-message_v4 = vl_ipi_val.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING '0',
                   wa_return-message_v4 LEFT DELETING LEADING '0'.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING space,
                   wa_return-message_v4 LEFT DELETING LEADING space.
            APPEND wa_return TO t_return.
*      CLEAR wa_return.

            vl_linha = vl_linha + 1.

            " Log de erro - tabela
            wa_log-nfeid    = i_nfeid.
            wa_log-mat_forn = wa_itens_xml-cprod.
            wa_log-data     = vl_data.
            wa_log-hora     = vl_hora.
            wa_log-linha    = vl_linha.
            wa_log-ebeln    = wa_itens_xml-ebeln.
            wa_log-ebelp    = wa_itens_xml-ebelp.
            wa_log-ncm      = wa_itens_xml-ncm.
            wa_log-nnf      = vl_nnf.
            wa_log-serie    = vl_serie.
            wa_log-data_agendamento = vl_data_agenda.
            wa_log-erro     = 'X'.
            MESSAGE e015(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-ebeln wa_return-message_v2 wa_return-message_v3 wa_return-message_v4.
            APPEND wa_log TO ti_log.
            CLEAR: wa_log, wa_return.

            vl_erro = 'X'.
          ENDIF.

          " Valida Alíquota de IPI
          IF vl_perc_ipi <> wa_itens_xml-aliq_ipi.

            " Log de erro - retorno
            wa_return-type       = 'E'.
            wa_return-id         = 'ZNFE_MSG'.
            wa_return-number     = 016.
            wa_return-message_v1 = wa_itens_xml-ebeln.
            CONCATENATE wa_return-message_v1 'Item:' wa_itens_xml-ebelp INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE wa_return-message_v1 'NCM:'  wa_itens_xml-ncm   INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE 'SKU:' vl_sku
                        'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
*            wa_return-message_v2 = wa_itens_xml-ebelp.
*            CONCATENATE wa_return-message_v2 'NCM:' wa_itens_xml-ncm INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'SKU:' vl_sku           INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
            wa_return-message_v3 = wa_itens_xml-aliq_ipi.
            wa_return-message_v4 = vl_perc_ipi.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING '0',
                   wa_return-message_v4 LEFT DELETING LEADING '0'.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING space,
                   wa_return-message_v4 LEFT DELETING LEADING space.
            APPEND wa_return TO t_return.
*      CLEAR wa_return.

            vl_linha = vl_linha + 1.

            " Log de erro - tabela
            wa_log-nfeid    = i_nfeid.
            wa_log-mat_forn = wa_itens_xml-cprod.
            wa_log-data     = vl_data.
            wa_log-hora     = vl_hora.
            wa_log-linha    = vl_linha.
            wa_log-ebeln    = wa_itens_xml-ebeln.
            wa_log-ebelp    = wa_itens_xml-ebelp.
            wa_log-ncm      = wa_itens_xml-ncm.
            wa_log-nnf      = vl_nnf.
            wa_log-serie    = vl_serie.
            wa_log-data_agendamento = vl_data_agenda.
            wa_log-erro     = 'X'.
            MESSAGE e016(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-ebeln wa_return-message_v2 wa_return-message_v3 wa_return-message_v4.
            APPEND wa_log TO ti_log.
            CLEAR: wa_log, wa_return.

            vl_erro = 'X'.

          ENDIF.
        ENDIF.

        IF wa_imposto-icst IS NOT INITIAL.
          " Valida Alíquota Interna
          IF vl_aliq_int <> wa_itens_xml-aliq_int.

            " Log de erro - retorno
            wa_return-type       = 'E'.
            wa_return-id         = 'ZNFE_MSG'.
            wa_return-number     = 019.
            wa_return-message_v1 = wa_itens_xml-ebeln.
            CONCATENATE wa_return-message_v1 'Item:' wa_itens_xml-ebelp INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE wa_return-message_v1 'NCM:'  wa_itens_xml-ncm   INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE 'SKU:' vl_sku
                        'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
*            wa_return-message_v2 = wa_itens_xml-ebelp.
*            CONCATENATE wa_return-message_v2 'NCM:' wa_itens_xml-ncm INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'SKU:' vl_sku           INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
            wa_return-message_v3 = wa_itens_xml-aliq_int.
            wa_return-message_v4 = vl_aliq_int.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING '0',
                   wa_return-message_v4 LEFT DELETING LEADING '0'.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING space,
                   wa_return-message_v4 LEFT DELETING LEADING space.
            APPEND wa_return TO t_return.
*      CLEAR wa_return.

            vl_linha = vl_linha + 1.

            " Log de erro - tabela
            wa_log-nfeid    = i_nfeid.
            wa_log-mat_forn = wa_itens_xml-cprod.
            wa_log-data     = vl_data.
            wa_log-hora     = vl_hora.
            wa_log-linha    = vl_linha.
            wa_log-ebeln    = wa_itens_xml-ebeln.
            wa_log-ebelp    = wa_itens_xml-ebelp.
            wa_log-ncm      = wa_itens_xml-ncm.
            wa_log-nnf      = vl_nnf.
            wa_log-serie    = vl_serie.
            wa_log-data_agendamento = vl_data_agenda.
            wa_log-erro     = 'X'.
            MESSAGE e019(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-ebeln wa_return-message_v2 wa_return-message_v3 wa_return-message_v4.
            APPEND wa_log TO ti_log.
            CLEAR: wa_log, wa_return.

            vl_erro = 'X'.

          ENDIF.

          " Valida Base ST
          vl_dif = ( ( vl_bas_st / wa_itens-menge ) * wa_itens_xml-qcom ) - wa_itens_xml-base_st.
          IF vl_dif < 0.
            vl_dif = vl_dif * -1.
          ENDIF.
          IF vl_bas_st <> wa_itens_xml-base_st AND
             vl_dif > vl_limite_tol.

            " Log de erro - retorno
            wa_return-type       = 'E'.
            wa_return-id         = 'ZNFE_MSG'.
            wa_return-number     = 031.
            wa_return-message_v1 = wa_itens_xml-ebeln.
            CONCATENATE wa_return-message_v1 'Item:' wa_itens_xml-ebelp INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE wa_return-message_v1 'NCM:'  wa_itens_xml-ncm   INTO wa_return-message_v1 SEPARATED BY space.
            CONCATENATE 'SKU:' vl_sku
                        'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
*            wa_return-message_v2 = wa_itens_xml-ebelp.
*            CONCATENATE wa_return-message_v2 'NCM:' wa_itens_xml-ncm INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'SKU:' vl_sku           INTO wa_return-message_v2 SEPARATED BY space.
*            CONCATENATE wa_return-message_v2 'EAN:' wa_mara-groes    INTO wa_return-message_v2 SEPARATED BY space.
            wa_return-message_v3 = wa_itens_xml-base_st.
            vl_bas_st = ( vl_bas_st / wa_itens-menge ) * wa_itens_xml-qcom.
            wa_return-message_v4 = vl_bas_st.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING '0',
                   wa_return-message_v4 LEFT DELETING LEADING '0'.
            SHIFT: wa_return-message_v3 LEFT DELETING LEADING space,
                   wa_return-message_v4 LEFT DELETING LEADING space.
            APPEND wa_return TO t_return.
*      CLEAR wa_return.

            vl_linha = vl_linha + 1.

            " Log de erro - tabela
            wa_log-nfeid    = i_nfeid.
            wa_log-mat_forn = wa_itens_xml-cprod.
            wa_log-data     = vl_data.
            wa_log-hora     = vl_hora.
            wa_log-linha    = vl_linha.
            wa_log-ebeln    = wa_itens_xml-ebeln.
            wa_log-ebelp    = wa_itens_xml-ebelp.
            wa_log-ncm      = wa_itens_xml-ncm.
            wa_log-nnf      = vl_nnf.
            wa_log-serie    = vl_serie.
            wa_log-data_agendamento = vl_data_agenda.
            wa_log-erro     = 'X'.
            MESSAGE e007(znfe_msg) INTO wa_log-msg WITH wa_itens_xml-ebeln wa_return-message_v2 wa_return-message_v3 wa_return-message_v4.
            APPEND wa_log TO ti_log.
            CLEAR: wa_log, wa_return.

            vl_erro = 'X'.
          ENDIF.
        ENDIF.
      ENDLOOP.
    ENDIF.

* Carrega dados para consistência do Royalties.
    CLEAR : t_item_roy[], t_return_roy[].                   " +0001
    LOOP AT t_itens_xml INTO wa_itens_xml.                  " +0001
      MOVE: wa_itens_xml-ebeln  TO wa_item_roy-ebeln,       " +0001
            wa_itens_xml-ebelp  TO wa_item_roy-ebelp,       " +0001
            wa_itens_xml-cprod  TO wa_item_roy-cprod.       " +0001
      APPEND wa_item_roy        TO t_item_roy.              " +0001
    ENDLOOP.                                                " +0001
    SORT t_item_roy BY ebelp.                               " +0001
    CALL FUNCTION 'ZFMM064'                                 " +0001
      TABLES                                                " +0001
        t_item           = t_item_roy                       " +0001
        t_bapiret2       = t_return_roy.                    " +0001
  ENDIF.                                                    " +0001

  LOOP AT t_return_roy INTO wa_return_roy.                  " +0001
    MOVE-CORRESPONDING wa_return_roy TO wa_return.          " +0001
    APPEND wa_return TO t_return.                           " +0001
  ENDLOOP.                                                  " +0001

  IF t_cst[] IS NOT INITIAL.
    MODIFY ztbnfe009 FROM TABLE t_cst.
  ENDIF.

  IF ti_ztbnfe037[] IS NOT INITIAL.
    MODIFY ztbnfe037 FROM TABLE ti_ztbnfe037.
  ENDIF.

  zclmm_pof_retschedule_delivery=>save_ctrl_confirmation( iv_nfeid = i_nfeid ).
  IF ti_log[] IS NOT INITIAL.
*    CALL FUNCTION 'Z_FMM_LOG_CONFIRMACAO' IN BACKGROUND TASK
*      EXPORTING
*        iv_nfeid       = i_nfeid
*      EXCEPTIONS
*        update_problem = 1
*        OTHERS         = 2.
*    IF sy-subrc <> 0.
*    ENDIF.

    PERFORM f_grava_log_validacao TABLES ti_log
                                   USING i_nfeid.
*    DELETE FROM ztbnfe003 WHERE nfeid = i_nfeid.
*    COMMIT WORK.
*    MODIFY ztbnfe003 FROM TABLE ti_log.
*    COMMIT WORK.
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

