FUNCTION ZFNFE001 .
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_EBELN) TYPE  EBELN
*"     VALUE(I_SUB_CONT) TYPE  CHAR1
*"     VALUE(I_NNF) TYPE  CHAR9 OPTIONAL
*"     VALUE(I_SERIE) TYPE  CHAR3 OPTIONAL
*"     VALUE(I_DIGITADA) TYPE  CHAR1 OPTIONAL
*"     VALUE(I_ROMANEIO) TYPE  CHAR1 OPTIONAL
*"     VALUE(I_CDPRE) TYPE  ZEDPRT226 OPTIONAL
*"     VALUE(I_DANFE) TYPE  CHAR44 OPTIONAL
*"  EXPORTING
*"     VALUE(E_LIMITE_TOLERANCIA) TYPE  ZEDNFE005
*"     VALUE(E_IMP) TYPE  CHAR1
*"     VALUE(E_PRE_SKU) TYPE  CHAR1
*"  TABLES
*"      T_ITENS_XML STRUCTURE  ZESNFE001 OPTIONAL
*"      T_EAN STRUCTURE  ZESNFE002 OPTIONAL
*"      T_EKET STRUCTURE  ZESNFE003 OPTIONAL
*"      T_EKPO STRUCTURE  ZESNFE004 OPTIONAL
*"      T_PAI STRUCTURE  ZTBMM026 OPTIONAL
*"      T_CFOP_GRAT STRUCTURE  ZESNFE009 OPTIONAL
*"      T_EKPO_IMP STRUCTURE  ZESNFE025 OPTIONAL
*"----------------------------------------------------------------------

************************************************************************
* Types
************************************************************************
  TYPES: BEGIN OF TY_ENTREGUE,
          EBELN TYPE EKET-EBELN,
          EBELP TYPE EKET-EBELP,
          MENGE TYPE EKET-MENGE,
          WEMNG TYPE EKET-WEMNG,
         END OF TY_ENTREGUE,

         BEGIN OF TY_ZTBPRT022,
           NFENUM TYPE ZTBPRT022-NFENUM,
           SERIES TYPE ZTBPRT022-SERIES,
         END OF TY_ZTBPRT022.

************************************************************************
* Tabelas Internas
************************************************************************
  DATA: TI_ENTREGUE        TYPE TABLE OF TY_ENTREGUE,
        TI_TVARVC          TYPE TABLE OF TVARVC,
        T_ITENS_XML_AUX    TYPE TABLE OF ZESNFE001,
        ET_CONDITIONS      TYPE TABLE OF ISAUTO_CONDITION,
        RETURN             TYPE TABLE OF BAPIRETURN1,
        TI_ZIMPRECEBITEM   TYPE TABLE OF ZIMPRECEBITEM,
        TI_ZIMPRECEBHEADER TYPE TABLE OF ZIMPRECEBHEADER,
        TI_ZTBPRT022       TYPE TABLE OF TY_ZTBPRT022,
        TI_ZTBNFE027       TYPE TABLE OF ZTBNFE027,
        TI_ZTBPRT038       TYPE TABLE OF ZTBPRT038_ITEM.
************************************************************************
* Work Areas
************************************************************************
  DATA: WA_ENTREGUE        TYPE TY_ENTREGUE,
        WA_EKET            TYPE ZESNFE003,
        WA_EKPO            TYPE ZESNFE004,
        WA_ITENS_XML       TYPE ZESNFE001,
        WA_TVARVC          TYPE TVARVC,
        WA_CFOP_GRAT       TYPE ZESNFE009,
        WA_ITENS_XML_AUX   TYPE ZESNFE001,
        WA_CONDITIONS      TYPE ISAUTO_CONDITION,
        WA_ZIMPRECEBHEADER TYPE ZIMPRECEBHEADER,
        WA_ZIMPRECEBITEM   TYPE ZIMPRECEBITEM,
        WA_ZTBPRT022       TYPE TY_ZTBPRT022,
        WA_EAN             TYPE ZESNFE002,
        WA_PAI             TYPE ZTBMM026,
        WA_ZTBNFE027       TYPE ZTBNFE027,
        WA_EKPO_IMP        TYPE ZESNFE025,
        WA_ZTBPRT038       TYPE ZTBPRT038_ITEM.

