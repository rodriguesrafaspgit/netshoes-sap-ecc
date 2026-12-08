*======================================================================*
*            *      CONFIDENCIAL E PROPRIETÁRIO         *              *
*            *       COPYRIGHT 2014, @NETSHOES          *              *
*            *     TODOS OS DIREITOS RESERVADOS         *              *
*======================================================================*
*  Versão: Criação       | Data: 21/07/2014    | CH:                   *
*  Autor: Marcos R. Souza   | Analista Funcional: Carlos Lima          *
*  Descrição: Processamento dos dados conferidos pelo WIS.             *
*======================================================================*
* Modificações                                                         *
*======================================================================*
*  Versão: 0001          | Data: 29/10/2014    | CH: Perdas e Ganhos   *
*  Autor: Marcos R. Souza   | Analista Funcional: Vítor Altomare       *
*  Descrição:                                                          *
*======================================================================*
*  Versão: 0002              | Data: 16/11/2017    | CH: FI-1364       *
*  Autor: Rafael R.H.Menezes | Analista Funcional: Vítor Altomare      *
*  Descrição: Correções no processo de notas fiscais de entrada        *
*======================================================================*
*  Versão: 0003              | Data: 19/04/2018    | CH: FI-1364       *
*  Autor: Rafael R./Vitor A. | Analista Funcional: Vítor Altomare      *
*  Descrição: Melhoria no processo de lógica do processamento de avô   *
*             para pai.                                                *
*======================================================================*
*  Versão: 0004            | Data:09/05/2018     | CH: Projeto NFe 4.0 *
*  Autor : Fernando Zoreck | Analista Funcional: Vitor Altomare        *
*  Descrição: Tratativas DFAB                                          *
*======================================================================*
REPORT zmm_interface_wis MESSAGE-ID zmm.

*======================================================================*
*   TABLES GLOBAIS                                                     *
*======================================================================*
TABLES: likp.

*======================================================================*
*   TYPES GLOBAIS                                                      *
*======================================================================*
TYPES: BEGIN OF ty_item,
         zrecebimento TYPE zimprecebitem-zrecebimento,
         zitem        TYPE zimprecebitem-zitem,
         zmatnr       TYPE zimprecebitem-zmatnr,
         zmenge       TYPE zimprecebitem-zmenge,
         nlote        TYPE zimprecebitem-nlote,
       END OF ty_item,

       BEGIN OF ty_item_mais,
         zrecebimento TYPE zimprecebitem-zrecebimento,
         zitem        TYPE zimprecebitem-zitem,
         zmatnr       TYPE zimprecebitem-zmatnr,
         zmenge       TYPE zimprecebitem-zmenge,
         matnr_forn   TYPE ztbmm026-matnr_forn,
       END OF ty_item_mais,

       BEGIN OF ty_recebimento,
         recebimento TYPE zimprecebitem-zrecebimento,
         znfenum     TYPE zimprecebheader-znfenum,
         zseries     TYPE zimprecebheader-zseries,
         zcnpj       TYPE zimprecebheader-zcnpj,
         receb_real  TYPE zimprecebheader-zreceb_real,
       END OF ty_recebimento,

        BEGIN OF ty_recebimento_real,
         recebimento TYPE zimprecebitem-zrecebimento,
       END OF ty_recebimento_real,

       BEGIN OF ty_lips,
         vbeln TYPE lips-vbeln,
         posnr TYPE lips-posnr,
         matnr TYPE lips-matnr,
         vgbel TYPE lips-vgbel,
         vgpos TYPE lips-vgpos,
       END OF ty_lips,

       BEGIN OF ty_likp,
         vbeln TYPE likp-vbeln,
         lifnr TYPE likp-lifnr,
       END OF ty_likp,

       BEGIN OF ty_lfa1,
         lifnr TYPE lfa1-lifnr,
         stcd1 TYPE lfa1-stcd1,
       END OF ty_lfa1,

       BEGIN OF ty_tot_pai,
         vbeln      TYPE zimprecebitem-zrecebimento,
         matnr_forn TYPE ztbmm026-matnr_forn,
         total_orig TYPE ekpo-menge,
         total_ret  TYPE ekpo-menge,
       END OF ty_tot_pai,

       BEGIN OF ty_tot_lote,
         vbeln      TYPE zimprecebitem-zrecebimento,
         matnr      TYPE mara-matnr,
         nlote      TYPE zimprecebitem-nlote,
         total_orig TYPE ekpo-menge,
         total_ret  TYPE ekpo-menge,
       END OF ty_tot_lote,

       BEGIN OF ty_tot_mat,
         ebeln TYPE ekpo-ebeln,
         ebelp TYPE ekpo-ebelp,
         matnr TYPE mara-matnr,
         menge TYPE ekpo-menge,
       END OF ty_tot_mat,

       BEGIN OF ty_ekpo,
         ebeln TYPE ekpo-ebeln,
         ebelp TYPE ekpo-ebelp,
         matnr TYPE ekpo-matnr,
         werks TYPE ekpo-werks,
         lgort TYPE ekpo-lgort,
         menge TYPE ekpo-menge,
         konnr TYPE ekpo-konnr,
         ktpnr TYPE ekpo-ktpnr,
       END OF ty_ekpo,

       BEGIN OF ty_atualizar,
         zrecebimento TYPE zimprecebitem-zrecebimento,
         zitem        TYPE zimprecebitem-zitem,
         zmenge       TYPE zimprecebitem-zmenge,
         po_qtd       TYPE c,
         matnr_forn   TYPE ztbmm026-matnr_forn,
       END OF ty_atualizar,

       BEGIN OF ty_incluir,
         zrecebimento TYPE zimprecebitem-zrecebimento,
         matnr_forn   TYPE ztbmm026-matnr_forn,
         qtd_pedido   TYPE ekpo-menge,
         qtd_wis      TYPE ekpo-menge,
         ebeln        TYPE ekko-ebeln,
         ebelp        TYPE ekpo-ebelp,
         matnr        TYPE ekpo-matnr,
       END OF ty_incluir,

       BEGIN OF ty_incluir_lote,
         zrecebimento TYPE zimprecebitem-zrecebimento,
         matnr_forn   TYPE ztbmm026-matnr_forn,
         qtd_pedido   TYPE ekpo-menge,
         qtd_wis      TYPE ekpo-menge,
         ebeln        TYPE ekko-ebeln,
         ebelp        TYPE ekpo-ebelp,
         matnr        TYPE ekpo-matnr,
         falta        TYPE c,
       END OF ty_incluir_lote,

       BEGIN OF ty_ekko,
         ebeln TYPE ekko-ebeln,
         knumv TYPE ekko-knumv,
       END OF ty_ekko,

       BEGIN OF ty_int_aux.
        INCLUDE STRUCTURE zimprecebitem.
TYPES:  matnr_forn TYPE ztbmm026-matnr_forn,
       END OF ty_int_aux,

       BEGIN OF ty_konv,
         knumv TYPE konv-knumv,
         kposn TYPE konv-kposn,
         kschl TYPE konv-kschl,
         kwert TYPE konv-kwert,
       END OF ty_konv,

       BEGIN OF ty_manifesto,
         nnf(09)       TYPE n,
         serie(03)     TYPE c,
         cnpj_emit(16) TYPE c,
       END OF ty_manifesto,

       BEGIN OF ty_entregue,
         ebeln TYPE eket-ebeln,
         ebelp TYPE eket-ebelp,
         menge TYPE eket-menge,
         wemng TYPE eket-wemng,
       END OF ty_entregue,

       BEGIN OF ty_tot_atrib,
         recebimento TYPE zimprecebitem-zrecebimento,
         matnr_forn  TYPE ztbmm026-matnr_forn,
         qtd         TYPE ekpo-menge,
       END OF ty_tot_atrib,

       BEGIN OF ty_item_xml,
         recebimento TYPE zimprecebitem-zrecebimento,
         cprod       TYPE zesnfe012-cprod,
         cean        TYPE zesnfe011-cean,
       END OF ty_item_xml,

       BEGIN OF ty_ean,
         matnr TYPE mara-matnr,
         groes TYPE mara-groes,
       END OF ty_ean,

       BEGIN OF ty_receb_pedido,
         ebeln TYPE ekko-ebeln,
       END OF ty_receb_pedido,

       BEGIN OF ty_mat_lote,
         matnr TYPE mara-matnr,
       END OF ty_mat_lote.

*======================================================================*
*   VARIÁVEIS GLOBAIS                                                  *
*======================================================================*
DATA: go_wis          TYPE REF TO zcl_interf_wis,
      gt_hd           TYPE TABLE OF zimprecebheader,
      gt_hd_nfe10     TYPE TABLE OF zimprecebheader,
      gt_hd_nfe10_aux TYPE TABLE OF zimprecebheader,
      gt_itens        TYPE TABLE OF ty_item,
      gt_itens_aux    TYPE TABLE OF ty_item,
      wa_itens_aux    TYPE ty_item,
      gt_int          TYPE zcl_interf_wis=>zimprecebitem_t,
      gt_int_agrupa   TYPE zcl_interf_wis=>zimprecebitem_t,
*      gt_int_aux      TYPE zcl_interf_wis=>zimprecebitem_t,
      gt_int_aux      TYPE TABLE OF ty_int_aux,
      gt_int_geral    TYPE TABLE OF ty_int_aux,
      gt_ultimo_item  TYPE TABLE OF ty_int_aux,
      gt_ultimo_item_mais TYPE TABLE OF ty_item_mais,
      gt_log          TYPE TABLE OF zimplog,
      gt_bdc          TYPE TABLE OF bdcdata,
      gt_msg          TYPE TABLE OF bdcmsgcoll,
      gt_diff         TYPE TABLE OF ty_item,
      gt_recebimento      TYPE TABLE OF ty_recebimento,
      gt_recebimento_real TYPE TABLE OF ty_recebimento_real,
      wa_recebimento      TYPE ty_recebimento,
      wa_recebimento_real TYPE ty_recebimento_real,
      gt_pai           TYPE TABLE OF ztbmm026,
      wa_pai           TYPE ztbmm026,
      wa_pai_mais      TYPE ztbmm026,
      gt_lips          TYPE TABLE OF ty_lips,
      gt_lips_aux      TYPE TABLE OF ty_lips,
      wa_lips          TYPE ty_lips,
      gt_lfa1          TYPE TABLE OF ty_lfa1,
      wa_lfa1          TYPE ty_lfa1,
      gt_tot_pai       TYPE TABLE OF ty_tot_pai,
      wa_tot_pai       TYPE ty_tot_pai,
      vl_tabix         TYPE sy-tabix,
      vl_cont_rep(2)   TYPE n,
      gt_item_mais     TYPE TABLE OF ty_item_mais,
      wa_item_mais     TYPE ty_item_mais,
      gt_ekpo          TYPE TABLE OF ty_ekpo,
      gt_ekpo_bo       TYPE TABLE OF ekpo,
      wa_ekpo          TYPE ty_ekpo,
      wa_ekpo_bo       TYPE ekpo,
      wa_ekpo_base     TYPE ty_ekpo,
      vl_purchaseorder TYPE  bapimepoheader-po_number,
      vl_contract      TYPE  bapimeoutheader-number,
      exp_header       TYPE bapimeoutheader,
      wa_poitem        TYPE bapimepoitem,
      wa_poitem_det    TYPE bapimepoitem,
      wa_poitemx       TYPE bapimepoitemx,
      ti_poitem        TYPE TABLE OF  bapimepoitem,
      ti_poitem_det    TYPE TABLE OF  bapimepoitem,
      ti_poitemx       TYPE TABLE OF bapimepoitemx,
      wa_item_bo       TYPE bapimeoutitem,
      ti_item_bo       TYPE TABLE OF bapimeoutitem,
      wa_itemx_bo      TYPE bapimeoutitemx,
      ti_itemx_bo      TYPE TABLE OF bapimeoutitemx,
      ti_atualizar     TYPE TABLE OF ty_atualizar,
      wa_atualizar     TYPE ty_atualizar,
      ti_return        TYPE TABLE OF bapiret2,
      ti_return_det    TYPE TABLE OF bapiret2,
      wa_return        TYPE bapiret2,
      ti_excluir       TYPE TABLE OF ty_atualizar,
      wa_excluir       TYPE ty_atualizar,
      ti_ekko          TYPE TABLE OF ty_ekko,
      ti_ekko_bo       TYPE TABLE OF ekko,
      ti_ekko_knumv    TYPE TABLE OF ty_ekko,
      wa_ekko          TYPE ty_ekko,
      wa_ekko_bo       TYPE ekko,
      vl_qtd           TYPE ekpo-menge,
      ti_dif           TYPE TABLE OF ztbnfe011,
      wa_dif           TYPE ztbnfe011,
      imp_header       TYPE bapimeoutheader,
      imp_headerx      TYPE bapimeoutheaderx,
*      ti_poitem         TYPE TABLE OF bapimepoitem,
      ti_pocond        TYPE TABLE OF bapimepocond,
      ti_pocondx       TYPE TABLE OF bapimepocondx,
      ti_pocond_atu    TYPE TABLE OF bapimepocond,
      ti_pocondx_atu   TYPE TABLE OF bapimepocondx,
      ti_pocond_det    TYPE TABLE OF bapimepocond,
*      wa_poitem         TYPE bapimepoitem,
      wa_pocond        TYPE bapimepocond,
      wa_pocondx       TYPE bapimepocondx,
      wa_pocond_det    TYPE bapimepocond,
      wa_int_aux       TYPE ty_int_aux,
      et_conditions    TYPE TABLE OF  isauto_condition,
      return           TYPE TABLE OF bapireturn1,
      wa_conditions    TYPE isauto_condition,
      ti_konv          TYPE TABLE OF ty_konv,
      wa_konv          TYPE ty_konv,
      vl_matnr_forn    TYPE ztbmm026-matnr_forn,
      vl_ebelp         TYPE ekpo-ebelp,
      ti_incluir       TYPE TABLE OF ty_incluir,
      wa_incluir       TYPE ty_incluir,
      ti_incluir_lote  TYPE TABLE OF ty_incluir_lote,
      wa_incluir_lote  TYPE ty_incluir_lote,
      wa_incluir_lote_aux TYPE ty_incluir_lote,
      vl_lines         TYPE i,
      ti_ztbnfe013     TYPE TABLE OF ztbnfe013,
      wa_ztbnfe013     TYPE ztbnfe013,
      ti_nf_dig        TYPE zpi_proxy_erp_select_inb1,
      wa_dig_item      TYPE zpi_proxy_erp_select_inb_leitu,
      ti_output        TYPE zpi_proxy_erp_select_out1,
      vl_formata        TYPE string,
      ti_manifesto      TYPE TABLE OF ty_manifesto,
      wa_manifesto      TYPE ty_manifesto,
      wa_header_data    TYPE bapiibdlvhdrchg,
      wa_header_control  TYPE bapiibdlvhdrctrlchg,
      vl_delivery        TYPE bapiibdlvhdrchg-deliv_numb,
      ti_return_del     TYPE TABLE OF bapiret2,
      wa_return_del     TYPE bapiret2,
      wa_hd_nfe10       TYPE zimprecebheader,
      wa_itens          TYPE ty_item,
      wa_atu_wis_ob     TYPE zif_wisleitura_wis_ob,
      wa_ultimo_item    TYPE ty_int_aux,
      wa_ultimo_item_mais TYPE ty_item_mais,
      ti_eket           TYPE TABLE OF zesnfe003,
      wa_eket           TYPE zesnfe003,
      ti_entregue       TYPE TABLE OF ty_entregue,
      wa_entregue       TYPE ty_entregue,
      vl_n              TYPE c, " VALUE 'N',
      ti_assigned       TYPE TABLE OF zesnfe012,
      ti_xml_data       TYPE TABLE OF smum_xmltb,
      wa_xml_data       TYPE smum_xmltb,
      wa_assigned       TYPE zesnfe012,
      ti_receb_sem_cont TYPE TABLE OF ty_recebimento,
      wa_receb_sem_cont TYPE ty_recebimento,
      vl_check          TYPE c,
      ti_tot_atrib      TYPE TABLE OF ty_tot_atrib,
      wa_tot_atrib      TYPE ty_tot_atrib,
      vl_soma_atrib     TYPE ty_tot_atrib-qtd,
      vl_soma_qtd       TYPE ty_tot_atrib-qtd,
      ti_item_xml       TYPE TABLE OF ty_item_xml,
*      ti_item_repete    TYPE TABLE OF ty_item_xml,
*      wa_item_repete    TYPE ty_item_xml,
      wa_item_xml       TYPE ty_item_xml,
*      ti_ean            TYPE TABLE OF ty_ean,
*      wa_ean            TYPE ty_ean,
      wa_ztbnfe016      TYPE ztbnfe016,
      vl_nfeid(44)      TYPE c,
      vl_tabix_trava    TYPE sy-tabix,
      vl_destino        TYPE tvarvc-low,
      vl_exit           TYPE c,
      vl_mode           TYPE c VALUE 'N',
      vl_menge          TYPE ekpo-menge,
      vl_split1         TYPE string,
      vl_split2         TYPE string,
      vl_split3         TYPE string,
      vl_split4         TYPE string,                        " +0003
      ti_receb_pedido   TYPE TABLE OF ty_receb_pedido,
      wa_receb_pedido   TYPE ty_receb_pedido,
      wa_int_agrupa     TYPE zimprecebitem,
      ti_ztbnfe026      TYPE TABLE OF ztbnfe026,
      wa_ztbnfe026      TYPE ztbnfe026,
      vl_bsart          TYPE ekko-bsart,
      vl_menge_pedido   TYPE ekpo-menge,
      vl_lifnr          TYPE ekko-lifnr,
      wa_ztbnfe038      TYPE ztbnfe038,
      ti_tot_lote       TYPE TABLE OF ty_tot_lote,
      wa_tot_lote       TYPE ty_tot_lote,
      vl_lote_faltante  TYPE tvarvc-low,
      vl_werks          TYPE lips-werks,
      vl_volta_tela     TYPE c,
      vl_lote           TYPE charg_d,
      ti_mat_lote       TYPE TABLE OF ty_mat_lote,
      wa_mat_lote       TYPE ty_mat_lote,
      wa_poheader       TYPE  bapimepoheader,
      wa_poheaderx      TYPE  bapimepoheaderx,
      vl_unsez          TYPE ekko-unsez,
      vl_msg_erro       TYPE sap_bool,                      " +0002
      vl_matnr          TYPE matnr.

*======================================================================*
*   RANGES GLOBAIS                                                     *
*======================================================================*
RANGES: r_stcd1 FOR lfa1-stcd1.

*======================================================================*
*   FIELD-SYMBOLS GLOBAIS                                              *
*======================================================================*
FIELD-SYMBOLS: <hd>      TYPE zimprecebheader,
               <log>     TYPE zimplog,
               <int>     TYPE zimprecebitem,
               <int_aux> TYPE ty_int_aux,
               <item>    TYPE ty_item,
               <msg>     TYPE bdcmsgcoll,
               <diff>    TYPE ty_item.

*======================================================================*
*   CONSTANTES                                                         *
*======================================================================*
CONSTANTS: c_e TYPE bapi_mtype VALUE 'E'.

*======================================================================*
*   SELECTION-SCREEN
*======================================================================*
" Parâmetros de Processamento
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE text-s01.
SELECT-OPTIONS: s_vbeln FOR likp-vbeln. " Documento de Recebimento
PARAMETERS    : p_idproc AS CHECKBOX.   " Id Processamento
PARAMETERS    : p_teste AS CHECKBOX MODIF ID m1.
SELECTION-SCREEN END OF BLOCK b1.

*======================================================================*
* START-OF-SELECTION                                                   *
*======================================================================*
INITIALIZATION.

  "Desabilitar o botao Teste no ambiente de produção
  LOOP AT SCREEN.
    IF screen-group1 = 'M1'.
      IF sy-sysid EQ 'EP1'.
        screen-active = '0'.
      ELSE.
        screen-active = '1'.
      ENDIF.
    ENDIF.
    MODIFY SCREEN.
  ENDLOOP.

*======================================================================*
* START-OF-SELECTION                                                   *
*======================================================================*
START-OF-SELECTION.

  IF p_idproc IS INITIAL.
    vl_n = 'N'. " Id - Não processado
  ELSE.
    vl_n = 'S'. " Id - Processado
  ENDIF.

* Seleciona Destino RFC - NFE_IN
  SELECT SINGLE low INTO vl_destino FROM tvarvc
                    WHERE name = 'ZNFE_IN_DESTINATION'.

* Seleciona lote faltante
  SELECT SINGLE low INTO vl_lote_faltante FROM tvarvc
                    WHERE name = 'ZLOTE_FALTANTE'.

* Ler registros ainda não conciliados.
  IF s_vbeln[] IS INITIAL.
    " Seleciona remessas agendadas - Header
    SELECT * FROM zimprecebheader
      INTO TABLE gt_hd
      WHERE zstatusenviosap   = 'X' AND
            zstatusretornosap = space.
  ELSE.
*   Seleção de dados caso seja chamado pelo monitor de log.
    " Seleciona remessas agendadas - Header
    SELECT * FROM zimprecebheader
      INTO TABLE gt_hd
      WHERE zrecebimento IN s_vbeln.
  ENDIF.
  CHECK sy-subrc = 0.

* Bloqueia Registros Lidos
  LOOP AT gt_hd ASSIGNING <hd>.
    CALL FUNCTION 'ENQUEUE_EZIMPRECEBHEADER'
      EXPORTING
        mode_zimprecebheader = 'E'
        mandt                = sy-mandt
        zrecebimento         = <hd>-zrecebimento
      EXCEPTIONS
        foreign_lock         = 1
        system_failure       = 2
        OTHERS               = 3.
* Qualquer Registro que estiver bloqueado, encerra o programa
    IF sy-subrc IS NOT INITIAL.
      vl_exit = 'X'.
      EXIT.
    ENDIF.
  ENDLOOP.

  CHECK vl_exit IS INITIAL.

  " Seleciona remessas agendadas - Item
  SELECT zrecebimento zitem zmatnr zmenge nlote
         FROM zimprecebitem INTO TABLE gt_itens
         FOR ALL ENTRIES IN gt_hd
         WHERE zrecebimento = gt_hd-zrecebimento.

  " Exclui registros com quantidade zerada
  DELETE gt_itens WHERE zmenge IS INITIAL.
  SORT gt_itens BY zrecebimento zitem.

* Converte Materiais
  LOOP AT gt_itens INTO wa_itens.
    vl_tabix = sy-tabix.
    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input        = wa_itens-zmatnr
      IMPORTING
        output       = wa_itens-zmatnr
      EXCEPTIONS
        length_error = 1
        OTHERS       = 2.
    MODIFY gt_itens FROM wa_itens INDEX vl_tabix TRANSPORTING zmatnr.
  ENDLOOP.

* Se houver registros, ler as quantidades através da interface WIS.
  " Instância classe central para interface com o sistema Wis
  CREATE OBJECT go_wis.

* Separa processos iniciados no ECC de processos iniciados via NFE 10.0
  gt_hd_nfe10[] = gt_hd[].

  " NFe diferente de 1.0
  DELETE gt_hd WHERE znfe10 IS NOT INITIAL.

  " NFe 1.0
  DELETE gt_hd_nfe10 WHERE znfe10      IS INITIAL OR
                           zreceb_real IS INITIAL.

************************************************************************
* Processo feito no ECC
************************************************************************
  LOOP AT gt_hd ASSIGNING <hd>.
    REFRESH: gt_int, gt_bdc, gt_diff.
    TRY.
        go_wis->ler_wis( EXPORTING ip_remessa    = <hd>-zrecebimento
                                   ztpnota       = 'IMP' " Importação
                                   zidprocessado = 'S'
                         IMPORTING ep_itens   = gt_int ).
        IF gt_int IS INITIAL.
          go_wis->ler_wis( EXPORTING ip_remessa    = <hd>-zrecebimento
                                     ztpnota       = 'MDI' " Importação Midway
                                     zidprocessado = 'S'
                           IMPORTING ep_itens   = gt_int ).
        ENDIF.
      CATCH zcx_interf_wis.
        " Erro na leitura. Efetuar LOG.
        APPEND INITIAL LINE TO gt_log ASSIGNING <log>.
        <log>-zrecebimento      = <hd>-zrecebimento.
        <log>-zstatusenviosap   = 'X'.
        <log>-zstatusretornosap = space.
        <log>-zlogerro          = text-e01.
        CONTINUE.
    ENDTRY.

    " Limpa variáveis
    CLEAR: vl_lifnr,
           vl_werks,
           vl_volta_tela,
           wa_ztbnfe038.
    REFRESH: gt_itens_aux.


    " Selciona código do Fornecedor
    SELECT SINGLE lifnr INTO vl_lifnr
                        FROM likp
                        WHERE vbeln = <hd>-zrecebimento.

    " Seleciona centro do recebimento
    SELECT SINGLE werks INTO vl_werks
                        FROM lips
                        WHERE vbeln = <hd>-zrecebimento.

*    CLEAR wa_ztbnfe038.
    " Verificar Centro e Fornecedor se estão cadastrados na
    " tabela ZTBNFE038(" Cadastro Fornecedor x Centro - Lote)
    SELECT SINGLE * INTO wa_ztbnfe038
                    FROM ztbnfe038
                    WHERE lifnr = vl_lifnr
                      AND werks = vl_werks.

    IF sy-subrc IS INITIAL.
* Atualiza Tabela ZIMPRECEBITEM
      PERFORM atualiza_zimprecebitem.

      LOOP AT gt_int ASSIGNING <int>.
        CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
          EXPORTING
            input        = <int>-zmatnr
          IMPORTING
            output       = <int>-zmatnr
          EXCEPTIONS
            length_error = 1
            OTHERS       = 2.
      ENDLOOP.
*****************************************************************************************
* Processo LOTE - Início
*****************************************************************************************
      gt_itens_aux[] = gt_itens[].
      DELETE gt_itens_aux WHERE zrecebimento <> <hd>-zrecebimento.
*      CLEAR: vl_volta_tela.
      LOOP AT gt_int ASSIGNING <int>.
        READ TABLE gt_itens_aux ASSIGNING <item>
                                WITH KEY zrecebimento = <int>-zrecebimento
                                         zmatnr       = <int>-zmatnr.
        IF sy-subrc = 0.
