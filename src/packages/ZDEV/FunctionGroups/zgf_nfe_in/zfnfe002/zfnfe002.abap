FUNCTION zfnfe002.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     REFERENCE(I_EBELN) TYPE  EKKO-EBELN
*"     REFERENCE(I_EBELP) TYPE  EKPO-EBELP
*"  EXPORTING
*"     REFERENCE(E_IPI) TYPE  KOMV-KBETR
*"     REFERENCE(E_ICMS) TYPE  KOMV-KBETR
*"     REFERENCE(E_S_IMPOSTO) TYPE  KOMV-KWERT
*"     REFERENCE(E_C_IMPOSTO) TYPE  KOMV-KWERT
*"     REFERENCE(E_DIF_ALIQT) TYPE  KOMV-KBETR
*"     REFERENCE(E_PERC_ICMS) TYPE  KOMV-KBETR
*"     REFERENCE(E_PERC_IPI) TYPE  KOMV-KBETR
*"     REFERENCE(E_ICMS_ST) TYPE  KOMV-KWERT
*"     REFERENCE(E_PIS) TYPE  KOMV-KBETR
*"     REFERENCE(E_COFINS) TYPE  KOMV-KBETR
*"     REFERENCE(E_ISS) TYPE  KOMV-KBETR
*"     REFERENCE(E_BAS_ICMS) TYPE  KOMV-KWERT
*"     REFERENCE(E_BAS_IPI) TYPE  KOMV-KWERT
*"     REFERENCE(E_MVA_ST) TYPE  KOMV-KBETR
*"     REFERENCE(E_ALIQ_INT) TYPE  KOMV-KBETR
*"     REFERENCE(E_BAS_ST) TYPE  KOMV-KWERT
*"     REFERENCE(E_ALIQ_COFINS) TYPE  KOMV-KBETR
*"     REFERENCE(E_ALIQ_PIS) TYPE  KOMV-KBETR
*"     REFERENCE(E_PERC_RED) TYPE  KOMV-KBETR
*"     REFERENCE(E_BAS_CBS) TYPE  KOMV-KBETR
*"     REFERENCE(E_ALIQ_CBS) TYPE  KOMV-KBETR
*"     REFERENCE(E_CBS) TYPE  KOMV-KBETR
*"     REFERENCE(E_BAS_IBSE) TYPE  KOMV-KBETR
*"     REFERENCE(E_ALIQ_IBSE) TYPE  KOMV-KBETR
*"     REFERENCE(E_IBSE) TYPE  KOMV-KBETR
*"     REFERENCE(E_BAS_IBSM) TYPE  KOMV-KBETR
*"     REFERENCE(E_ALIQ_IBSM) TYPE  KOMV-KBETR
*"     REFERENCE(E_IBSM) TYPE  KOMV-KBETR
*"----------------------------------------------------------------------

* OBJETIVO: BUSCAR O VALOR DO PEDIDO OU CONTRATO, COM OU SEM IMPOSTOS *


**************** DEFINIÇÃO DAS TABELAS TRANSPARENTES *******************
*  TABLES: ekko,                " Cabeçalho do documento de compra
*          ekpo,                " Item do documento de compras
*          konv,                " Condições (dados de operação)
*          lfa1.                " Mestre de fornecedores (parte geral)

********************** DEFINIÇÃO DAS VARIÀVEIS *************************
  DATA: w_pipi      LIKE komv-kbetr,
        w_picm      LIKE komv-kbetr,
        w_kwert     LIKE komv-kwert,
        w_txconv    LIKE konv-kkurs,
        w_netpr     LIKE ekpo-netpr,
        w_netwr     LIKE ekpo-netwr,
        w_waers     LIKE ekko-waers,
        w_supos     LIKE komk-supos,
        t_acc       TYPE mmpur_ekknu,
        l_navfw     LIKE bseg-navfw,
        l_taxcom    LIKE taxcom,
        l_anteil    LIKE bset-fwste,
        komk        LIKE komk,
        komp        LIKE komp.

