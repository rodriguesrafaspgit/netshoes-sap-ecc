FUNCTION zfnfe005.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_HEADER) TYPE  ZESNFE006
*"     VALUE(I_SIMPLES) TYPE  CHAR01 OPTIONAL
*"  TABLES
*"      T_ITENS STRUCTURE  ZESNFE007
*"      T_IMPOSTOS STRUCTURE  ZESNFE008
*"      T_GRATUITO STRUCTURE  ZESNFE010 OPTIONAL
*"      T_RETURN STRUCTURE  BAPIRET2
*"----------------------------------------------------------------------

****************************************************************************************
* Types
****************************************************************************************
  TYPES: BEGIN OF ty_ekko,
          ebeln TYPE ekko-ebeln,
          bsart TYPE ekko-bsart,
         END OF ty_ekko,

         BEGIN OF ty_ekpo,
          ebeln      TYPE ekpo-ebeln,
          ebelp      TYPE ekpo-ebelp,
          matnr      TYPE ekpo-matnr,
          txz01      TYPE ekpo-txz01,
          werks      TYPE ekpo-werks,
          matkl      TYPE ekpo-matkl,
          meins      TYPE ekpo-meins,
          ko_prctr   TYPE ekpo-ko_prctr,
          j_1bmatuse TYPE ekpo-j_1bmatuse,
         END OF ty_ekpo.
****************************************************************************************
* Tabelas Internas
****************************************************************************************
  DATA: ti_lin          TYPE TABLE OF bapi_j_1bnflin,
        ti_tax          TYPE TABLE OF bapi_j_1bnfstx,
        ti_tax_aux      TYPE TABLE OF bapi_j_1bnfstx,
        ti_ztbnfe004    TYPE TABLE OF ztbnfe004,
        ti_ztbnfe005    TYPE TABLE OF ztbnfe005,
        ti_ztbnfe007    TYPE TABLE OF ztbnfe007,
        ti_return       TYPE TABLE OF bapiret2,
        ti_tvarvc       TYPE TABLE OF tvarvc,
        ti_ekko         TYPE TABLE OF ty_ekko,
        ti_ekpo         TYPE TABLE OF ty_ekpo,
        ti_brinde       TYPE trg_char60, " Parâmetro para brinde
        ti_log          TYPE TABLE OF ztbnfe008.
****************************************************************************************
* Variáveis e Workareas
****************************************************************************************
  DATA: wa_header        TYPE bapi_j_1bnfdoc,
        wa_lin           TYPE bapi_j_1bnflin,
        wa_tax           TYPE bapi_j_1bnfstx,
        wa_tvarvc        TYPE tvarvc,
        wa_itens         TYPE zesnfe007,
        wa_impostos      TYPE zesnfe008,
        wa_ztbnfe007     TYPE ztbnfe007,
        wa_ztbnfe005     TYPE ztbnfe005,
        wa_ztbnfe004     TYPE ztbnfe004,
        wa_ekpo          TYPE ty_ekpo,
        wa_ekko          TYPE ty_ekko,
        wa_log           TYPE ztbnfe008,
        wa_return        TYPE bapiret2,
        wa_gratuito      TYPE zesnfe010,
        wa_tax_aux       TYPE bapi_j_1bnfstx,
        wa_brinde        TYPE srg_char60, " Parâmetro para brinde
        wa_ztbnfe040     TYPE ztbnfe040,
        vl_docnum        TYPE bapi_j_1bnfdoc-docnum,
        vl_bukrs         TYPE t001-bukrs,
        vl_branch        TYPE j_1bbranch-branch,
        vl_lifnr         TYPE lfa1-lifnr,
        vl_formata       TYPE string,
        vl_matuse        TYPE ztbnfe006-matuse,
        vl_icms_vuncom   TYPE j_1bnetpri,
        vl_pis_vuncom    TYPE j_1bnetpri,
        vl_cofins_vuncom TYPE j_1bnetpri,
        vl_icms_vprod    TYPE j_1bnetpri,
        vl_pis_vprod     TYPE j_1bnetpri,
        vl_cofins_vprod  TYPE j_1bnetpri,
        vl_icms_desc     TYPE j_1bnetpri,
        vl_pis_desc      TYPE j_1bnetpri,
        vl_cofins_desc   TYPE j_1bnetpri,
        vl_icms_frete    TYPE j_1bnetpri,
        vl_pis_frete     TYPE j_1bnetpri,
        vl_cofins_frete  TYPE j_1bnetpri,
        vl_icms_cst      TYPE char3,
        vl_pis_cst       TYPE char2,
        vl_cofins_cst    TYPE char2,
        vl_ipi_cst       TYPE char2,
        vl_cfop          TYPE ztbnfe005-cfop,
        vl_data          TYPE sy-datum,
        vl_hora          TYPE sy-uzeit,
        vl_cont(5)       TYPE n,
        vl_itm_xml(3)    TYPE n,
        vl_erro          TYPE c,
        vl_brinde        TYPE c,
        vl_reducao       TYPE zesnfe008-taxval,
        vl_textformat    TYPE bapitga-textformat,
        vl_bapi_msg      TYPE bapi_msg,
        vl_item(6)       TYPE n,
        vl_cancel        TYPE j_1bnfdoc-cancel,
        vl_reversal      TYPE bkpf-xreversal,
        vl_total_icms    TYPE zesnfe008-taxval,
        vl_prctr         TYPE ekpo-ko_prctr,
        vl_perc_icms     TYPE komv-kbetr,
        vl_tabix         TYPE sy-tabix.

****************************************************************************************
* Ranges
****************************************************************************************
  RANGES: r_bukrs FOR t001-bukrs,
          r_ebeln FOR ekpo-ebeln.
****************************************************************************************
* Lógica Principal
****************************************************************************************
  vl_data = sy-datum.
  vl_hora = sy-uzeit.

* Exclui log de erro no banco de dados
  DELETE FROM ztbnfe008 WHERE nfeid = i_header-chnfe.
  COMMIT WORK.
* Verifica se é pedido Gratuito ou não
* Se tabela T_GRATUITO estiver vazia, então não é pedido gratuito e executa o processo de Nota Fiscal Writer normalmente
  IF t_gratuito[] IS INITIAL.
****************************************************************************************
* WRITER NORMAL - INICIO
****************************************************************************************
* Seleciona Determinação de Direito Fiscal
    SELECT *
    INTO TABLE ti_ztbnfe004
    FROM ztbnfe004.

* Seleciona Parâmetros cadastrados
    SELECT *
    INTO TABLE ti_tvarvc
    FROM tvarvc
    WHERE name LIKE 'ZNFE_IN%'.

* Monta range de empresas cadastradas
    LOOP AT ti_tvarvc INTO wa_tvarvc WHERE name = 'ZNFE_IN_WRT_BUKRS'.
      r_bukrs-sign   = 'I'.
      r_bukrs-option = 'EQ'.
      r_bukrs-low    = wa_tvarvc-low.
      APPEND r_bukrs.
      CLEAR r_bukrs.
    ENDLOOP.