*       Incluir ítem para conciliação.
          PERFORM incluir_item_lote USING <int>-zrecebimento
                                          <item>-zitem
                                          <int>-zmengecont
                                          <int>-nlote
                                          <int>-zmatnr
                                          <int>-dval
                                          <int>-dfab        " +0004
                                          '' "Falta
                                    CHANGING
                                          <item>-zmenge.
        ENDIF.
      ENDLOOP.
* Se ainda houver intes com quantidade > 0, significa q houve falta, então lança a falta
      DELETE gt_itens_aux WHERE zmenge IS INITIAL.
      vl_lote = vl_lote_faltante.
      LOOP AT gt_itens_aux ASSIGNING <item>.
        READ TABLE gt_int ASSIGNING <int> WITH KEY zrecebimento = <item>-zrecebimento
                                                   zmatnr       = <item>-zmatnr.
        CHECK sy-subrc IS INITIAL.
        CHECK <int>-nlote IS NOT INITIAL.
*       Incluir ítem para conciliação.
        PERFORM incluir_item_lote USING <item>-zrecebimento
                                        <item>-zitem
                                        <item>-zmenge
                                        vl_lote
                                        <item>-zmatnr
                                        sy-datum
                                        sy-datum            " +0004
                                        'X' "Falta
                                  CHANGING
                                        <item>-zmenge.
      ENDLOOP.
      IF gt_bdc[] IS NOT INITIAL.
*     Atualizar quantidade no SAP.
        PERFORM bdc USING: 'SAPMV50A' '1000' space        space,
                           space      space  'BDC_OKCODE' '=WABU_T'.

        REFRESH gt_msg.
        CALL TRANSACTION 'VL32N'
          USING gt_bdc
          MODE vl_mode
          UPDATE 'S'
          MESSAGES INTO gt_msg.
        READ TABLE gt_msg ASSIGNING <msg>
                          WITH KEY msgtyp = 'E'.
        IF sy-subrc = 0.
          "Erro de atualização
          APPEND INITIAL LINE TO gt_log ASSIGNING <log>.
          <log>-zrecebimento      = <hd>-zrecebimento.
          <log>-zstatusenviosap   = 'X'.
          <log>-zstatusretornosap = space.
          MESSAGE ID <msg>-msgid TYPE <msg>-msgtyp NUMBER <msg>-msgnr
            INTO <log>-zlogerro  WITH <msg>-msgv1 <msg>-msgv2 <msg>-msgv3 <msg>-msgv4.

        ELSE.
          "Atualizado com sucesso.
          UPDATE zimprecebheader SET zstatusretornosap = 'X'
                                 WHERE zrecebimento    = <hd>-zrecebimento.
*       Eliminar entrada do log de erros.
          DELETE FROM zimplog WHERE zrecebimento = <hd>-zrecebimento.
* Envia informações para o WIS
          COMMIT WORK.
          PERFORM envia_wis USING <hd>-zrecebimento.
        ENDIF.

      ELSE.
        IF LINES( gt_int ) > 0.
*       Ítem correto, não necessita de conciliação.
          UPDATE zimprecebheader SET zstatusretornosap = 'X'
                                 WHERE zrecebimento    = <hd>-zrecebimento.
*       Eliminar entrada do log de erros.
          DELETE FROM zimplog WHERE zrecebimento = <hd>-zrecebimento.
        ENDIF.
      ENDIF.
*****************************************************************************************
* Processo LOTE - Fim
*****************************************************************************************
    ELSE.
*   Verificar se é necessário conciliação.
      LOOP AT gt_int ASSIGNING <int>.

        CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
          EXPORTING
            input        = <int>-zmatnr
          IMPORTING
            output       = vl_matnr
          EXCEPTIONS
            length_error = 1
            OTHERS       = 2.

        READ TABLE gt_itens ASSIGNING <item>
                            WITH KEY zrecebimento = <int>-zrecebimento
                                     zmatnr       = vl_matnr.
*                                     zitem        = <int>-zitem
*                            BINARY SEARCH.
        IF sy-subrc = 0.
*** 0001 - Início
          IF <int>-zmengecont NE <item>-zmenge.
            APPEND <item> TO gt_diff ASSIGNING <diff>.
            <diff>-zmenge = <int>-zmengecont - <item>-zmenge.
*         Se o valor acima for positivo, então é ganho, caso contrário é perda.
          ENDIF.
*** 0001 - Fim

*       Incluir ítem para conciliação.
          PERFORM incluir_item USING <int>-zrecebimento
*                                     <int>-zitem
                                     <item>-zitem
                                     <item>-zmenge.  "<int>-zmengecont.
        ENDIF.
      ENDLOOP.



      IF gt_bdc[] IS NOT INITIAL.
*     Atualizar quantidade no SAP.
        PERFORM bdc USING: 'SAPMV50A' '1000' space        space,
                           space      space  'BDC_OKCODE' '=WABU_T'.

        REFRESH gt_msg.
        CALL TRANSACTION 'VL32N'
          USING gt_bdc
          MODE vl_mode
          UPDATE 'S'
          MESSAGES INTO gt_msg.
        READ TABLE gt_msg ASSIGNING <msg>
                          WITH KEY msgtyp = 'E'.
        IF sy-subrc = 0.
          "Erro de atualização
          APPEND INITIAL LINE TO gt_log ASSIGNING <log>.
          <log>-zrecebimento      = <hd>-zrecebimento.
          <log>-zstatusenviosap   = 'X'.
          <log>-zstatusretornosap = space.
          MESSAGE ID <msg>-msgid TYPE <msg>-msgtyp NUMBER <msg>-msgnr
            INTO <log>-zlogerro  WITH <msg>-msgv1 <msg>-msgv2 <msg>-msgv3 <msg>-msgv4.

        ELSE.
          "Atualizado com sucesso.
          UPDATE zimprecebheader SET zstatusretornosap = 'X'
                                 WHERE zrecebimento    = <hd>-zrecebimento.
*       Eliminar entrada do log de erros.
          DELETE FROM zimplog WHERE zrecebimento = <hd>-zrecebimento.
* Envia informações para o WIS
          COMMIT WORK.
          PERFORM envia_wis USING <hd>-zrecebimento.
        ENDIF.

      ELSE.
        IF LINES( gt_int ) > 0.
*       Ítem correto, não necessita de conciliação.
          UPDATE zimprecebheader SET zstatusretornosap = 'X'
                                 WHERE zrecebimento    = <hd>-zrecebimento.
*       Eliminar entrada do log de erros.
          DELETE FROM zimplog WHERE zrecebimento = <hd>-zrecebimento.
        ENDIF.
      ENDIF.
    ENDIF.
*** 0001 - Início
*    IF gt_diff[] IS NOT INITIAL.
*      PERFORM ajustar_ganhos.
*    ENDIF.
*** 0001 - Fim

  ENDLOOP.

  IF gt_log[] IS NOT INITIAL.
    MODIFY zimplog FROM TABLE gt_log.
  ENDIF.

  COMMIT WORK.

************************************************************************
* Processo feito pela NFE 10.0
************************************************************************
  IF gt_hd_nfe10[] IS NOT INITIAL.

    SORT gt_itens BY zrecebimento
                     zmatnr.

    " Seleciona dados da Remessa
    SELECT vbeln posnr matnr vgbel vgpos
           INTO TABLE gt_lips FROM lips
           FOR ALL ENTRIES IN gt_hd_nfe10
           WHERE vbeln = gt_hd_nfe10-zreceb_real.

    " Exclui recebimento com pedidos iguais, na próxima vez que rodar
    " o job desse programa, o recebimento que foi excluido aqui nesse ponto
    " será processado
    LOOP AT gt_hd_nfe10 INTO wa_hd_nfe10.
      vl_tabix = sy-tabix.
      READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_hd_nfe10-zreceb_real.
      CHECK sy-subrc IS INITIAL.
      READ TABLE ti_receb_pedido INTO wa_receb_pedido WITH KEY ebeln = wa_lips-vgbel.
      IF sy-subrc IS INITIAL.
        DELETE: gt_hd_nfe10 INDEX vl_tabix,
                gt_lips WHERE vbeln = wa_hd_nfe10-zreceb_real.
      ELSE.
        wa_receb_pedido-ebeln = wa_lips-vgbel.
        APPEND wa_receb_pedido TO ti_receb_pedido.
        CLEAR wa_receb_pedido.
      ENDIF.
    ENDLOOP.

    gt_hd_nfe10_aux[] = gt_hd_nfe10[].
    SORT gt_hd_nfe10_aux BY zfornecedor.
    DELETE ADJACENT DUPLICATES FROM gt_hd_nfe10_aux COMPARING zfornecedor.

    " Seleciona Itens e quantidade do pedido de compra
    gt_lips_aux[] = gt_lips[].
    SORT gt_lips_aux BY vgbel.
    DELETE ADJACENT DUPLICATES FROM gt_lips_aux COMPARING vgbel.

    IF gt_lips_aux[] IS NOT INITIAL.
      " Seleciona dados do item do pedido de compra
      SELECT ebeln ebelp matnr werks lgort menge konnr ktpnr
             INTO TABLE gt_ekpo FROM ekpo
             FOR ALL ENTRIES IN gt_lips_aux
             WHERE ebeln = gt_lips_aux-vgbel. " AND
*            loekz = ''.
      SORT gt_ekpo BY ebeln ebelp.
    ENDIF.

    IF NOT gt_ekpo IS INITIAL.
      SELECT *
        INTO TABLE gt_ekpo_bo
        FROM ekpo
        FOR ALL ENTRIES IN gt_ekpo
        WHERE ebeln EQ gt_ekpo-konnr.

      SELECT *
        INTO TABLE ti_ekko_bo
        FROM ekko
        FOR ALL ENTRIES IN gt_ekpo_bo
        WHERE ebeln = gt_ekpo_bo-ebeln.
    ENDIF.

* Complementa tabela de x para material sap x material fornecedor
    LOOP AT gt_hd_nfe10 INTO wa_hd_nfe10.
      vl_tabix_trava = sy-tabix.
      REFRESH: ti_assigned[], ti_xml_data[], ti_item_xml[].
      CALL FUNCTION 'ZFNFE006'
        DESTINATION vl_destino
        EXPORTING
          i_recebimento = wa_hd_nfe10-zreceb_real
        TABLES
          t_assign      = ti_assigned
          t_smum_xmltb  = ti_xml_data.
***********************************************************************************************************
* Trava de Pré Venda - Inicio
***********************************************************************************************************
*      CLEAR: wa_xml_data, wa_ztbnfe016.
*      READ TABLE ti_xml_data INTO wa_xml_data WITH KEY cname = 'chNFe'.
*      vl_nfeid = wa_xml_data-cvalue.
*
*      SELECT SINGLE *
*      INTO wa_ztbnfe016
*      FROM ztbnfe016
*      WHERE nfeid = vl_nfeid.
*
*      IF sy-subrc IS INITIAL AND wa_ztbnfe016-liberado IS INITIAL.
*        DELETE gt_hd_nfe10 INDEX vl_tabix_trava.
*        CONTINUE.
*      ENDIF.
***********************************************************************************************************
* Trava de Pré Venda - Fim
***********************************************************************************************************
      LOOP AT ti_assigned INTO wa_assigned.
        vl_tabix = sy-tabix.
        CLEAR: vl_matnr_forn,
               vl_split1,
               vl_split2,
               vl_split3,
         vl_split4.                                         " +0003
        READ TABLE gt_ekpo INTO wa_ekpo
                           WITH KEY ebeln = wa_assigned-ponumber
                                    ebelp = wa_assigned-poitem
                                    BINARY SEARCH.
        CHECK sy-subrc IS INITIAL.
        wa_pai-stcd1      = wa_hd_nfe10-zcnpj.
        wa_pai-matnr      = wa_ekpo-matnr.
        CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
          EXPORTING
            input  = wa_ekpo-matnr
          IMPORTING
            output = vl_matnr_forn.
*        SPLIT vl_matnr_forn AT '-' INTO vl_split1 vl_split2 vl_split3.              " -0003
*        CONCATENATE vl_split1 vl_split2 INTO wa_pai-matnr_forn SEPARATED BY '-'.    " -0003
        SPLIT vl_matnr_forn AT '-' INTO vl_split1 vl_split2 vl_split3 vl_split4. " +0003
        CONCATENATE vl_split1 vl_split2 vl_split3 INTO wa_pai-matnr_forn " +0003
                                                  SEPARATED BY '-'. " +0003
        APPEND wa_pai TO gt_pai.
        wa_assigned-pomatnr = wa_ekpo-matnr.
        MODIFY ti_assigned FROM wa_assigned INDEX vl_tabix TRANSPORTING pomatnr.
      ENDLOOP.
    ENDLOOP.

    LOOP AT gt_itens ASSIGNING <item>.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
        EXPORTING
          input  = <item>-zmatnr
        IMPORTING
          output = vl_matnr_forn.
      wa_pai-stcd1      = wa_hd_nfe10-zcnpj.
      wa_pai-matnr      = <item>-zmatnr.
*      SPLIT vl_matnr_forn AT '-' INTO vl_split1 vl_split2 vl_split3.           " -0003
*      CONCATENATE vl_split1 vl_split2 INTO wa_pai-matnr_forn SEPARATED BY '-'. " -0003
      SPLIT vl_matnr_forn AT '-' INTO vl_split1 vl_split2 vl_split3 vl_split4. " +0003
      CONCATENATE vl_split1 vl_split2 vl_split3 INTO wa_pai-matnr_forn " +0003
                                                SEPARATED BY '-'. " +0003
      APPEND wa_pai TO gt_pai.
    ENDLOOP.

    SORT gt_pai BY stcd1 matnr matnr_forn.
    DELETE ADJACENT DUPLICATES FROM gt_pai COMPARING stcd1 matnr matnr_forn.

    IF gt_lips_aux[] IS NOT INITIAL.
      " Seleciona Nº condição do pedido de compra
      SELECT ebeln knumv INTO TABLE ti_ekko FROM ekko
                         FOR ALL ENTRIES IN gt_lips_aux
                         WHERE ebeln = gt_lips_aux-vgbel.

      ti_ekko_knumv[] = ti_ekko[].

      SORT ti_ekko_knumv BY knumv.
      DELETE ADJACENT DUPLICATES FROM ti_ekko_knumv COMPARING knumv.

      IF ti_ekko_knumv[] IS NOT INITIAL.
        " Seleciona dados do registro de condição do pedido de compra
        SELECT knumv kposn kschl kwert
               INTO TABLE ti_konv FROM konv
               FOR ALL ENTRIES IN ti_ekko_knumv
               WHERE knumv = ti_ekko_knumv-knumv.
        SORT ti_konv BY knumv kposn kschl.
      ENDIF.

      " Seleciona dados do histórico do pedido de compra
      SELECT ebeln ebelp etenr menge wemng
             INTO TABLE ti_eket FROM eket
             FOR ALL ENTRIES IN gt_lips_aux
             WHERE ebeln = gt_lips_aux-vgbel.

      " Soma as entrada realizadas
      LOOP AT ti_eket INTO wa_eket.
        wa_entregue-ebeln = wa_eket-ebeln.
        wa_entregue-ebelp = wa_eket-ebelp.
        wa_entregue-menge = wa_eket-menge.
        wa_entregue-wemng = wa_eket-wemng.
        COLLECT wa_entregue INTO ti_entregue.
      ENDLOOP.

      SORT: ti_eket     BY ebeln ebelp,
            ti_entregue BY ebeln ebelp.
      DELETE ADJACENT DUPLICATES FROM ti_eket COMPARING ebeln ebelp.

      " Calcula Quantidade pendente de cada item
      LOOP AT ti_eket INTO wa_eket.
        vl_tabix = sy-tabix.
        READ TABLE ti_entregue INTO wa_entregue
                               WITH KEY ebeln = wa_eket-ebeln
                                        ebelp = wa_eket-ebelp
                                        BINARY SEARCH.
        CHECK sy-subrc IS INITIAL.
        wa_eket-qtd_pen = wa_entregue-menge - wa_entregue-wemng.
        wa_eket-menge   = wa_entregue-menge.
        wa_eket-wemng   = wa_entregue-wemng.
        MODIFY ti_eket FROM wa_eket INDEX vl_tabix TRANSPORTING menge wemng qtd_pen.
      ENDLOOP.
    ENDIF.

    SORT: gt_ekpo BY ebeln ebelp.

    " Atualiza controle global do item do pedido com a quantidade pendente
    LOOP AT ti_eket INTO wa_eket.
      READ TABLE gt_ekpo INTO wa_ekpo
                         WITH KEY ebeln = wa_eket-ebeln
                                  ebelp = wa_eket-ebelp
                                  BINARY SEARCH.
      CHECK sy-subrc IS INITIAL.
      wa_ekpo-menge = wa_eket-qtd_pen.
      MODIFY gt_ekpo FROM wa_ekpo INDEX sy-tabix TRANSPORTING menge.
    ENDLOOP.

    LOOP AT gt_hd_nfe10 ASSIGNING <hd>.
      REFRESH: gt_int,
               gt_bdc,
               gt_diff.

      IF p_teste IS INITIAL.
        " Busca dados de contagem da entrada no sistema WIS
        TRY.
            go_wis->ler_wis( EXPORTING ip_remessa = <hd>-zrecebimento
                                       ztpnota       = 'FOR' " Nota Fiscal Fornecedor
                                       zidprocessado = vl_n
                             IMPORTING ep_itens   = gt_int ).
            IF gt_int IS INITIAL.
              go_wis->ler_wis( EXPORTING ip_remessa = <hd>-zrecebimento
                                         ztpnota       = 'FOR' " Nota Fiscal Fornecedor
                                         zidprocessado = 'S'   " Reprocessamento
                               IMPORTING ep_itens   = gt_int ).
              IF gt_int IS INITIAL.
                go_wis->ler_wis( EXPORTING ip_remessa = <hd>-zrecebimento
                                           ztpnota       = 'MDN' " Midway Nacional
                                           zidprocessado = vl_n
                                 IMPORTING ep_itens   = gt_int ).
              ENDIF.
            ENDIF.

          CATCH zcx_interf_wis.
            " Erro ao buscar dados de separação(entrada) no sistemas WIS
            APPEND INITIAL LINE TO gt_log ASSIGNING <log>.
            <log>-zrecebimento      = <hd>-zrecebimento.
            <log>-zstatusenviosap   = 'X'.
            <log>-zstatusretornosap = space.
*          <log>-zlogerro          = text-e01.              " -0002
            <log>-zlogerro          = text-e03.             " +0002
            " Grava recebimento que não possuem contagem ou apresentaram erros na
            " consulta de separação(entrada)
            wa_receb_sem_cont-recebimento = <hd>-zrecebimento.
            APPEND wa_receb_sem_cont TO ti_receb_sem_cont.
            CONTINUE.
        ENDTRY.
      ELSE.
        SELECT *
          INTO TABLE gt_int
          FROM zimprecebitem
          WHERE zrecebimento EQ <hd>-zrecebimento.

        LOOP AT gt_int ASSIGNING <int>.
          <int>-zmengecont = <int>-zmenge.
          CLEAR  <int>-zmenge.
        ENDLOOP.
      ENDIF.

      " Caso não seja encontrado dados como Nota Fiscal de Fornecedor ou Midway Nacional
      " o programa irá buscar por nota fiscal de importação ou Importação Midway
      IF gt_int[] IS INITIAL.
        TRY.
            go_wis->ler_wis( EXPORTING ip_remessa = <hd>-zrecebimento
                                      ztpnota       = 'IMP' " Importação
                                      zidprocessado = vl_n
                            IMPORTING ep_itens   = gt_int ).
            IF gt_int IS INITIAL.
              go_wis->ler_wis( EXPORTING ip_remessa = <hd>-zrecebimento
                                        ztpnota       = 'MDI' " Importação - Midway
                                        zidprocessado = vl_n
                              IMPORTING ep_itens   = gt_int ).
            ENDIF.
          CATCH zcx_interf_wis.
            " Erro ao buscar dados de separação(entrada) no sistemas WIS
            APPEND INITIAL LINE TO gt_log ASSIGNING <log>.
            <log>-zrecebimento      = <hd>-zrecebimento.
            <log>-zstatusenviosap   = 'X'.
            <log>-zstatusretornosap = space.
*            <log>-zlogerro          = text-e01.            " -0002
            <log>-zlogerro          = text-e03.             " +0002
            wa_receb_sem_cont-recebimento = <hd>-zrecebimento.
            APPEND wa_receb_sem_cont TO ti_receb_sem_cont.
            CONTINUE.
        ENDTRY.
      ENDIF.

      IF gt_int[] IS INITIAL.
        APPEND INITIAL LINE TO gt_log ASSIGNING <log>.
        <log>-zrecebimento      = <hd>-zrecebimento.
        <log>-zstatusenviosap   = 'X'.
        <log>-zstatusretornosap = space.
*        <log>-zlogerro          = text-e02.                 " -0002
        <log>-zlogerro          = text-e04.                 " +0002
        wa_receb_sem_cont-recebimento = <hd>-zrecebimento.
        APPEND wa_receb_sem_cont TO ti_receb_sem_cont.
        CONTINUE.
      ENDIF.

      "Validar Quantidade Recebida
      DATA: wl_int        TYPE zimprecebitem.
      DATA: vl_zmenge     TYPE zimprecebitem-zmenge,
            vl_zmengecont TYPE zimprecebitem-zmenge,
            vl_frac       TYPE c.

      SELECT SUM( zmenge )
        INTO vl_zmenge
        FROM zimprecebitem
        WHERE zrecebimento EQ <hd>-zrecebimento.

      CLEAR vl_frac.
      LOOP AT gt_int INTO wl_int.
        IF NOT FRAC( wl_int-zmengecont ) IS INITIAL. "Quantidade fracionada
          vl_frac = 'X'.
        ENDIF.
        ADD wl_int-zmengecont TO vl_zmengecont.
      ENDLOOP.

      IF NOT vl_frac IS INITIAL.
        APPEND INITIAL LINE TO gt_log ASSIGNING <log>.
        <log>-zrecebimento      = <hd>-zrecebimento.
        <log>-zstatusenviosap   = 'X'.
        <log>-zstatusretornosap = space.
        <log>-zlogerro          = 'Quantidade contada com números decimais'.
        CONTINUE.
      ENDIF.

      " Quantidade total contada maior que a quantidade total agendada
      IF vl_zmengecont > vl_zmenge.
        APPEND INITIAL LINE TO gt_log ASSIGNING <log>.
        <log>-zrecebimento      = <hd>-zrecebimento.
        <log>-zstatusenviosap   = 'X'.
        <log>-zstatusretornosap = space.
        <log>-zlogerro          = 'Quantidade total contada maior que a quantidade total agendada'.
        CONTINUE.
      ENDIF.

      " Armazena o recebimento quando as informações no WIS forem encontradas
      wa_recebimento-recebimento = <hd>-zrecebimento.
      wa_recebimento-znfenum     = <hd>-znfenum.
      wa_recebimento-zseries     = <hd>-zseries.
      wa_recebimento-zcnpj       = <hd>-zcnpj.
      wa_recebimento-receb_real  = <hd>-zreceb_real.
      APPEND wa_recebimento TO gt_recebimento.
      CLEAR wa_recebimento.

      " Agrupa(gt_int_agrupa) registros retornados pelo WIS
      " por recebimento, material e lote
      " Essa rotina também irá atualiza o controle retornado pelo WIS com os valores
      " agrupados(gt_int)
      PERFORM agrupa_materiais.

      " Atualiza tabela de integração SAP x WIS a nível de item
      " Nesse momento somente os material que já haviam sido enviados serão atualizados
      PERFORM atualiza_zimprecebitem.

**  Novo POF - Envia informações de recebimento - 18.07.2017 - Inicio
      IF NOT <hd>-novo_pof IS INITIAL.
        PERFORM enviar_informacoes_pof.
        PERFORM f_atualizar_data_recebimento.
      ENDIF.
**  Novo POF - Envia informações de recebimento - 18.07.2017 - Fim

      IF gt_int[] IS INITIAL.
        wa_receb_sem_cont-recebimento = <hd>-zrecebimento.
        APPEND wa_receb_sem_cont TO ti_receb_sem_cont.
        CONTINUE.                                           " +0002
      ELSE.
        LOOP AT gt_int ASSIGNING <int>.
          CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
            EXPORTING
              input        = <int>-zmatnr
            IMPORTING
              output       = <int>-zmatnr
            EXCEPTIONS
              length_error = 1
              OTHERS       = 2.
        ENDLOOP.
        APPEND LINES OF gt_int TO gt_int_aux.
      ENDIF.
    ENDLOOP.

* Calcula total Material PAI que foi enviado para o WIS
    LOOP AT gt_itens ASSIGNING <item>.
      READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10
                             WITH KEY zrecebimento = <item>-zrecebimento.

      CHECK sy-subrc IS INITIAL.
******************************************************************************************
* Processo Lote - Inicio
******************************************************************************************
      wa_tot_lote-vbeln      = <item>-zrecebimento.
      wa_tot_lote-matnr      = <item>-zmatnr.
      wa_tot_lote-nlote      = <item>-nlote.
      wa_tot_lote-total_orig = <item>-zmenge.
      COLLECT wa_tot_lote INTO ti_tot_lote.
      CLEAR wa_tot_lote.

******************************************************************************************
* Processo Lote - Fim
******************************************************************************************
      READ TABLE gt_pai INTO wa_pai
                        WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                 matnr = <item>-zmatnr
                                 BINARY SEARCH.
      CHECK sy-subrc IS INITIAL.
      wa_tot_pai-vbeln      = <item>-zrecebimento.
      wa_tot_pai-matnr_forn = wa_pai-matnr_forn.
      wa_tot_pai-total_orig = <item>-zmenge.
      COLLECT wa_tot_pai INTO gt_tot_pai.
      CLEAR: wa_tot_pai.
    ENDLOOP.

    SORT: gt_tot_pai  BY vbeln
                         matnr_forn,
          ti_tot_lote BY vbeln
                         matnr
                         nlote.

******************************************************************************************
* Calcula total Material PAI que Retornou do WIS - Inicio
******************************************************************************************
    LOOP AT gt_int_aux INTO wa_int_aux.
      vl_tabix = sy-tabix.