****************** DEFINIÇÃO DAS TABELAS INTERNAS **********************
  DATA: t_konv TYPE TABLE OF konv WITH HEADER LINE,
        t_komv TYPE TABLE OF komv WITH HEADER LINE.

  DATA BEGIN OF t_j_1baj OCCURS 0.
          INCLUDE STRUCTURE j_1baj.
  DATA END OF t_j_1baj.

  DATA BEGIN OF t_j_1btxcond OCCURS 0.
          INCLUDE STRUCTURE j_1btxcond.
  DATA END OF t_j_1btxcond.

  DATA BEGIN OF t_konv_aux OCCURS 1.
          INCLUDE STRUCTURE konv.
  DATA END OF t_konv_aux.

*********************** DEFINIÇÃO DAS CONSTANTES ***********************
  CONSTANTS: c_shkzg_h TYPE taxcom-shkzg VALUE 'H',
             c_xmwst_x TYPE taxcom-xmwst VALUE 'X',
             c_bstyp_f TYPE ekko-bstyp   VALUE 'F',
             c_bstyp_k TYPE ekko-bstyp   VALUE 'K',
             c_po      TYPE char2        VALUE 'PO',
             c_in      TYPE char2        VALUE 'IN'.

  CLEAR: t_j_1baj,
         t_j_1btxcond.

  REFRESH: t_j_1baj,
           t_j_1btxcond.

  SELECT SINGLE *
    INTO ekko
    FROM ekko
   WHERE ebeln = i_ebeln.

  IF sy-subrc NE 0.

    EXIT.

  ENDIF.

  SELECT SINGLE *
    INTO ekpo
    FROM ekpo
   WHERE ebeln = i_ebeln
     AND ebelp = i_ebelp.

  IF sy-subrc NE 0.

    EXIT.

  ENDIF.

  SELECT SINGLE *
    INTO lfa1
    FROM lfa1
   WHERE lifnr = ekko-lifnr.

  IF sy-subrc NE 0.

    EXIT.

  ENDIF.

  IF NOT ekpo-werks IS INITIAL AND NOT ekpo-mwskz IS INITIAL.

    SELECT *
      INTO TABLE t_konv
      FROM konv
     WHERE knumv EQ ekko-knumv.

    IF sy-subrc EQ 0.

      SORT t_konv BY knumv.

    ENDIF.

    LOOP AT t_konv.

      MOVE-CORRESPONDING t_konv TO t_komv.

      APPEND t_komv.

    ENDLOOP.

    CALL FUNCTION 'J_1BSET_TAX_APPLICATION'
      EXPORTING
        appl_id             = c_po
      EXCEPTIONS
        invalid_application = 1
        OTHERS              = 2.

    IF sy-subrc <> 0.

      EXIT.

    ENDIF.

    l_taxcom-bukrs = ekpo-bukrs.

    l_taxcom-budat = ekko-bedat.

    l_taxcom-waers = ekko-waers.

    l_taxcom-kposn = ekpo-ebelp.

    l_taxcom-mwskz = ekpo-mwskz.

    l_taxcom-txjcd = ekpo-txjcd.

    l_taxcom-shkzg = c_shkzg_h.

    l_taxcom-xmwst = c_xmwst_x.

    IF ekko-bstyp = c_bstyp_f.

      l_taxcom-wrbtr = ekpo-netwr.

    ELSE.

      l_taxcom-wrbtr = ekpo-zwert.

    ENDIF.

    l_taxcom-lifnr = ekko-lifnr.

    l_taxcom-land1 = ekko-lands.

    l_taxcom-ekorg = ekko-ekorg.

    l_taxcom-hwaer = ekko-waers.

    l_taxcom-llief = ekko-llief.

    l_taxcom-bldat = ekko-bedat.

    l_taxcom-matnr = ekpo-matnr.

    l_taxcom-werks = ekpo-werks.

    l_taxcom-bwtar = ekpo-bwtar.

    l_taxcom-matkl = ekpo-matkl.

    l_taxcom-meins = ekpo-meins.

    l_taxcom-ebeln = i_ebeln.

    IF ekko-bstyp = c_bstyp_f.

      l_taxcom-mglme = ekpo-menge.

    ELSE.

      IF ekko-bstyp = c_bstyp_k AND ekpo-abmng > 0.

        l_taxcom-mglme = ekpo-abmng.

      ELSE.

        l_taxcom-mglme = ekpo-ktmng.

      ENDIF.

    ENDIF.

    IF l_taxcom-mglme = 0.

      l_taxcom-mglme = 1000.

    ENDIF.

    l_taxcom-mtart = ekpo-mtart.

    l_taxcom-classtrib = ekpo-classtrib.

    PERFORM mepo_accounting_for_taxes(saplmepo) CHANGING t_acc.