* Seleciona empresa pela raiz do cnpj destinatario e conforme cadastro na transação STVARV
    SELECT SINGLE bukrs
    INTO vl_bukrs
    FROM t001z
    WHERE bukrs IN r_bukrs AND
          party = 'J_1BCG' AND
          paval = i_header-cnpj_des(08).

* Seleciona Filial
    SELECT SINGLE branch
    INTO vl_branch
    FROM j_1bbranch
    WHERE bukrs      = vl_bukrs AND
          cgc_branch = i_header-cnpj_des+08(04).

* Seleciona Codigo do Fornecedor
    SELECT SINGLE lifnr
    INTO vl_lifnr
    FROM lfa1
    WHERE stcd1 = i_header-cnpj_emi.

* Seleciona Utilização Material
    SELECT SINGLE matuse
    INTO vl_matuse
    FROM ztbnfe006
    WHERE nfeid = i_header-chnfe.

* Se não encontrar Utilização Material monta log de erro
    IF vl_matuse IS INITIAL.
      wa_log-nfeid    = i_header-chnfe.
      wa_log-data     = vl_data.
      wa_log-hora     = vl_hora.
      wa_log-item_msg = 1.
      wa_log-msg      = 'Utilização Material não Cadastrada para esse XML'.
      MODIFY ztbnfe008 FROM wa_log.

      wa_return-type   = 'E'.
      wa_return-id     = 'ZNFE_MSG'.
      wa_return-number = 027.
      APPEND wa_return TO t_return.

      RETURN.
    ENDIF.

* Seleciona de x para de CFOP
    SELECT *
    INTO TABLE ti_ztbnfe005
    FROM ztbnfe005.

* Seleciona UM fornecedor x UM SAP
    SELECT *
    INTO TABLE ti_ztbnfe007
    FROM ztbnfe007
    WHERE lifnr = vl_lifnr.

****************************************************************************************
* Cabeçalho
****************************************************************************************
    READ TABLE ti_tvarvc INTO wa_tvarvc WITH KEY name = 'ZNFE_IN_WRT_NFTYPE'.
    IF sy-subrc IS INITIAL.
      wa_header-nftype = wa_tvarvc-low.
    ENDIF.
    wa_header-doctyp     = '1'.
    wa_header-direct     = '1'.
    wa_header-docdat     = i_header-demi.
    wa_header-pstdat     = sy-datum.
    wa_header-credat     = sy-datum.
    wa_header-cretim     = sy-uzeit.
    wa_header-crenam     = sy-uname.
    wa_header-model      = i_header-mod.
    wa_header-series     = i_header-serie.
    wa_header-manual     = 'X'.
    wa_header-waerk      = 'BRL'.
    wa_header-gjahr      = sy-datum(4).
    wa_header-bukrs      = vl_bukrs.
    wa_header-branch     = vl_branch.
    wa_header-parvw      = 'LF'.
    wa_header-parid      = vl_lifnr.
    wa_header-partyp     = 'V'.
    wa_header-nfe        = 'X'.
    wa_header-nfenum     = i_header-nnf.
    wa_header-authcod    = i_header-nprot.
    wa_header-docstat    = '1'.
    wa_header-xmlvers    = i_header-versao.
    wa_header-code       = '100'.
    wa_header-authdate   = i_header-dhrecbto_data.
    wa_header-authtime   = i_header-dhrecbto_hora.
    wa_header-access_key = i_header-chnfe.

****************************************************************************************
* Itens
****************************************************************************************
    LOOP AT t_itens INTO wa_itens.
      CLEAR: vl_icms_vuncom, vl_pis_vuncom, vl_cofins_vuncom, wa_lin, vl_icms_cst, vl_pis_cst, vl_cofins_cst, vl_ipi_cst,
             vl_icms_vprod, vl_pis_vprod, vl_cofins_vprod, vl_icms_desc, vl_pis_desc, vl_cofins_desc, vl_icms_frete, vl_pis_frete, vl_cofins_frete.

      READ TABLE t_impostos INTO wa_impostos WITH KEY item    = wa_itens-item
                                                      imposto = 'ICMS'.
      IF sy-subrc IS INITIAL.
        vl_icms_vuncom = wa_itens-vuncom * ( wa_impostos-rate / 100 ).
        vl_icms_vprod  = wa_itens-vprod * ( wa_impostos-rate / 100 ).
        vl_icms_cst    = wa_impostos-cst.
* Desconto
        IF wa_itens-vdesc IS NOT INITIAL.
          vl_icms_desc = wa_itens-vdesc * ( wa_impostos-rate / 100 ).
        ENDIF.
* Frete
        IF wa_itens-vfrete IS NOT INITIAL.
          vl_icms_frete = wa_itens-vfrete * ( wa_impostos-rate / 100 ).
        ENDIF.
      ENDIF.
      READ TABLE t_impostos INTO wa_impostos WITH KEY item    = wa_itens-item
                                                      imposto = 'PIS'.
      IF sy-subrc IS INITIAL.
        vl_pis_vuncom = wa_itens-vuncom * ( wa_impostos-rate / 100 ).
        vl_pis_vprod  = wa_itens-vprod * ( wa_impostos-rate / 100 ).
        vl_pis_cst    = wa_impostos-cst.
* Desconto
        IF wa_itens-vdesc IS NOT INITIAL.
          vl_pis_desc = wa_itens-vdesc * ( wa_impostos-rate / 100 ).
        ENDIF.
* Frete
        IF wa_itens-vfrete IS NOT INITIAL.
          vl_pis_frete = wa_itens-vfrete * ( wa_impostos-rate / 100 ).
        ENDIF.
      ENDIF.
      READ TABLE t_impostos INTO wa_impostos WITH KEY item    = wa_itens-item
                                                      imposto = 'COFINS'.
      IF sy-subrc IS INITIAL.
        vl_cofins_vuncom = wa_itens-vuncom * ( wa_impostos-rate / 100 ).
        vl_cofins_vprod  = wa_itens-vprod * ( wa_impostos-rate / 100 ).
        vl_cofins_cst    = wa_impostos-cst.
* Desconto
        IF wa_itens-vdesc IS NOT INITIAL.
          vl_cofins_desc = wa_itens-vdesc * ( wa_impostos-rate / 100 ).
        ENDIF.
