*======================================================================*
*            *      CONFIDENCIAL E PROPRIETÁRIO         *              *
*            *       COPYRIGHT 2014, @NETSHOES          *              *
*            *     TODOS OS DIREITOS RESERVADOS         *              *
*======================================================================*
*  Versão: 0000(Criação) | Data:31/03/2014    | CH: ATV0073            *
*  Autor: Rafael Menezes | Analista Funcional: Elisabet Sun Kodama     *
*  Descrição: Função geral para export de arquvo via FTP               *
*======================================================================*
* Modificações                                                         *
*======================================================================*
*  Versão: 0001                 | Data:13/11/2014     | CH:Q33566      *
*  Autor: Rafael Menezes | Analista Funcional: Elisabet Sun Kodama     *
*  Descrição: Persistência para conexão com o FTP                      *
*======================================================================*
*  Versão: 0002                 | Data:04/10/2017     | CH:FB-1582     *
*  Autor: Rafael Menezes | Analista Funcional:                         *
*  Descrição: Inclusão do parãmetro rename no input da função.         *
*======================================================================*

FUNCTION-POOL zgfgr003.                     "MESSAGE-ID ..

*======================================================================*
* TYPES-POOLS                                                          *
*======================================================================*
TYPE-POOLS: truxs,
            abap.

*======================================================================*
* CONSTANTS                                                            *
*======================================================================*
CONSTANTS: c_e TYPE c VALUE 'E',
           c_p TYPE c VALUE 'P'.

*======================================================================*
* TYPES                                                                *
*======================================================================*
TYPES: BEGIN OF ty_result,
        line(256) TYPE c,
       END OF ty_result,

      BEGIN OF ty_file_ftp,
        line(5000) TYPE c,
      END OF ty_file_ftp,

      BEGIN OF ty_file_ftp_string,
        line_body TYPE string,
      END OF ty_file_ftp_string.

*======================================================================*
* VARIÁVEIS GLOBAIS                                                    *
*======================================================================*
DATA: vg_slen       TYPE i,
      vg_hdl        TYPE i,
      vg_key        TYPE i VALUE 26101957,
      vg_fname(120) TYPE c,
      vg_fname_rename(120) TYPE c,                          " +0002
      wa_ztbgr001   TYPE ztbgr001,
      wa_ztbgr001_w TYPE ztbgr001,
      wa_ztbgr001_e TYPE ztbgr001,
      wa_ztbgr001_p TYPE ztbgr001,
      vg_cmd(500)   TYPE c, " Comando FTP
      vg_tam_lin    TYPE i,
      ti_file_ftp   TYPE TABLE OF ty_file_ftp WITH HEADER LINE,
      ti_file_ftp_aux TYPE TABLE OF ty_file_ftp WITH HEADER LINE,
      ti_result     TYPE TABLE OF ty_result WITH HEADER LINE.

* Variáveis locais de conexão
DATA: vg_user_ftp(30) TYPE c,
      vg_pwd_ftp(30)  TYPE c,
      vg_host_ftp(64) TYPE c,
* Início - 0001
      vg_connect TYPE sap_bool.
* Fim - 0001

----------------------------------------------------------------------------------