* Converte Material
*      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
*        EXPORTING
*          input        = wa_int_aux-zmatnr
*        IMPORTING
*          output       = wa_int_aux-zmatnr
*        EXCEPTIONS
*          length_error = 1
*          OTHERS       = 2.

      READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10
                             WITH KEY zrecebimento = wa_int_aux-zrecebimento.
      CHECK sy-subrc IS INITIAL.
******************************************************************************************
* Processo Lote - Inicio
******************************************************************************************
      READ TABLE ti_tot_lote INTO wa_tot_lote
                              WITH KEY vbeln = wa_int_aux-zrecebimento
                                       matnr = wa_int_aux-zmatnr
                                       nlote = wa_int_aux-nlote
                                       BINARY SEARCH.
      IF sy-subrc IS INITIAL.
        wa_tot_lote-total_ret = wa_int_aux-zmengecont.
        MODIFY ti_tot_lote FROM wa_tot_lote INDEX sy-tabix TRANSPORTING total_ret.
      ENDIF.
******************************************************************************************
* Processo Lote - Fim
******************************************************************************************
      READ TABLE gt_pai INTO wa_pai
                        WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                 matnr = wa_int_aux-zmatnr
                                 BINARY SEARCH.
      IF sy-subrc IS INITIAL.
        READ TABLE gt_tot_pai INTO wa_tot_pai
                              WITH KEY vbeln = wa_int_aux-zrecebimento
                                       matnr_forn = wa_pai-matnr_forn
                                       BINARY SEARCH.
        IF sy-subrc IS INITIAL.
          wa_tot_pai-total_ret = wa_tot_pai-total_ret + wa_int_aux-zmengecont.
          MODIFY gt_tot_pai FROM wa_tot_pai INDEX sy-tabix TRANSPORTING total_ret.
* Verifica se é item que veio a mais
          READ TABLE gt_itens ASSIGNING <item>
                              WITH KEY zrecebimento = wa_int_aux-zrecebimento
                                       zmatnr       = wa_int_aux-zmatnr
                                       BINARY SEARCH.
          IF sy-subrc IS NOT INITIAL.
            wa_item_mais-zrecebimento = wa_int_aux-zrecebimento.
            wa_item_mais-zitem        = wa_int_aux-zitem.
            wa_item_mais-zmatnr       = wa_int_aux-zmatnr.
            wa_item_mais-zmenge       = wa_int_aux-zmengecont.
            wa_item_mais-matnr_forn   = wa_pai-matnr_forn.
            APPEND wa_item_mais TO gt_item_mais.
            CLEAR wa_item_mais.
            DELETE gt_int_aux INDEX vl_tabix.
          ELSE.
            wa_int_aux-matnr_forn = wa_pai-matnr_forn.
            MODIFY gt_int_aux FROM wa_int_aux INDEX vl_tabix TRANSPORTING matnr_forn.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDLOOP.
******************************************************************************************
* Calcula total Material PAI que Retornou do WIS - Fim
******************************************************************************************
    SORT: gt_lips    BY vbeln matnr,
          gt_int_aux BY zrecebimento matnr_forn zmengecont ASCENDING,
          gt_ekpo    BY ebeln ebelp,
          ti_ekko    BY ebeln.

    gt_itens_aux[] = gt_itens[].

    SORT gt_itens_aux BY zrecebimento zmatnr.

    gt_int_geral[] = gt_int_aux[].
    REFRESH: gt_int_aux[].

    " Executa alterações por recebimento
    LOOP AT gt_recebimento INTO wa_recebimento.
      vl_tabix = sy-tabix.
      READ TABLE ti_receb_sem_cont INTO wa_receb_sem_cont
                                   WITH KEY recebimento = wa_recebimento-recebimento.
      IF sy-subrc IS INITIAL.
        DELETE gt_recebimento INDEX vl_tabix.
        CONTINUE.
      ENDIF.
* Exclui recebimento antigos para a geração de um novo
      ON CHANGE OF wa_recebimento-recebimento.

        REFRESH: ti_return_del[].

        CLEAR: wa_header_data,
               wa_header_control,
               vl_delivery.

        wa_header_data-deliv_numb    = wa_recebimento-receb_real.
        wa_header_control-deliv_numb = wa_recebimento-receb_real.
        wa_header_control-dlv_del    = 'X'.
        vl_delivery                  = wa_recebimento-receb_real.

        CALL FUNCTION 'BAPI_INB_DELIVERY_CHANGE'
          EXPORTING
            header_data    = wa_header_data
            header_control = wa_header_control
            delivery       = vl_delivery
          TABLES
            return         = ti_return_del.

*        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'                " -0002
*          EXPORTING                                            " -0002
*            wait = 'X'.                                        " -0002
*        CLEAR wa_hd_nfe10.                                     " -0002
*        READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10                " -0002
*                               WITH KEY zrecebimento = wa_recebimento-recebimento. " -0002
* Atualiza tabela de log se deu erro no estorno                 " -0002
*        CLEAR: wa_ztbnfe026.                                   " -0002
*        REFRESH: ti_ztbnfe026[].                               " -0002
*        wa_ztbnfe026-data  = sy-datum.                         " -0002
*        wa_ztbnfe026-hora  = sy-uzeit.                         " -0002
*        wa_ztbnfe026-vbeln = vl_delivery.                      " -0002
*        LOOP AT ti_return_del INTO wa_return_del WHERE type = 'E'.       " -0002
*          IF wa_return_del-id EQ 'VL' AND wa_return_del-number EQ '302'. " -0002
*            CONTINUE.                                          " -0002
*          ENDIF.                                               " -0002
*          wa_ztbnfe026-itm_msg    = wa_ztbnfe026-itm_msg + 1.  " -0002
*          wa_ztbnfe026-id         = wa_return_del-id.          " -0002
*          wa_ztbnfe026-znumber    = wa_return_del-number.      " -0002
*          wa_ztbnfe026-message_v1 = wa_return_del-message_v1.  " -0002
*          wa_ztbnfe026-message_v2 = wa_return_del-message_v2.  " -0002
*          wa_ztbnfe026-message_v3 = wa_return_del-message_v3.  " -0002
*          wa_ztbnfe026-message_v4 = wa_return_del-message_v4.  " -0002
*          APPEND wa_ztbnfe026 TO ti_ztbnfe026.                 " -0002
*        ENDLOOP.                                               " -0002
*
*        IF ti_ztbnfe026[] IS NOT INITIAL.                      " -0002
*          MODIFY ztbnfe026 FROM TABLE ti_ztbnfe026.            " -0002
*          DELETE gt_recebimento INDEX vl_tabix.                " -0002
*          CONTINUE.                                            " -0002
*        ENDIF.                                                 " -0002

        CLEAR wa_hd_nfe10.
        READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10
                               WITH KEY zrecebimento = wa_recebimento-recebimento.

        IF ti_return_del[] IS INITIAL.                      " +0002
          CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'           " +0002
          EXPORTING wait = 'X'.                             " +0002
        ELSE.                                               " +0002
          CLEAR vl_msg_erro.                                " +0002
          " Grava dados de erro do retorno da BAPI          " +0002
          PERFORM f_grava_log_ztbnfe026 USING vl_delivery   " +0002
                                              ti_return_del " +0002
                                              vl_msg_erro.  " +0002
          IF vl_msg_erro EQ abap_true.                      " +0002
            DELETE gt_recebimento INDEX vl_tabix.           " +0002
            CONTINUE.                                       " +0002
          ENDIF.                                            " +0002
        ENDIF.                                              " +0002
      ENDON.

      " Limpa variáveis globais
      REFRESH: ti_poitem[],
               ti_poitemx[],
               ti_return[],
               ti_pocond[],
               ti_pocond_atu[],
               ti_pocondx[],
               ti_pocondx_atu[],
               ti_dif[].

      CLEAR: vl_purchaseorder,
             vl_bsart,
             vl_lifnr,
             wa_lips,
             wa_poitem,
             wa_poitemx.

      gt_int_aux[] = gt_int_geral[].

      DELETE gt_int_aux WHERE zrecebimento <> wa_recebimento-recebimento.

      DESCRIBE TABLE gt_int_aux LINES vl_lines.
      gt_ultimo_item[] = gt_int_aux[].

* Verifica se é nota de importação
*      CLEAR: vl_bsart,
*             vl_lifnr.

      " Busca recebimento
      READ TABLE gt_lips INTO wa_lips
                         WITH KEY vbeln = wa_recebimento-receb_real.

      " Seleciona tipo do pedido de compra
      SELECT SINGLE bsart lifnr INTO (vl_bsart, vl_lifnr)
                                FROM ekko
                                WHERE ebeln = wa_lips-vgbel.
*      CLEAR wa_lips.
      IF vl_bsart = 'ZMP'.
******************************************************************************************
* Processo de importação - Inicio
******************************************************************************************
        PERFORM processo_importacao.
        CONTINUE.
******************************************************************************************
* Processo de importação - Fim
******************************************************************************************
      ENDIF.

******************************************************************************************
* Processo de lote - Inicio
******************************************************************************************
      READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel.
      READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln.
      " Verificar Centro e Fornecedor se estão cadastrados na
      " tabela ZTBNFE038(" Cadastro Fornecedor x Centro - Lote)
      CLEAR wa_ztbnfe038.
      SELECT SINGLE *
      INTO wa_ztbnfe038
      FROM ztbnfe038
      WHERE lifnr = vl_lifnr AND
            werks = wa_ekpo-werks.
      IF sy-subrc IS NOT INITIAL.
******************************************************************************************
* Processo de lote - Fim
******************************************************************************************

* Loop nos itens retornados do WIS
        LOOP AT gt_int_aux INTO wa_int_aux.
          vl_tabix = sy-tabix.

* Exclui item para saber quando chegar no ultimo item de um determinado pai
          READ TABLE gt_ultimo_item INTO wa_ultimo_item
                                    WITH KEY matnr_forn = wa_int_aux-matnr_forn.

          IF sy-subrc IS INITIAL.
            DELETE gt_ultimo_item INDEX sy-tabix.
          ENDIF.

* Le tabela de Itens que foi ENVIADO
          READ TABLE gt_itens ASSIGNING <item>
                              WITH KEY zrecebimento = wa_int_aux-zrecebimento
                                       zmatnr       = wa_int_aux-zmatnr
                                       BINARY SEARCH.
* Se Item retornado igual a item enviado, exclui da tabela de itens enviados, pra mais tarde saber se ficou faltando retornar algum item
          IF sy-subrc IS INITIAL.
            DELETE gt_itens INDEX sy-tabix.
          ENDIF.

* Guarda quantidade original para calculo a cada troca de material fornecedor
          ON CHANGE OF wa_int_aux-matnr_forn.
* Le tabela que contem valores totais por recebimento e material fornecedor
            READ TABLE gt_tot_pai INTO wa_tot_pai WITH KEY vbeln      = wa_int_aux-zrecebimento
                                                           matnr_forn = wa_int_aux-matnr_forn BINARY SEARCH.
            IF sy-subrc IS INITIAL.
              vl_qtd = wa_tot_pai-total_orig.
            ENDIF.
          ENDON.

******************************************************************************************
* Total Quantidade Enviada = Total Quantidade Recebida - Inicio
******************************************************************************************
          IF wa_tot_pai-total_orig = wa_tot_pai-total_ret.
* Le tabela LIPS para saber Pedido e Item
*          READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_int_aux-zrecebimento
*                                                   matnr = wa_int_aux-zmatnr BINARY SEARCH.
            READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real
                                                     matnr = wa_int_aux-zmatnr BINARY SEARCH.
            CHECK sy-subrc IS INITIAL.
* Le EKPO para verificar quantidade do Item no Pedido
            READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel
                                                     ebelp = wa_lips-vgpos BINARY SEARCH.

            CHECK sy-subrc IS INITIAL.
* Verifica se quantidade do pedido menor que quantidade retornada, se sim, monta tabela de itens do pedido que sera alterado pela BAPI
            IF wa_ekpo-menge < wa_int_aux-zmengecont.

              CLEAR: wa_eket, vl_menge.
              READ TABLE ti_eket INTO wa_eket WITH KEY ebeln = wa_ekpo-ebeln
                                                       ebelp = wa_ekpo-ebelp.

              vl_menge = wa_int_aux-zmengecont + wa_eket-wemng.

              "Verifica se tem contrato atrelado
              IF NOT wa_ekpo-konnr IS INITIAL.
                READ TABLE gt_ekpo_bo INTO wa_ekpo_bo WITH KEY ebeln = wa_ekpo-konnr
                                                               ebelp = wa_ekpo-ktpnr.
                IF sy-subrc EQ 0.
                  vl_contract           = wa_ekpo_bo-ebeln.
                  wa_item_bo-item_no    = wa_ekpo_bo-ebelp.
                  wa_item_bo-target_qty = wa_ekpo_bo-ktmng + wa_int_aux-zmengecont.
                  wa_item_bo-relord_qty = wa_ekpo_bo-ktmng + wa_int_aux-zmengecont.
                  APPEND wa_item_bo TO ti_item_bo.
                  CLEAR wa_item_bo.

                  wa_itemx_bo-item_no      = wa_ekpo-ktpnr.
                  wa_itemx_bo-target_qty   = 'X'.
                  wa_itemx_bo-relord_qty   = 'X'.
                  APPEND wa_itemx_bo TO ti_itemx_bo.
                  CLEAR wa_itemx_bo.

                  READ TABLE ti_ekko_bo INTO wa_ekko_bo WITH KEY ebeln = wa_ekpo_bo-ebeln.
                  IF sy-subrc EQ 0.
                    wa_ekko_bo-ktwrt = wa_ekko_bo-ktwrt + wa_ekpo_bo-netpr * wa_int_aux-zmengecont.
                    MODIFY ti_ekko_bo FROM wa_ekko_bo INDEX sy-tabix.
                  ENDIF.
                ENDIF.
              ENDIF.

              CLEAR wa_ekko.
              READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln BINARY SEARCH.

              vl_purchaseorder    = wa_ekpo-ebeln.
              wa_poitem-po_item   = wa_ekpo-ebelp.
              wa_poitem-quantity  = vl_menge.
              wa_poitem-agreement = wa_ekpo-konnr.
              wa_poitem-agmt_item = wa_ekpo-ktpnr.
              APPEND wa_poitem TO ti_poitem.
              CLEAR wa_poitem.

              wa_poitemx-po_item   = wa_ekpo-ebelp.
              wa_poitemx-quantity  = 'X'.
              wa_poitemx-agreement = 'X'.
              wa_poitemx-agmt_item = 'X'.
              APPEND wa_poitemx TO ti_poitemx.
              CLEAR wa_poitemx.
*  Atualiza Desconto e Frete se Houver
              REFRESH: et_conditions[], return[].

              " Busca condições a nível de item do pedido de compra
              CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
                EXPORTING
                  if_po_number  = wa_ekpo-ebeln
                  if_po_item    = wa_ekpo-ebelp
                  if_amount     = vl_menge
                TABLES
                  et_conditions = et_conditions
                  return        = return.
* Verifica Desconto
              READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
              IF sy-subrc IS INITIAL.
                wa_pocond-itm_number   = wa_ekpo-ebelp.
                wa_pocond-cond_st_no   = '010'.
                wa_pocond-condition_no = wa_ekko-knumv.
                wa_pocond-cond_type    = 'RB00'.
                wa_pocond-currency     = 'BRL'.
                IF wa_conditions-cond_price > 0.
                  wa_conditions-cond_price = wa_conditions-cond_price * -1.
                ENDIF.
                wa_pocond-cond_value   = wa_conditions-cond_price.
                wa_pocond-change_id    = 'U'.
                APPEND wa_pocond TO ti_pocond.
                CLEAR wa_pocond.

                wa_pocondx-itm_number    = wa_ekpo-ebelp.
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
* Verifica Frete
              READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
              IF sy-subrc IS INITIAL.
                wa_pocond-itm_number   = wa_ekpo-ebelp.
                wa_pocond-cond_st_no   = '019'.
                wa_pocond-condition_no = wa_ekko-knumv.
                wa_pocond-cond_type    = 'RB00'.
                wa_pocond-currency     = 'BRL'.
                wa_pocond-cond_value   = wa_conditions-cond_price.
                wa_pocond-change_id    = 'U'.
                APPEND wa_pocond TO ti_pocond.
                CLEAR wa_pocond.

                wa_pocondx-itm_number    = wa_ekpo-ebelp.
                wa_pocondx-itm_numberx   = 'X'.
                wa_pocondx-cond_st_no    = '019'.
                wa_pocondx-condition_no  = wa_ekko-knumv.
                wa_pocondx-cond_type     = 'X'.
                wa_pocondx-cond_value    = 'X'.
                wa_pocondx-currency      = 'X'.
                wa_pocondx-change_id     = 'X'.
                APPEND wa_pocondx TO ti_pocondx.
                CLEAR wa_pocondx.

              ENDIF.
* Atualiza quantidade do pedido nas tabelas do PI
              wa_atualizar-po_qtd = 'X'.
            ENDIF.
*  Monta tabela para atualizar quantidade no PI
            wa_atualizar-zrecebimento = wa_lips-vbeln.
            wa_atualizar-zitem        = wa_lips-posnr.
            wa_atualizar-zmenge       = wa_int_aux-zmengecont.
            APPEND wa_atualizar TO ti_atualizar.
            CLEAR wa_atualizar.
* Popula tabela para saber o total ja atribuido
            wa_tot_atrib-recebimento = wa_int_aux-zrecebimento.
            wa_tot_atrib-matnr_forn  = wa_tot_pai-matnr_forn.
            wa_tot_atrib-qtd         = wa_int_aux-zmengecont.
            COLLECT wa_tot_atrib INTO ti_tot_atrib.
            CLEAR wa_tot_atrib.
          ENDIF.
******************************************************************************************
* Total Quantidade Enviada = Total Quantidade Recebida - Fim
******************************************************************************************

******************************************************************************************
* Total Quantidade Enviada > Total Quantidade Recebida - Inicio
******************************************************************************************
          IF wa_tot_pai-total_orig > wa_tot_pai-total_ret.
            CLEAR wa_dif.
* Le tabela LIPS para saber Pedido e Item
*          READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_int_aux-zrecebimento
*                                                   matnr = wa_int_aux-zmatnr BINARY SEARCH.
            READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real
                                                     matnr = wa_int_aux-zmatnr BINARY SEARCH.
            CHECK sy-subrc IS INITIAL.
* Le EKPO para verificar quantidade do Item no Pedido
            READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel
                                                     ebelp = wa_lips-vgpos BINARY SEARCH.

            CHECK sy-subrc IS INITIAL.
* Subtrai da quantidade que falta a quantidade recebida do Item
            vl_qtd = vl_qtd - wa_int_aux-zmengecont.
* Verifica se é o ultimo Item
            CLEAR vl_check.
            READ TABLE gt_ultimo_item INTO wa_ultimo_item WITH KEY matnr_forn = wa_int_aux-matnr_forn.
            IF sy-subrc IS NOT INITIAL.
* Verifica se tem item a mais e se algum pertence ao item pai
              LOOP AT gt_item_mais INTO wa_item_mais WHERE zrecebimento = wa_recebimento-recebimento.
                READ TABLE gt_pai INTO wa_pai_mais WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                                            matnr = wa_item_mais-zmatnr.
                CHECK sy-subrc IS INITIAL.
                IF wa_pai_mais-matnr_forn = wa_int_aux-matnr_forn.
* Achou pelo menos um item a mais que pertence ao mesmo pai
                  vl_check = 'X'.
                  EXIT.
                ENDIF.
              ENDLOOP.
* Se não tem item a mais então faz calculo da diferença que falta pra chegar na quantidade total original
              CLEAR wa_dif.
              IF vl_check IS INITIAL.
                wa_dif-nfenum = wa_recebimento-znfenum.
                wa_dif-serie  = wa_recebimento-zseries.
                wa_dif-cnpj   = wa_recebimento-zcnpj.
                wa_dif-ebeln  = wa_ekpo-ebeln.
                wa_dif-matnr  = wa_ekpo-matnr.
                wa_dif-menge  = vl_qtd.
                wa_dif-werks  = wa_ekpo-werks.
                wa_dif-lgort  = wa_ekpo-lgort.
                APPEND wa_dif TO ti_dif.
                wa_int_aux-zmengecont = vl_qtd + wa_int_aux-zmengecont.
              ENDIF.
            ENDIF.

* Verifica se quantidade do pedido menor que quantidade retornada, se sim, monta tabela de itens do pedido que sera alterado pela BAPI
            IF wa_ekpo-menge < wa_int_aux-zmengecont OR
               wa_dif IS NOT INITIAL.

              CLEAR: wa_eket, vl_menge.
              READ TABLE ti_eket INTO wa_eket WITH KEY ebeln = wa_ekpo-ebeln
                                                       ebelp = wa_ekpo-ebelp.

              IF wa_ekpo-menge < wa_int_aux-zmengecont.
                vl_menge = wa_int_aux-zmengecont + wa_eket-wemng.
              ELSEIF wa_dif IS NOT INITIAL.
                CLEAR vl_menge_pedido.
                SELECT SINGLE menge
                INTO vl_menge_pedido
                FROM ekpo
                WHERE ebeln = wa_ekpo-ebeln AND
                      ebelp = wa_ekpo-ebelp.
                vl_menge = vl_menge_pedido + wa_dif-menge.
              ENDIF.

              "Verifica se tem contrato atrelado
              IF NOT wa_ekpo-konnr IS INITIAL.
                READ TABLE gt_ekpo_bo INTO wa_ekpo_bo WITH KEY ebeln = wa_ekpo-konnr
                                                               ebelp = wa_ekpo-ktpnr.
                IF sy-subrc EQ 0.
                  vl_contract           = wa_ekpo_bo-ebeln.
                  wa_item_bo-item_no    = wa_ekpo_bo-ebelp.
                  wa_item_bo-target_qty = wa_ekpo_bo-ktmng + wa_int_aux-zmengecont.
                  wa_item_bo-relord_qty = wa_ekpo_bo-ktmng + wa_int_aux-zmengecont.
                  APPEND wa_item_bo TO ti_item_bo.
                  CLEAR wa_item_bo.

                  wa_itemx_bo-item_no      = wa_ekpo-ktpnr.
                  wa_itemx_bo-target_qty   = 'X'.
                  wa_itemx_bo-relord_qty   = 'X'.
                  APPEND wa_itemx_bo TO ti_itemx_bo.
                  CLEAR wa_itemx_bo.

                  READ TABLE ti_ekko_bo INTO wa_ekko_bo WITH KEY ebeln = wa_ekpo_bo-ebeln.
                  IF sy-subrc EQ 0.
                    wa_ekko_bo-ktwrt = wa_ekko_bo-ktwrt + wa_ekpo_bo-netpr * wa_int_aux-zmengecont.
                    MODIFY ti_ekko_bo FROM wa_ekko_bo INDEX sy-tabix.
                  ENDIF.
                ENDIF.
              ENDIF.

              vl_purchaseorder = wa_ekpo-ebeln.
              wa_poitem-po_item  = wa_ekpo-ebelp.
              wa_poitem-quantity = vl_menge.
              wa_poitem-agreement = wa_ekpo-konnr.
              wa_poitem-agmt_item = wa_ekpo-ktpnr.
              APPEND wa_poitem TO ti_poitem.
              CLEAR wa_poitem.

              wa_poitemx-po_item    = wa_ekpo-ebelp.
              wa_poitemx-quantity   = 'X'.
              wa_poitemx-agreement = 'X'.
              wa_poitemx-agmt_item = 'X'.
              APPEND wa_poitemx TO ti_poitemx.
              CLEAR wa_poitemx.
*  Atualiza Desconto e Frete se Houver
              REFRESH: et_conditions[], return[].

              " Busca condições a nível de item do pedido de compra
              CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
                EXPORTING
                  if_po_number  = wa_ekpo-ebeln
                  if_po_item    = wa_ekpo-ebelp
                  if_amount     = vl_menge
                TABLES
                  et_conditions = et_conditions
                  return        = return.
* Verifica Desconto
              READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
              IF sy-subrc IS INITIAL.
                wa_pocond-itm_number   = wa_ekpo-ebelp.
                wa_pocond-cond_st_no   = '010'.
                wa_pocond-condition_no = wa_ekko-knumv.
                wa_pocond-cond_type    = 'RB00'.
                wa_pocond-currency     = 'BRL'.
                IF wa_conditions-cond_price > 0.
                  wa_conditions-cond_price = wa_conditions-cond_price * -1.
                ENDIF.
                wa_pocond-cond_value   = wa_conditions-cond_price.
                wa_pocond-change_id    = 'U'.
                APPEND wa_pocond TO ti_pocond.
                CLEAR wa_pocond.

                wa_pocondx-itm_number    = wa_ekpo-ebelp.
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
* Verifica Frete
              READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
              IF sy-subrc IS INITIAL.
                wa_pocond-itm_number   = wa_ekpo-ebelp.
                wa_pocond-cond_st_no   = '019'.
                wa_pocond-condition_no = wa_ekko-knumv.
                wa_pocond-cond_type    = 'RB00'.
                wa_pocond-currency     = 'BRL'.
                wa_pocond-cond_value   = wa_conditions-cond_price.
                wa_pocond-change_id    = 'U'.
                APPEND wa_pocond TO ti_pocond.
                CLEAR wa_pocond.

                wa_pocondx-itm_number    = wa_ekpo-ebelp.
                wa_pocondx-itm_numberx   = 'X'.
                wa_pocondx-cond_st_no    = '019'.
                wa_pocondx-condition_no  = wa_ekko-knumv.
                wa_pocondx-cond_type     = 'X'.
                wa_pocondx-cond_value    = 'X'.
                wa_pocondx-currency      = 'X'.
                wa_pocondx-change_id     = 'X'.
                APPEND wa_pocondx TO ti_pocondx.
                CLEAR wa_pocondx.

              ENDIF.
* Atualiza quantidade do pedido nas tabelas do PI
              wa_atualizar-po_qtd = 'X'.
            ENDIF.
*  Monta tabela para atualizar quantidade no PI
            wa_atualizar-zrecebimento = wa_lips-vbeln.
            wa_atualizar-zitem        = wa_lips-posnr.
            wa_atualizar-zmenge       = wa_int_aux-zmengecont.
            APPEND wa_atualizar TO ti_atualizar.
            CLEAR wa_atualizar.