* Frete
        IF wa_itens-vfrete IS NOT INITIAL.
          vl_cofins_frete = wa_itens-vfrete * ( wa_impostos-rate / 100 ).
        ENDIF.
      ENDIF.

      READ TABLE t_impostos INTO wa_impostos WITH KEY item    = wa_itens-item
                                                      imposto = 'IPI'.
      IF sy-subrc IS INITIAL.
        vl_ipi_cst = wa_impostos-cst.
      ENDIF.

      wa_lin-itmnum = wa_itens-item.
      READ TABLE ti_tvarvc INTO wa_tvarvc WITH KEY name = 'ZNFE_IN_WRT_MATKL'.
      IF sy-subrc IS INITIAL.
        wa_lin-matkl = wa_tvarvc-low.
      ENDIF.
      wa_lin-maktx = wa_itens-xprod.
      CONCATENATE wa_itens-ncm(4) '.' wa_itens-ncm+4(2) '.' wa_itens-ncm+6(2) INTO vl_formata.
      wa_lin-nbm = vl_formata.
      wa_lin-matorg = wa_itens-orig.
      wa_lin-matuse = vl_matuse.
      wa_lin-menge  = wa_itens-qtrib.
      READ TABLE ti_ztbnfe007 INTO wa_ztbnfe007 WITH KEY um_forn = wa_itens-ucom.
      IF sy-subrc IS INITIAL.
        wa_lin-meins = wa_ztbnfe007-um_sap.
      ELSE.
        wa_lin-meins = wa_itens-ucom.
      ENDIF.
      wa_lin-netpr  = wa_itens-vuncom - vl_icms_vuncom - vl_pis_vuncom - vl_cofins_vuncom.
      wa_lin-netwr  = wa_itens-vprod  - vl_icms_vprod - vl_pis_vprod - vl_cofins_vprod.
      CLEAR sy-subrc.
      READ TABLE ti_ztbnfe005 INTO wa_ztbnfe005 WITH KEY xcfop  = wa_itens-cfop
                                                         matuse = vl_matuse.
      IF sy-subrc IS NOT INITIAL.
        READ TABLE ti_ztbnfe005 INTO wa_ztbnfe005 WITH KEY xcfop  = wa_itens-cfop.
      ENDIF.
      IF sy-subrc IS INITIAL.
        READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_icms_cst
                                                           cfop     = wa_ztbnfe005-cfop
                                                           taxgrp   = 'ICMS'.
        IF sy-subrc IS NOT INITIAL.
          READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_icms_cst
                                                             taxgrp   = 'ICMS'.
        ENDIF.
        IF sy-subrc IS INITIAL.
          wa_lin-taxlw1 = wa_ztbnfe004-taxlaw.
        ENDIF.
        CLEAR sy-subrc.
        READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_ipi_cst
                                                           cfop     = wa_ztbnfe005-cfop
                                                           taxgrp   = 'IPI'.
        IF sy-subrc IS NOT INITIAL.
          READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_ipi_cst
                                                             taxgrp   = 'IPI'.
        ENDIF.
        IF sy-subrc IS INITIAL.
          wa_lin-taxlw2 = wa_ztbnfe004-taxlaw.
        ELSE.
          wa_lin-taxlw2 = 'I01'.
        ENDIF.
        CLEAR sy-subrc.
        READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_cofins_cst
                                                           cfop     = wa_ztbnfe005-cfop
                                                           taxgrp   = 'COFINS'.
        IF sy-subrc IS NOT INITIAL.
          READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_cofins_cst
                                                             taxgrp   = 'COFINS'.
        ENDIF.
        IF sy-subrc IS INITIAL.
          wa_lin-taxlw4 = wa_ztbnfe004-taxlaw.
        ENDIF.
        CLEAR sy-subrc.
        READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_pis_cst
                                                           cfop     = wa_ztbnfe005-cfop
                                                           taxgrp   = 'PIS'.
        IF sy-subrc IS NOT INITIAL.
          READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_pis_cst
                                                             taxgrp   = 'PIS'.
        ENDIF.
        IF sy-subrc IS INITIAL.
          wa_lin-taxlw5 = wa_ztbnfe004-taxlaw.
        ENDIF.
      ELSE.
* Monta Log de erro se não encontrar de x para de CFOP
        vl_itm_xml = wa_itens-item / 10.
        vl_cont    = vl_cont + 1.

        wa_log-nfeid    = i_header-chnfe.
        wa_log-data     = vl_data.
        wa_log-hora     = vl_hora.
        wa_log-item_msg = vl_cont.
        CONCATENATE 'Item XML:' vl_itm_xml '-' 'Falta Cadastro De x Para de CFOP. CFOP:' wa_itens-cfop 'Util. Mat.:' vl_matuse
        INTO wa_log-msg SEPARATED BY space.
        APPEND wa_log TO ti_log.

        wa_return-type       = 'E'.
        wa_return-id         = 'ZNFE_MSG'.
        wa_return-number     = 028.
        wa_return-message_v1 = vl_itm_xml.
        wa_return-message_v2 = wa_itens-cfop.
        wa_return-message_v3 = vl_matuse.
        APPEND wa_return TO t_return.

        vl_erro = 'X'.

      ENDIF.

      wa_lin-itmtyp = '01'.
      vl_formata = wa_ztbnfe005-cfop.
      TRANSLATE vl_formata USING '/ '.
      CONDENSE vl_formata NO-GAPS.
      wa_lin-cfop_10 = vl_formata.

* Desconto
      IF wa_itens-vdesc IS NOT INITIAL.
        wa_lin-netdis = wa_itens-vdesc - vl_icms_desc - vl_pis_desc - vl_cofins_desc.
        wa_lin-netdis = wa_lin-netdis * -1.
      ENDIF.

* Frete
      IF wa_itens-vfrete IS NOT INITIAL.
        wa_lin-netfre = wa_itens-vfrete - vl_icms_frete - vl_pis_frete - vl_cofins_frete.
      ENDIF.

      APPEND wa_lin TO ti_lin.

****************************************************************************************
* Impostos
****************************************************************************************
      LOOP AT t_impostos INTO wa_impostos WHERE item = wa_itens-item.
        CHECK wa_impostos-taxval IS NOT INITIAL.
        CLEAR: wa_tax.

        wa_tax-itmnum = wa_impostos-item.

        CASE wa_impostos-imposto.
          WHEN 'ICMS'.
            wa_tax-taxtyp = 'ICM2'.
* Verifica se tem redução de base
            vl_reducao = ( wa_itens-vprod - wa_itens-vdesc + wa_itens-vfrete ) - wa_impostos-base.
            IF vl_reducao > 0.
              wa_tax-excbas = vl_reducao.
            ENDIF.
          WHEN 'PIS'.
            wa_tax-taxtyp = 'IPIS'.
* Verifica se tem redução de base
            vl_reducao = ( wa_itens-vprod - wa_itens-vdesc + wa_itens-vfrete ) - wa_impostos-base.
            IF vl_reducao > 0.
              wa_tax-excbas = vl_reducao.
            ENDIF.
          WHEN 'COFINS'.
            wa_tax-taxtyp = 'ICOF'.
* Verifica se tem redução de base
            vl_reducao = ( wa_itens-vprod - wa_itens-vdesc + wa_itens-vfrete ) - wa_impostos-base.
            IF vl_reducao > 0.
              wa_tax-excbas = vl_reducao.
            ENDIF.
          WHEN 'IPI'.
            wa_tax-taxtyp = 'IPI2'.
* Verifica se tem redução de base
            vl_reducao = ( wa_itens-vprod - wa_itens-vdesc + wa_itens-vfrete ) - wa_impostos-base.
            IF vl_reducao > 0.
              wa_tax-excbas = vl_reducao.
            ENDIF.
          WHEN 'ST'.
            wa_tax-taxtyp = 'ICS2'.