************************************************************************
* Variáveis
************************************************************************
  DATA: VL_TABIX     TYPE SY-TABIX,
        VL_LIFNR     TYPE LFA1-LIFNR,
        VL_CNPJ      TYPE LFA1-STCD1,
        VL_IPI       TYPE KOMV-KBETR,
        VL_ICMS      TYPE KOMV-KBETR,
        VL_S_IMPOSTO TYPE KOMV-KWERT,
        VL_C_IMPOSTO TYPE KOMV-KWERT,
        VL_DIF_ALIQT TYPE KOMV-KBETR,
        VL_PERC_ICMS TYPE KOMV-KBETR,
        VL_PERC_IPI  TYPE KOMV-KBETR,
        VL_ICMS_ST   TYPE KOMV-KWERT,
        VL_PIS       TYPE KOMV-KBETR,
        VL_COFINS    TYPE KOMV-KBETR,
        VL_ISS       TYPE KOMV-KBETR,
        VL_BAS_ICMS  TYPE KOMV-KWERT,
        VL_BAS_IPI   TYPE KOMV-KWERT,
        VL_MVA_ST    TYPE KOMV-KBETR,
        VL_ALIQ_INT  TYPE KOMV-KBETR,
        VL_CONV(18)  TYPE C,
        VL_LOW       TYPE TVARVC-LOW.

************************************************************************
* Ranges
************************************************************************
  RANGES: R_EAN FOR MARA-GROES.
************************************************************************
* Lógica Principal
************************************************************************

* Retira zeros a esquerda para selecionar o material pai na tabela de de x para
  T_ITENS_XML_AUX[] = T_ITENS_XML[].

  LOOP AT T_ITENS_XML_AUX INTO WA_ITENS_XML_AUX.
    SHIFT WA_ITENS_XML_AUX-CPROD LEFT DELETING LEADING '0'.
    MODIFY T_ITENS_XML_AUX FROM WA_ITENS_XML_AUX INDEX SY-TABIX TRANSPORTING CPROD.
  ENDLOOP.

* Seleciona CNPJ
  SELECT SINGLE LIFNR
  INTO VL_LIFNR
  FROM EKKO
  WHERE EBELN = I_EBELN.

  SELECT SINGLE STCD1
  INTO VL_CNPJ
  FROM LFA1
  WHERE LIFNR = VL_LIFNR.

* Seleciona materiais pai
  SELECT *
  INTO TABLE T_PAI
  FROM ZTBMM026
  FOR ALL ENTRIES IN T_ITENS_XML_AUX
  WHERE STCD1      = VL_CNPJ AND
        MATNR_FORN = T_ITENS_XML_AUX-CPROD.

* Seleciona CFOP gratuito na TVARVC
  SELECT *
  INTO TABLE TI_TVARVC
  FROM TVARVC
  WHERE NAME = 'ZNFE_IN_CFOP_PED_GRAT'.

* Seleciona Limite de Tolerancia
  SELECT SINGLE LOW
  INTO VL_LOW
  FROM TVARVC
  WHERE NAME = 'ZNFE_IN_TOLERANCIA_ITEM'.

  TRANSLATE VL_LOW USING ',.'.
  E_LIMITE_TOLERANCIA = VL_LOW.

* Monta tabela com CFOP de pedidos gratuitos
  LOOP AT TI_TVARVC INTO WA_TVARVC.
    WA_CFOP_GRAT-CFOP_GRAT = WA_TVARVC-LOW.
    APPEND WA_CFOP_GRAT TO T_CFOP_GRAT.
    CLEAR WA_CFOP_GRAT.
  ENDLOOP.

* Monta ranges de Material e EAN e Converte material
  LOOP AT T_ITENS_XML INTO WA_ITENS_XML.
    VL_TABIX = SY-TABIX.

    R_EAN-SIGN   = 'I'.
    R_EAN-OPTION = 'EQ'.
    R_EAN-LOW    = WA_ITENS_XML-CEAN.
    APPEND R_EAN.
    CLEAR R_EAN.

  ENDLOOP.

  SORT: R_EAN BY LOW.

  DELETE ADJACENT DUPLICATES FROM: R_EAN COMPARING LOW.

