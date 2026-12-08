FUNCTION-POOL zgfmm061.                     "MESSAGE-ID ..
*======================================================================*
*  Versão: 0000(Criação)    | Data: 17/07/2018    | CH: FI-1777        *
*  Autor: Luiz.C.A.Cremm    | Analista Funcional: Cristiano Bermar     *
*  Descrição: Melhorias no processo de pgto de Royalties               *
*======================================================================*
" Tipos
TYPES: BEGIN OF ty_tab,
          value TYPE char80,
        END OF ty_tab.
"Declarações locais.
DATA: tl_aedat     TYPE trg_char60,
      v_aedat      TYPE srg_char60,
      v_matnr      TYPE matnr,
      v_brand_id   TYPE mara-brand_id,
      v_ok         TYPE c,
      v_msg1       TYPE string,
      v_msg2       TYPE string,
      v_msg3       TYPE string,
      v_msg4       TYPE string,
      wa_extdata   TYPE zstmm052,
      wa_ztbmm071  TYPE ztbmm071,
      wa_ztbmm078  TYPE ztbmm078.

----------------------------------------------------------------------------------

