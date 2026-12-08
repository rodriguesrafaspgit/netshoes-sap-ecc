*======================================================================*
*            *      CONFIDENCIAL E PROPRIETÁRIO         *              *
*            *       COPYRIGHT 2016, @NETSHOES          *              *
*            *     TODOS OS DIREITOS RESERVADOS         *              *
*======================================================================*
*  Versão: 0001          | Data:20/06/2017    | CH: GSC-1800           *
*  Autor: Carlos Gifone  | Analista Funcional: Leda Amaro/Vitor Altomare
*  Transação:                                                          *
*  Descrição: Ajuste para reprocessamentos de NFS bloqueada no WIS     *
*======================================================================*
*  Versão: 0002            Data:09/05/2018       CH: Projeto NFe 4.0   *
*  Autor : Zoreck          Analista Funcional: Vitor Altomare          *
*  Descrição: Tratativas DFAB                                          *
*======================================================================*
*  Versão: 0003          | Data: 18/05/2018   | CH:                    *
*  Autor: Rafael Silva   | Analista Funcional: Vitor Altomare          *
*  Descrição: Validar se processamento é do novo POF e não acionar o   *
*  serviço que realiza atualização no WIS                              *
*======================================================================*
function zfnfe008.
*"----------------------------------------------------------------------
*"*"Interface local:
*"  IMPORTING
*"     VALUE(I_NNF) TYPE  CHAR9
*"     VALUE(I_SERIE) TYPE  CHAR3
*"     VALUE(I_CNPJ) TYPE  CHAR16
*"     VALUE(I_NFEID) TYPE  CHAR44
*"     VALUE(I_NOVO_POF) TYPE  CHAR1
*"  EXPORTING
*"     VALUE(E_ERRO) TYPE  STRING
*"  TABLES
*"      T_ITENS STRUCTURE  ZESNFE011
*"      T_LOTE STRUCTURE  ZESNFE035
*"  CHANGING
*"     VALUE(C_ZTBNFE001) TYPE  ZTBNFE001
*"----------------------------------------------------------------------

  types: begin of ty_ekpo,
          ebeln type ekpo-ebeln,
          ebelp type ekpo-ebelp,
          matnr type ekpo-matnr,
          werks type ekpo-werks,
         end of ty_ekpo,

         begin of ty_marc,
           matnr type marc-matnr,
           werks type marc-werks,
           xchpf type marc-xchpf,
         end of ty_marc.


  data: wa_ztbnfe001  type ztbnfe001,
        wa_itens      type zesnfe011,
        lo_wis        type ref to zcl_interf_wis,
        wa_header_wis type zimprecebheader,
        ti_itens_wis  type table of zimprecebitem,
        ti_envio_wis  type table of zimprecebitem,
        wa_itens_wis  type zimprecebitem,
        wa_envio_wis  type zimprecebitem,
        ti_ekpo       type table of ty_ekpo,
        wa_ekpo       type ty_ekpo,
        vl_receb      type char10,
        vl_item(6)    type n,
        vl_ebeln      type ekko-ebeln,
        vl_destino    type tvarvc-low,
        vl_bsart      type ekko-bsart,
        vl_lifnr      type ekko-lifnr,
        ti_ztbnfe036  type table of ztbnfe036,
        wa_ztbnfe036  type ztbnfe036,
        wa_ztbnfe038  type ztbnfe038,
        vl_werks      type ekpo-werks,
        wa_lote       type zesnfe035,
        wa_lote_aux   type zesnfe035,
        vl_cont(4)    type n,
        ti_marc       type table of ty_marc,
        wa_marc       type ty_marc,
        vl_tabix      type sy-tabix,
        t_lote_aux    type table of zesnfe035,
        t_ztbmm105    type table of ztbmm105,
        w_ztbmm105    type ztbmm105,
        v_ean         type mara-groes,
        v_matnr_forn  type ztbmm026-matnr_forn,
        v_matnr       type mara-matnr,
        v_meins       type mara-meins.

  data vl_recebimento type zimprecebheader-zrecebimento.  "+0001

  data: wa_header   type ztbprt038,                       "+0003
        wa_item_pof type ztbprt038_item,                  "+0003
        ti_item_pof type table of ztbprt038_item.         "+0003