* Seleciona CFOP de importação
  SELECT *
  INTO TABLE TI_ZTBNFE027
  FROM ZTBNFE027.

* Verifica se é importação
  READ TABLE T_ITENS_XML INTO WA_ITENS_XML INDEX 1.

  READ TABLE TI_ZTBNFE027 INTO WA_ZTBNFE027 WITH KEY CFOP = WA_ITENS_XML-CFOP.
  IF SY-SUBRC IS INITIAL.
    E_IMP = 'X'.
  ENDIF.

************************************************************************
* Processo Normal - Inicio
************************************************************************
  IF I_SUB_CONT IS INITIAL.

* Seleciona Itens atribuidos, novo POF
    SELECT *
      INTO TABLE TI_ZTBPRT038
      FROM ZTBPRT038_ITEM
      WHERE DANFE_CHAVE = I_DANFE.

    IF NOT TI_ZTBPRT038[] IS INITIAL.
* Seleciona Itens na ekpo
      SELECT EBELN EBELP TXZ01 MATNR MENGE MEINS NETPR NETWR MWSKZ
      INTO TABLE T_EKPO
      FROM EKPO
      FOR ALL ENTRIES IN TI_ZTBPRT038
      WHERE EBELN = I_EBELN AND
            MATNR = TI_ZTBPRT038-SKU.
*            loekz = ''.
      IF NOT T_EKPO[] IS INITIAL.
* Seleciona Itens do pedido na EKET
        SELECT EBELN EBELP ETENR MENGE WEMNG
        INTO TABLE T_EKET
        FROM EKET
          FOR ALL ENTRIES IN T_EKPO
        WHERE EBELN = T_EKPO-EBELN
          AND EBELP = T_EKPO-EBELP.
      ENDIF.
    ELSE.
* Seleciona Itens do pedido na EKET
      SELECT EBELN EBELP ETENR MENGE WEMNG
      INTO TABLE T_EKET
      FROM EKET
      WHERE EBELN = I_EBELN.

* Seleciona Itens na ekpo
      SELECT EBELN EBELP TXZ01 MATNR MENGE MEINS NETPR NETWR MWSKZ
      INTO TABLE T_EKPO
      FROM EKPO
      WHERE EBELN = I_EBELN AND
            LOEKZ = ''.
    ENDIF.

* Soma entregas
    LOOP AT T_EKET INTO WA_EKET.
      WA_ENTREGUE-EBELN = WA_EKET-EBELN.
      WA_ENTREGUE-EBELP = WA_EKET-EBELP.
      WA_ENTREGUE-MENGE = WA_EKET-MENGE.
      WA_ENTREGUE-WEMNG = WA_EKET-WEMNG.
      COLLECT WA_ENTREGUE INTO TI_ENTREGUE.
    ENDLOOP.

* Seleciona recebimento que foi enviado ao WIS
    SELECT NFENUM SERIES
    INTO TABLE TI_ZTBPRT022
    FROM ZTBPRT022
    WHERE EBELN = I_EBELN.
* Retira zeros a esquerda do campo nfenum
    LOOP AT TI_ZTBPRT022 INTO WA_ZTBPRT022.
      SHIFT WA_ZTBPRT022-NFENUM LEFT DELETING LEADING '0'.
      MODIFY TI_ZTBPRT022 FROM WA_ZTBPRT022 INDEX SY-TABIX TRANSPORTING NFENUM.
    ENDLOOP.

    IF TI_ZTBPRT022[] IS NOT INITIAL.
      SELECT *
      INTO TABLE TI_ZIMPRECEBHEADER
      FROM ZIMPRECEBHEADER
      FOR ALL ENTRIES IN TI_ZTBPRT022
      WHERE ZNFENUM           = TI_ZTBPRT022-NFENUM AND
            ZSERIES           = TI_ZTBPRT022-SERIES AND
            ZCNPJ             = VL_CNPJ             AND
            ZSTATUSRETORNOSAP = ''.

      IF TI_ZIMPRECEBHEADER[] IS NOT INITIAL.
        SELECT *
        INTO TABLE TI_ZIMPRECEBITEM
        FROM ZIMPRECEBITEM
        FOR ALL ENTRIES IN TI_ZIMPRECEBHEADER
        WHERE ZRECEBIMENTO = TI_ZIMPRECEBHEADER-ZRECEBIMENTO.
      ENDIF.