* Verifica se tem redução de base
            IF wa_itens-predbcst > 0.
              wa_tax-excbas = wa_impostos-base * ( wa_itens-predbcst / 100 ).
            ENDIF.
          WHEN OTHERS.
        ENDCASE.

        wa_tax-base   = wa_impostos-base.
        wa_tax-rate   = wa_impostos-rate.
        wa_tax-taxval = wa_impostos-taxval.

        APPEND wa_tax TO ti_tax.
        CLEAR wa_tax.

      ENDLOOP.

      READ TABLE ti_tax INTO wa_tax WITH KEY itmnum = wa_itens-item.
      IF sy-subrc IS NOT INITIAL.
        READ TABLE t_impostos INTO wa_impostos WITH KEY imposto = 'ICMS'.
        wa_tax-itmnum = wa_itens-item.
        wa_tax-taxtyp = 'ICM0'.
        IF wa_lin-taxlw1 EQ 'IC8' OR
           wa_lin-taxlw1 EQ 'IC9'.
          wa_tax-othbas   = wa_itens-vprod.
        ELSE.
          wa_tax-base   = wa_itens-vprod.
        ENDIF.
        wa_tax-rate   = wa_impostos-rate.
        APPEND wa_tax TO ti_tax.
      ENDIF.
      CLEAR wa_tax.
    ENDLOOP.

    IF vl_erro IS NOT INITIAL.
      MODIFY ztbnfe008 FROM TABLE ti_log.
      RETURN.
    ENDIF.

    CALL FUNCTION 'BAPI_J_1B_NF_CREATEFROMDATA'
      EXPORTING
        obj_header   = wa_header
      IMPORTING
        e_docnum     = vl_docnum
      TABLES
        obj_item     = ti_lin
        obj_item_tax = ti_tax
        return       = ti_return.

* Se não criou número do documento, deu erro, então monta log
    IF vl_docnum IS INITIAL.
      vl_textformat = 'RTF'.
      LOOP AT ti_return INTO wa_return.
        vl_cont    = vl_cont + 1.

        wa_log-nfeid    = i_header-chnfe.
        wa_log-data     = vl_data.
        wa_log-hora     = vl_hora.
        wa_log-item_msg = vl_cont.
        CALL FUNCTION 'BAPI_MESSAGE_GETDETAIL'
          EXPORTING
            id         = wa_return-id
            number     = wa_return-number
            language   = sy-langu
            textformat = vl_textformat
            message_v1 = wa_return-message_v1
            message_v2 = wa_return-message_v2
            message_v3 = wa_return-message_v3
            message_v4 = wa_return-message_v4
          IMPORTING
            message    = vl_bapi_msg.

        wa_log-msg = vl_bapi_msg.

        APPEND wa_log TO ti_log.
        CLEAR wa_log.
      ENDLOOP.
      wa_return-type       = 'E'.
      wa_return-id         = 'ZNFE_MSG'.
      wa_return-number     = 029.
      APPEND wa_return TO t_return.
* Caso tenha criado com sucesso, monta log com informações
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
        EXPORTING
          wait = 'X'.


      wa_log-nfeid    = i_header-chnfe.
      wa_log-docnum   = vl_docnum.
      wa_log-data     = vl_data.
      wa_log-hora     = vl_hora.
      wa_log-item_msg = 1.
      APPEND wa_log TO ti_log.

      wa_return-type       = 'S'.
      wa_return-id         = 'ZNFE_MSG'.
      wa_return-number     = 026.
      wa_return-message_v1 = vl_docnum.
      APPEND wa_return TO t_return.

    ENDIF.
****************************************************************************************
* WRITER NORMAL - FIM
****************************************************************************************
  ELSE.
****************************************************************************************
* WRITER PEDIDO GRATUITO - INICIO
****************************************************************************************
    SELECT SINGLE *
      INTO wa_ztbnfe040
      FROM ztbnfe040
      WHERE nfeid EQ i_header-chnfe.

* Verificar se a NF Writer foi estornada para lançar novamente
    IF NOT wa_ztbnfe040-docnum_entrada IS INITIAL.
      SELECT SINGLE cancel
        INTO vl_cancel
        FROM j_1bnfdoc
        WHERE docnum EQ wa_ztbnfe040-docnum_entrada.
      IF vl_cancel = 'X'.
        CLEAR wa_ztbnfe040-docnum_entrada.
      ENDIF.
    ENDIF.

    IF wa_ztbnfe040-docnum_entrada IS INITIAL.
* Monta range com pedido
      LOOP AT t_gratuito INTO wa_gratuito.
        r_ebeln-sign   = 'I'.
        r_ebeln-option = 'EQ'.
        r_ebeln-low    = wa_gratuito-ebeln.
        APPEND r_ebeln.
        CLEAR r_ebeln.
      ENDLOOP.

      SORT r_ebeln BY low.
      DELETE ADJACENT DUPLICATES FROM r_ebeln COMPARING low.

* Seleciona dados do pedido
      IF r_ebeln[] IS NOT INITIAL.
        SELECT ebeln bsart
        INTO TABLE ti_ekko
        FROM ekko
        WHERE ebeln IN r_ebeln.

        SELECT ebeln ebelp matnr txz01 werks matkl meins ko_prctr j_1bmatuse
        INTO TABLE ti_ekpo
        FROM ekpo
        WHERE ebeln IN r_ebeln.
      ENDIF.

* Seleciona Determinação de Direito Fiscal
      SELECT *
      INTO TABLE ti_ztbnfe004
      FROM ztbnfe004.

* Seleciona Parâmetros cadastrados
      SELECT *
      INTO TABLE ti_tvarvc
      FROM tvarvc
      WHERE name LIKE 'ZNFE_IN%'.

* Monta range de empresas cadastradas
      LOOP AT ti_tvarvc INTO wa_tvarvc WHERE name = 'ZNFE_IN_WRT_BUKRS'.
        r_bukrs-sign   = 'I'.
        r_bukrs-option = 'EQ'.
        r_bukrs-low    = wa_tvarvc-low.
        APPEND r_bukrs.
        CLEAR r_bukrs.
      ENDLOOP.

* Seleciona empresa pela raiz do cnpj destinatario e conforme cadastro na transação STVARV
      SELECT SINGLE bukrs
      INTO vl_bukrs
      FROM t001z
      WHERE bukrs IN r_bukrs AND
            party = 'J_1BCG' AND
            paval = i_header-cnpj_des(08).

* Seleciona Filial
      SELECT SINGLE branch
      INTO vl_branch
      FROM j_1bbranch
      WHERE bukrs      = vl_bukrs AND
            cgc_branch = i_header-cnpj_des+08(04).

* Seleciona Codigo do Fornecedor
      SELECT SINGLE lifnr
      INTO vl_lifnr
      FROM lfa1
      WHERE stcd1 = i_header-cnpj_emi.

* Seleciona de x para de CFOP
      SELECT *
      INTO TABLE ti_ztbnfe005
      FROM ztbnfe005.

* Seleciona UM fornecedor x UM SAP
      SELECT *
      INTO TABLE ti_ztbnfe007
      FROM ztbnfe007
      WHERE lifnr = vl_lifnr.