* Popula tabela para saber o total ja atribuido
            wa_tot_atrib-recebimento = wa_int_aux-zrecebimento.
            wa_tot_atrib-matnr_forn  = wa_tot_pai-matnr_forn.
            wa_tot_atrib-qtd         = wa_int_aux-zmengecont.
            COLLECT wa_tot_atrib INTO ti_tot_atrib.
            CLEAR wa_tot_atrib.
          ENDIF.
******************************************************************************************
* Total Quantidade Enviada > Total Quantidade Recebida - Fim
******************************************************************************************

******************************************************************************************
* Total Quantidade Enviada < Total Quantidade Recebida - Inicio
******************************************************************************************
          IF wa_tot_pai-total_orig < wa_tot_pai-total_ret.
* Le tabela LIPS para saber Pedido e Item
            READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real
                                                     matnr = wa_int_aux-zmatnr BINARY SEARCH.
            CHECK sy-subrc IS INITIAL.
* Le EKPO para verificar quantidade do Item no Pedido
            READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel
                                                     ebelp = wa_lips-vgpos BINARY SEARCH.

            CHECK sy-subrc IS INITIAL.
* Se a quantidade do Item for menor ou igual a quantidade restante
            IF vl_qtd >= wa_int_aux-zmengecont.
* Subtrai da quantidade que falta a quantidade recebida do Item
              vl_qtd = vl_qtd - wa_int_aux-zmengecont.
            ELSE.
* O item assume a quantidade que falta receber
* A quantidade que sobra é ignorada
* Se chegou até aqui, ignorar também os itens que vieram a mais para o recebimento em questão
              wa_int_aux-zmengecont = vl_qtd.
              DELETE gt_item_mais WHERE zrecebimento = wa_int_aux-zrecebimento.
            ENDIF.
* Verifica se quantidade do pedido menor que quantidade retornada, se sim, monta tabela de itens do pedido que sera alterado pela BAPI
            IF wa_ekpo-menge < wa_int_aux-zmengecont.

              CLEAR: wa_eket, vl_menge.
              READ TABLE ti_eket INTO wa_eket WITH KEY ebeln = wa_ekpo-ebeln
                                                       ebelp = wa_ekpo-ebelp.

              vl_menge = wa_int_aux-zmengecont + wa_eket-wemng.

              "Verifica se tem contrato atrelado
              IF NOT wa_ekpo-konnr IS INITIAL.
                READ TABLE gt_ekpo_bo INTO wa_ekpo_bo WITH KEY ebeln = wa_ekpo-konnr
                                                               ebelp = wa_ekpo-ktpnr.
                IF sy-subrc EQ 0.
                  vl_contract           = wa_ekpo_bo-ebeln.
                  wa_item_bo-item_no    = wa_ekpo_bo-ebelp.
                  wa_item_bo-target_qty = wa_ekpo_bo-ktmng + wa_int_aux-zmengecont.
                  wa_item_bo-relord_qty = wa_ekpo_bo-ktmng + wa_int_aux-zmengecont.
                  APPEND wa_item_bo TO ti_item_bo.
                  CLEAR wa_item_bo.

                  wa_itemx_bo-item_no      = wa_ekpo_bo-ebelp.
                  wa_itemx_bo-target_qty   = 'X'.
                  wa_itemx_bo-relord_qty   = 'X'.
                  APPEND wa_itemx_bo TO ti_itemx_bo.
                  CLEAR wa_itemx_bo.

                  READ TABLE ti_ekko_bo INTO wa_ekko_bo WITH KEY ebeln = wa_ekpo_bo-ebeln.
                  IF sy-subrc EQ 0.
                    wa_ekko_bo-ktwrt = wa_ekko_bo-ktwrt + ( wa_ekpo_bo-netpr * wa_int_aux-zmengecont ).
                    MODIFY ti_ekko_bo FROM wa_ekko_bo INDEX sy-tabix.
                  ENDIF.
                ENDIF.
              ENDIF.

              vl_purchaseorder = wa_ekpo-ebeln.
              wa_poitem-po_item  = wa_ekpo-ebelp.
              wa_poitem-quantity = vl_menge.
              wa_poitem-agreement = wa_ekpo-konnr.
              wa_poitem-agmt_item = wa_ekpo-ktpnr.
              APPEND wa_poitem TO ti_poitem.
              CLEAR wa_poitem.

              wa_poitemx-po_item    = wa_ekpo-ebelp.
              wa_poitemx-quantity   = 'X'.
              wa_poitemx-agreement = 'X'.
              wa_poitemx-agmt_item = 'X'.
              APPEND wa_poitemx TO ti_poitemx.
              CLEAR wa_poitemx.
*  Atualiza Desconto e Frete se Houver
              REFRESH: et_conditions[], return[].

              " Busca condições a nível de item do pedido de compra
              CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
                EXPORTING
                  if_po_number  = wa_ekpo-ebeln
                  if_po_item    = wa_ekpo-ebelp
                  if_amount     = vl_menge
                TABLES
                  et_conditions = et_conditions
                  return        = return.
* Verifica Desconto
              READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
              IF sy-subrc IS INITIAL.
                wa_pocond-itm_number   = wa_ekpo-ebelp.
                wa_pocond-cond_st_no   = '010'.
                wa_pocond-condition_no = wa_ekko-knumv.
                wa_pocond-cond_type    = 'RB00'.
                wa_pocond-currency     = 'BRL'.
                IF wa_conditions-cond_price > 0.
                  wa_conditions-cond_price = wa_conditions-cond_price * -1.
                ENDIF.
                wa_pocond-cond_value   = wa_conditions-cond_price.
                wa_pocond-change_id    = 'U'.
                APPEND wa_pocond TO ti_pocond.
                CLEAR wa_pocond.

                wa_pocondx-itm_number    = wa_ekpo-ebelp.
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
* Verifica Frete
              READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
              IF sy-subrc IS INITIAL.
                wa_pocond-itm_number   = wa_ekpo-ebelp.
                wa_pocond-cond_st_no   = '019'.
                wa_pocond-condition_no = wa_ekko-knumv.
                wa_pocond-cond_type    = 'RB00'.
                wa_pocond-currency     = 'BRL'.
                wa_pocond-cond_value   = wa_conditions-cond_price.
                wa_pocond-change_id    = 'U'.
                APPEND wa_pocond TO ti_pocond.
                CLEAR wa_pocond.

                wa_pocondx-itm_number    = wa_ekpo-ebelp.
                wa_pocondx-itm_numberx   = 'X'.
                wa_pocondx-cond_st_no    = '019'.
                wa_pocondx-condition_no  = wa_ekko-knumv.
                wa_pocondx-cond_type     = 'X'.
                wa_pocondx-cond_value    = 'X'.
                wa_pocondx-currency      = 'X'.
                wa_pocondx-change_id     = 'X'.
                APPEND wa_pocondx TO ti_pocondx.
                CLEAR wa_pocondx.

              ENDIF.
* Atualiza quantidade do pedido nas tabelas do PI
              wa_atualizar-po_qtd = 'X'.
            ENDIF.
*  Monta tabela para atualizar quantidade no PI
            wa_atualizar-zrecebimento = wa_lips-vbeln.
            wa_atualizar-zitem        = wa_lips-posnr.
            wa_atualizar-zmenge       = wa_int_aux-zmengecont.
            APPEND wa_atualizar TO ti_atualizar.
            CLEAR wa_atualizar.
* Popula tabela para saber o total ja atribuido
            wa_tot_atrib-recebimento = wa_int_aux-zrecebimento.
            wa_tot_atrib-matnr_forn  = wa_tot_pai-matnr_forn.
            wa_tot_atrib-qtd         = wa_int_aux-zmengecont.
            COLLECT wa_tot_atrib INTO ti_tot_atrib.
            CLEAR wa_tot_atrib.
          ENDIF.
******************************************************************************************
* Total Quantidade Enviada < Total Quantidade Recebida - Fim
******************************************************************************************
        ENDLOOP.

******************************************************************************************
* Tratamento para itens faltantes - Inicio
******************************************************************************************
* Verifica se existe item que foi enviado, mas nao retornou para excluir das tabelas do PI
        LOOP AT gt_itens ASSIGNING <item> WHERE zrecebimento = wa_recebimento-recebimento.
          READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10 WITH KEY zrecebimento = <item>-zrecebimento.
          CHECK sy-subrc IS INITIAL.
          READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                                 matnr = <item>-zmatnr.
          CHECK sy-subrc IS INITIAL.

          READ TABLE gt_tot_pai INTO wa_tot_pai WITH KEY vbeln      = <item>-zrecebimento
                                                         matnr_forn = wa_pai-matnr_forn BINARY SEARCH.

          CHECK sy-subrc IS INITIAL.
          IF wa_tot_pai-total_ret IS NOT INITIAL. "AND
*           ( wa_tot_pai-total_orig = wa_tot_pai-total_ret OR
*            wa_tot_pai-total_orig < wa_tot_pai-total_ret ).
*          wa_excluir-zrecebimento = <item>-zrecebimento.
            CLEAR wa_lips.
            READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real
                                                     matnr = <item>-zmatnr BINARY SEARCH.
            wa_excluir-zrecebimento = wa_recebimento-receb_real.
            wa_excluir-zitem        = wa_lips-posnr.
            wa_excluir-zmenge       = <item>-zmenge.
            APPEND wa_excluir TO ti_excluir.
            CLEAR wa_excluir.
* Se o total do retorno estiver zerado, significa que foi um item a nivel de filho que não retornou
          ELSEIF wa_tot_pai-total_ret IS INITIAL.
* Le tabela LIPS para saber Pedido e Item
            READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real
                                                     matnr = <item>-zmatnr BINARY SEARCH.
            CHECK sy-subrc IS INITIAL.
* Le EKPO para verificar quantidade do Item no Pedido
            READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel
                                                     ebelp = wa_lips-vgpos BINARY SEARCH.
            CHECK sy-subrc IS INITIAL.
            wa_dif-nfenum = wa_recebimento-znfenum.
            wa_dif-serie  = wa_recebimento-zseries.
            wa_dif-cnpj   = wa_recebimento-zcnpj.
            wa_dif-ebeln = wa_ekpo-ebeln.
            wa_dif-matnr = wa_ekpo-matnr.
            wa_dif-menge = <item>-zmenge.
            wa_dif-werks = wa_ekpo-werks.
            wa_dif-lgort = wa_ekpo-lgort.
            APPEND wa_dif TO ti_dif.
            CLEAR wa_dif.
*  Monta tabela para atualizar quantidade no PI
            wa_atualizar-zrecebimento = wa_lips-vbeln.
            wa_atualizar-zitem        = wa_lips-posnr.
            wa_atualizar-zmenge       = <item>-zmenge.
            APPEND wa_atualizar TO ti_atualizar.
            CLEAR wa_atualizar.
* Popula tabela para saber o total ja atribuido
            wa_tot_atrib-recebimento = wa_recebimento-recebimento.
            wa_tot_atrib-matnr_forn  = wa_tot_pai-matnr_forn.
            wa_tot_atrib-qtd         = <item>-zmenge.
            COLLECT wa_tot_atrib INTO ti_tot_atrib.
            CLEAR wa_tot_atrib.
          ENDIF.
        ENDLOOP.
******************************************************************************************
* Tratamento para itens faltantes - Fim
******************************************************************************************

******************************************************************************************
* Tratamento para itens a mais - Inicio
******************************************************************************************
        PERFORM item_mais.
******************************************************************************************
* Tratamento para itens a mais - Fim
******************************************************************************************

* Verifica se recebimento foi completo
        CLEAR: vl_soma_atrib, vl_soma_qtd.
        LOOP AT ti_tot_atrib INTO wa_tot_atrib WHERE recebimento = wa_recebimento-recebimento.
          vl_soma_atrib = vl_soma_atrib + wa_tot_atrib-qtd.
        ENDLOOP.

        LOOP AT gt_tot_pai INTO wa_tot_pai WHERE vbeln = wa_recebimento-recebimento.
          vl_soma_qtd = vl_soma_qtd + wa_tot_pai-total_orig.
        ENDLOOP.

****      IF vl_soma_atrib <> vl_soma_qtd.
****        READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real.
****        IF sy-subrc IS INITIAL.
****          REFRESH: ti_dif[].
****        ENDIF.
****        REFRESH: ti_poitem[], ti_poitemx[], ti_pocond_atu[].
****        DELETE: ti_atualizar   WHERE zrecebimento = wa_recebimento-receb_real,
****                ti_excluir     WHERE zrecebimento = wa_recebimento-receb_real,
****                ti_incluir     WHERE zrecebimento = wa_recebimento-receb_real,
****                gt_recebimento WHERE receb_real   = wa_recebimento-receb_real.
****        CLEAR vl_purchaseorder.
****      ENDIF.


        IF ti_dif[] IS NOT INITIAL.
          MODIFY ztbnfe011 FROM TABLE ti_dif.
          COMMIT WORK AND WAIT.
        ENDIF.

      ELSE.
******************************************************************************************
* Processo de lote - Inicio
******************************************************************************************
        PERFORM processo_lote.
        IF ti_dif[] IS NOT INITIAL.
          MODIFY ztbnfe011 FROM TABLE ti_dif.
          COMMIT WORK AND WAIT.
        ENDIF.
******************************************************************************************
* Processo de lote - Fim
******************************************************************************************
      ENDIF.

* Executa BAPI para alterar Pedido
      IF vl_purchaseorder IS NOT INITIAL.

        CLEAR: wa_poheader,
               wa_poheaderx,
               vl_unsez.

        " Busca requisitante do pedido
        SELECT SINGLE unsez INTO vl_unsez FROM ekko
                            WHERE ebeln = vl_purchaseorder.

        IF vl_unsez IS INITIAL.
          vl_unsez = 'X'.
        ELSE.
          CLEAR vl_unsez.
        ENDIF.

        " Limpa tabela de retorno
        REFRESH ti_return[].
        " Atualiza requisitante do pedido
        wa_poheader-our_ref  = vl_unsez.
        wa_poheaderx-our_ref = 'X'.

        IF NOT vl_contract IS INITIAL.
          READ TABLE ti_ekko_bo INTO wa_ekko_bo WITH KEY ebeln = vl_contract.
          IF sy-subrc EQ 0.
            imp_header-number     = vl_contract.
            imp_header-acum_value = wa_ekko_bo-ktwrt.

            imp_header-number      = vl_contract.
            imp_headerx-acum_value = 'X'.
          ENDIF.


          wa_poheader-agreement = vl_contract.
          wa_poheaderx-agreement = 'X'.

          " Bapi para atualização do contrato
          CALL FUNCTION 'BAPI_CONTRACT_CHANGE'
            EXPORTING
              purchasingdocument = vl_contract
              header             = imp_header
              headerx            = imp_headerx
            IMPORTING
              exp_header         = exp_header
            TABLES
              item               = ti_item_bo
              itemx              = ti_itemx_bo
              return             = ti_return.

          READ TABLE ti_return WITH KEY type = c_e TRANSPORTING NO FIELDS. " +0002
          IF sy-subrc NE 0.
            " Grava dados do contrato
            CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'         " +0002
              EXPORTING                                     " +0002
                wait = 'X'.
          ENDIF.
          REFRESH ti_return.
        ENDIF.

        " Bapi para atualização do pedido de compra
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

*        READ TABLE ti_return INTO wa_return WITH KEY type = 'E'.                 " -0002
*        IF sy-subrc IS NOT INITIAL.                                              " -0002
*          CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'                                " -0002
*            EXPORTING                                                            " -0002
*              wait = 'X'.                                                        " -0002
*
** Executa BAPI para atualizar Desconto e Frete se necessario                     " -0002
*          CHECK ti_pocond_atu[] IS NOT INITIAL.                                  " -0002
*
*          REFRESH ti_return[].                                                   " -0002
*
*          CLEAR: wa_poheader,                                                    " -0002
*                 wa_poheaderx,                                                   " -0002
*                 vl_unsez.                                                       " -0002
*
*          SELECT SINGLE unsez                                                    " -0002
*          INTO vl_unsez                                                          " -0002
*          FROM ekko                                                              " -0002
*          WHERE ebeln = vl_purchaseorder.                                        " -0002
*
*          IF vl_unsez IS INITIAL.                                                " -0002
*            vl_unsez = 'X'.                                                      " -0002
*          ELSE.                                                                  " -0002
*            CLEAR vl_unsez.                                                      " -0002
*          ENDIF.                                                                 " -0002
*
*          wa_poheader-our_ref  = vl_unsez.                                       " -0002
*          wa_poheaderx-our_ref = 'X'.                                            " -0002
*
*          CALL FUNCTION 'BAPI_PO_CHANGE'                                         " -0002
*            EXPORTING                                                            " -0002
*              purchaseorder = vl_purchaseorder                                   " -0002
*              poheader      = wa_poheader                                        " -0002
*              poheaderx     = wa_poheaderx                                       " -0002
*            TABLES                                                               " -0002
*              return        = ti_return                                          " -0002
*              pocond        = ti_pocond_atu                                      " -0002
*              pocondx       = ti_pocondx_atu.                                    " -0002
*
*          READ TABLE ti_return INTO wa_return WITH KEY type = 'E'.               " -0002
*          IF sy-subrc IS NOT INITIAL.                                            " -0002
*            CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'                              " -0002
*              EXPORTING                                                          " -0002
*                wait = 'X'.                                                      " -0002
*          ENDIF.                                                                 " -0002
*        ENDIF.                                                                   " -0002

        IF ti_return[] IS INITIAL.                          " +0002
          " Grava dados do Pedido de compra                 " +0002
          CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'           " +0002
            EXPORTING                                       " +0002
              wait = 'X'.                                   " +0002

          IF NOT ti_pocond_atu[]  IS INITIAL AND            " +0002
             NOT ti_pocondx_atu[] IS INITIAL.               " +0002

            " Limpa tabela de retorno
            REFRESH ti_return[].                            " +0002
            wa_poheader-our_ref  = vl_unsez.                " +0002
            wa_poheaderx-our_ref = 'X'.                     " +0002

            " Atualiza dados do pedido de compra Desconto e Frete
            CALL FUNCTION 'BAPI_PO_CHANGE'                  " +0002
              EXPORTING                                     " +0002
                purchaseorder = vl_purchaseorder            " +0002
                poheader      = wa_poheader                 " +0002
                poheaderx     = wa_poheaderx                " +0002
              TABLES                                        " +0002
                return        = ti_return                   " +0002
                pocond        = ti_pocond_atu               " +0002
                pocondx       = ti_pocondx_atu.             " +0002

            IF ti_return[] IS INITIAL.                      " +0002
              " Efetua gravação dos dados do pedido de compra " +0002
              CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'       " +0002
                EXPORTING                                   " +0002
                  wait = 'X'.                               " +0002
            ELSE.                                           " +0002
              READ TABLE ti_return WITH KEY type = c_e TRANSPORTING NO FIELDS. " +0002
              IF sy-subrc IS INITIAL.                       " +0002
                " RollBack                                  " +0002
                CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.  " +0002
                CLEAR vl_msg_erro.                          " +0002
                " Grava dados de erro do retorno da BAPI         " +0002
                PERFORM f_grava_log_ztbnfe026 USING wa_recebimento-receb_real " +0002
                                                    ti_return " +0002
                                                    vl_msg_erro. " +0002
                IF vl_msg_erro EQ abap_true.                " +0002
                  DELETE gt_recebimento INDEX vl_tabix.     " +0002
                  CONTINUE.                                 " +0002
                ENDIF.                                      " +0002
              ELSE.                                         " +0002
                " Efetua gravação dos dados do pedido de compra
                CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'     " +0002
                  EXPORTING                                 " +0002
                    wait = 'X'.                             " +0002
              ENDIF.                                        " +0002
            ENDIF.                                          " +0002
          ENDIF.                                            " +0002
        ELSE.                                               " +0002
          READ TABLE ti_return WITH KEY type = c_e TRANSPORTING NO FIELDS. " +0002
          IF sy-subrc EQ 0.                                 " +0002
            " RollBack
            CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.      " +0002
            CLEAR vl_msg_erro.                              " +0002
            " Grava dados de erro do retorno da BAPI         " +0002
            PERFORM f_grava_log_ztbnfe026 USING wa_recebimento-receb_real " +0002
                                                ti_return   " +0002
                                                vl_msg_erro. " +0002
            IF vl_msg_erro EQ abap_true.                    " +0002
              DELETE gt_recebimento INDEX vl_tabix.         " +0002
              CONTINUE.                                     " +0002
            ENDIF.                                          " +0002
          ELSE.                                             " +0002
            " Grava dados do Pedido de compra
            CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'         " +0002
              EXPORTING                                     " +0002
                wait = 'X'.                                 " +0002

            IF NOT ti_pocond_atu[]  IS INITIAL AND          " +0002
               NOT ti_pocondx_atu[] IS INITIAL.             " +0002

              " Limpa tabela de retorno
              REFRESH ti_return[].                          " +0002
              wa_poheader-our_ref  = vl_unsez.              " +0002
              wa_poheaderx-our_ref = 'X'.                   " +0002

              " Atualiza dados do pedido de compra Desconto e Frete
              CALL FUNCTION 'BAPI_PO_CHANGE'                " +0002
                EXPORTING                                   " +0002
                  purchaseorder = vl_purchaseorder          " +0002
                  poheader      = wa_poheader               " +0002
                  poheaderx     = wa_poheaderx              " +0002
                TABLES                                      " +0002
                  return        = ti_return                 " +0002
                  pocond        = ti_pocond_atu             " +0002
                  pocondx       = ti_pocondx_atu.           " +0002

              IF ti_return[] IS INITIAL.                    " +0002
                " Efetua gravação dos dados do pedido de compra " +0002
                CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'     " +0002
                  EXPORTING                                 " +0002
                    wait = 'X'.                             " +0002
              ELSE.                                         " +0002
                READ TABLE ti_return WITH KEY type = c_e TRANSPORTING NO FIELDS. " +0002
                IF sy-subrc IS INITIAL.                     " +0002
                  " RollBack                                  " +0002
                  CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'. " +0002
                  CLEAR vl_msg_erro.                        " +0002
                  " Grava dados de erro do retorno da BAPI         " +0002
                  PERFORM f_grava_log_ztbnfe026 USING wa_recebimento-receb_real " +0002
                                                      ti_return " +0002
                                                      vl_msg_erro. " +0002
                  IF vl_msg_erro EQ abap_true.              " +0002
                    DELETE gt_recebimento INDEX vl_tabix.   " +0002
                    CONTINUE.                               " +0002
                  ENDIF.                                    " +0002
                ELSE.                                       " +0002
                  " Efetua gravação dos dados do pedido de compra
                  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'   " +0002
                    EXPORTING                               " +0002
                      wait = 'X'.                           " +0002
                ENDIF.                                      " +0002
              ENDIF.                                        " +0002
            ENDIF.                                          " +0002
          ENDIF.                                            " +0002
        ENDIF.                                              " +0002
      ENDIF.

    ENDLOOP.

    IF gt_recebimento[] IS NOT INITIAL.

      LOOP AT gt_recebimento INTO wa_recebimento.
        wa_recebimento_real-recebimento = wa_recebimento-receb_real.
        APPEND wa_recebimento_real TO gt_recebimento_real.
      ENDLOOP.

* Atualiza Fluxo no PI
      CALL FUNCTION 'ZFNFE002'
        DESTINATION vl_destino
        TABLES
          t_recebimento = gt_recebimento_real
          t_atualizar   = ti_atualizar
          t_excluir     = ti_excluir
          t_incluir     = ti_incluir.

      LOOP AT gt_recebimento INTO wa_recebimento.
* Atualiza apenas se encontrar registro na tabela que foi enviada ao GRC, se nao encontrar, significa que houve um erro no GRC, portanto, nao atualiza
* o recebimento no WIS
        READ TABLE gt_recebimento_real INTO wa_recebimento_real WITH KEY recebimento = wa_recebimento-receb_real.
        CHECK sy-subrc IS INITIAL.
        UPDATE zimprecebheader SET zstatusretornosap = 'X'
                               WHERE zrecebimento    = wa_recebimento-recebimento.

        wa_atu_wis_ob-zrecebimento = wa_recebimento-recebimento.
        go_wis->update_wis_ob( output_wis_ob = wa_atu_wis_ob ).

      ENDLOOP.

    ENDIF.
  ENDIF.


* Libera Bloqueio
  LOOP AT gt_hd ASSIGNING <hd>.
    CALL FUNCTION 'DEQUEUE_EZIMPRECEBHEADER'
      EXPORTING
        mode_zimprecebheader = 'E'
        mandt                = sy-mandt
        zrecebimento         = <hd>-zrecebimento.
  ENDLOOP.

  LOOP AT gt_hd_nfe10 ASSIGNING <hd>.
    CALL FUNCTION 'DEQUEUE_EZIMPRECEBHEADER'
      EXPORTING
        mode_zimprecebheader = 'E'
        mandt                = sy-mandt
        zrecebimento         = <hd>-zrecebimento.
  ENDLOOP.


*&---------------------------------------------------------------------*
*&      Form  INCLUIR_BDC
*&---------------------------------------------------------------------*
FORM incluir_item USING p_vbeln TYPE vbeln
                        p_posnr TYPE posnr
                        p_menge TYPE menge_d.

  DATA lv_menge TYPE char15.

  IF gt_bdc[] IS INITIAL.
    PERFORM bdc USING: 'SAPMV50A' '4104' space        space,
                       space      space  'BDC_OKCODE' '/00',
                       space      space  'LIKP-VBELN' p_vbeln.
  ENDIF.

  WRITE p_menge TO lv_menge NO-GROUPING DECIMALS 2.
  PERFORM bdc USING: 'SAPMV50A' '1000' space        space,
                     space      space  'BDC_OKCODE' '=POPO_T',

                     'SAPMV50A' '0111' space         space,
                     space      space  'BDC_OKCODE'  '=WEIT',
                     space      space  'RV50A-POSNR' p_posnr,

                     'SAPMV50A' '1000' space               space,
                     space      space  'BDC_OKCODE'        '/00',
                     space      space  'LIPSD-G_LFIMG(01)' lv_menge.