* Converte Materiais
      LOOP AT TI_ZIMPRECEBITEM INTO WA_ZIMPRECEBITEM.
        VL_TABIX = SY-TABIX.
        CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
          EXPORTING
            INPUT        = WA_ZIMPRECEBITEM-ZMATNR
          IMPORTING
            OUTPUT       = WA_ZIMPRECEBITEM-ZMATNR
          EXCEPTIONS
            LENGTH_ERROR = 1
            OTHERS       = 2.
        MODIFY TI_ZIMPRECEBITEM FROM WA_ZIMPRECEBITEM INDEX VL_TABIX.
      ENDLOOP.

      LOOP AT TI_ENTREGUE INTO WA_ENTREGUE.
        VL_TABIX = SY-TABIX.
        READ TABLE T_EKPO INTO WA_EKPO WITH KEY EBELN = WA_ENTREGUE-EBELN
                                                EBELP = WA_ENTREGUE-EBELP.
        CHECK SY-SUBRC IS INITIAL.
        READ TABLE TI_ZIMPRECEBITEM INTO WA_ZIMPRECEBITEM WITH KEY ZMATNR = WA_EKPO-MATNR.
        CHECK SY-SUBRC IS INITIAL.
        WA_ENTREGUE-WEMNG = WA_ENTREGUE-WEMNG + WA_ZIMPRECEBITEM-ZMENGECONT.
        MODIFY TI_ENTREGUE FROM WA_ENTREGUE INDEX VL_TABIX.
      ENDLOOP.
    ENDIF.


    SORT: T_EKET      BY EBELN EBELP,
          TI_ENTREGUE BY EBELN EBELP.

    DELETE ADJACENT DUPLICATES FROM T_EKET COMPARING EBELN EBELP.
* Calcula Quantidade pendente de cada item e atualiza a tabela t_eket
    LOOP AT T_EKET INTO WA_EKET.
      VL_TABIX = SY-TABIX.
      READ TABLE TI_ENTREGUE INTO WA_ENTREGUE WITH KEY EBELN = WA_EKET-EBELN
                                                       EBELP = WA_EKET-EBELP BINARY SEARCH.
      CHECK SY-SUBRC IS INITIAL.
      WA_EKET-QTD_PEN = WA_ENTREGUE-MENGE - WA_ENTREGUE-WEMNG.
      WA_EKET-MENGE   = WA_ENTREGUE-MENGE.
      MODIFY T_EKET FROM WA_EKET INDEX VL_TABIX TRANSPORTING MENGE QTD_PEN.
    ENDLOOP.
* Após selecionar os itens do pedido e calcular as quantidades pendentes, selecionar os materiais na tabela MARA procurando pelo EAN e por fim,
* selecionar materiais na tabela de DE x PARA de Material SAP x Material Fornecedor
    DELETE R_EAN WHERE LOW IS INITIAL.
    IF R_EAN[] IS NOT INITIAL.
      SELECT MATNR GROES
      INTO TABLE T_EAN
      FROM MARA
      WHERE GROES IN R_EAN.
    ENDIF.

    SORT: T_EAN BY MATNR,
          T_PAI BY MATNR.

    IF I_DIGITADA IS INITIAL.
* Calcula Valor Bruto quando IVA <> R0
      LOOP AT T_EKPO INTO WA_EKPO.
        VL_TABIX = SY-TABIX.

***********************************************************************************************************************
* Processo de importação - Inicio
***********************************************************************************************************************
        IF E_IMP IS NOT INITIAL.
          MOVE-CORRESPONDING WA_EKPO TO WA_EKPO_IMP.
          APPEND WA_EKPO_IMP TO T_EKPO_IMP.
          CLEAR WA_EKPO_IMP.