****************************************************************************************
* Cabeçalho
****************************************************************************************
      READ TABLE ti_tvarvc INTO wa_tvarvc WITH KEY name = 'ZNFE_IN_WRT_NFTYPE'.
      IF sy-subrc IS INITIAL.
        wa_header-nftype = wa_tvarvc-low.
      ENDIF.
      wa_header-doctyp     = '1'.
      wa_header-direct     = '1'.
      wa_header-docdat     = i_header-demi.
      wa_header-pstdat     = sy-datum.
      wa_header-credat     = sy-datum.
      wa_header-cretim     = sy-uzeit.
      wa_header-crenam     = sy-uname.
      wa_header-model      = i_header-mod.
      wa_header-series     = i_header-serie.
      wa_header-manual     = 'X'.
      wa_header-waerk      = 'BRL'.
      wa_header-gjahr      = sy-datum(4).
      wa_header-bukrs      = vl_bukrs.
      wa_header-branch     = vl_branch.
      wa_header-parvw      = 'LF'.
      wa_header-parid      = vl_lifnr.
      wa_header-partyp     = 'V'.
      wa_header-nfe        = 'X'.
      wa_header-nfenum     = i_header-nnf.
      wa_header-authcod    = i_header-nprot.
      wa_header-docstat    = '1'.
      wa_header-xmlvers    = i_header-versao.
      wa_header-code       = '100'.
      wa_header-authdate   = i_header-dhrecbto_data.
      wa_header-authtime   = i_header-dhrecbto_hora.
      wa_header-access_key = i_header-chnfe.

      IF NOT i_simples IS INITIAL.
        LOOP AT t_gratuito INTO wa_gratuito.
          CALL FUNCTION 'ZFNFE002'
            EXPORTING
              i_ebeln     = wa_gratuito-ebeln
              i_ebelp     = wa_gratuito-ebelp
            IMPORTING
              e_perc_icms = vl_perc_icms.
          READ TABLE t_itens INTO wa_itens WITH KEY cprod = wa_gratuito-mat_forn.
          IF sy-subrc EQ 0.
            READ TABLE t_impostos INTO wa_impostos WITH KEY cprod  = wa_itens-cprod
                                                  imposto = 'ICMS'.
            IF sy-subrc EQ 0.
              vl_tabix = sy-tabix.
              wa_impostos-base = wa_itens-vprod.
              wa_impostos-rate = vl_perc_icms.
              wa_impostos-taxval = wa_itens-vprod * ( wa_impostos-rate / 100 ).
              wa_impostos-cst = '00'.
              MODIFY t_impostos FROM wa_impostos INDEX vl_tabix.
            ENDIF.
          ENDIF.
        ENDLOOP.
      ENDIF.

****************************************************************************************
* Itens
****************************************************************************************
      CLEAR: vl_total_icms, vl_prctr.
      LOOP AT t_gratuito INTO wa_gratuito.
        CLEAR: vl_icms_vuncom, vl_pis_vuncom, vl_cofins_vuncom, wa_lin, vl_icms_cst, vl_pis_cst, vl_cofins_cst, vl_ipi_cst, wa_itens, wa_ekpo,
               vl_icms_vprod, vl_pis_vprod, vl_cofins_vprod, vl_icms_desc, vl_pis_desc, vl_cofins_desc, vl_icms_frete, vl_pis_frete, vl_cofins_frete.

        READ TABLE t_itens INTO wa_itens WITH KEY cprod = wa_gratuito-mat_forn.

        CHECK sy-subrc IS INITIAL.

        READ TABLE ti_ekpo INTO wa_ekpo WITH KEY ebeln = wa_gratuito-ebeln
                                                 ebelp = wa_gratuito-ebelp.
        vl_prctr = wa_ekpo-ko_prctr.
        READ TABLE t_impostos INTO wa_impostos WITH KEY cprod  = wa_itens-cprod
                                                        imposto = 'ICMS'.
        IF sy-subrc IS INITIAL.
          vl_icms_vuncom = wa_itens-vuncom * ( wa_impostos-rate / 100 ).
          vl_icms_vprod  = wa_itens-vprod * ( wa_impostos-rate / 100 ).
          vl_icms_vprod = ( vl_icms_vprod / wa_itens-qtrib ) * wa_gratuito-menge.
          vl_icms_cst = wa_impostos-cst.
* Desconto
          IF wa_itens-vdesc IS NOT INITIAL.
            vl_icms_desc = wa_itens-vdesc * ( wa_impostos-rate / 100 ).
            vl_icms_desc = ( vl_icms_desc / wa_itens-qtrib ) * wa_gratuito-menge.
          ENDIF.
* Frete
          IF wa_itens-vfrete IS NOT INITIAL.
            vl_icms_frete = wa_itens-vfrete * ( wa_impostos-rate / 100 ).
            vl_icms_frete = ( vl_icms_frete / wa_itens-qtrib ) * wa_gratuito-menge.
          ENDIF.
        ENDIF.
        READ TABLE t_impostos INTO wa_impostos WITH KEY cprod  = wa_itens-cprod
                                                        imposto = 'PIS'.
        IF sy-subrc IS INITIAL.
*        vl_pis_vuncom = wa_itens-vuncom * ( wa_impostos-rate / 100 ).
*        vl_pis_vprod  = wa_itens-vprod * ( wa_impostos-rate / 100 ).
*        vl_pis_vprod = ( vl_pis_vprod / wa_itens-qtrib ) * wa_gratuito-menge.
          vl_pis_cst = wa_impostos-cst.
** Desconto
*        IF wa_itens-vdesc IS NOT INITIAL.
*          vl_pis_desc = wa_itens-vdesc * ( wa_impostos-rate / 100 ).
*          vl_pis_desc = ( vl_pis_desc / wa_itens-qtrib ) * wa_gratuito-menge.
*        ENDIF.
** Frete
*        IF wa_itens-vfrete IS NOT INITIAL.
*          vl_pis_frete = wa_itens-vfrete * ( wa_impostos-rate / 100 ).
*          vl_pis_frete = ( vl_pis_frete / wa_itens-qtrib ) * wa_gratuito-menge.
*        ENDIF.
        ENDIF.
        READ TABLE t_impostos INTO wa_impostos WITH KEY cprod   = wa_itens-cprod
                                                        imposto = 'COFINS'.
        IF sy-subrc IS INITIAL.
*        vl_cofins_vuncom = wa_itens-vuncom * ( wa_impostos-rate / 100 ).
*        vl_cofins_vprod  = wa_itens-vprod * ( wa_impostos-rate / 100 ).
*        vl_cofins_vprod = ( vl_cofins_vprod / wa_itens-qtrib ) * wa_gratuito-menge.
          vl_cofins_cst = wa_impostos-cst.