ENDFORM.                    " INCLUIR_BDC

*&---------------------------------------------------------------------*
*&      Form  BDC
*&---------------------------------------------------------------------*
FORM bdc USING p_prog
               p_tela
               p_field
               p_value.

  FIELD-SYMBOLS <bdc> TYPE bdcdata.

  APPEND INITIAL LINE TO gt_bdc ASSIGNING <bdc>.
  IF p_prog IS INITIAL.
    <bdc>-fnam = p_field.
    <bdc>-fval = p_value.
  ELSE.

    <bdc>-program  = p_prog.
    <bdc>-dynpro   = p_tela.
    <bdc>-dynbegin = 'X'.
  ENDIF.
ENDFORM.                    " BDC

*** 0001 - Início
*&---------------------------------------------------------------------*
*&      Form  AJUSTAR_GANHOS
*&---------------------------------------------------------------------*
FORM ajustar_ganhos.

  DATA: ls_header TYPE bapi2017_gm_head_01,
        ls_code   TYPE bapi2017_gm_code,
        lt_item_p TYPE TABLE OF bapi2017_gm_item_create,
        lt_item_g TYPE TABLE OF bapi2017_gm_item_create,
        lt_ret    TYPE TABLE OF bapiret2,
        lv_ebeln  TYPE ebeln,
        lv_werks  TYPE ewerk.
  FIELD-SYMBOLS: <itm> TYPE bapi2017_gm_item_create,
                 <ret> TYPE bapiret2.

* Montar informações de cabeçalho.
  ls_header-pstng_date = sy-datum.
  ls_header-doc_date   = sy-datum.

  ls_code-gm_code = '05'. "MB1C

* Montar catálogo de ítens.
  LOOP AT gt_diff ASSIGNING <diff>.
    IF lv_ebeln IS INITIAL.
*     Ler centro para movimentação
      SELECT ebeln FROM ekes
        INTO lv_ebeln
        UP TO 1 ROWS
        WHERE vbeln = <diff>-zrecebimento.
      ENDSELECT.
      CHECK sy-subrc = 0.

      SELECT werks FROM ekpo
        INTO lv_werks
        UP TO 1 ROWS
        WHERE ebeln = lv_ebeln.
      ENDSELECT.
    ENDIF.

    IF <diff>-zmenge > 0. "Ganhos
      APPEND INITIAL LINE TO lt_item_g ASSIGNING <itm>.
      <itm>-move_type = '701'. "Ganhos
      <itm>-entry_qnt = <diff>-zmenge.

    ELSE. "Perdas
      APPEND INITIAL LINE TO lt_item_p ASSIGNING <itm>.
      <itm>-move_type = '702'. "Perdas
      <itm>-entry_qnt = <diff>-zmenge * -1.
    ENDIF.

    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input  = <diff>-zmatnr
      IMPORTING
        output = <itm>-material.
    <itm>-plant    = lv_werks.
    <itm>-stge_loc = 'DEIM'.

    AT END OF zrecebimento.
      CONCATENATE 'Ajuste est.' <diff>-zrecebimento INTO ls_header-header_txt SEPARATED BY space.
    ENDAT.
  ENDLOOP.

  IF LINES( lt_item_g ) > 0.
    CALL FUNCTION 'BAPI_GOODSMVT_CREATE'
      EXPORTING
        goodsmvt_header = ls_header
        goodsmvt_code   = ls_code
      TABLES
        goodsmvt_item   = lt_item_g
        return          = lt_ret.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = 'X'.
  ENDIF.

  IF LINES( lt_item_p ) > 0.
    CALL FUNCTION 'BAPI_GOODSMVT_CREATE'
      EXPORTING
        goodsmvt_header = ls_header
        goodsmvt_code   = ls_code
      TABLES
        goodsmvt_item   = lt_item_p
        return          = lt_ret.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = 'X'.
  ENDIF.
ENDFORM.                    " AJUSTAR_GANHOS
*** 0001 - fim

*======================================================================*
*&      Form  ATUALIZA_ZIMPRECEBITEM                                   *
*======================================================================*
* Descrição: Atualiza tabela de zimprecebitem com a quantidade contada *
*            e a data de venvimento do lote.                           *
*======================================================================*
FORM atualiza_zimprecebitem .
  DATA: wa_int   TYPE zimprecebitem,
        vl_matnr TYPE mara-matnr.

  LOOP AT gt_int INTO wa_int.

    CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
      EXPORTING
        input        = wa_int-zmatnr
      IMPORTING
        output       = vl_matnr
      EXCEPTIONS
        length_error = 1
        OTHERS       = 2.

    UPDATE zimprecebitem
    SET: zmengecont = wa_int-zmengecont
         dval       = wa_int-dval
         dt_addrow  = wa_int-dt_addrow
    WHERE zrecebimento = wa_int-zrecebimento AND
*          zitem        = wa_int-zitem        AND
          zmatnr       = wa_int-zmatnr       AND
          nlote        = wa_int-nlote.

    IF sy-subrc IS NOT INITIAL.
      CLEAR wa_int-zmenge.
      SELECT SINGLE meins
      INTO wa_int-zmeins
      FROM mara
      WHERE matnr = vl_matnr.

      MODIFY zimprecebitem FROM wa_int.
    ENDIF.

    READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = <hd>-zcnpj
                                           matnr = vl_matnr.
    IF sy-subrc IS NOT INITIAL.
*      CLEAR: wa_pai, vl_matnr_forn, vl_split1, vl_split2, vl_split3. " -0003
      CLEAR: wa_pai, vl_matnr_forn, vl_split1, vl_split2, vl_split3, vl_split4. " +0003
      wa_pai-stcd1      = <hd>-zcnpj.
      wa_pai-matnr      = vl_matnr.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_OUTPUT'
        EXPORTING
          input  = vl_matnr
        IMPORTING
          output = vl_matnr_forn.
*      SPLIT vl_matnr_forn AT '-' INTO vl_split1 vl_split2 vl_split3.           " -0003
*      CONCATENATE vl_split1 vl_split2 INTO wa_pai-matnr_forn SEPARATED BY '-'. " -0003
      SPLIT vl_matnr_forn AT '-' INTO vl_split1 vl_split2 vl_split3 vl_split4. " +0003
      CONCATENATE vl_split1 vl_split2 vl_split3 INTO wa_pai-matnr_forn " +0003
                                                     SEPARATED BY '-'. " +0003
      APPEND wa_pai TO gt_pai.
    ENDIF.

  ENDLOOP.

  COMMIT WORK.

  SORT gt_pai BY stcd1 matnr matnr_forn.

ENDFORM.                    " ATUALIZA_ZIMPRECEBITEM
*&---------------------------------------------------------------------*
*&      Form ITEM_MAIS
*&---------------------------------------------------------------------*
FORM item_mais .
  DATA: wa_ztbnfe009 TYPE ztbnfe009,
        vl_perc_red  TYPE ztbnfe009-perc_red.

******************************************************************************************
* Tratamento para Itens que vieram a mais - Inicio
******************************************************************************************
*  REFRESH: ti_return[], ti_poitem[], ti_pocond[].
  CLEAR: wa_return, wa_poitem, wa_pocond, vl_ebelp.

  SORT: gt_ekpo      BY ebeln ASCENDING ebelp DESCENDING,
        gt_item_mais BY zrecebimento matnr_forn zmenge ASCENDING.
**** Os itens a mais serão atribuidos apenas se existir um outro item já atribuido que for do mesmo material fornecedor dele e
**** Existir quantidade disponível
* Primeiro executa logica para Itens que vieram a mais, mas já existem no pedido, então, apenas atualiza quantidade e valores das condições
  gt_ultimo_item_mais[] = gt_item_mais[].
  DELETE gt_ultimo_item_mais WHERE zrecebimento <> wa_recebimento-recebimento.

  LOOP AT gt_item_mais INTO wa_item_mais WHERE zrecebimento = wa_recebimento-recebimento.
* Le tabela gt_pai para saber material pai
    READ TABLE gt_pai INTO wa_pai WITH KEY matnr = wa_item_mais-zmatnr.
    CHECK sy-subrc IS INITIAL.
* Le tabela de total dos itens pai
    READ TABLE gt_tot_pai INTO wa_tot_pai WITH KEY vbeln      = wa_item_mais-zrecebimento
                                                   matnr_forn = wa_pai-matnr_forn.
    CHECK sy-subrc IS INITIAL.
* Le tabela que contem os totais ja atribuidos
    CLEAR wa_tot_atrib.
    READ TABLE ti_tot_atrib INTO wa_tot_atrib WITH KEY recebimento = wa_item_mais-zrecebimento
                                                       matnr_forn  = wa_pai-matnr_forn.
    IF sy-subrc IS NOT INITIAL.
      wa_tot_atrib-recebimento = wa_item_mais-zrecebimento.
      wa_tot_atrib-matnr_forn  = wa_pai-matnr_forn.
      APPEND wa_tot_atrib TO ti_tot_atrib.
    ENDIF.

    READ TABLE gt_ultimo_item_mais INTO wa_ultimo_item_mais WITH KEY matnr_forn = wa_pai-matnr_forn.
    IF sy-subrc IS INITIAL.
      DELETE gt_ultimo_item_mais INDEX sy-tabix.
    ENDIF.
******************************************************************************************
* Total Quantidade Enviada = Total Quantidade Recebida - Inicio
******************************************************************************************
    IF wa_tot_pai-total_orig = wa_tot_pai-total_ret.
      READ TABLE gt_ekpo INTO wa_ekpo WITH KEY matnr = wa_item_mais-zmatnr.
* Material já consta no pedido, atualiza Quantidade, PBXX, RB00 e ZDSP com base em algum item que ja tenha sido enviado e esteja com as
* quantidades e valores atualizados e pertença ao mesmo material do fornecedor
      IF sy-subrc IS INITIAL.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln BINARY SEARCH.
        CHECK sy-subrc IS INITIAL.
* Le material PAI
        READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10 WITH KEY zrecebimento = wa_item_mais-zrecebimento.
        CHECK sy-subrc IS INITIAL.
        READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                               matnr = wa_ekpo-matnr.
        CHECK sy-subrc IS INITIAL.
        vl_matnr_forn = wa_pai-matnr_forn.
* Le qualquer material do mesmo pai que já foi enviado ao WIS, o que significa que este material já está com os valores calculados corretamente
* e servirá como base para alterar o item que não havia sido enviado antes
        CLEAR wa_itens_aux.
        LOOP AT gt_pai INTO wa_pai WHERE stcd1      = wa_hd_nfe10-zcnpj AND
                                         matnr_forn = vl_matnr_forn.
          READ TABLE gt_itens_aux INTO wa_itens_aux WITH KEY zrecebimento = wa_recebimento-recebimento
                                                             zmatnr       = wa_pai-matnr BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            EXIT.
          ENDIF.
        ENDLOOP.

        CHECK wa_itens_aux IS NOT INITIAL.

        READ TABLE gt_ekpo INTO wa_ekpo_base WITH KEY ebeln = wa_ekpo-ebeln
                                                      matnr = wa_itens_aux-zmatnr.

        CHECK sy-subrc IS INITIAL.

        vl_purchaseorder = wa_ekpo_base-ebeln.

* Altera IVA e Origem do Material
        wa_poitem-po_item  = wa_ekpo-ebelp.
        SELECT SINGLE mwskz j_1bmatorg
        INTO (wa_poitem-tax_code, wa_poitem-mat_origin)
        FROM ekpo
        WHERE ebeln = wa_ekpo_base-ebeln AND
              ebelp = wa_ekpo_base-ebelp.

        wa_poitemx-po_item    = wa_ekpo-ebelp.
        wa_poitemx-tax_code   = 'X'.
        wa_poitemx-mat_origin = 'X'.
* Altera quantidade apenas se no pedido for menor do que o retorno
        CLEAR: wa_eket, vl_menge.
        READ TABLE ti_eket INTO wa_eket WITH KEY ebeln = wa_ekpo-ebeln
                                                 ebelp = wa_ekpo-ebelp.

        vl_menge = wa_item_mais-zmenge + wa_eket-wemng.

        IF wa_ekpo-menge < wa_item_mais-zmenge.
          wa_poitem-quantity = vl_menge.
          wa_poitemx-quantity   = 'X'.
        ELSE.
          vl_menge = wa_eket-menge.
        ENDIF.
* Chave de confirmação
        wa_poitem-conf_ctrl  = '0004'.
        wa_poitemx-conf_ctrl  = 'X'.
        APPEND wa_poitem TO ti_poitem.
        CLEAR wa_poitem.
        APPEND wa_poitemx TO ti_poitemx.
        CLEAR wa_poitemx.

        REFRESH: et_conditions[], return[].

* Monta tabela de inclusão para o PI
        wa_incluir-zrecebimento = wa_recebimento-receb_real.
        wa_incluir-matnr_forn   = vl_matnr_forn.
        wa_incluir-qtd_pedido   = vl_menge.
        wa_incluir-qtd_wis      = wa_item_mais-zmenge.
        wa_incluir-ebeln        = wa_ekpo-ebeln.
        wa_incluir-ebelp        = wa_ekpo-ebelp.
        wa_incluir-matnr        = wa_ekpo-matnr.

        CLEAR wa_ztbnfe009.
        SELECT SINGLE *
        INTO wa_ztbnfe009
        FROM ztbnfe009
        WHERE ebeln = wa_ekpo_base-ebeln AND
              ebelp = wa_ekpo_base-ebelp.

        CLEAR vl_perc_red.
        CALL FUNCTION 'ZFNFE002'
          EXPORTING
            i_ebeln    = wa_ekpo_base-ebeln
            i_ebelp    = wa_ekpo_base-ebelp
          IMPORTING
            e_perc_red = vl_perc_red.

        wa_ztbnfe009-ebelp    = wa_ekpo-ebelp.
        wa_ztbnfe009-perc_red = vl_perc_red.
        MODIFY ztbnfe009 FROM wa_ztbnfe009.
        CLEAR wa_ztbnfe009.

        APPEND wa_incluir TO ti_incluir.
        CLEAR wa_incluir.

        " Busca condições a nível de item do pedido de compra
        CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
          EXPORTING
            if_po_number  = wa_ekpo_base-ebeln
            if_po_item    = wa_ekpo_base-ebelp
            if_amount     = vl_menge
          TABLES
            et_conditions = et_conditions
            return        = return.

* Verifica Desconto
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = wa_ekpo-ebelp.
          wa_pocond-cond_st_no   = '010'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'RB00'.
          wa_pocond-currency     = 'BRL'.
          IF wa_conditions-cond_price > 0.
            wa_conditions-cond_price = wa_conditions-cond_price * -1.
          ENDIF.
          wa_pocond-cond_value   = wa_conditions-cond_price.
* Verifica se condição já existia ou se terá q ser incluida
          READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                   kposn = wa_ekpo-ebelp
                                                   kschl = 'RB00' BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            wa_pocond-change_id = 'U'.
          ELSE.
            wa_pocond-change_id = 'I'.
          ENDIF.

          APPEND wa_pocond TO ti_pocond.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = wa_ekpo-ebelp.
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
* Verifica Frete
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = wa_ekpo-ebelp.
          wa_pocond-cond_st_no   = '019'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'RB00'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = wa_conditions-cond_price.
* Verifica se condição já existia ou se terá q ser incluida
          READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                   kposn = wa_ekpo-ebelp
                                                   kschl = 'ZDSP' BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            wa_pocond-change_id = 'U'.
          ELSE.
            wa_pocond-change_id = 'I'.
          ENDIF.
          APPEND wa_pocond TO ti_pocond.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = wa_ekpo-ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '019'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND wa_pocondx TO ti_pocondx.
          CLEAR wa_pocondx.
        ENDIF.

* Atualiza PBXX
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'PBXX'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = wa_ekpo-ebelp.
          wa_pocond-cond_st_no   = '001'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'PBXX'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = wa_conditions-cond_value.
* Verifica se condição já existia ou se terá q ser incluida
          READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                   kposn = wa_ekpo-ebelp
                                                   kschl = 'PBXX' BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            wa_pocond-change_id = 'U'.
          ELSE.
            wa_pocond-change_id = 'I'.
          ENDIF.
          APPEND wa_pocond TO ti_pocond.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = wa_ekpo-ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '001'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND wa_pocondx TO ti_pocondx.
          CLEAR wa_pocondx.
        ENDIF.
* Material não consta no pedido
* Quando o material não consta no pedido, entao procurar dentro do pedido um material do mesmo pai para pegar o valores e replicar
      ELSE.
* Leitura na LIPS para selecionar Numero do pedido
*        READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-recebimento.
        READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real.
        CHECK sy-subrc IS INITIAL.
* Le primeiro item na tabela EKPO que ja vai estar ordenada pelo maior item, para saber qual o proximo que sera adicionado
        READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel.
        CHECK sy-subrc IS INITIAL.

        IF vl_ebelp IS INITIAL.
          SELECT MAX( ebelp )
          INTO vl_ebelp
          FROM ekpo
          WHERE ebeln = wa_lips-vgbel.
        ENDIF.

        vl_ebelp = vl_ebelp + 10.

        CLEAR wa_ekko.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln BINARY SEARCH.

* Le material PAI
        READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10 WITH KEY zrecebimento = wa_recebimento-recebimento.
        CHECK sy-subrc IS INITIAL.
        READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                               matnr = wa_item_mais-zmatnr.
        CHECK sy-subrc IS INITIAL.
        vl_matnr_forn = wa_pai-matnr_forn.
* Le qualquer material do mesmo pai que já foi enviado ao WIS, o que significa que este material já está com os valores calculados corretamente
* e servirá como base para alterar o item que não havia sido enviado antes
        CLEAR wa_itens_aux.
        LOOP AT gt_pai INTO wa_pai WHERE stcd1      = wa_hd_nfe10-zcnpj AND
                                         matnr_forn = vl_matnr_forn.
          READ TABLE gt_itens_aux INTO wa_itens_aux WITH KEY zrecebimento = wa_recebimento-recebimento
                                                             zmatnr       = wa_pai-matnr BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            EXIT.
          ENDIF.
        ENDLOOP.

        CHECK wa_itens_aux IS NOT INITIAL.

        READ TABLE gt_ekpo INTO wa_ekpo_base WITH KEY ebeln = wa_ekpo-ebeln
                                                      matnr = wa_itens_aux-zmatnr.

        CHECK sy-subrc IS INITIAL.

        vl_purchaseorder = wa_ekpo_base-ebeln.

* Monta tabela de inclusão para o PI
        wa_incluir-zrecebimento = wa_recebimento-receb_real.
        wa_incluir-matnr_forn   = vl_matnr_forn.
        wa_incluir-qtd_pedido   = wa_item_mais-zmenge.
        wa_incluir-qtd_wis      = wa_item_mais-zmenge.
        wa_incluir-ebeln        = wa_ekpo_base-ebeln.
        wa_incluir-ebelp        = vl_ebelp.
        wa_incluir-matnr        = wa_item_mais-zmatnr.

        CLEAR wa_ztbnfe009.
        SELECT SINGLE *
        INTO wa_ztbnfe009
        FROM ztbnfe009
        WHERE ebeln = wa_ekpo_base-ebeln AND
              ebelp = wa_ekpo_base-ebelp.

        CLEAR vl_perc_red.
        CALL FUNCTION 'ZFNFE002'
          EXPORTING
            i_ebeln    = wa_ekpo_base-ebeln
            i_ebelp    = wa_ekpo_base-ebelp
          IMPORTING
            e_perc_red = vl_perc_red.

        wa_ztbnfe009-ebelp    = vl_ebelp.
        wa_ztbnfe009-perc_red = vl_perc_red.
        MODIFY ztbnfe009 FROM wa_ztbnfe009.
        CLEAR wa_ztbnfe009.

        APPEND wa_incluir TO ti_incluir.
        CLEAR wa_incluir.

        REFRESH: et_conditions[], return[].

        CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
          EXPORTING
            if_po_number  = wa_ekpo_base-ebeln
            if_po_item    = wa_ekpo_base-ebelp
            if_amount     = wa_item_mais-zmenge
          TABLES
            et_conditions = et_conditions
            return        = return.

        CLEAR wa_conditions.
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'PBXX'.

* Inclui Item, depois rodar a bapi novamente para atualizar as condições RB00 e ZDSP
        wa_poitem-po_item    = vl_ebelp.
        wa_poitem-material   = wa_item_mais-zmatnr.
        wa_poitem-ematerial  = wa_item_mais-zmatnr.
        wa_poitem-quantity   = wa_item_mais-zmenge.
        wa_poitem-net_price  = wa_conditions-cond_value.
        wa_poitem-price_unit = 10000.
        wa_poitem-plant      = wa_ekpo_base-werks.
        SELECT SINGLE mwskz lgort
        INTO (wa_poitem-tax_code, wa_poitem-stge_loc)
        FROM ekpo
        WHERE ebeln = wa_ekpo_base-ebeln AND
              ebelp = wa_ekpo_base-ebelp.
        wa_poitem-conf_ctrl  = '0004'.
        APPEND wa_poitem TO ti_poitem.
        CLEAR wa_poitem.

        wa_poitemx-po_item    = vl_ebelp.
        wa_poitemx-po_itemx   = 'X'.
        wa_poitemx-material   = 'X'.
        wa_poitemx-ematerial  = 'X'.
        wa_poitemx-plant      = 'X'.
        wa_poitemx-quantity   = 'X'.
        wa_poitemx-net_price  = 'X'.
        wa_poitemx-price_unit = 'X'.
        wa_poitemx-tax_code   = 'X'.
        wa_poitemx-conf_ctrl  = 'X'.
        wa_poitemx-stge_loc   = 'X'.
        APPEND wa_poitemx TO ti_poitemx.
        CLEAR wa_poitemx.

* Atualiza condição PBXX
        wa_pocond-itm_number   = vl_ebelp.
        wa_pocond-cond_st_no   = '001'.
        wa_pocond-condition_no = wa_ekko-knumv.
        wa_pocond-cond_type    = 'PBXX'.
        wa_pocond-currency     = 'BRL'.
        wa_pocond-cond_value   = wa_conditions-cond_value.
        wa_pocond-change_id = 'U'.
        APPEND: wa_pocond TO ti_pocond_atu.
        CLEAR wa_pocond.

        wa_pocondx-itm_number    = vl_ebelp.
        wa_pocondx-itm_numberx   = 'X'.
        wa_pocondx-cond_st_no    = '001'.
        wa_pocondx-condition_no  = wa_ekko-knumv.
        wa_pocondx-cond_type     = 'X'.
        wa_pocondx-cond_value    = 'X'.
        wa_pocondx-currency      = 'X'.
        wa_pocondx-change_id     = 'X'.
        APPEND: wa_pocondx TO ti_pocondx_atu.
        CLEAR wa_pocondx.

* Força Inclusão do Desconto e Frete mesmo que já pegue do registro info, pra depois da bapi, executar novamente alterando apenas Desconto e Frete

* Verifica Desconto
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = vl_ebelp.
          wa_pocond-cond_st_no   = '010'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'RB00'.
          wa_pocond-currency     = 'BRL'.
          IF wa_conditions-cond_price > 0.
            wa_conditions-cond_price = wa_conditions-cond_price * -1.
          ENDIF.
          wa_pocond-cond_value   = wa_conditions-cond_price.
          wa_pocond-change_id    = 'I'.
          APPEND: wa_pocond TO ti_pocond.
          wa_pocond-change_id = 'U'.
          APPEND: wa_pocond TO ti_pocond_atu.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = vl_ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '010'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND: wa_pocondx TO ti_pocondx,
                  wa_pocondx TO ti_pocondx_atu.
          CLEAR wa_pocondx.
        ENDIF.
* Verifica Frete
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = vl_ebelp.
          wa_pocond-cond_st_no   = '019'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'RB00'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = wa_conditions-cond_price.
          wa_pocond-change_id    = 'I'.
          APPEND wa_pocond TO ti_pocond.
          wa_pocond-change_id = 'U'.
          APPEND: wa_pocond TO ti_pocond_atu.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = vl_ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '019'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND: wa_pocondx TO ti_pocondx,
                  wa_pocondx TO ti_pocondx_atu.
          CLEAR wa_pocondx.
        ENDIF.

      ENDIF.
      wa_tot_atrib-recebimento = wa_recebimento-recebimento.
      wa_tot_atrib-matnr_forn  = wa_pai-matnr_forn.
      wa_tot_atrib-qtd         = wa_item_mais-zmenge.
      COLLECT wa_tot_atrib INTO ti_tot_atrib.
      CLEAR wa_tot_atrib.
    ENDIF.
******************************************************************************************
* Total Quantidade Enviada = Total Quantidade Recebida - Fim
******************************************************************************************

******************************************************************************************
* Total Quantidade Enviada > Total Quantidade Recebida - Inicio
******************************************************************************************
    IF wa_tot_pai-total_orig > wa_tot_pai-total_ret.
      CHECK wa_tot_atrib-qtd < wa_tot_pai-total_orig.
* Exclui item para saber quando chegar no ultimo item de um determinado pai
*      READ TABLE gt_ultimo_item INTO wa_ultimo_item WITH KEY matnr_forn = wa_pai-matnr_forn.
*      IF sy-subrc IS INITIAL.
*        DELETE gt_ultimo_item INDEX sy-tabix.
*      ENDIF.

      READ TABLE gt_ekpo INTO wa_ekpo WITH KEY matnr = wa_item_mais-zmatnr.
* Material já consta no pedido, atualiza Quantidade, PBXX, RB00 e ZDSP com base em algum item que ja tenha sido enviado e esteja com as
* quantidades e valores atualizados e pertença ao mesmo material do fornecedor
      IF sy-subrc IS INITIAL.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln BINARY SEARCH.
        CHECK sy-subrc IS INITIAL.
* Le material PAI
        READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10 WITH KEY zrecebimento = wa_item_mais-zrecebimento.
        CHECK sy-subrc IS INITIAL.
        READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                               matnr = wa_ekpo-matnr.
        CHECK sy-subrc IS INITIAL.
        vl_matnr_forn = wa_pai-matnr_forn.