* Seleciona Destino RFC
  select single low
  into vl_destino
  from tvarvc
  where name = 'ZNFE_IN_DESTINATION'.

  read table t_itens into wa_itens index 1.

  if sy-subrc is not initial.
    e_erro = 'Não existem itens para atualizar no WIS'.
    return.
  endif.

  vl_ebeln = wa_itens-ponumber.

  select single *
  into wa_ztbnfe001
  from ztbnfe001
  where nfeid = i_nfeid and
        ebeln = vl_ebeln.


  select ebeln ebelp matnr werks
  into table ti_ekpo
  from ekpo
  where ebeln = vl_ebeln.

  read table ti_ekpo into wa_ekpo index 1.
  vl_werks = wa_ekpo-werks.

* Limpa numero do lote e agrupa caso material nao for administrado por lote
  select matnr werks xchpf
  into table ti_marc
  from marc
  for all entries in ti_ekpo
  where matnr = ti_ekpo-matnr and
        werks = ti_ekpo-werks.

  loop at t_lote into wa_lote.
    vl_tabix = sy-tabix.
    read table t_itens into wa_itens with key cprod = wa_lote-cprod
                                              cean  = wa_lote-cean.
    check sy-subrc is initial.
    read table ti_ekpo into wa_ekpo with key ebeln = wa_itens-ponumber
                                             ebelp = wa_itens-poitem.
    check sy-subrc is initial.
    read table ti_marc into wa_marc with key matnr = wa_ekpo-matnr
                                             werks = wa_ekpo-werks.
    check sy-subrc is initial.
    if wa_marc-xchpf is initial.
      clear: wa_lote-nlote,
             wa_lote-dval.
      modify t_lote from wa_lote index vl_tabix transporting nlote dval.
    endif.
  endloop.

  loop at t_lote into wa_lote.
    read table t_lote_aux into wa_lote_aux with key cprod = wa_lote-cprod
                                                    cean  = wa_lote-cean
                                                    nlote = wa_lote-nlote.
    if sy-subrc is initial.
      wa_lote_aux-qcom = wa_lote_aux-qcom + wa_lote-qcom.
      modify t_lote_aux from wa_lote_aux index sy-tabix transporting qcom.
    else.
      append wa_lote to t_lote_aux .
    endif.
  endloop.

  refresh: t_lote[].
  t_lote[] = t_lote_aux[].

  if i_novo_pof is initial.                                             "+0003

    if wa_ztbnfe001-wms is not initial.                                 "+0001
      shift i_nnf left deleting leading '0'.                            "+0001
      shift i_serie left deleting leading '0'.                          "+0001
      if i_serie is initial.
        i_serie = '0'.
      endif.
      select single zrecebimento from zimprecebheader                   "+0001
        into vl_recebimento                                             "+0001
        where znfenum eq i_nnf                                          "+0001
          and zseries eq i_serie                                        "+0001
          and zcnpj   eq i_cnpj.                                        "+0001
      if sy-subrc eq 0.                                                 "+0001
        vl_receb = vl_recebimento.                                      "+0001
        delete from zimprecebitem where zrecebimento = vl_recebimento.  "+0001
        commit work.                                                    "+0001
      else.                                                             "+0001
        e_erro = 'Não encontrado recebimento no WIS'.                   "+0001
        return.                                                         "+0001
      endif.                                                            "+0001
    else.                                                               "+0001

      call function 'NUMBER_GET_NEXT'
        exporting
          nr_range_nr             = '01'
          object                  = 'ZRECEB'
        importing
          number                  = vl_receb
        exceptions
          interval_not_found      = 1
          number_range_not_intern = 2
          object_not_found        = 3
          quantity_is_0           = 4
          quantity_is_not_1       = 5
          interval_overflow       = 6
          buffer_overflow         = 7
          others                  = 8.

      if sy-subrc is not initial.
        e_erro = 'Não foi possível criar range de numeração para Recebimento'.
        return.
      endif.

    endif.                                                                "+0001

  else.                                                                   "+0003

    call function 'ZFPRT007'                                              "+0003
      exporting                                                           "+0003
        i_danfe  = i_nfeid                                                "+0003
      importing                                                           "+0003
        e_header = wa_header                                              "+0003
      tables                                                              "+0003
        t_itens  = ti_item_pof.                                           "+0003

    if wa_header-zrecebimento is initial.                                 "+0003
      e_erro = 'Código de recebimento não enviado (ZRECEBIMENTO).'.       "+0003
      return.                                                             "+0003
    else.                                                                 "+0003
      vl_receb = wa_header-zrecebimento.                                  "+0003
    endif.                                                                "+0003

  endif.                                                                  "+0003

* Seleciona de/para Centro x Deposito WIS
  select *
  into table ti_ztbnfe036
  from ztbnfe036.

* Seleciona tipo de documento e fornecedor
  select single bsart lifnr
  into (vl_bsart, vl_lifnr)
  from ekko
  where ebeln = vl_ebeln.