** Desconto
*        IF wa_itens-vdesc IS NOT INITIAL.
*          vl_cofins_desc = wa_itens-vdesc * ( wa_impostos-rate / 100 ).
*          vl_cofins_desc = ( vl_cofins_desc / wa_itens-qtrib ) * wa_gratuito-menge.
*        ENDIF.
** Frete
*        IF wa_itens-vfrete IS NOT INITIAL.
*          vl_cofins_frete = wa_itens-vfrete * ( wa_impostos-rate / 100 ).
*          vl_cofins_frete = ( vl_cofins_frete / wa_itens-qtrib ) * wa_gratuito-menge.
*        ENDIF.
        ENDIF.

        READ TABLE t_impostos INTO wa_impostos WITH KEY cprod   = wa_itens-cprod
                                                        imposto = 'IPI'.
        IF sy-subrc IS INITIAL.
          vl_ipi_cst = wa_impostos-cst.
        ENDIF.

        vl_item = vl_item + 10.

        wa_lin-itmnum = vl_item.
        wa_lin-matkl  = wa_ekpo-matkl.
        wa_lin-matnr  = wa_ekpo-matnr.
        wa_lin-maktx  = wa_ekpo-txz01.
        wa_lin-werks  = wa_ekpo-werks.
        wa_lin-bwkey  = wa_ekpo-werks.

        CONCATENATE wa_itens-ncm(4) '.' wa_itens-ncm+4(2) '.' wa_itens-ncm+6(2) INTO vl_formata.
        wa_lin-nbm = vl_formata.
        wa_lin-matorg = wa_itens-orig.
        wa_lin-matuse = wa_ekpo-j_1bmatuse.
        wa_lin-menge  = wa_gratuito-menge.
        wa_lin-meins  = wa_ekpo-meins.
        wa_lin-netpr  = wa_itens-vuncom - vl_icms_vuncom - vl_pis_vuncom - vl_cofins_vuncom.
        wa_lin-netwr  = ( ( wa_itens-vprod / wa_itens-qtrib ) * wa_gratuito-menge ) - vl_icms_vprod - vl_pis_vprod - vl_cofins_vprod.
        CLEAR sy-subrc.
        READ TABLE ti_ztbnfe005 INTO wa_ztbnfe005 WITH KEY xcfop  = wa_itens-cfop
                                                           matuse = vl_matuse.
        IF sy-subrc IS NOT INITIAL.
          READ TABLE ti_ztbnfe005 INTO wa_ztbnfe005 WITH KEY xcfop  = wa_itens-cfop.
        ENDIF.

        IF sy-subrc IS INITIAL.

          CLEAR vl_brinde.
          " Busca parâmetros Brinde
          CALL FUNCTION 'ZFGR001'
            EXPORTING
              i_name       = 'ZNFE_BRINDE'
              i_type       = 'S'
            IMPORTING
              t_parametros = ti_brinde.
          READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_gratuito-ebeln.
          IF sy-subrc EQ 0.
            READ TABLE ti_brinde INTO wa_brinde WITH KEY low = wa_ekko-bsart.
            IF sy-subrc EQ 0.
              vl_brinde = 'X'.
              wa_ztbnfe005-cfop+6(1) = 'B'.
            ENDIF.
          ENDIF.

          READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_icms_cst
                                                             cfop     = wa_ztbnfe005-cfop
                                                             taxgrp   = 'ICMS'.
          IF sy-subrc IS NOT INITIAL.
            READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_icms_cst
                                                               taxgrp   = 'ICMS'.
          ENDIF.
          IF sy-subrc IS INITIAL.
            wa_lin-taxlw1 = wa_ztbnfe004-taxlaw.
          ENDIF.
          CLEAR sy-subrc.
          READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_ipi_cst
                                                             cfop     = wa_ztbnfe005-cfop
                                                             taxgrp   = 'IPI'.
          IF sy-subrc IS NOT INITIAL.
            READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_ipi_cst
                                                               taxgrp   = 'IPI'.
          ENDIF.
          IF sy-subrc IS INITIAL.
            wa_lin-taxlw2 = wa_ztbnfe004-taxlaw.
          ELSE.
            wa_lin-taxlw2 = 'I01'.
          ENDIF.
          CLEAR sy-subrc.
          READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_cofins_cst
                                                             cfop     = wa_ztbnfe005-cfop
                                                             taxgrp   = 'COFINS'.
          IF sy-subrc IS NOT INITIAL.
            READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_cofins_cst
                                                               taxgrp   = 'COFINS'.
          ENDIF.
          IF sy-subrc IS INITIAL.
            wa_lin-taxlw4 = wa_ztbnfe004-taxlaw.
          ENDIF.
          CLEAR sy-subrc.
          READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_pis_cst
                                                             cfop     = wa_ztbnfe005-cfop
                                                             taxgrp   = 'PIS'.
          IF sy-subrc IS NOT INITIAL.
            READ TABLE ti_ztbnfe004 INTO wa_ztbnfe004 WITH KEY cst_orig = vl_pis_cst
                                                               taxgrp   = 'PIS'.
          ENDIF.
          IF sy-subrc IS INITIAL.
            wa_lin-taxlw5 = wa_ztbnfe004-taxlaw.
          ENDIF.
        ELSE.
* Monta Log de erro se não encontrar de x para de CFOP
*        vl_itm_xml = wa_itens-item / 10.
          vl_cont = vl_cont + 1.

          wa_log-nfeid    = i_header-chnfe.
          wa_log-data     = vl_data.
          wa_log-hora     = vl_hora.
          wa_log-item_msg = vl_cont.
          CONCATENATE 'Material XML:' wa_itens-cprod '-' 'Falta Cadastro De x Para de CFOP. CFOP:' wa_itens-cfop 'Util. Mat.:' vl_matuse
          INTO wa_log-msg SEPARATED BY space.
          APPEND wa_log TO ti_log.

          wa_return-type       = 'E'.
          wa_return-id         = 'ZNFE_MSG'.
          wa_return-number     = 028.
          wa_return-message_v1 = wa_itens-cprod.
          wa_return-message_v2 = wa_itens-cfop.
          wa_return-message_v3 = vl_matuse.
          APPEND wa_return TO t_return.

          vl_erro = 'X'.

        ENDIF.

        wa_lin-itmtyp = '01'.

        vl_formata = wa_ztbnfe005-cfop.
        TRANSLATE vl_formata USING '/ '.
        CONDENSE vl_formata NO-GAPS.
        wa_lin-cfop_10 = vl_formata.

* Desconto
        IF wa_itens-vdesc IS NOT INITIAL.
          wa_lin-netdis = ( ( wa_itens-vdesc / wa_itens-qtrib ) * wa_gratuito-menge ) - vl_icms_desc - vl_pis_desc - vl_cofins_desc.
          wa_lin-netdis = wa_lin-netdis * -1.
        ENDIF.

* Frete
        IF wa_itens-vfrete IS NOT INITIAL.
          wa_lin-netfre = ( ( wa_itens-vfrete / wa_itens-qtrib ) * wa_gratuito-menge ) - vl_icms_frete - vl_pis_frete - vl_cofins_frete.
        ENDIF.

        APPEND wa_lin TO ti_lin.