* Le qualquer material do mesmo pai que já foi enviado ao WIS, o que significa que este material já está com os valores calculados corretamente
* e servirá como base para alterar o item que não havia sido enviado antes
        CLEAR wa_itens_aux.
        LOOP AT gt_pai INTO wa_pai WHERE stcd1      = wa_hd_nfe10-zcnpj AND
                                         matnr_forn = vl_matnr_forn.
          READ TABLE gt_itens_aux INTO wa_itens_aux WITH KEY zrecebimento = wa_recebimento-recebimento
                                                             zmatnr       = wa_pai-matnr BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            EXIT.
          ENDIF.
        ENDLOOP.

        CHECK wa_itens_aux IS NOT INITIAL.

        READ TABLE gt_ekpo INTO wa_ekpo_base WITH KEY ebeln = wa_ekpo-ebeln
                                                      matnr = wa_itens_aux-zmatnr.

        CHECK sy-subrc IS INITIAL.

* Subtrai da quantidade que falta a quantidade recebida do Item
        vl_qtd = wa_tot_pai-total_orig - wa_tot_atrib-qtd.
        vl_qtd = vl_qtd - wa_item_mais-zmenge.
* Verifica se é o ultimo Item
        CLEAR wa_dif.
        READ TABLE gt_ultimo_item_mais INTO wa_ultimo_item_mais WITH KEY matnr_forn = wa_pai-matnr_forn.
        IF sy-subrc IS NOT INITIAL.
          wa_dif-nfenum = wa_recebimento-znfenum.
          wa_dif-serie  = wa_recebimento-zseries.
          wa_dif-cnpj   = wa_recebimento-zcnpj.
          wa_dif-ebeln = wa_ekpo-ebeln.
          wa_dif-matnr = wa_ekpo-matnr.
          wa_dif-menge = vl_qtd.
          wa_dif-werks = wa_ekpo-werks.
          wa_dif-lgort = wa_ekpo-lgort.
          APPEND wa_dif TO ti_dif.
          wa_item_mais-zmenge = vl_qtd + wa_item_mais-zmenge.
        ENDIF.

        vl_purchaseorder = wa_ekpo_base-ebeln.

* Altera IVA e Origem do Material
        wa_poitem-po_item  = wa_ekpo-ebelp.
        SELECT SINGLE mwskz j_1bmatorg
        INTO (wa_poitem-tax_code, wa_poitem-mat_origin)
        FROM ekpo
        WHERE ebeln = wa_ekpo_base-ebeln AND
              ebelp = wa_ekpo_base-ebelp.

        wa_poitemx-po_item    = wa_ekpo-ebelp.
        wa_poitemx-tax_code   = 'X'.
        wa_poitemx-mat_origin = 'X'.
        CLEAR: wa_eket, vl_menge.
        READ TABLE ti_eket INTO wa_eket WITH KEY ebeln = wa_ekpo-ebeln
                                                 ebelp = wa_ekpo-ebelp.

        vl_menge = wa_item_mais-zmenge + wa_eket-wemng.
* Altera quantidade apenas se no pedido for menor do que o retorno
        IF wa_ekpo-menge < wa_item_mais-zmenge OR
           wa_dif IS NOT INITIAL.
          wa_poitem-quantity = vl_menge.
          wa_poitemx-quantity   = 'X'.
        ELSE.
          vl_menge = wa_eket-menge.
        ENDIF.
* Chave de confirmação
        wa_poitem-conf_ctrl  = '0004'.
        wa_poitemx-conf_ctrl  = 'X'.
        APPEND wa_poitem TO ti_poitem.
        CLEAR wa_poitem.
        APPEND wa_poitemx TO ti_poitemx.
        CLEAR wa_poitemx.

        REFRESH: et_conditions[], return[].

* Monta tabela de inclusão para o PI
*        wa_incluir-zrecebimento = wa_recebimento-recebimento.
        wa_incluir-zrecebimento = wa_recebimento-receb_real.
        wa_incluir-matnr_forn   = vl_matnr_forn.
        wa_incluir-qtd_pedido   = vl_menge.
        wa_incluir-qtd_wis      = wa_item_mais-zmenge.
        wa_incluir-ebeln        = wa_ekpo-ebeln.
        wa_incluir-ebelp        = wa_ekpo-ebelp.
        wa_incluir-matnr        = wa_ekpo-matnr.

        CLEAR wa_ztbnfe009.
        SELECT SINGLE *
        INTO wa_ztbnfe009
        FROM ztbnfe009
        WHERE ebeln = wa_ekpo_base-ebeln AND
              ebelp = wa_ekpo_base-ebelp.

        CLEAR vl_perc_red.
        CALL FUNCTION 'ZFNFE002'
          EXPORTING
            i_ebeln    = wa_ekpo_base-ebeln
            i_ebelp    = wa_ekpo_base-ebelp
          IMPORTING
            e_perc_red = vl_perc_red.

        wa_ztbnfe009-ebelp    = wa_ekpo-ebelp.
        wa_ztbnfe009-perc_red = vl_perc_red.
        MODIFY ztbnfe009 FROM wa_ztbnfe009.
        CLEAR wa_ztbnfe009.

        APPEND wa_incluir TO ti_incluir.
        CLEAR wa_incluir.

        CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
          EXPORTING
            if_po_number  = wa_ekpo_base-ebeln
            if_po_item    = wa_ekpo_base-ebelp
            if_amount     = vl_menge
          TABLES
            et_conditions = et_conditions
            return        = return.

* Verifica Desconto
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = wa_ekpo-ebelp.
          wa_pocond-cond_st_no   = '010'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'RB00'.
          wa_pocond-currency     = 'BRL'.
          IF wa_conditions-cond_price > 0.
            wa_conditions-cond_price = wa_conditions-cond_price * -1.
          ENDIF.
          wa_pocond-cond_value   = wa_conditions-cond_price.
* Verifica se condição já existia ou se terá q ser incluida
          READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                   kposn = wa_ekpo-ebelp
                                                   kschl = 'RB00' BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            wa_pocond-change_id = 'U'.
          ELSE.
            wa_pocond-change_id = 'I'.
          ENDIF.

          APPEND wa_pocond TO ti_pocond.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = wa_ekpo-ebelp.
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
* Verifica Frete
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = wa_ekpo-ebelp.
          wa_pocond-cond_st_no   = '019'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'RB00'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = wa_conditions-cond_price.
* Verifica se condição já existia ou se terá q ser incluida
          READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                   kposn = wa_ekpo-ebelp
                                                   kschl = 'ZDSP' BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            wa_pocond-change_id = 'U'.
          ELSE.
            wa_pocond-change_id = 'I'.
          ENDIF.
          APPEND wa_pocond TO ti_pocond.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = wa_ekpo-ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '019'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND wa_pocondx TO ti_pocondx.
          CLEAR wa_pocondx.
        ENDIF.

* Atualiza PBXX
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'PBXX'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = wa_ekpo-ebelp.
          wa_pocond-cond_st_no   = '001'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'PBXX'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = wa_conditions-cond_value.
* Verifica se condição já existia ou se terá q ser incluida
          READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                   kposn = wa_ekpo-ebelp
                                                   kschl = 'PBXX' BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            wa_pocond-change_id = 'U'.
          ELSE.
            wa_pocond-change_id = 'I'.
          ENDIF.
          APPEND wa_pocond TO ti_pocond.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = wa_ekpo-ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '001'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND wa_pocondx TO ti_pocondx.
          CLEAR wa_pocondx.
        ENDIF.
* Material não consta no pedido
* Quando o material não consta no pedido, entao procurar dentro do pedido um material do mesmo pai para pegar o valores e replicar
      ELSE.
* Leitura na LIPS para selecionar Numero do pedido
*        READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-recebimento.
        READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real.
        CHECK sy-subrc IS INITIAL.
* Le primeiro item na tabela EKPO que ja vai estar ordenada pelo maior item, para saber qual o proximo que sera adicionado
        READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel.
        CHECK sy-subrc IS INITIAL.

        IF vl_ebelp IS INITIAL.
          SELECT MAX( ebelp )
          INTO vl_ebelp
          FROM ekpo
          WHERE ebeln = wa_lips-vgbel.
        ENDIF.

        vl_ebelp = vl_ebelp + 10.

        CLEAR wa_ekko.
        READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln BINARY SEARCH.

* Le material PAI
        READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10 WITH KEY zrecebimento = wa_recebimento-recebimento.
        CHECK sy-subrc IS INITIAL.
        READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                               matnr = wa_item_mais-zmatnr.
        CHECK sy-subrc IS INITIAL.
        vl_matnr_forn = wa_pai-matnr_forn.
* Le qualquer material do mesmo pai que já foi enviado ao WIS, o que significa que este material já está com os valores calculados corretamente
* e servirá como base para alterar o item que não havia sido enviado antes
        CLEAR wa_itens_aux.
        LOOP AT gt_pai INTO wa_pai WHERE stcd1      = wa_hd_nfe10-zcnpj AND
                                         matnr_forn = vl_matnr_forn.
          READ TABLE gt_itens_aux INTO wa_itens_aux WITH KEY zrecebimento = wa_recebimento-recebimento
                                                             zmatnr       = wa_pai-matnr BINARY SEARCH.
          IF sy-subrc IS INITIAL.
            EXIT.
          ENDIF.
        ENDLOOP.

        CHECK wa_itens_aux IS NOT INITIAL.

        READ TABLE gt_ekpo INTO wa_ekpo_base WITH KEY ebeln = wa_ekpo-ebeln
                                                      matnr = wa_itens_aux-zmatnr.

        CHECK sy-subrc IS INITIAL.

* Subtrai da quantidade que falta a quantidade recebida do Item
        vl_qtd = wa_tot_pai-total_orig - wa_tot_atrib-qtd.
        vl_qtd = vl_qtd - wa_item_mais-zmenge.
* Verifica se é o ultimo Item
        READ TABLE gt_ultimo_item_mais INTO wa_ultimo_item_mais WITH KEY matnr_forn = wa_pai-matnr_forn.
        IF sy-subrc IS NOT INITIAL.
          wa_dif-nfenum = wa_recebimento-znfenum.
          wa_dif-serie  = wa_recebimento-zseries.
          wa_dif-cnpj   = wa_recebimento-zcnpj.
          wa_dif-ebeln = wa_ekpo-ebeln.
          wa_dif-matnr = wa_item_mais-zmatnr.
          wa_dif-menge = vl_qtd.
          wa_dif-werks = wa_ekpo_base-werks.
          wa_dif-lgort = wa_ekpo_base-lgort.
          APPEND wa_dif TO ti_dif.
          CLEAR wa_dif.
          wa_item_mais-zmenge = vl_qtd + wa_item_mais-zmenge.
        ENDIF.

        vl_purchaseorder = wa_ekpo_base-ebeln.

* Monta tabela de inclusão para o PI
        wa_incluir-zrecebimento = wa_recebimento-receb_real.
        wa_incluir-matnr_forn   = vl_matnr_forn.
        wa_incluir-qtd_pedido   = wa_item_mais-zmenge.
        wa_incluir-qtd_wis      = wa_item_mais-zmenge.
        wa_incluir-ebeln        = wa_ekpo_base-ebeln.
        wa_incluir-ebelp        = vl_ebelp.
        wa_incluir-matnr        = wa_item_mais-zmatnr.

        CLEAR wa_ztbnfe009.
        SELECT SINGLE *
        INTO wa_ztbnfe009
        FROM ztbnfe009
        WHERE ebeln = wa_ekpo_base-ebeln AND
              ebelp = wa_ekpo_base-ebelp.

        CLEAR vl_perc_red.
        CALL FUNCTION 'ZFNFE002'
          EXPORTING
            i_ebeln    = wa_ekpo_base-ebeln
            i_ebelp    = wa_ekpo_base-ebelp
          IMPORTING
            e_perc_red = vl_perc_red.

        wa_ztbnfe009-ebelp    = vl_ebelp.
        wa_ztbnfe009-perc_red = vl_perc_red.
        MODIFY ztbnfe009 FROM wa_ztbnfe009.
        CLEAR wa_ztbnfe009.

        APPEND wa_incluir TO ti_incluir.
        CLEAR wa_incluir.


        REFRESH: et_conditions[], return[].

        CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
          EXPORTING
            if_po_number  = wa_ekpo_base-ebeln
            if_po_item    = wa_ekpo_base-ebelp
            if_amount     = wa_item_mais-zmenge
          TABLES
            et_conditions = et_conditions
            return        = return.

        CLEAR wa_conditions.
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'PBXX'.

* Inclui Item, depois rodar a bapi novamente para atualizar as condições RB00 e ZDSP
        wa_poitem-po_item    = vl_ebelp.
        wa_poitem-material   = wa_item_mais-zmatnr.
        wa_poitem-ematerial  = wa_item_mais-zmatnr.
        wa_poitem-quantity   = wa_item_mais-zmenge.
        wa_poitem-net_price  = wa_conditions-cond_value.
        wa_poitem-price_unit = 10000.
        wa_poitem-plant      = wa_ekpo_base-werks.
        SELECT SINGLE mwskz lgort
        INTO (wa_poitem-tax_code, wa_poitem-stge_loc)
        FROM ekpo
        WHERE ebeln = wa_ekpo_base-ebeln AND
              ebelp = wa_ekpo_base-ebelp.
        wa_poitem-conf_ctrl  = '0004'.
        APPEND wa_poitem TO ti_poitem.
        CLEAR wa_poitem.

        wa_poitemx-po_item    = vl_ebelp.
        wa_poitemx-po_itemx   = 'X'.
        wa_poitemx-material   = 'X'.
        wa_poitemx-ematerial  = 'X'.
        wa_poitemx-plant      = 'X'.
        wa_poitemx-quantity   = 'X'.
        wa_poitemx-net_price  = 'X'.
        wa_poitemx-price_unit = 'X'.
        wa_poitemx-tax_code   = 'X'.
        wa_poitemx-conf_ctrl  = 'X'.
        wa_poitemx-stge_loc   = 'X'.
        APPEND wa_poitemx TO ti_poitemx.
        CLEAR wa_poitemx.

* Atualiza condição PBXX
        wa_pocond-itm_number   = vl_ebelp.
        wa_pocond-cond_st_no   = '001'.
        wa_pocond-condition_no = wa_ekko-knumv.
        wa_pocond-cond_type    = 'PBXX'.
        wa_pocond-currency     = 'BRL'.
        wa_pocond-cond_value   = wa_conditions-cond_value.
        wa_pocond-change_id = 'U'.
        APPEND: wa_pocond TO ti_pocond_atu.
        CLEAR wa_pocond.

        wa_pocondx-itm_number    = vl_ebelp.
        wa_pocondx-itm_numberx   = 'X'.
        wa_pocondx-cond_st_no    = '001'.
        wa_pocondx-condition_no  = wa_ekko-knumv.
        wa_pocondx-cond_type     = 'X'.
        wa_pocondx-cond_value    = 'X'.
        wa_pocondx-currency      = 'X'.
        wa_pocondx-change_id     = 'X'.
        APPEND: wa_pocondx TO ti_pocondx_atu.
        CLEAR wa_pocondx.

* Força Inclusão do Desconto e Frete mesmo que já pegue do registro info, pra depois da bapi, executar novamente alterando apenas Desconto e Frete

* Verifica Desconto
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = vl_ebelp.
          wa_pocond-cond_st_no   = '010'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'RB00'.
          wa_pocond-currency     = 'BRL'.
          IF wa_conditions-cond_price > 0.
            wa_conditions-cond_price = wa_conditions-cond_price * -1.
          ENDIF.
          wa_pocond-cond_value   = wa_conditions-cond_price.
          wa_pocond-change_id    = 'I'.
          APPEND: wa_pocond TO ti_pocond.
          wa_pocond-change_id = 'U'.
          APPEND: wa_pocond TO ti_pocond_atu.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = vl_ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '010'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND: wa_pocondx TO ti_pocondx,
                  wa_pocondx TO ti_pocondx_atu.
          CLEAR wa_pocondx.
        ENDIF.
* Verifica Frete
        READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
        IF sy-subrc IS INITIAL.
          wa_pocond-itm_number   = vl_ebelp.
          wa_pocond-cond_st_no   = '019'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'RB00'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = wa_conditions-cond_price.
          wa_pocond-change_id    = 'I'.
          APPEND wa_pocond TO ti_pocond.
          wa_pocond-change_id = 'U'.
          APPEND: wa_pocond TO ti_pocond_atu.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = vl_ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '019'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND: wa_pocondx TO ti_pocondx,
                  wa_pocondx TO ti_pocondx_atu.
          CLEAR wa_pocondx.
        ENDIF.

      ENDIF.

      wa_tot_atrib-recebimento = wa_recebimento-recebimento.
      wa_tot_atrib-matnr_forn  = wa_pai-matnr_forn.
      wa_tot_atrib-qtd         = wa_item_mais-zmenge.
      COLLECT wa_tot_atrib INTO ti_tot_atrib.
      CLEAR wa_tot_atrib.
    ENDIF.
******************************************************************************************
* Total Quantidade Enviada > Total Quantidade Recebida - Fim
******************************************************************************************

******************************************************************************************
* Total Quantidade Enviada < Total Quantidade Recebida - Inicio
******************************************************************************************
    IF wa_tot_pai-total_orig < wa_tot_pai-total_ret.
      vl_qtd = wa_tot_pai-total_orig - wa_tot_atrib-qtd.
      IF vl_qtd > 0.
        READ TABLE gt_ekpo INTO wa_ekpo WITH KEY matnr = wa_item_mais-zmatnr.
* Material já consta no pedido, atualiza Quantidade, PBXX, RB00 e ZDSP com base em algum item que ja tenha sido enviado e esteja com as
* quantidades e valores atualizados e pertença ao mesmo material do fornecedor
        IF sy-subrc IS INITIAL.
          READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln BINARY SEARCH.
          CHECK sy-subrc IS INITIAL.
* Le material PAI
          READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10 WITH KEY zrecebimento = wa_item_mais-zrecebimento.
          CHECK sy-subrc IS INITIAL.
          READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                                 matnr = wa_ekpo-matnr.
          CHECK sy-subrc IS INITIAL.
          vl_matnr_forn = wa_pai-matnr_forn.
* Le qualquer material do mesmo pai que já foi enviado ao WIS, o que significa que este material já está com os valores calculados corretamente
* e servirá como base para alterar o item que não havia sido enviado antes
          CLEAR wa_itens_aux.
          LOOP AT gt_pai INTO wa_pai WHERE stcd1      = wa_hd_nfe10-zcnpj AND
                                           matnr_forn = vl_matnr_forn.
            READ TABLE gt_itens_aux INTO wa_itens_aux WITH KEY zrecebimento = wa_recebimento-recebimento
                                                               zmatnr       = wa_pai-matnr BINARY SEARCH.
            IF sy-subrc IS INITIAL.
              EXIT.
            ENDIF.
          ENDLOOP.

          CHECK wa_itens_aux IS NOT INITIAL.

          READ TABLE gt_ekpo INTO wa_ekpo_base WITH KEY ebeln = wa_ekpo-ebeln
                                                        matnr = wa_itens_aux-zmatnr.

          CHECK sy-subrc IS INITIAL.

* Subtrai da quantidade que falta a quantidade recebida do Item
* Se a quantidade do Item for menor ou igual a quantidade restante
          IF vl_qtd >= wa_item_mais-zmenge.
* Subtrai da quantidade que falta a quantidade recebida do Item
            vl_qtd = vl_qtd - wa_item_mais-zmenge.
          ELSE.
* O item assume a quantidade que falta receber
* A quantidade que sobra é ignorada
* Se chegou até aqui, excluir as outras linhas dos itens a mais
            wa_item_mais-zmenge = vl_qtd.
          ENDIF.

          vl_purchaseorder = wa_ekpo_base-ebeln.

* Altera IVA e Origem do Material
          wa_poitem-po_item  = wa_ekpo-ebelp.
          SELECT SINGLE mwskz j_1bmatorg
          INTO (wa_poitem-tax_code, wa_poitem-mat_origin)
          FROM ekpo
          WHERE ebeln = wa_ekpo_base-ebeln AND
                ebelp = wa_ekpo_base-ebelp.

          wa_poitemx-po_item    = wa_ekpo-ebelp.
          wa_poitemx-tax_code   = 'X'.
          wa_poitemx-mat_origin = 'X'.
          CLEAR: wa_eket, vl_menge.
          READ TABLE ti_eket INTO wa_eket WITH KEY ebeln = wa_ekpo-ebeln
                                                   ebelp = wa_ekpo-ebelp.

          vl_menge = wa_item_mais-zmenge + wa_eket-wemng.
* Altera quantidade apenas se no pedido for menor do que o retorno
          IF wa_ekpo-menge < wa_item_mais-zmenge.
            wa_poitem-quantity = vl_menge.
            wa_poitemx-quantity   = 'X'.
          ELSE.
            vl_menge = wa_eket-menge.
          ENDIF.
* Chave de confirmação
          wa_poitem-conf_ctrl  = '0004'.
          wa_poitemx-conf_ctrl  = 'X'.
          APPEND wa_poitem TO ti_poitem.
          CLEAR wa_poitem.
          APPEND wa_poitemx TO ti_poitemx.
          CLEAR wa_poitemx.

          REFRESH: et_conditions[], return[].

* Monta tabela de inclusão para o PI
*          wa_incluir-zrecebimento = wa_recebimento-recebimento.
          wa_incluir-zrecebimento = wa_recebimento-receb_real.
          wa_incluir-matnr_forn   = vl_matnr_forn.
          wa_incluir-qtd_pedido   = vl_menge.
          wa_incluir-qtd_wis      = wa_item_mais-zmenge.
          wa_incluir-ebeln        = wa_ekpo-ebeln.
          wa_incluir-ebelp        = wa_ekpo-ebelp.
          wa_incluir-matnr        = wa_ekpo-matnr.

          CLEAR wa_ztbnfe009.
          SELECT SINGLE *
          INTO wa_ztbnfe009
          FROM ztbnfe009
          WHERE ebeln = wa_ekpo_base-ebeln AND
                ebelp = wa_ekpo_base-ebelp.

          CLEAR vl_perc_red.
          CALL FUNCTION 'ZFNFE002'
            EXPORTING
              i_ebeln    = wa_ekpo_base-ebeln
              i_ebelp    = wa_ekpo_base-ebelp
            IMPORTING
              e_perc_red = vl_perc_red.

          wa_ztbnfe009-ebelp    = wa_ekpo-ebelp.
          wa_ztbnfe009-perc_red = vl_perc_red.
          MODIFY ztbnfe009 FROM wa_ztbnfe009.
          CLEAR wa_ztbnfe009.

          APPEND wa_incluir TO ti_incluir.
          CLEAR wa_incluir.


          CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
            EXPORTING
              if_po_number  = wa_ekpo_base-ebeln
              if_po_item    = wa_ekpo_base-ebelp
              if_amount     = vl_menge
            TABLES
              et_conditions = et_conditions
              return        = return.

* Verifica Desconto
          READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
          IF sy-subrc IS INITIAL.
            wa_pocond-itm_number   = wa_ekpo-ebelp.
            wa_pocond-cond_st_no   = '010'.
            wa_pocond-condition_no = wa_ekko-knumv.
            wa_pocond-cond_type    = 'RB00'.
            wa_pocond-currency     = 'BRL'.
            IF wa_conditions-cond_price > 0.
              wa_conditions-cond_price = wa_conditions-cond_price * -1.
            ENDIF.
            wa_pocond-cond_value   = wa_conditions-cond_price.
* Verifica se condição já existia ou se terá q ser incluida
            READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                     kposn = wa_ekpo-ebelp
                                                     kschl = 'RB00' BINARY SEARCH.
            IF sy-subrc IS INITIAL.
              wa_pocond-change_id = 'U'.
            ELSE.
              wa_pocond-change_id = 'I'.
            ENDIF.

            APPEND wa_pocond TO ti_pocond.
            CLEAR wa_pocond.

            wa_pocondx-itm_number    = wa_ekpo-ebelp.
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
* Verifica Frete
          READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
          IF sy-subrc IS INITIAL.
            wa_pocond-itm_number   = wa_ekpo-ebelp.
            wa_pocond-cond_st_no   = '019'.
            wa_pocond-condition_no = wa_ekko-knumv.
            wa_pocond-cond_type    = 'RB00'.
            wa_pocond-currency     = 'BRL'.
            wa_pocond-cond_value   = wa_conditions-cond_price.
* Verifica se condição já existia ou se terá q ser incluida
            READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                     kposn = wa_ekpo-ebelp
                                                     kschl = 'ZDSP' BINARY SEARCH.
            IF sy-subrc IS INITIAL.
              wa_pocond-change_id = 'U'.
            ELSE.
              wa_pocond-change_id = 'I'.
            ENDIF.
            APPEND wa_pocond TO ti_pocond.
            CLEAR wa_pocond.

            wa_pocondx-itm_number    = wa_ekpo-ebelp.
            wa_pocondx-itm_numberx   = 'X'.
            wa_pocondx-cond_st_no    = '019'.
            wa_pocondx-condition_no  = wa_ekko-knumv.
            wa_pocondx-cond_type     = 'X'.
            wa_pocondx-cond_value    = 'X'.
            wa_pocondx-currency      = 'X'.
            wa_pocondx-change_id     = 'X'.
            APPEND wa_pocondx TO ti_pocondx.
            CLEAR wa_pocondx.
          ENDIF.

* Atualiza PBXX
          READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'PBXX'.
          IF sy-subrc IS INITIAL.
            wa_pocond-itm_number   = wa_ekpo-ebelp.
            wa_pocond-cond_st_no   = '001'.
            wa_pocond-condition_no = wa_ekko-knumv.
            wa_pocond-cond_type    = 'PBXX'.
            wa_pocond-currency     = 'BRL'.
            wa_pocond-cond_value   = wa_conditions-cond_value.