* Verifica se Fornecedor e Centro estão cadastrados para o processo do Lote
  select single *
  into wa_ztbnfe038
  from ztbnfe038
  where lifnr = vl_lifnr and
        werks = vl_werks.

  if vl_bsart <> 'ZMP' and vl_bsart <> 'ZMID' and vl_bsart <> 'Z1P'.

    wa_header_wis-zrecebimento = vl_receb.
    wa_header_wis-zlfdat       = sy-datum.
    wa_header_wis-zsit         = '3'.
    wa_header_wis-zempresa     = '1'.
    wa_header_wis-zcnpj        = i_cnpj.
    wa_header_wis-ztpnota      = 'FOR'.
    wa_header_wis-novo_pof     = i_novo_pof.
    if vl_bsart eq 'YMID'.
      wa_header_wis-ztpnota      = 'MDN'.
    endif.
    shift i_nnf left deleting leading '0'.
    wa_header_wis-znfenum      = i_nnf.
    wa_header_wis-zseries      = i_serie.
    if wa_header_wis-zseries is initial.
      wa_header_wis-zseries = '0'.
    endif.

    loop at t_itens into wa_itens.
      read table ti_ekpo into wa_ekpo with key ebeln = wa_itens-ponumber
                                               ebelp = wa_itens-poitem.
      check sy-subrc is initial.
      vl_item = vl_item + 1.

      wa_itens_wis-zrecebimento = vl_receb.
      wa_itens_wis-zitem        = vl_item.
      wa_itens_wis-zmenge       = wa_itens-qcom.
      wa_itens_wis-zmeins       = wa_itens-ucom.
      call function 'CONVERSION_EXIT_MATN1_OUTPUT'
        exporting
          input  = wa_ekpo-matnr
        importing
          output = wa_itens_wis-zmatnr.

      read table ti_ztbnfe036 into wa_ztbnfe036 with key werks = wa_ekpo-werks.
      if sy-subrc is initial.
        wa_header_wis-zcddeposito = wa_ztbnfe036-deposito.
      endif.

      if wa_ztbnfe038 is not initial.
* Processo com Lote
        clear vl_cont.
        loop at t_lote into wa_lote where cprod = wa_itens-cprod and
                                          cean  = wa_itens-cean.
          vl_cont = vl_cont + 1.
          if vl_cont = 1.
            wa_itens_wis-zmenge = wa_lote-qcom.
            wa_itens_wis-nlote  = wa_lote-nlote.
            wa_itens_wis-dval   = wa_lote-dval.
            wa_itens_wis-dfab   = wa_lote-dfab.             " +0002
            append wa_itens_wis to ti_itens_wis.
          else.
            vl_item = vl_item + 1.
            wa_itens_wis-zitem = vl_item.
            wa_itens_wis-zmenge = wa_lote-qcom.
            wa_itens_wis-nlote  = wa_lote-nlote.
            wa_itens_wis-dval   = wa_lote-dval.
            wa_itens_wis-dfab   = wa_lote-dfab.             " +0002
            append wa_itens_wis to ti_itens_wis.
          endif.
        endloop.
      else.
* Processo sem lote
        append wa_itens_wis to ti_itens_wis.
      endif.
      clear wa_itens_wis.
    endloop.

  else.

    wa_header_wis-zrecebimento = vl_receb.
    wa_header_wis-zlfdat       = sy-datum.
    wa_header_wis-zsit         = '3'.
    wa_header_wis-zempresa     = '1'.
    wa_header_wis-zfornecedor  = vl_lifnr.
    wa_header_wis-ztpnota      = 'IMP'.
    if vl_bsart eq 'ZMID'.
      wa_header_wis-ztpnota      = 'MDI'.
    endif.

    shift i_nnf left deleting leading '0'.
    wa_header_wis-znfenum      = i_nnf.
    wa_header_wis-zseries      = i_serie.
    if wa_header_wis-zseries is initial.
      wa_header_wis-zseries = '0'.
    endif.

    loop at t_itens into wa_itens.
      read table ti_ekpo into wa_ekpo with key ebeln = wa_itens-ponumber
                                               ebelp = wa_itens-poitem.
      check sy-subrc is initial.
      vl_item = vl_item + 1.

      wa_itens_wis-zrecebimento = vl_receb.
      wa_itens_wis-zitem        = vl_item.
      wa_itens_wis-zmenge       = wa_itens-qcom.
      wa_itens_wis-zmeins       = wa_itens-ucom.
      call function 'CONVERSION_EXIT_MATN1_OUTPUT'
        exporting
          input  = wa_ekpo-matnr
        importing
          output = wa_itens_wis-zmatnr.

      read table ti_ztbnfe036 into wa_ztbnfe036 with key werks = wa_ekpo-werks.
      if sy-subrc is initial.
        wa_header_wis-zcddeposito = wa_ztbnfe036-deposito.
      endif.

      if wa_ztbnfe038 is not initial.