****************************************************************************************
* Impostos
****************************************************************************************
        LOOP AT t_impostos INTO wa_impostos WHERE cprod = wa_itens-cprod.
          CHECK wa_impostos-taxval IS NOT INITIAL.
          CLEAR: wa_tax.

          wa_tax-itmnum = vl_item.

          CASE wa_impostos-imposto.
            WHEN 'ICMS'.
              wa_tax-taxtyp = 'ICM1'.
* Verifica se tem redução de base
              vl_reducao = ( wa_itens-vprod - wa_itens-vdesc + wa_itens-vfrete ) - wa_impostos-base.
              IF vl_reducao > 0.
                wa_tax-excbas = ( vl_reducao / wa_itens-qtrib ) * wa_gratuito-menge.
              ENDIF.
              ADD wa_impostos-taxval TO vl_total_icms.
            WHEN 'PIS'.
              CONTINUE.
*            wa_tax-taxtyp = 'IPIS'.
** Verifica se tem redução de base
*            vl_reducao = ( wa_itens-vprod - wa_itens-vdesc + wa_itens-vfrete ) - wa_impostos-base.
*            IF vl_reducao > 0.
*              wa_tax-excbas = ( vl_reducao / wa_itens-qtrib ) * wa_gratuito-menge.
*            ENDIF.
            WHEN 'COFINS'.
              CONTINUE.
*            wa_tax-taxtyp = 'ICOF'.
** Verifica se tem redução de base
*            vl_reducao = ( wa_itens-vprod - wa_itens-vdesc + wa_itens-vfrete ) - wa_impostos-base.
*            IF vl_reducao > 0.
*              wa_tax-excbas = ( vl_reducao / wa_itens-qtrib ) * wa_gratuito-menge.
*            ENDIF.
            WHEN 'IPI'.
              wa_tax-taxtyp = 'IPI2'.
* Verifica se tem redução de base
              vl_reducao = ( wa_itens-vprod - wa_itens-vdesc + wa_itens-vfrete ) - wa_impostos-base.
              IF vl_reducao > 0.
                wa_tax-excbas = ( vl_reducao / wa_itens-qtrib ) * wa_gratuito-menge.
              ENDIF.
              wa_tax-othbas = ( wa_impostos-base / wa_itens-qtrib ) * wa_gratuito-menge.
              CLEAR wa_impostos-base.
            WHEN 'ST'.
              wa_tax-taxtyp = 'ICS2'.
* Verifica se tem redução de base
              IF wa_itens-predbcst > 0.
                wa_tax-excbas = wa_impostos-base * ( wa_itens-predbcst / 100 ).
                wa_tax-excbas = ( wa_tax-excbas / wa_itens-qtrib ) * wa_gratuito-menge.
              ENDIF.
              wa_tax-othbas = ( wa_impostos-base / wa_itens-qtrib ) * wa_gratuito-menge.
              CLEAR wa_impostos-base.
            WHEN OTHERS.
          ENDCASE.

          wa_tax-base   = ( wa_impostos-base / wa_itens-qtrib ) * wa_gratuito-menge.
*          wa_tax-rate   = ( wa_impostos-rate / wa_itens-qtrib ) * wa_gratuito-menge.
          wa_tax-rate   = wa_impostos-rate.
          wa_tax-taxval = ( wa_impostos-taxval / wa_itens-qtrib ) * wa_gratuito-menge.

          APPEND wa_tax TO ti_tax.
          CLEAR wa_tax.

        ENDLOOP.

* Quando o item tiver ST, joga valor do ICMS para outras bases
        ti_tax_aux[] = ti_tax[].

        LOOP AT ti_tax_aux INTO wa_tax_aux WHERE taxtyp = 'ICS2'.
          READ TABLE ti_tax INTO wa_tax WITH KEY itmnum = wa_tax_aux-itmnum
                                                 taxtyp = 'ICM2'.
          IF sy-subrc IS INITIAL AND wa_tax-base IS NOT INITIAL.
            wa_tax-othbas = wa_tax-base.
            CLEAR wa_tax-base.
            MODIFY ti_tax FROM wa_tax INDEX sy-tabix.
          ENDIF.
        ENDLOOP.

        READ TABLE ti_tax INTO wa_tax WITH KEY itmnum = vl_item.
        IF sy-subrc IS NOT INITIAL.
          READ TABLE t_impostos INTO wa_impostos WITH KEY imposto = 'ICMS'.
          wa_tax-itmnum = vl_item.
          wa_tax-taxtyp = 'ICM0'.
          wa_tax-base   = ( wa_itens-vprod / wa_itens-qtrib ) * wa_gratuito-menge.
          wa_tax-rate   = wa_impostos-rate.
          APPEND wa_tax TO ti_tax.
        ENDIF.
        CLEAR wa_tax.

        READ TABLE ti_tax INTO wa_tax WITH KEY itmnum = vl_item
                                               taxtyp = 'IPI2'.
        IF sy-subrc NE 0.
          wa_tax-itmnum = vl_item.
          wa_tax-taxtyp = 'IPI0'.
          wa_tax-othbas = ( wa_itens-vprod / wa_itens-qtrib ) * wa_gratuito-menge.
          CLEAR wa_impostos-base.
          APPEND wa_tax TO ti_tax.
          CLEAR wa_tax.
        ENDIF.
      ENDLOOP.


      IF vl_erro IS NOT INITIAL.
        MODIFY ztbnfe008 FROM TABLE ti_log.
        RETURN.
      ENDIF.

      CALL FUNCTION 'BAPI_J_1B_NF_CREATEFROMDATA'
        EXPORTING
          obj_header   = wa_header
        IMPORTING
          e_docnum     = vl_docnum
        TABLES
          obj_item     = ti_lin
          obj_item_tax = ti_tax
          return       = ti_return.

* Se não criou número do documento, deu erro, então monta log
      IF vl_docnum IS INITIAL.
        vl_textformat = 'RTF'.
        LOOP AT ti_return INTO wa_return.
          vl_cont    = vl_cont + 1.

          wa_log-nfeid    = i_header-chnfe.
          wa_log-data     = vl_data.
          wa_log-hora     = vl_hora.
          wa_log-item_msg = vl_cont.
          CALL FUNCTION 'BAPI_MESSAGE_GETDETAIL'
            EXPORTING
              id         = wa_return-id
              number     = wa_return-number
              language   = sy-langu
              textformat = vl_textformat
              message_v1 = wa_return-message_v1
              message_v2 = wa_return-message_v2
              message_v3 = wa_return-message_v3
              message_v4 = wa_return-message_v4
            IMPORTING
              message    = vl_bapi_msg.

          wa_log-msg = vl_bapi_msg.

          APPEND wa_log TO ti_log.
          CLEAR wa_log.
        ENDLOOP.
        wa_return-type       = 'E'.
        wa_return-id         = 'ZNFE_MSG'.
        wa_return-number     = 029.
        APPEND wa_return TO t_return.