* Verifica se condição já existia ou se terá q ser incluida
            READ TABLE ti_konv INTO wa_konv WITH KEY knumv = wa_ekko-knumv
                                                     kposn = wa_ekpo-ebelp
                                                     kschl = 'PBXX' BINARY SEARCH.
            IF sy-subrc IS INITIAL.
              wa_pocond-change_id = 'U'.
            ELSE.
              wa_pocond-change_id = 'I'.
            ENDIF.
            APPEND wa_pocond TO ti_pocond.
            CLEAR wa_pocond.

            wa_pocondx-itm_number    = wa_ekpo-ebelp.
            wa_pocondx-itm_numberx   = 'X'.
            wa_pocondx-cond_st_no    = '001'.
            wa_pocondx-condition_no  = wa_ekko-knumv.
            wa_pocondx-cond_type     = 'X'.
            wa_pocondx-cond_value    = 'X'.
            wa_pocondx-currency      = 'X'.
            wa_pocondx-change_id     = 'X'.
            APPEND wa_pocondx TO ti_pocondx.
            CLEAR wa_pocondx.
          ENDIF.
* Material não consta no pedido
* Quando o material não consta no pedido, entao procurar dentro do pedido um material do mesmo pai para pegar o valores e replicar
        ELSE.
* Leitura na LIPS para selecionar Numero do pedido
*          READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-recebimento.
          READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real.
          CHECK sy-subrc IS INITIAL.
* Le primeiro item na tabela EKPO que ja vai estar ordenada pelo maior item, para saber qual o proximo que sera adicionado
          READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel.
          CHECK sy-subrc IS INITIAL.

          IF vl_ebelp IS INITIAL.
            SELECT MAX( ebelp )
            INTO vl_ebelp
            FROM ekpo
            WHERE ebeln = wa_lips-vgbel.
          ENDIF.

          vl_ebelp = vl_ebelp + 10.

          CLEAR wa_ekko.
          READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln BINARY SEARCH.

* Le material PAI
          READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10 WITH KEY zrecebimento = wa_recebimento-recebimento.
          CHECK sy-subrc IS INITIAL.
          READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                                 matnr = wa_item_mais-zmatnr.
          CHECK sy-subrc IS INITIAL.
          vl_matnr_forn = wa_pai-matnr_forn.
* Le qualquer material do mesmo pai que já foi enviado ao WIS, o que significa que este material já está com os valores calculados corretamente
* e servirá como base para alterar o item que não havia sido enviado antes
          CLEAR wa_itens_aux.
          LOOP AT gt_pai INTO wa_pai WHERE stcd1      = wa_hd_nfe10-zcnpj AND
                                           matnr_forn = vl_matnr_forn.
            READ TABLE gt_itens_aux INTO wa_itens_aux WITH KEY zrecebimento = wa_recebimento-recebimento
                                                               zmatnr       = wa_pai-matnr BINARY SEARCH.
            IF sy-subrc IS INITIAL.
              EXIT.
            ENDIF.
          ENDLOOP.

          CHECK wa_itens_aux IS NOT INITIAL.

          READ TABLE gt_ekpo INTO wa_ekpo_base WITH KEY ebeln = wa_ekpo-ebeln
                                                        matnr = wa_itens_aux-zmatnr.

          CHECK sy-subrc IS INITIAL.

* Subtrai da quantidade que falta a quantidade recebida do Item
* Se a quantidade do Item for menor ou igual a quantidade restante
          IF vl_qtd >= wa_item_mais-zmenge.
* Subtrai da quantidade que falta a quantidade recebida do Item
            vl_qtd = vl_qtd - wa_item_mais-zmenge.
          ELSE.
* O item assume a quantidade que falta receber
* A quantidade que sobra é ignorada
* Se chegou até aqui, excluir as outras linhas dos itens a mais
            wa_item_mais-zmenge = vl_qtd.
          ENDIF.

          vl_purchaseorder = wa_ekpo_base-ebeln.

* Monta tabela de inclusão para o PI
*          wa_incluir-zrecebimento = wa_recebimento-recebimento.
          wa_incluir-zrecebimento = wa_recebimento-receb_real.
          wa_incluir-matnr_forn   = vl_matnr_forn.
          wa_incluir-qtd_pedido   = wa_item_mais-zmenge.
          wa_incluir-qtd_wis      = wa_item_mais-zmenge.
          wa_incluir-ebeln        = wa_ekpo_base-ebeln.
          wa_incluir-ebelp        = vl_ebelp.
          wa_incluir-matnr        = wa_item_mais-zmatnr.

          CLEAR wa_ztbnfe009.
          SELECT SINGLE *
          INTO wa_ztbnfe009
          FROM ztbnfe009
          WHERE ebeln = wa_ekpo_base-ebeln AND
                ebelp = wa_ekpo_base-ebelp.

          CLEAR vl_perc_red.
          CALL FUNCTION 'ZFNFE002'
            EXPORTING
              i_ebeln    = wa_ekpo_base-ebeln
              i_ebelp    = wa_ekpo_base-ebelp
            IMPORTING
              e_perc_red = vl_perc_red.

          wa_ztbnfe009-ebelp    = vl_ebelp.
          wa_ztbnfe009-perc_red = vl_perc_red.
          MODIFY ztbnfe009 FROM wa_ztbnfe009.
          CLEAR wa_ztbnfe009.

          APPEND wa_incluir TO ti_incluir.
          CLEAR wa_incluir.


          REFRESH: et_conditions[], return[].

          CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
            EXPORTING
              if_po_number  = wa_ekpo_base-ebeln
              if_po_item    = wa_ekpo_base-ebelp
              if_amount     = wa_item_mais-zmenge
            TABLES
              et_conditions = et_conditions
              return        = return.

          CLEAR wa_conditions.
          READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'PBXX'.

* Inclui Item, depois rodar a bapi novamente para atualizar as condições RB00 e ZDSP
          wa_poitem-po_item    = vl_ebelp.
          wa_poitem-material   = wa_item_mais-zmatnr.
          wa_poitem-ematerial  = wa_item_mais-zmatnr.
          wa_poitem-quantity   = wa_item_mais-zmenge.
          wa_poitem-net_price  = wa_conditions-cond_value.
          wa_poitem-price_unit = 10000.
          wa_poitem-plant      = wa_ekpo_base-werks.
          SELECT SINGLE mwskz lgort
          INTO (wa_poitem-tax_code, wa_poitem-stge_loc)
          FROM ekpo
          WHERE ebeln = wa_ekpo_base-ebeln AND
                ebelp = wa_ekpo_base-ebelp.
          wa_poitem-conf_ctrl  = '0004'.
          APPEND wa_poitem TO ti_poitem.
          CLEAR wa_poitem.

          wa_poitemx-po_item    = vl_ebelp.
          wa_poitemx-po_itemx   = 'X'.
          wa_poitemx-material   = 'X'.
          wa_poitemx-ematerial  = 'X'.
          wa_poitemx-plant      = 'X'.
          wa_poitemx-quantity   = 'X'.
          wa_poitemx-net_price  = 'X'.
          wa_poitemx-price_unit = 'X'.
          wa_poitemx-tax_code   = 'X'.
          wa_poitemx-conf_ctrl  = 'X'.
          wa_poitemx-stge_loc   = 'X'.
          APPEND wa_poitemx TO ti_poitemx.
          CLEAR wa_poitemx.

* Atualiza condição PBXX
          wa_pocond-itm_number   = vl_ebelp.
          wa_pocond-cond_st_no   = '001'.
          wa_pocond-condition_no = wa_ekko-knumv.
          wa_pocond-cond_type    = 'PBXX'.
          wa_pocond-currency     = 'BRL'.
          wa_pocond-cond_value   = wa_conditions-cond_value.
          wa_pocond-change_id = 'U'.
          APPEND: wa_pocond TO ti_pocond_atu.
          CLEAR wa_pocond.

          wa_pocondx-itm_number    = vl_ebelp.
          wa_pocondx-itm_numberx   = 'X'.
          wa_pocondx-cond_st_no    = '001'.
          wa_pocondx-condition_no  = wa_ekko-knumv.
          wa_pocondx-cond_type     = 'X'.
          wa_pocondx-cond_value    = 'X'.
          wa_pocondx-currency      = 'X'.
          wa_pocondx-change_id     = 'X'.
          APPEND: wa_pocondx TO ti_pocondx_atu.
          CLEAR wa_pocondx.


* Força Inclusão do Desconto e Frete mesmo que já pegue do registro info, pra depois da bapi, executar novamente alterando apenas Desconto e Frete

* Verifica Desconto
          READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
          IF sy-subrc IS INITIAL.
            wa_pocond-itm_number   = vl_ebelp.
            wa_pocond-cond_st_no   = '010'.
            wa_pocond-condition_no = wa_ekko-knumv.
            wa_pocond-cond_type    = 'RB00'.
            wa_pocond-currency     = 'BRL'.
            IF wa_conditions-cond_price > 0.
              wa_conditions-cond_price = wa_conditions-cond_price * -1.
            ENDIF.
            wa_pocond-cond_value   = wa_conditions-cond_price.
            wa_pocond-change_id    = 'I'.
            APPEND: wa_pocond TO ti_pocond.
            wa_pocond-change_id = 'U'.
            APPEND: wa_pocond TO ti_pocond_atu.
            CLEAR wa_pocond.

            wa_pocondx-itm_number    = vl_ebelp.
            wa_pocondx-itm_numberx   = 'X'.
            wa_pocondx-cond_st_no    = '010'.
            wa_pocondx-condition_no  = wa_ekko-knumv.
            wa_pocondx-cond_type     = 'X'.
            wa_pocondx-cond_value    = 'X'.
            wa_pocondx-currency      = 'X'.
            wa_pocondx-change_id     = 'X'.
            APPEND: wa_pocondx TO ti_pocondx,
                    wa_pocondx TO ti_pocondx_atu.
            CLEAR wa_pocondx.
          ENDIF.
* Verifica Frete
          READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
          IF sy-subrc IS INITIAL.
            wa_pocond-itm_number   = vl_ebelp.
            wa_pocond-cond_st_no   = '019'.
            wa_pocond-condition_no = wa_ekko-knumv.
            wa_pocond-cond_type    = 'RB00'.
            wa_pocond-currency     = 'BRL'.
            wa_pocond-cond_value   = wa_conditions-cond_price.
            wa_pocond-change_id    = 'I'.
            APPEND wa_pocond TO ti_pocond.
            wa_pocond-change_id = 'U'.
            APPEND: wa_pocond TO ti_pocond_atu.
            CLEAR wa_pocond.

            wa_pocondx-itm_number    = vl_ebelp.
            wa_pocondx-itm_numberx   = 'X'.
            wa_pocondx-cond_st_no    = '019'.
            wa_pocondx-condition_no  = wa_ekko-knumv.
            wa_pocondx-cond_type     = 'X'.
            wa_pocondx-cond_value    = 'X'.
            wa_pocondx-currency      = 'X'.
            wa_pocondx-change_id     = 'X'.
            APPEND: wa_pocondx TO ti_pocondx,
                    wa_pocondx TO ti_pocondx_atu.
            CLEAR wa_pocondx.
          ENDIF.
        ENDIF.
        wa_tot_atrib-recebimento = wa_recebimento-recebimento.
        wa_tot_atrib-matnr_forn  = wa_pai-matnr_forn.
        wa_tot_atrib-qtd         = wa_item_mais-zmenge.
        COLLECT wa_tot_atrib INTO ti_tot_atrib.
        CLEAR wa_tot_atrib.
      ENDIF.
    ENDIF.
******************************************************************************************
* Total Quantidade Enviada < Total Quantidade Recebida - Fim
******************************************************************************************
  ENDLOOP.

******************************************************************************************
* Tratamento para Itens que vieram a mais - Fim
******************************************************************************************
ENDFORM.                    " ITEM_MAIS
*&---------------------------------------------------------------------*
*&      Form  ENVIA_WIS
*&---------------------------------------------------------------------*
FORM envia_wis USING p_recebimento.
  TYPES: BEGIN OF ty_mkpf,
          mblnr TYPE mkpf-mblnr,
          mjahr TYPE mkpf-mjahr,
          bldat TYPE mkpf-bldat,
          budat TYPE mkpf-budat,
          cpudt TYPE mkpf-cpudt,
          cputm TYPE mkpf-cputm,
         END OF ty_mkpf.

  DATA: vl_mblnr       TYPE mkpf-mblnr,
        vl_mjahr       TYPE mkpf-mjahr,
        vl_bldat       TYPE mkpf-bldat,
        vl_budat       TYPE mkpf-budat,
        vl_le_vbeln    TYPE mkpf-le_vbeln,
        vl_e_ipi       TYPE komv-kbetr,
        vl_e_c_imposto TYPE komv-kwert,
        vl_e_icms_st   TYPE komv-kwert,
        vl_mtype       TYPE ztbmm033-mtype,
        vl_almox       TYPE ztbmm033-almox,
        vl_direcao     TYPE ztbmm033-direcao,
        vl_verur       TYPE likp-verur,
        vl_bsart       TYPE ekko-bsart,
        vl_lifnr       TYPE ekko-lifnr,
        vl_cnpj        TYPE lfa1-stcd1.

  DATA: tl_mseg     TYPE TABLE OF mseg,
        tl_ekpo     TYPE TABLE OF ekpo,
        tl_ztbmm034 TYPE TABLE OF ztbmm034,
        tl_mbew     TYPE TABLE OF mbew,
        tl_mkpf     TYPE TABLE OF ty_mkpf.

  DATA: wl_mseg     TYPE mseg,
        wl_ekpo     TYPE ekpo,
        wl_ztbmm034 TYPE ztbmm034,
        wl_mbew     TYPE mbew,
        wl_mkpf     TYPE ty_mkpf.


  vl_le_vbeln = p_recebimento.

  SELECT mblnr mjahr bldat budat cpudt cputm
  INTO TABLE tl_mkpf
  FROM mkpf
  WHERE le_vbeln EQ vl_le_vbeln.

  SORT tl_mkpf BY cpudt DESCENDING cputm DESCENDING.
  READ TABLE tl_mkpf INTO wl_mkpf INDEX 1.

  vl_mblnr = wl_mkpf-mblnr.
  vl_mjahr = wl_mkpf-mjahr.
  vl_bldat = wl_mkpf-bldat.
  vl_budat = wl_mkpf-budat.

  IF sy-subrc IS INITIAL.
    SELECT *
    INTO TABLE tl_mseg
    FROM mseg
    WHERE mblnr EQ vl_mblnr
    AND   mjahr EQ vl_mjahr.

    SELECT SINGLE verur
    INTO vl_verur
    FROM likp
    WHERE vbeln EQ vl_le_vbeln.

    IF tl_mseg[] IS NOT INITIAL.
      SELECT *
      INTO TABLE tl_ekpo
      FROM ekpo
      FOR ALL ENTRIES IN tl_mseg
      WHERE ebeln EQ tl_mseg-ebeln
      AND   ebelp EQ tl_mseg-ebelp.

      SORT tl_ekpo BY ebeln ebelp.

      SELECT *
      INTO TABLE tl_mbew
      FROM mbew
      FOR ALL ENTRIES IN tl_mseg
      WHERE matnr EQ tl_mseg-matnr
      AND   bwkey EQ tl_mseg-werks.

      IF sy-subrc IS INITIAL.
        SORT tl_mbew BY matnr.

        READ TABLE tl_ekpo INTO wl_ekpo INDEX 1.

        SELECT SINGLE bsart lifnr
        INTO (vl_bsart, vl_lifnr)
        FROM ekko
        WHERE ebeln EQ wl_ekpo-ebeln.

        SELECT SINGLE stcd1
        INTO vl_cnpj
        FROM lfa1
        WHERE lifnr EQ vl_lifnr.

      ENDIF.

      LOOP AT tl_mseg INTO wl_mseg.

        CLEAR: wl_ztbmm034,
               wl_mbew,
               wl_ekpo,
               vl_e_ipi,
               vl_e_c_imposto,
               vl_e_icms_st.

        IF vl_mtype IS INITIAL.

          SELECT SINGLE mtype almox direcao
            INTO (vl_mtype, vl_almox, vl_direcao)
            FROM ztbmm033
            WHERE bwart = wl_mseg-bwart
            AND   bsart = vl_bsart
            AND   werks = wl_mseg-werks.

        ENDIF.

        IF sy-subrc IS INITIAL.

          wl_ztbmm034-mblnr = wl_mseg-mblnr.

          wl_ztbmm034-mjahr = wl_mseg-mjahr.

          wl_ztbmm034-posnr = wl_mseg-zeile.

          wl_ztbmm034-erdat = sy-datum.

          wl_ztbmm034-ertime = sy-uzeit.

          wl_ztbmm034-mtype = vl_mtype.

          wl_ztbmm034-almox = vl_almox.

          wl_ztbmm034-direcao = vl_direcao.

          IF vl_cnpj IS NOT INITIAL.

            wl_ztbmm034-cnpj = vl_cnpj.

          ELSE.

            wl_ztbmm034-cnpj = vl_lifnr.

          ENDIF.

          wl_ztbmm034-mdata = vl_budat.

          wl_ztbmm034-matnr = wl_mseg-matnr.

          SPLIT vl_verur AT '-' INTO wl_ztbmm034-nfenum wl_ztbmm034-series.

          IF wl_ztbmm034-series IS INITIAL.

            wl_ztbmm034-series = '000'.

          ENDIF.

          wl_ztbmm034-nfdate = vl_bldat.

          READ TABLE tl_mbew INTO wl_mbew WITH KEY matnr = wl_mseg-matnr
                                                           BINARY SEARCH.

          wl_ztbmm034-cstand = wl_mbew-stprs.

          wl_ztbmm034-lgmng = wl_mseg-menge.

          READ TABLE tl_ekpo INTO wl_ekpo WITH KEY ebeln = wl_mseg-ebeln
                                                   ebelp = wl_mseg-ebelp
                                                           BINARY SEARCH.

          wl_ztbmm034-cliqui = wl_ekpo-netpr / wl_ekpo-peinh.

          wl_ztbmm034-ebeln = wl_ekpo-ebeln.      "Freedom
          wl_ztbmm034-ebelp = wl_ekpo-ebelp.      "Freedom
          wl_ztbmm034-charg = wl_mseg-charg.      "Freedom

          CALL FUNCTION 'ZFNFE002'
            EXPORTING
              i_ebeln     = wl_ekpo-ebeln
              i_ebelp     = wl_ekpo-ebelp
            IMPORTING
              e_ipi       = vl_e_ipi
              e_c_imposto = vl_e_c_imposto
              e_icms_st   = vl_e_icms_st.

          IF sy-subrc EQ 0.

            wl_ztbmm034-cbruto = ( vl_e_ipi + vl_e_c_imposto + vl_e_icms_st ) / wl_ekpo-menge.

          ENDIF.

          APPEND wl_ztbmm034 TO tl_ztbmm034.

        ELSE.

          EXIT.

        ENDIF.

      ENDLOOP.

      IF tl_ztbmm034[] IS NOT INITIAL.
*-----Dispara Proxy Interface PI - SISTEMA ESTOQUE
        CALL FUNCTION 'ZFMM020'
          EXPORTING
            i_envia    = 'X'
            i_reenvia  = ''
          TABLES
            t_ztbmm034 = tl_ztbmm034.
      ENDIF.

    ENDIF.
  ENDIF.

ENDFORM.                    " ENVIA_WIS
*&---------------------------------------------------------------------*
*&      Form  AGRUPA_MATERIAIS
*&---------------------------------------------------------------------*
FORM agrupa_materiais .

  REFRESH: gt_int_agrupa[].

  LOOP AT gt_int ASSIGNING <int>.
    READ TABLE gt_int_agrupa INTO wa_int_agrupa
                             WITH KEY zrecebimento = <int>-zrecebimento
                                      zmatnr       = <int>-zmatnr
                                      nlote        = <int>-nlote.
    IF sy-subrc IS INITIAL.
      wa_int_agrupa-zmenge     = wa_int_agrupa-zmenge + <int>-zmenge.
      wa_int_agrupa-zmengecont = wa_int_agrupa-zmengecont + <int>-zmengecont.
      MODIFY gt_int_agrupa FROM wa_int_agrupa INDEX sy-tabix TRANSPORTING zmenge zmengecont.
    ELSE.
      MOVE-CORRESPONDING <int> TO wa_int_agrupa.
      APPEND wa_int_agrupa TO gt_int_agrupa.
    ENDIF.
  ENDLOOP.

  REFRESH: gt_int[].
  gt_int[] = gt_int_agrupa[].

ENDFORM.                    " AGRUPA_MATERIAIS
*&---------------------------------------------------------------------*
*&      Form  PROCESSO_IMPORTACAO
*&---------------------------------------------------------------------*
FORM processo_importacao .
  CLEAR wa_lips.
  LOOP AT gt_itens ASSIGNING <item>.
    CLEAR: vl_qtd, wa_lips, wa_ekpo.
    READ TABLE gt_lips INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real
                                             matnr = <item>-zmatnr.
    READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel
                                             ebelp = wa_lips-vgpos.
    READ TABLE gt_int_aux INTO wa_int_aux WITH KEY zmatnr = <item>-zmatnr.
    IF sy-subrc IS INITIAL.
* Se quantidade enviada = quantidade contada
      IF <item>-zmenge = wa_int_aux-zmengecont.
*  Monta tabela para atualizar quantidade no PI
        wa_atualizar-zrecebimento = wa_lips-vbeln.
        wa_atualizar-zitem        = wa_lips-posnr.
        wa_atualizar-zmenge       = wa_int_aux-zmengecont.
        APPEND wa_atualizar TO ti_atualizar.
        CLEAR wa_atualizar.
      ENDIF.
* Se quantidade enviada > quantidade contada(Falta)
      IF <item>-zmenge > wa_int_aux-zmengecont.
        vl_qtd = <item>-zmenge - wa_int_aux-zmengecont.
* Lança falta
        wa_dif-nfenum = wa_recebimento-znfenum.
        wa_dif-serie  = wa_recebimento-zseries.
        wa_dif-cnpj   = wa_recebimento-zcnpj.
        wa_dif-ebeln  = wa_ekpo-ebeln.
        wa_dif-matnr  = wa_ekpo-matnr.
        wa_dif-menge  = vl_qtd.
        wa_dif-werks  = wa_ekpo-werks.
        wa_dif-lgort  = wa_ekpo-lgort.
        APPEND wa_dif TO ti_dif.
        CLEAR wa_dif.
*  Monta tabela para atualizar quantidade no PI
        wa_atualizar-zrecebimento = wa_lips-vbeln.
        wa_atualizar-zitem        = wa_lips-posnr.
        wa_atualizar-zmenge       = wa_int_aux-zmengecont.
        APPEND wa_atualizar TO ti_atualizar.
        CLEAR wa_atualizar.
      ENDIF.
* Se quantidade enviada < quantidade contada(Sobra)
      IF <item>-zmenge < wa_int_aux-zmengecont.
*  Monta tabela para atualizar quantidade no PI
        wa_atualizar-zrecebimento = wa_lips-vbeln.
        wa_atualizar-zitem        = wa_lips-posnr.
        wa_atualizar-zmenge       = <item>-zmenge.
        APPEND wa_atualizar TO ti_atualizar.
        CLEAR wa_atualizar.
      ENDIF.
    ELSE.
* Lança falta
      wa_dif-nfenum = wa_recebimento-znfenum.
      wa_dif-serie  = wa_recebimento-zseries.
      wa_dif-cnpj   = wa_recebimento-zcnpj.
      wa_dif-ebeln  = wa_ekpo-ebeln.
      wa_dif-matnr  = wa_ekpo-matnr.
      wa_dif-menge  = <item>-zmenge.
      wa_dif-werks  = wa_ekpo-werks.
      wa_dif-lgort  = wa_ekpo-lgort.
      APPEND wa_dif TO ti_dif.
      CLEAR wa_dif.
* Quando o item enviado não foi contado, lança 100% da qunatidade como falta
*  Monta tabela para atualizar quantidade no PI
      wa_atualizar-zrecebimento = wa_lips-vbeln.
      wa_atualizar-zitem        = wa_lips-posnr.
      wa_atualizar-zmenge       = <item>-zmenge.
      APPEND wa_atualizar TO ti_atualizar.
      CLEAR wa_atualizar.
    ENDIF.
  ENDLOOP.

ENDFORM.                    " PROCESSO_IMPORTACAO
*&---------------------------------------------------------------------*
*&      Form  PROCESSO_LOTE
*&---------------------------------------------------------------------*
FORM processo_lote .

  DATA: ti_tot_lote_aux TYPE TABLE OF ty_tot_lote,
        ti_lips_aux     TYPE TABLE OF ty_lips,
        ti_tot_mat      TYPE TABLE OF ty_tot_mat,
        wa_tot_mat      TYPE ty_tot_mat,
        vl_xchpf        TYPE marc-xchpf.

  ti_tot_lote_aux[] = ti_tot_lote[].
  ti_lips_aux[]     = gt_lips[].

  DELETE: ti_tot_lote_aux WHERE vbeln <> wa_int_aux-zrecebimento,
          ti_lips_aux     WHERE vbeln <> wa_recebimento-receb_real.


  SORT: ti_lips_aux BY vbeln matnr.
  CHECK ti_tot_lote_aux[] IS NOT INITIAL.

  LOOP AT ti_tot_lote_aux INTO wa_tot_lote.
    READ TABLE gt_hd_nfe10 INTO wa_hd_nfe10 WITH KEY zrecebimento = wa_recebimento-recebimento.
    CHECK sy-subrc IS INITIAL.
    READ TABLE gt_pai INTO wa_pai WITH KEY stcd1 = wa_hd_nfe10-zcnpj
                                           matnr = wa_tot_lote-matnr.
    CHECK sy-subrc IS INITIAL.
    vl_matnr_forn = wa_pai-matnr_forn.
    READ TABLE ti_lips_aux INTO wa_lips WITH KEY vbeln = wa_recebimento-receb_real
                                                 matnr = wa_tot_lote-matnr BINARY SEARCH.
    CHECK sy-subrc IS INITIAL.
* Le EKPO para verificar quantidade do Item no Pedido
    READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_lips-vgbel
                                             ebelp = wa_lips-vgpos BINARY SEARCH.
    CHECK sy-subrc IS INITIAL.
    READ TABLE ti_eket INTO wa_eket WITH KEY ebeln = wa_ekpo-ebeln
                                             ebelp = wa_ekpo-ebelp BINARY SEARCH.
    CHECK sy-subrc IS INITIAL.