* Processo com Lote
        clear vl_cont.
        loop at t_lote into wa_lote where cprod = wa_itens-cprod and
                                          cean  = wa_itens-cean.
          vl_cont = vl_cont + 1.
          if vl_cont = 1.
            wa_itens_wis-zmenge = wa_lote-qcom.
            wa_itens_wis-nlote  = wa_lote-nlote.
            wa_itens_wis-dval   = wa_lote-dval.
            wa_itens_wis-dfab   = wa_lote-dfab.             " +0002
            append wa_itens_wis to ti_itens_wis.
          else.
            vl_item = vl_item + 1.
            wa_itens_wis-zitem = vl_item.
            wa_itens_wis-zmenge = wa_lote-qcom.
            wa_itens_wis-nlote  = wa_lote-nlote.
            wa_itens_wis-dval   = wa_lote-dval.
            wa_itens_wis-dfab   = wa_lote-dfab.             " +0002
            append wa_itens_wis to ti_itens_wis.
          endif.
        endloop.
      else.
* Processo sem lote
        append wa_itens_wis to ti_itens_wis.
      endif.
      clear wa_itens_wis.

    endloop.

  endif.
**********************************************************************
* Atribui caixa master se houver - Inicio
**********************************************************************
  if i_novo_pof is initial.

    data: vl_item_master(6)    type n.

    select *
    into table t_ztbmm105
    from ztbmm105
    where nfeid = i_nfeid.

    if sy-subrc is initial.
      loop at t_ztbmm105 into w_ztbmm105.
        clear: v_matnr, v_meins.
** Seleciona EAN e cadastro de material fornecedor
        if not w_ztbmm105-ean is initial.
          shift w_ztbmm105-ean left deleting leading '0'.
          select single matnr meins
          into (v_matnr, v_meins)
          from mara
          where groes = w_ztbmm105-ean.
          if sy-subrc eq 0.
            call function 'CONVERSION_EXIT_MATN1_OUTPUT'
              exporting
                input  = v_matnr
              importing
                output = v_matnr.
          endif.
        endif.

        if v_matnr is initial.
          select matnr
          into v_matnr
          from ztbmm026
          where matnr_forn = w_ztbmm105-matnr_forn.

            call function 'CONVERSION_EXIT_MATN1_OUTPUT'
              exporting
                input  = v_matnr
              importing
                output = v_matnr.

            read table ti_itens_wis into wa_itens_wis with key zmatnr = v_matnr.
            if sy-subrc eq 0.
              exit.
            endif.
          endselect.
        endif.

        read table ti_itens_wis into wa_itens_wis with key zmatnr = v_matnr.
        clear wa_envio_wis.
        vl_item_master = vl_item_master + 1.
        if sy-subrc eq 0.
          wa_envio_wis-zrecebimento = wa_itens_wis-zrecebimento.
          wa_envio_wis-zitem       = vl_item_master.
          wa_envio_wis-zmatnr      = wa_itens_wis-zmatnr.
          wa_envio_wis-zmenge      = w_ztbmm105-quantidade.
          wa_envio_wis-zmeins      = wa_itens_wis-zmeins.
          wa_envio_wis-zmengecont  = wa_itens_wis-zmengecont.
          wa_envio_wis-zreceb_real = wa_itens_wis-zreceb_real.
          wa_envio_wis-nlote       = wa_itens_wis-nlote.
          wa_envio_wis-dval        = wa_itens_wis-dval.
          wa_envio_wis-ean_master  = w_ztbmm105-ean_master.
        else.
          wa_envio_wis-zrecebimento = wa_header_wis-zrecebimento.
          wa_envio_wis-zitem       = vl_item_master.
          wa_envio_wis-zmatnr      = v_matnr.
          wa_envio_wis-zmenge      = w_ztbmm105-quantidade.
          wa_envio_wis-zmeins      = v_meins.
          wa_envio_wis-ean_master  = w_ztbmm105-ean_master.
        endif.
        append wa_envio_wis to ti_envio_wis.
      endloop.


      create object lo_wis.
      if wa_ztbnfe001-wms is initial.                            "+0001
        try.
            lo_wis->atualizar_wis( ip_header = wa_header_wis
                                   ip_itens  = ti_envio_wis ).
            sy-subrc = 0.

          catch zcx_interf_wis.
            sy-subrc = 1.
        endtry.
      endif.