* Converte material
          CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
            EXPORTING
              INPUT        = WA_EKPO-MATNR
            IMPORTING
              OUTPUT       = WA_EKPO-MATNR
            EXCEPTIONS
              LENGTH_ERROR = 1
              OTHERS       = 2.

          SHIFT WA_EKPO-MATNR LEFT DELETING LEADING '0'.
          MODIFY T_EKPO FROM WA_EKPO INDEX VL_TABIX.
***********************************************************************************************************************
* Processo de importação - Fim
***********************************************************************************************************************
        ELSE.
** Considera apenas materiais com o ean ou cadastrados na tabela ZTBMM026 selecionados acima para melhorar performance

          CLEAR: VL_IPI, VL_ICMS, VL_S_IMPOSTO, VL_C_IMPOSTO, VL_DIF_ALIQT, VL_PERC_ICMS, VL_PERC_IPI, VL_ICMS_ST, VL_PIS, VL_COFINS,
                 VL_ISS, VL_BAS_ICMS, VL_BAS_IPI, VL_MVA_ST, VL_ALIQ_INT.

          CALL FUNCTION 'ZFNFE002'
            EXPORTING
              I_EBELN     = WA_EKPO-EBELN
              I_EBELP     = WA_EKPO-EBELP
            IMPORTING
              E_IPI       = VL_IPI
              E_ICMS      = VL_ICMS
              E_S_IMPOSTO = VL_S_IMPOSTO
              E_C_IMPOSTO = VL_C_IMPOSTO
              E_DIF_ALIQT = VL_DIF_ALIQT
              E_PERC_ICMS = VL_PERC_ICMS
              E_PERC_IPI  = VL_PERC_IPI
              E_ICMS_ST   = VL_ICMS_ST
              E_PIS       = VL_PIS
              E_COFINS    = VL_COFINS
              E_ISS       = VL_ISS
              E_BAS_ICMS  = VL_BAS_ICMS
              E_BAS_IPI   = VL_BAS_IPI
              E_MVA_ST    = VL_MVA_ST
              E_ALIQ_INT  = VL_ALIQ_INT.

          IF WA_EKPO-MWSKZ <> 'R0' AND
             WA_EKPO-MWSKZ <> ''.
            WA_EKPO-NETWR = WA_EKPO-NETWR + VL_PIS + VL_COFINS + VL_ICMS.
          ENDIF.

          WA_EKPO-NETPR = WA_EKPO-NETPR + ( ( VL_PIS / WA_EKPO-MENGE ) * 10000 )  + ( ( VL_COFINS / WA_EKPO-MENGE ) * 10000 ) +
                                          ( ( VL_ICMS / WA_EKPO-MENGE ) * 10000 ).

          MODIFY T_EKPO FROM WA_EKPO INDEX VL_TABIX TRANSPORTING NETPR NETWR.

        ENDIF.
      ENDLOOP.

* Elimina SKU da tabela Pai que não está relacionado com o pedido.
      LOOP AT T_PAI INTO WA_PAI.
        VL_TABIX = SY-TABIX.
        READ TABLE T_EKPO INTO WA_EKPO WITH KEY MATNR = WA_PAI-MATNR.
        IF SY-SUBRC NE 0.
          DELETE T_PAI INDEX VL_TABIX.
        ENDIF.
      ENDLOOP.

    ENDIF.
************************************************************************
* Processo Normal - Fim
************************************************************************
  ELSE.
************************************************************************
* Processo Subcontratação - Início
************************************************************************
* Selecionar os materiais na tabela MARA procurando pelo EAN
    DELETE R_EAN WHERE LOW IS INITIAL.
    IF R_EAN[] IS NOT INITIAL.
      SELECT MATNR GROES
      INTO TABLE T_EAN
      FROM MARA
      WHERE GROES IN R_EAN.
    ENDIF.

* Seleciona dados do pedido de Subcontratção na tabela MDSB
    SELECT EBELN EBELP MATNR
    INTO CORRESPONDING FIELDS OF TABLE T_EKPO
    FROM MDSB
    WHERE EBELN = I_EBELN.
************************************************************************
* Processo Subcontratação - Fim
************************************************************************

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