******************************************************************************************
* Total Quantidade Enviada = Total Quantidade Recebida - Inicio
******************************************************************************************
    IF wa_tot_lote-total_orig = wa_tot_lote-total_ret.
      wa_incluir_lote-zrecebimento = wa_recebimento-receb_real.
      wa_incluir_lote-matnr_forn   = vl_matnr_forn.
      wa_incluir_lote-qtd_pedido   = wa_eket-menge.
      wa_incluir_lote-qtd_wis      = wa_tot_lote-total_ret.
      wa_incluir_lote-ebeln        = wa_ekpo-ebeln.
      wa_incluir_lote-ebelp        = wa_ekpo-ebelp.
      wa_incluir_lote-matnr        = wa_ekpo-matnr.

      APPEND wa_incluir_lote TO ti_incluir_lote.
      CLEAR wa_incluir_lote.

* Total por material
      wa_tot_mat-ebeln = wa_ekpo-ebeln.
      wa_tot_mat-ebelp = wa_ekpo-ebelp.
      wa_tot_mat-matnr = wa_ekpo-matnr.
      wa_tot_mat-menge = wa_tot_lote-total_ret.
      COLLECT wa_tot_mat INTO ti_tot_mat.
      CLEAR wa_tot_mat.
    ENDIF.
******************************************************************************************
* Total Quantidade Enviada = Total Quantidade Recebida - Fim
******************************************************************************************

******************************************************************************************
* Total Quantidade Enviada > Total Quantidade Recebida - Inicio
******************************************************************************************
    IF wa_tot_lote-total_orig > wa_tot_lote-total_ret.
      IF wa_tot_lote-nlote IS NOT INITIAL.
        wa_incluir_lote-zrecebimento = wa_recebimento-receb_real.
        wa_incluir_lote-matnr_forn   = vl_matnr_forn.
        wa_incluir_lote-qtd_pedido   = wa_eket-menge.
        wa_incluir_lote-qtd_wis      = wa_tot_lote-total_ret.
        wa_incluir_lote-ebeln        = wa_ekpo-ebeln.
        wa_incluir_lote-ebelp        = wa_ekpo-ebelp.
        wa_incluir_lote-matnr        = wa_ekpo-matnr.

        APPEND wa_incluir_lote TO ti_incluir_lote.

        wa_dif-nfenum = wa_recebimento-znfenum.
        wa_dif-serie  = wa_recebimento-zseries.
        wa_dif-cnpj   = wa_recebimento-zcnpj.
        wa_dif-ebeln  = wa_ekpo-ebeln.
        wa_dif-matnr  = wa_ekpo-matnr.
        wa_dif-menge  = wa_tot_lote-total_orig - wa_tot_lote-total_ret.
        wa_dif-werks  = wa_ekpo-werks.
        wa_dif-lgort  = wa_ekpo-lgort.
        CLEAR vl_xchpf.
        SELECT SINGLE xchpf
        INTO vl_xchpf
        FROM marc
        WHERE matnr = wa_ekpo-matnr AND
              werks = wa_ekpo-werks.
        IF vl_xchpf IS NOT INITIAL.
          wa_dif-lote_falta = vl_lote_faltante.
        ENDIF.
*        APPEND wa_dif TO ti_dif.
        COLLECT wa_dif INTO ti_dif.

        wa_incluir_lote-qtd_wis = wa_dif-menge.
        wa_incluir_lote-falta   = 'X'.
        READ TABLE ti_incluir_lote INTO wa_incluir_lote_aux WITH KEY zrecebimento = wa_recebimento-receb_real
                                                                     ebeln        = wa_ekpo-ebeln
                                                                     ebelp        = wa_ekpo-ebelp
                                                                     falta        = 'X'.
        IF sy-subrc IS INITIAL.
          wa_incluir_lote_aux-qtd_wis = wa_incluir_lote_aux-qtd_wis + wa_incluir_lote-qtd_wis.
          MODIFY ti_incluir_lote FROM wa_incluir_lote_aux INDEX sy-tabix TRANSPORTING qtd_wis.
        ELSE.
          APPEND wa_incluir_lote TO ti_incluir_lote.
        ENDIF.

        CLEAR wa_dif.
        CLEAR: wa_incluir_lote, wa_incluir_lote_aux.
      ELSE.
        wa_incluir_lote-zrecebimento = wa_recebimento-receb_real.
        wa_incluir_lote-matnr_forn   = vl_matnr_forn.
        wa_incluir_lote-qtd_pedido   = wa_eket-menge.
        wa_incluir_lote-qtd_wis      = wa_tot_lote-total_orig.
        wa_incluir_lote-ebeln        = wa_ekpo-ebeln.
        wa_incluir_lote-ebelp        = wa_ekpo-ebelp.
        wa_incluir_lote-matnr        = wa_ekpo-matnr.

        APPEND wa_incluir_lote TO ti_incluir_lote.
        CLEAR wa_incluir_lote.

        wa_dif-nfenum = wa_recebimento-znfenum.
        wa_dif-serie  = wa_recebimento-zseries.
        wa_dif-cnpj   = wa_recebimento-zcnpj.
        wa_dif-ebeln  = wa_ekpo-ebeln.
        wa_dif-matnr  = wa_ekpo-matnr.
        wa_dif-menge  = wa_tot_lote-total_orig - wa_tot_lote-total_ret.
        wa_dif-werks  = wa_ekpo-werks.
        wa_dif-lgort  = wa_ekpo-lgort.
        CLEAR vl_xchpf.
        SELECT SINGLE xchpf
        INTO vl_xchpf
        FROM marc
        WHERE matnr = wa_ekpo-matnr AND
              werks = wa_ekpo-werks.
        IF vl_xchpf IS NOT INITIAL.
          wa_dif-lote_falta = vl_lote_faltante.
        ENDIF.
*        APPEND wa_dif TO ti_dif.
        COLLECT wa_dif INTO ti_dif.
        CLEAR wa_dif.
      ENDIF.
* Total por material
      wa_tot_mat-ebeln = wa_ekpo-ebeln.
      wa_tot_mat-ebelp = wa_ekpo-ebelp.
      wa_tot_mat-matnr = wa_ekpo-matnr.
      wa_tot_mat-menge = ( wa_tot_lote-total_orig - wa_tot_lote-total_ret ) + wa_tot_lote-total_ret.
      COLLECT wa_tot_mat INTO ti_tot_mat.
      CLEAR wa_tot_mat.
    ENDIF.
******************************************************************************************
* Total Quantidade Enviada > Total Quantidade Recebida - Fim
******************************************************************************************

******************************************************************************************
* Total Quantidade Enviada < Total Quantidade Recebida - Inicio
******************************************************************************************
    IF wa_tot_lote-total_orig < wa_tot_lote-total_ret.
      wa_incluir_lote-zrecebimento = wa_recebimento-receb_real.
      wa_incluir_lote-matnr_forn   = vl_matnr_forn.
      wa_incluir_lote-qtd_pedido   = wa_eket-menge.
      wa_incluir_lote-qtd_wis      = wa_tot_lote-total_orig.
      wa_incluir_lote-ebeln        = wa_ekpo-ebeln.
      wa_incluir_lote-ebelp        = wa_ekpo-ebelp.
      wa_incluir_lote-matnr        = wa_ekpo-matnr.

      APPEND wa_incluir_lote TO ti_incluir_lote.
      CLEAR wa_incluir_lote.

* Total por material
      wa_tot_mat-ebeln = wa_ekpo-ebeln.
      wa_tot_mat-ebelp = wa_ekpo-ebelp.
      wa_tot_mat-matnr = wa_ekpo-matnr.
      wa_tot_mat-menge = wa_tot_lote-total_orig.
      COLLECT wa_tot_mat INTO ti_tot_mat.
      CLEAR wa_tot_mat.
    ENDIF.
******************************************************************************************
* Total Quantidade Enviada < Total Quantidade Recebida - Fim
******************************************************************************************
  ENDLOOP.

  SORT ti_dif BY ebeln matnr.

** Verificar se o total dos materiais é maior que o pendente do pedido
  LOOP AT ti_tot_mat INTO wa_tot_mat.
    READ TABLE gt_ekpo INTO wa_ekpo WITH KEY ebeln = wa_tot_mat-ebeln
                                             ebelp = wa_tot_mat-ebelp BINARY SEARCH.
    CHECK sy-subrc IS INITIAL.
    READ TABLE ti_ekko INTO wa_ekko WITH KEY ebeln = wa_ekpo-ebeln.
    CHECK sy-subrc IS INITIAL.
    CLEAR wa_dif.
    READ TABLE ti_dif INTO wa_dif WITH KEY ebeln = wa_ekpo-ebeln
                                           matnr = wa_ekpo-matnr BINARY SEARCH.
    IF wa_ekpo-menge < wa_tot_mat-menge OR
       wa_dif IS NOT INITIAL.
      CLEAR: wa_eket, vl_menge.
      READ TABLE ti_eket INTO wa_eket WITH KEY ebeln = wa_ekpo-ebeln
                                               ebelp = wa_ekpo-ebelp.
      IF wa_ekpo-menge < wa_tot_mat-menge.
        vl_menge = wa_tot_mat-menge + wa_eket-wemng.
      ELSEIF wa_dif IS NOT INITIAL.
        CLEAR vl_menge_pedido.
        SELECT SINGLE menge
        INTO vl_menge_pedido
        FROM ekpo
        WHERE ebeln = wa_ekpo-ebeln AND
              ebelp = wa_ekpo-ebelp.
        vl_menge = vl_menge_pedido + wa_dif-menge.
      ENDIF.

      vl_purchaseorder = wa_ekpo-ebeln.
      wa_poitem-po_item  = wa_ekpo-ebelp.
      wa_poitem-quantity = vl_menge.
      APPEND wa_poitem TO ti_poitem.
      CLEAR wa_poitem.

      wa_poitemx-po_item    = wa_ekpo-ebelp.
      wa_poitemx-quantity   = 'X'.
      APPEND wa_poitemx TO ti_poitemx.
      CLEAR wa_poitemx.
*  Atualiza Desconto e Frete se Houver
      REFRESH: et_conditions[], return[].

      CALL FUNCTION 'ISAUTO_SIC_GET_PRICING_INFO'
        EXPORTING
          if_po_number  = wa_ekpo-ebeln
          if_po_item    = wa_ekpo-ebelp
          if_amount     = vl_menge
        TABLES
          et_conditions = et_conditions
          return        = return.
* Verifica Desconto
      READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'RB00'.
      IF sy-subrc IS INITIAL.
        wa_pocond-itm_number   = wa_ekpo-ebelp.
        wa_pocond-cond_st_no   = '010'.
        wa_pocond-condition_no = wa_ekko-knumv.
        wa_pocond-cond_type    = 'RB00'.
        wa_pocond-currency     = 'BRL'.
        IF wa_conditions-cond_price > 0.
          wa_conditions-cond_price = wa_conditions-cond_price * -1.
        ENDIF.
        wa_pocond-cond_value   = wa_conditions-cond_price.
        wa_pocond-change_id    = 'U'.
        APPEND wa_pocond TO ti_pocond.
        CLEAR wa_pocond.

        wa_pocondx-itm_number    = wa_ekpo-ebelp.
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
* Verifica Frete
      READ TABLE et_conditions INTO wa_conditions WITH KEY cond_type = 'ZDSP'.
      IF sy-subrc IS INITIAL.
        wa_pocond-itm_number   = wa_ekpo-ebelp.
        wa_pocond-cond_st_no   = '019'.
        wa_pocond-condition_no = wa_ekko-knumv.
        wa_pocond-cond_type    = 'RB00'.
        wa_pocond-currency     = 'BRL'.
        wa_pocond-cond_value   = wa_conditions-cond_price.
        wa_pocond-change_id    = 'U'.
        APPEND wa_pocond TO ti_pocond.
        CLEAR wa_pocond.

        wa_pocondx-itm_number    = wa_ekpo-ebelp.
        wa_pocondx-itm_numberx   = 'X'.
        wa_pocondx-cond_st_no    = '019'.
        wa_pocondx-condition_no  = wa_ekko-knumv.
        wa_pocondx-cond_type     = 'X'.
        wa_pocondx-cond_value    = 'X'.
        wa_pocondx-currency      = 'X'.
        wa_pocondx-change_id     = 'X'.
        APPEND wa_pocondx TO ti_pocondx.
        CLEAR wa_pocondx.

      ENDIF.

    ENDIF.
  ENDLOOP.

**** Popular tabela de excluir com todos os itens na lips
  LOOP AT ti_lips_aux INTO wa_lips.
    wa_excluir-zrecebimento = wa_recebimento-receb_real.
    wa_excluir-zitem        = wa_lips-posnr.
    APPEND wa_excluir TO ti_excluir.
    CLEAR wa_excluir.
  ENDLOOP.


  DELETE ti_incluir_lote WHERE qtd_wis IS INITIAL.
  CHECK ti_incluir_lote[] IS NOT INITIAL.
  APPEND LINES OF ti_incluir_lote TO ti_incluir.
  REFRESH: ti_incluir_lote[].

ENDFORM.                    " PROCESSO_LOTE
*&---------------------------------------------------------------------*
*&      Form  INCLUIR_ITEM_LOTE
*&---------------------------------------------------------------------*
FORM incluir_item_lote  USING p_vbeln TYPE vbeln
                              p_posnr TYPE posnr
                              p_menge TYPE menge_d
                              p_lote  TYPE charg_d
                              p_matnr TYPE mara-matnr
                              p_dval  TYPE datum
                              p_dfab  TYPE datum            " +0004
                              p_falta TYPE c
                        CHANGING
                              p_menge_tot TYPE menge_d.

  DATA: lv_menge TYPE char15,
        lv_data  TYPE string,
        lv_dtfab TYPE string.                               " +0004

  CLEAR wa_mat_lote.

  IF p_menge_tot IS NOT INITIAL.
    IF p_menge > p_menge_tot.
      p_menge = p_menge_tot.
    ENDIF.
  ENDIF.

  WRITE p_menge TO lv_menge NO-GROUPING DECIMALS 2.
  CONCATENATE p_dval+6(2) p_dval+4(2) p_dval(4) INTO lv_data.
  IF p_dfab IS INITIAL.
    p_dfab = p_dval - 1080. "Data de Fabricação será 1080 dias a menos que a data de validade
  ENDIF.
  CONCATENATE p_dfab+6(2) p_dfab+4(2) p_dfab(4) INTO lv_dtfab. " +0004

  IF p_falta IS NOT INITIAL.
    CLEAR lv_data.
  ENDIF.

  IF p_menge_tot >= p_menge.
    IF p_lote IS NOT INITIAL.
* Lote preenchido
      IF gt_bdc[] IS INITIAL.
* Executa tela inicial informando o numero do documento
        PERFORM bdc USING: 'SAPMV50A' '4104' space        space,
                           space      space  'BDC_OKCODE' '/00',
                           space      space  'LIKP-VBELN' p_vbeln.
      ENDIF.
* Pop up para posicionar item
      PERFORM bdc USING: 'SAPMV50A' '1000' space        space,
                         space      space  'BDC_OKCODE' '=POPO_T',
* Informa item e executa comando ENTER
                         'SAPMV50A' '0111' space         space,
                         space      space  'BDC_OKCODE'  '=WEIT',
                         space      space  'RV50A-POSNR' p_posnr,
* Clique botão para ir para tela de lote
                         'SAPMV50A' '1000' space         space,
                         space      space  'BDC_OKCODE'  '=CHSP_T',
* Clique botão para adicionar itens de lote
                         'SAPMV50A' '3000' space         space,
                         space      space  'BDC_OKCODE'  '=POAN_T',
* Informa lote, qtd sempre na segunda posição e executa ENTER
                         'SAPMV50A' '3000' space         space,
                         space      space  'BDC_OKCODE'  '/00',
                         space      space  'LIPS-CHARG(02)' p_lote,
                         space      space  'LIPS-LFIMG(02)' lv_menge.
* Verifica se é primeira vez que o material esta sendo inserido com lote, se for, posiciona duplo clique na linha 1, se não, na linha2
      READ TABLE ti_mat_lote INTO wa_mat_lote WITH KEY matnr = p_matnr.
      IF sy-subrc IS NOT INITIAL.
        PERFORM bdc USING:
         'SAPMV50A' '3000' space         space,
         space      space  'BDC_OKCODE'  '=IDET_T',
         space      space  'BDC_CURSOR'  'LIPS-POSNR(01)'.
      ELSE.
        PERFORM bdc USING:
         'SAPMV50A' '3000' space         space,
         space      space  'BDC_OKCODE'  '=IDET_T',
         space      space  'BDC_CURSOR'  'LIPS-POSNR(02)'.
      ENDIF.
      PERFORM bdc USING:
         'SAPMV50A' '3000' space         space,
         space      space  'BDC_OKCODE'  '=T\02',
         space      space  'BDC_CURSOR'  'LIPS-POSNR',
* Insere data de validade e executa ENTER
         'SAPMV50A' '3000' space         space,
         space      space  'BDC_OKCODE'  '/00',
         space      space  'LIPS-VFDAT'  lv_data,
         space      space  'LIPS-HSDAT'  lv_dtfab,          " +0004
* Volta para tela de lotes
         'SAPMV50A' '3000' space         space,
         space      space  'BDC_OKCODE'  '=BACK_T',
* Volta para tela de item
         'SAPMV50A' '3000' space         space,
         space      space  'BDC_OKCODE'  '=BACK_T'.

      wa_mat_lote-matnr = p_matnr.
      APPEND wa_mat_lote TO ti_mat_lote.

    ELSE.
* Lote em branco
      IF gt_bdc[] IS INITIAL.
        PERFORM bdc USING: 'SAPMV50A' '4104' space        space,
                           space      space  'BDC_OKCODE' '/00',
                           space      space  'LIKP-VBELN' p_vbeln.
      ENDIF.
* Pop up para posicionar item
      PERFORM bdc USING: 'SAPMV50A' '1000' space        space,
                         space      space  'BDC_OKCODE' '=POPO_T',
* Informa item e executa comando ENTER
                         'SAPMV50A' '0111' space         space,
                         space      space  'BDC_OKCODE'  '=WEIT',
                         space      space  'RV50A-POSNR' p_posnr,
* Informa quantidade e executa ENTER
                         'SAPMV50A' '1000' space               space,
                         space      space  'BDC_OKCODE'        '/00',
                         space      space  'LIPSD-G_LFIMG(01)' lv_menge.
    ENDIF.

  ENDIF.

  p_menge_tot = p_menge_tot - p_menge.
  IF p_menge_tot < 0.
    p_menge_tot = 0.
  ENDIF.

ENDFORM.                    " INCLUIR_ITEM_LOTE

*&---------------------------------------------------------------------*
*&      Form  f_grava_log_ztbnfe026
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
FORM f_grava_log_ztbnfe026 USING p_vbeln   TYPE bapiibdlvhdrchg-deliv_numb " +0002
                                 pt_return TYPE bapireturn_t " +0002
                        CHANGING p_erro TYPE sap_bool.      " +0002

  DATA: vl_itm_msg   TYPE ztbnfe026-itm_msg,                " +0002
        wl_return    TYPE bapiret2,                         " +0002
        tl_ztbnfe026 TYPE TABLE OF ztbnfe026.               " +0002
  FIELD-SYMBOLS: <fs_ztbnfe026> TYPE ztbnfe026.             " +0002

  p_erro = abap_false.
  CHECK NOT pt_return[] IS INITIAL.

  " Seleciona o registro mais recente
  SELECT SINGLE MAX( itm_msg ) INTO vl_itm_msg FROM ztbnfe026
                               WHERE vbeln = p_vbeln.

  " Busca somente mensagens de erro
  LOOP AT pt_return INTO wl_return WHERE type = c_e.        " +0002
    " Caso a remessa já tenha sido excluída em outro processamento
    " a mensagem será desconsiderada 302(VL)
    IF wl_return-id EQ 'VL' AND                             " +0002
       wl_return-number EQ '302'.                           " +0002
      CONTINUE.                                             " -0002
    ENDIF.                                                  " +0002

    APPEND INITIAL LINE TO tl_ztbnfe026 ASSIGNING <fs_ztbnfe026>. " +0002

    " Data de Criação                                       " +0002
    <fs_ztbnfe026>-data  = sy-datum.                        " +0002

    " Hora de Criação                                       " +0002
    <fs_ztbnfe026>-hora  = sy-uzeit.                        " +0002

    " Remessa                                               " +0002
    <fs_ztbnfe026>-vbeln = p_vbeln.                         " +0002

    " Item                                                  " +0002
    ADD 1 TO vl_itm_msg.                                    " +0002
    <fs_ztbnfe026>-itm_msg    = vl_itm_msg.                 " +0002

    " Classe mensagem                                       " +0002
    <fs_ztbnfe026>-id         = wl_return-id.               " +0002

    " Número da mensagem                                    " +0002
    <fs_ztbnfe026>-znumber    = wl_return-number.           " +0002

    " Variáveis de Mensagens - 1                            " +0002
    <fs_ztbnfe026>-message_v1 = wl_return-message_v1.       " +0002

    " Variáveis de Mensagens - 2                            " +0002
    <fs_ztbnfe026>-message_v2 = wl_return-message_v2.       " +0002

    " Variáveis de Mensagens - 3                            " +0002
    <fs_ztbnfe026>-message_v3 = wl_return-message_v3.       " +0002

    " Variáveis de Mensagens - 4                            " +0002
    <fs_ztbnfe026>-message_v4 = wl_return-message_v4.       " +0002

  ENDLOOP.                                                  " +0002

  CHECK NOT tl_ztbnfe026[] IS INITIAL.                      " +0002
  " Mensagens de erros encontrada                           " +0002
  p_erro = abap_true.                                       " +0002
  " Grava dados de log do processamento
  MODIFY ztbnfe026 FROM TABLE tl_ztbnfe026.                 " +0002
  COMMIT WORK AND WAIT.                                     " +0002

ENDFORM.                                                    " +0002

**&---------------------------------------------------------------------*
**&      Form  enviar_informacoes_pof
**&---------------------------------------------------------------------*
FORM enviar_informacoes_pof.

  DATA: ti_ztbmm154_item TYPE TABLE OF ztbmm154_item.

  DATA: wa_ztbmm154      TYPE ztbmm154,
        wa_ztbmm154_old  TYPE ztbmm154,
        wa_ztbmm154_item TYPE ztbmm154_item.

  DATA: vl_item  TYPE ztbmm154_item-zitem,
        vl_vbeln TYPE lips-vbeln.

  SELECT SINGLE *
    INTO wa_ztbmm154_old
    FROM ztbmm154
    WHERE stcd1  EQ <hd>-zcnpj
      AND nfenum EQ <hd>-znfenum
      AND series EQ <hd>-zseries.

  IF sy-subrc NE 0.

    CLEAR wa_ztbmm154.
    CALL FUNCTION 'GUID_CREATE'
      IMPORTING
        ev_guid_32 = wa_ztbmm154-guid.

    IF NOT <hd>-zreceb_real IS INITIAL.
      vl_vbeln = <hd>-zreceb_real.  "Compra Nacional
    ELSE.
      vl_vbeln = <hd>-zrecebimento. "Importação Direta
    ENDIF.

    SELECT werks vgbel
      INTO (wa_ztbmm154-werks, wa_ztbmm154-ebeln)
      UP TO 1 ROWS
      FROM lips
      WHERE vbeln EQ vl_vbeln.
    ENDSELECT.

    wa_ztbmm154-stcd1  = <hd>-zcnpj.
*    wa_ztbmm154-eindt  = <hd>-zlfdat.
    wa_ztbmm154-eindt  = sy-datum.
    wa_ztbmm154-uzeit  = sy-uzeit.
    wa_ztbmm154-nfenum = <hd>-znfenum.
    wa_ztbmm154-series = <hd>-zseries.
    wa_ztbmm154-status = 'A'.
    wa_ztbmm154-msg    = 'Aguardando envio'.

    LOOP AT gt_int ASSIGNING <int>.
      ADD 1 TO vl_item.
      CLEAR wa_ztbmm154_item.
      wa_ztbmm154_item-guid  = wa_ztbmm154-guid.
      wa_ztbmm154_item-zitem = vl_item.
      wa_ztbmm154_item-matnr = <int>-zmatnr.
      wa_ztbmm154_item-menge = <int>-zmengecont.
      APPEND wa_ztbmm154_item TO ti_ztbmm154_item.
    ENDLOOP.

    MODIFY ztbmm154 FROM wa_ztbmm154.
    IF sy-subrc EQ 0.
      MODIFY ztbmm154_item FROM TABLE ti_ztbmm154_item.
      IF sy-subrc EQ 0.
        COMMIT WORK AND WAIT.
      ELSE.
        ROLLBACK WORK.
      ENDIF.
    ELSE.
      ROLLBACK WORK.
    ENDIF.
  ENDIF.

ENDFORM.                    "enviar_informacoes_pof

*&---------------------------------------------------------------------*
*&      Form  f_atualizar_data_recebimento
*&---------------------------------------------------------------------*
FORM f_atualizar_data_recebimento.

  DATA: lt_ztbprt038 TYPE TABLE OF ztbprt038.

  FIELD-SYMBOLS <ztbprt038> TYPE ztbprt038.

  SELECT *
    INTO TABLE lt_ztbprt038
    FROM ztbprt038
    WHERE zrecebimento EQ <hd>-zrecebimento.

  IF NOT gt_int IS INITIAL.
    READ TABLE gt_int INTO wl_int INDEX 1.
    LOOP AT lt_ztbprt038 ASSIGNING <ztbprt038>.
      <ztbprt038>-data_receb = wl_int-dt_addrow.
    ENDLOOP.
  ENDIF.

  IF NOT lt_ztbprt038[] IS INITIAL.
    MODIFY ztbprt038 FROM TABLE lt_ztbprt038.
  ENDIF.
ENDFORM.                    "f_atualizar_data_recebimento

*Text elements
*----------------------------------------------------------
* E01 Erro na leitura da interface com o WIS
* E02 Nenhum item encontrado no wis
* E03 Erro ao buscar dados de separação(entrada) no sistemas WIS
* E04 Não foi encontrado nenhum registro de separação(entrada) no sistemas WIS
* S01 Parâmetros de Processamento


*Selection texts
*----------------------------------------------------------
* P_IDPROC         Ler WIS IdProcessado = 'S'
* P_TESTE         Teste
* S_VBELN         Recebimento

----------------------------------------------------------------------------------