***    CALL FUNCTION 'J_1BSA_COMPONENT_ACTIVE'
***      EXPORTING
***        bukrs                = ekko-bukrs
***        component            = ekko-lands
***      EXCEPTIONS
***        component_not_active = 1
***        OTHERS               = 2.

***    IF sy-subrc = 0.

    CALL FUNCTION 'J_1B_NF_PO_DISCOUNTS'
      EXPORTING
        i_kalsm = ekko-kalsm
        i_ekpo  = ekpo
      IMPORTING
        e_ekpo  = ekpo
      TABLES
        i_konv  = t_komv
      EXCEPTIONS
        OTHERS  = 1.

    IF NOT ekko-llief IS INITIAL.

      l_taxcom-lifnr = ekko-llief.

    ENDIF.

***    ENDIF.

    PERFORM j_1b_save_tax_fields(saplmepo) USING ekko ekpo lfa1.

***    CALL FUNCTION 'J_1BSA_COMPONENT_ACTIVE'
***      EXPORTING
***        bukrs                = ekko-bukrs
***        component            = ekko-lands
***      EXCEPTIONS
***        component_not_active = 1
***        OTHERS               = 2.

    PERFORM extended_tax_calculation(saplmepo) USING t_acc.

    CALL FUNCTION 'CALCULATE_TAX_ITEM'
      EXPORTING
        i_taxcom            = l_taxcom
      IMPORTING
        e_navfw             = l_navfw
        e_taxcom            = l_taxcom
        nav_anteil          = l_anteil
      TABLES
        t_xkomv             = t_komv
      EXCEPTIONS
        mwskz_not_defined   = 1
        mwskz_not_found     = 2
        mwskz_not_valid     = 3
        steuerbetrag_falsch = 4
        country_not_found   = 5
        OTHERS              = 6.

    CALL FUNCTION 'PRICING'
      EXPORTING
        comm_head_i = komk
        comm_item_i = komp
      TABLES
        tkomv       = t_komv.

    CALL FUNCTION 'CALCULATE_TAX_ITEM'
      EXPORTING
        dialog    = space
        inklusive = space
        i_taxcom  = l_taxcom
        pruefen   = space
        reset     = 'X'.

    CLEAR: w_pipi,
           w_picm,
           w_kwert,
           w_txconv,
           w_waers.

    SELECT *
      FROM j_1baj
      INTO TABLE t_j_1baj
       FOR ALL ENTRIES IN t_komv
     WHERE taxtyp EQ t_komv-kschl.

    SELECT *
      FROM j_1btxcond
      INTO TABLE t_j_1btxcond
       FOR ALL ENTRIES IN t_komv
     WHERE kschl EQ t_komv-kschl.

    SORT: t_j_1baj     BY taxtyp,
          t_j_1btxcond BY kschl,
          t_komv       BY knumv kposn kschl.

    CLEAR: e_ipi,
           e_icms,
           e_pis,
           e_cofins,
           e_s_imposto,
           e_c_imposto.

    LOOP AT t_komv WHERE kwert NE 0.

*      IF T_KOMV-KSTAT NE 'X'.

* Aliquota COFINS
      IF t_komv-kschl = 'BCO1'.
        e_aliq_cofins = t_komv-kbetr / 10.
      ENDIF.
* Aliquota PIS
      IF t_komv-kschl = 'BPI1'.
        e_aliq_pis = t_komv-kbetr / 10.
      ENDIF.
* ICMS BASE
      IF t_komv-kschl = 'BIC1'.
        e_perc_red = t_komv-kbetr / 10.
      ENDIF.

* CBS BASE
      IF t_komv-kschl = 'CB05'.
        e_bas_cbs = t_komv-kwert.
      ENDIF.