**********************************************************************
* Atribui caixa master se houver - Fim
**********************************************************************
    else.
      create object lo_wis.
      if wa_ztbnfe001-wms is initial.                            "+0001
        try.
            lo_wis->atualizar_wis( ip_header = wa_header_wis
                                   ip_itens  = ti_itens_wis ).
            sy-subrc = 0.

          catch zcx_interf_wis.
            sy-subrc = 1.
        endtry.
      endif.
    endif.
  else.
* Buscar Itens atribuidos - Novo POF

*    data: wa_header type ztbprt038.                                  "-0003
*    data: ti_item_pof type table of ztbprt038_item.                  "-0003
*    data: wa_item_pof type ztbprt038_item.                           "-0003
*    call function 'ZFPRT007'                                         "-0003
*      exporting                                                      "-0003
*        i_danfe  = i_nfeid                                           "-0003
*      importing                                                      "-0003
*        e_header = wa_header                                         "-0003
*      tables                                                         "-0003
*        t_itens  = ti_item_pof.                                      "-0003
*                                                                     "-0003
*    if not ti_item_pof[] is initial.                                 "-0003
*      loop at ti_item_pof into wa_item_pof.                          "-0003
*        wa_envio_wis-zrecebimento = wa_header_wis-zrecebimento.      "-0003
*        wa_envio_wis-zitem       = wa_item_pof-nrseq.                "-0003
*        wa_envio_wis-zmatnr      = wa_item_pof-sku.                  "-0003
*        wa_envio_wis-zmenge      = wa_item_pof-quantidade.           "-0003
*        wa_envio_wis-ean_master  = wa_item_pof-ean_master.           "-0003
*        wa_envio_wis-nlote       = wa_item_pof-lote.                 "-0003
*        if wa_item_pof-validade is initial.                          "-0003
*          wa_envio_wis-dval = '00000000'.                            "-0003
*        else.                                                        "-0003
*          wa_envio_wis-dval = wa_item_pof-validade.                  "-0003
*        endif.                                                       "-0003
*                                                                     "-0003
*        select single meins                                          "-0003
*        into wa_envio_wis-zmeins                                     "-0003
*        from mara                                                    "-0003
*        where matnr = wa_item_pof-sku.                               "-0003
*                                                                     "-0003
*        call function 'CONVERSION_EXIT_MATN1_OUTPUT'                 "-0003
*          exporting                                                  "-0003
*            input  = wa_envio_wis-zmatnr                             "-0003
*          importing                                                  "-0003
*            output = wa_envio_wis-zmatnr.                            "-0003
*                                                                     "-0003
*        append wa_envio_wis to ti_envio_wis.                         "-0003
*      endloop.                                                       "-0003
*      wa_header_wis-zlfdat = wa_header-data_entrega. "Envia a data de entrega para o WIS +001 "-0003
*      create object lo_wis.                                          "-0003
*      if wa_ztbnfe001-wms is initial.                         "+0001 "-0003
*try.                                                                 "-0003
*            lo_wis->atualizar_wis( ip_header = wa_header_wis         "-0003
*                                   ip_itens  = ti_envio_wis ).       "-0003
*            sy-subrc = 0.                                            "-0003
*                                                                     "-0003
*          catch zcx_interf_wis.                                      "-0003
*            sy-subrc = 1.                                            "-0003
*        endtry.                                                      "-0003
*      endif.                                                         "-0003
*      wa_header_wis-zlfdat = sy-datum. "Retorna a data original no campo +001 "-0003
*    endif.                                                    "+0001 "-0003
  endif.

  if sy-subrc is initial.

    wa_header_wis-zstatusenviosap = 'X'.
    wa_header_wis-znfe10 = 'X'.

    if vl_bsart eq 'ZMP'.
      clear wa_header_wis-znfe10.
    endif.

    wa_ztbnfe001-wms = 'X'.
    update ztbnfe001
    set: wms = wa_ztbnfe001-wms
    where nfeid = i_nfeid and
          ebeln = vl_ebeln.

    c_ztbnfe001-wms = 'X'.

* Atualiza Tabela no PI
    call function 'ZFNFE003'
      destination vl_destino
      exporting
        i_ztbnfe001 = wa_ztbnfe001.

    modify: zimprecebheader from wa_header_wis,
            zimprecebitem   from table ti_itens_wis.
    commit work.

  else.
    e_erro = 'Erro de atualização no WIS'.
  endif.


endfunction.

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