* Caso tenha criado com sucesso, monta log com informações
      ELSE.
        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
          EXPORTING
            wait = 'X'.

        wa_ztbnfe040-nfeid = i_header-chnfe.
        IF vl_brinde = 'X'.
          wa_ztbnfe040-tipo = '1'. "Brinde
        ELSE.
          wa_ztbnfe040-tipo = '2'. "Bonificação
        ENDIF.
        wa_ztbnfe040-docnum_entrada = vl_docnum.
        MODIFY ztbnfe040 FROM wa_ztbnfe040.

        wa_log-nfeid    = i_header-chnfe.
        wa_log-docnum   = vl_docnum.
        wa_log-data     = vl_data.
        wa_log-hora     = vl_hora.
        wa_log-item_msg = 1.
        APPEND wa_log TO ti_log.

* Verificar se a Contabilização foi estornada para lançar novamente
        IF NOT wa_ztbnfe040-belnr_entrada IS INITIAL.
          SELECT SINGLE xreversal
            INTO vl_reversal
            FROM bkpf
            WHERE bukrs EQ '1000'
              AND belnr EQ wa_ztbnfe040-belnr_entrada.
          IF NOT vl_reversal IS INITIAL.
            CLEAR wa_ztbnfe040-belnr_entrada.
          ENDIF.
        ENDIF.

        IF vl_brinde EQ 'X' AND wa_ztbnfe040-belnr_entrada IS INITIAL.
          IF NOT vl_total_icms IS INITIAL.
            DATA: wa_header_acc TYPE bapiache09.
            DATA vl_nfenum(12) TYPE c.
            DATA: vl_obj_key TYPE bapiache09-obj_key.
            DATA: t_accountgl TYPE TABLE OF bapiacgl09.
            DATA: wa_accountgl TYPE bapiacgl09.

            DATA: t_amount TYPE TABLE OF bapiaccr09.
            DATA: wa_amount TYPE bapiaccr09.

            DATA t_return_acc TYPE TABLE OF bapiret2.
            DATA wa_return_acc TYPE bapiret2.

            wa_header_acc-username   = sy-uname.
            CONCATENATE  wa_header-nfenum '-' wa_header-series INTO vl_nfenum.
            CONCATENATE 'Brinde NF' vl_nfenum INTO wa_header_acc-header_txt SEPARATED BY space. "-0001 - SSC-13956
*            CONCATENATE text-t01 vl_nfenum INTO wa_header_acc-header_txt SEPARATED BY space. "+0001 - SSC-13956 - (t01)Dev.Ref.NF
            wa_header_acc-comp_code  = vl_bukrs.
            wa_header_acc-doc_date   = sy-datum.
            wa_header_acc-pstng_date = sy-datum.
            wa_header_acc-fisc_year  = sy-datum(4).
            wa_header_acc-fis_period = sy-datum+4(2).
*            wa_header_acc-doc_type   = 'SA'.
            wa_header_acc-ref_doc_no = vl_docnum.

            SELECT SINGLE low                     "+0001 - SSC-13956
            INTO wa_header_acc-doc_type           "+0001 - SSC-13956
            FROM tvarvc                           "+0001 - SSC-13956
            WHERE name EQ 'ZNFE_BRINDE_TIPO_DOC'. "+0001 - SSC-13956

            CLEAR wa_accountgl.
            wa_accountgl-itemno_acc = '0000000001'.
            wa_accountgl-gl_account = '0000417022'.
            wa_accountgl-item_text  = wa_header_acc-header_txt.
            wa_accountgl-alloc_nmbr = 'Brinde'.
            wa_accountgl-profit_ctr = vl_prctr.
            APPEND wa_accountgl TO t_accountgl.

            CLEAR wa_accountgl.
            wa_accountgl-itemno_acc = '0000000002'.
            wa_accountgl-gl_account = '0000113202'.
            wa_accountgl-item_text  = wa_header_acc-header_txt.
            wa_accountgl-alloc_nmbr = 'Brinde'.
            wa_accountgl-profit_ctr = vl_prctr.
            APPEND wa_accountgl TO t_accountgl.

            CLEAR wa_amount.
            wa_amount-itemno_acc = '0000000001'.
            wa_amount-currency = 'BRL'.
            wa_amount-amt_doccur = vl_total_icms * -1.
            APPEND wa_amount TO t_amount.

            CLEAR wa_amount.
            wa_amount-itemno_acc = '0000000002'.
            wa_amount-currency = 'BRL'.
            wa_amount-amt_doccur = vl_total_icms.
            APPEND wa_amount TO t_amount.

            CALL FUNCTION 'BAPI_ACC_DOCUMENT_POST'
              EXPORTING
                documentheader = wa_header_acc
              IMPORTING
                obj_key        = vl_obj_key
              TABLES
                accountgl      = t_accountgl
                currencyamount = t_amount
                return         = t_return_acc.
            READ TABLE t_return_acc INTO wa_return_acc WITH KEY type = 'S'
                                                                id = 'RW'
                                                                number = '605'.
            IF sy-subrc EQ 0.
              CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
                EXPORTING
                  wait = 'X'.
              wa_return-type       = 'S'.
              wa_return-id         = 'ZNFE_MSG'.
              wa_return-number     = 026.
              CONCATENATE vl_docnum '/' vl_obj_key(10) INTO wa_return-message_v1.
              APPEND wa_return TO t_return.

              wa_ztbnfe040-belnr_entrada = vl_obj_key(10).
              MODIFY ztbnfe040 FROM wa_ztbnfe040.
            ELSE.

              LOOP AT t_return_acc INTO wa_return_acc.
                vl_cont    = vl_cont + 1.

                wa_log-nfeid    = i_header-chnfe.
                wa_log-data     = vl_data.
                wa_log-hora     = vl_hora.
                wa_log-item_msg = vl_cont.
                CALL FUNCTION 'BAPI_MESSAGE_GETDETAIL'
                  EXPORTING
                    id         = wa_return_acc-id
                    number     = wa_return_acc-number
                    language   = sy-langu
                    textformat = vl_textformat
                    message_v1 = wa_return_acc-message_v1
                    message_v2 = wa_return_acc-message_v2
                    message_v3 = wa_return_acc-message_v3
                    message_v4 = wa_return_acc-message_v4
                  IMPORTING
                    message    = vl_bapi_msg.

                wa_log-msg = vl_bapi_msg.

                APPEND wa_log TO ti_log.
                CLEAR wa_log.
              ENDLOOP.
            ENDIF.

          ELSE.
            wa_return-type       = 'S'.
            wa_return-id         = 'ZNFE_MSG'.
            wa_return-number     = 026.
            CONCATENATE vl_docnum '/' wa_ztbnfe040-belnr_entrada INTO wa_return-message_v1.
            APPEND wa_return TO t_return.
          ENDIF.
        ENDIF.
      ENDIF.
    ELSE.
      wa_return-type       = 'S'.
      wa_return-id         = 'ZNFE_MSG'.
      wa_return-number     = 026.
      wa_return-message_v1 = wa_ztbnfe040-docnum_entrada.
      APPEND wa_return TO t_return.
    ENDIF.
****************************************************************************************
* WRITER PEDIDO GRATUITO - FIM
****************************************************************************************
  ENDIF.

  MODIFY ztbnfe008 FROM TABLE ti_log.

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