* CBS ALIQUOTA
      IF t_komv-kschl = 'CB06'.
        e_aliq_cbs = t_komv-kwert.
      ENDIF.

* CBS VALOR
      IF t_komv-kschl = 'CB10'.
        e_cbs = t_komv-kwert.
      ENDIF.

* IBS ESTADUAL
      IF t_komv-kschl = 'IE05'.
        e_bas_ibse = t_komv-kwert.
      ENDIF.
      IF t_komv-kschl = 'IE06'.
        e_aliq_ibse = t_komv-kwert.
      ENDIF.
      IF t_komv-kschl = 'IE10'.
        e_ibse = t_komv-kwert.
      ENDIF.

* IBS MUNICIPAL
      IF t_komv-kschl = 'IM05'.
        e_bas_ibsm = t_komv-kwert.
      ENDIF.
      IF t_komv-kschl = 'IM06'.
        e_aliq_ibsm = t_komv-kwert.
      ENDIF.
      IF t_komv-kschl = 'IM10'.
        e_ibsm = t_komv-kwert.
      ENDIF.

      READ TABLE t_j_1baj WITH KEY taxtyp = t_komv-kschl BINARY SEARCH.

      IF sy-subrc = 0.

        IF t_komv-kntyp EQ 'K'.

          ADD t_komv-kwert TO e_s_imposto.

        ENDIF.

        CASE t_j_1baj-taxgrp.

          WHEN 'ICMS'.

            ADD t_komv-kwert TO e_icms.

          WHEN 'IPI'.

            ADD t_komv-kwert TO e_ipi.

          WHEN 'ICOP'.

            ADD t_komv-kwert TO e_dif_aliqt.

          WHEN 'ICST'.

            ADD t_komv-kawrt TO e_icms_st.

          WHEN 'COFI'.

            IF t_komv-kschl = 'ICOF' AND
               t_komv-kposn+1(5) = i_ebelp.

              ADD t_komv-kwert TO e_cofins.

            ENDIF.

          WHEN 'PIS'.

            IF t_komv-kschl = 'IPIS' AND
               t_komv-kposn+1(5) = i_ebelp.

              ADD t_komv-kwert TO e_pis.

            ENDIF.

          WHEN 'ISSS'.

            IF t_komv-kschl = 'ISSF' AND
               t_komv-kposn+1(5) = i_ebelp.

              ADD t_komv-kwert TO e_iss.

            ENDIF.

        ENDCASE.

      ELSE.

        READ TABLE t_j_1btxcond WITH KEY kschl = t_komv-kschl BINARY SEARCH.

        IF sy-subrc = 0.

          CASE t_j_1btxcond-code.

            WHEN 'ICMSRATE'.

              e_perc_icms = t_komv-kbetr / 10.

            WHEN 'IPIRATE'.

              e_perc_ipi = t_komv-kbetr / 10.


            WHEN 'NF_ICMS_NBAS'.
              IF t_komv-kwert IS NOT INITIAL.
                e_bas_icms = t_komv-kwert.
              ENDIF.

            WHEN 'NF_ICMS_OBAS'.
              IF t_komv-kwert IS NOT INITIAL.
                e_bas_icms = t_komv-kwert.
              ENDIF.

            WHEN 'NF_IPI_NBAS'.
              e_bas_ipi = t_komv-kwert.

            WHEN 'SUBTRIBSURCHARGE'.
              e_mva_st = t_komv-kbetr / 10.

            WHEN 'NF_SUBTRIB_NFRATE'.
              e_aliq_int = t_komv-kwert / 10.

            WHEN 'NF_SUBTRIB_BASE'.
              e_bas_st = t_komv-kwert.

          ENDCASE.

        ENDIF.

      ENDIF.

*      ENDIF.

    ENDLOOP.

  ELSE.

    CLEAR: e_icms,
           e_s_imposto,
           e_ipi,
           e_pis,
           e_cofins.

    e_s_imposto = ekpo-zwert.

  ENDIF.

  e_s_imposto = ekpo-netwr.

  e_c_imposto = e_s_imposto + e_icms + e_pis + e_cofins.

  e_c_imposto = e_c_imposto + e_cbs + e_ibse + e_ibsm.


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

