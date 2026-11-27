/*******************************************************************************
** Copyright TOTVS S.A. (2015)
** Todos os Direitos Reservados.
**
** Este fonte e de propriedade exclusiva da TOTVS, sua reproducao
** parcial ou total por qualquenarrativar meio, so podera ser feita mediante
** autorizacao expressa.
*******************************************************************************/

{include/i-prgvrs.i CCAPI380 2.00.00.000 } /*** "010000" ***/
{include/i-license-manager.i ccapi380 MCC}

 /*****************************************************************************
**
**    Programa: ccapi380.p
**
**    Data....: Novembro de 2026
**
**    Autor...: TOTVS S/A
**
**    Objetivo: Calcular os tributos da RT para a Ordem de Compra/Cota‡Æo do item.
**
**    VersÆo..: 1.00.000
**
******************************************************************************/
{ccp/ccapi380.i} /* Defini‡Æo ttTributosRT */
{rep/reapi419.i} /* Defini‡Æo tt-docum, tt-item-docum e tt-tribut-item-doc */

DEF TEMP-TABLE tt-item-docum-aux NO-UNDO
    FIELD cod-emitente  LIKE item-doc-est.cod-emitente
    FIELD serie-docto   LIKE item-doc-est.serie-docto
    FIELD nat-operacao  LIKE item-doc-est.nat-operacao
    FIELD nro-docto     LIKE item-doc-est.nro-docto
    FIELD sequencia     LIKE item-doc-est.sequencia
    FIELD numero-ordem  LIKE cotacao-item.numero-ordem.

DEF VAR h-reapi419      AS HANDLE                   NO-UNDO.
DEF VAR i-cod-emitente  LIKE docum-est.cod-emitente NO-UNDO.
DEF VAR i-seq-item      AS INTEGER                  NO-UNDO.


PROCEDURE calculaTributosRT:
/*------------------------------------------------------------------------------
  Purpose: Calcular os tributos da RT    
  Parameters: pTable: Tabela (pedido-compr, ordem-compra, cotacao-item)
              pRowid: rowid da tabela passada como parƒmetro
              pNatOper: Natureza de opera‡Æo
              ttTributosRT: Temp-table com os valores dos tributos
  Notes:       
------------------------------------------------------------------------------*/
    DEFINE INPUT PARAMETER pTable   AS CHAR    NO-UNDO.
    DEFINE INPUT PARAMETER pRowid   AS ROWID   NO-UNDO.
    DEFINE INPUT PARAMETER pNatOper AS CHAR    NO-UNDO.
    DEFINE OUTPUT PARAMETER TABLE FOR ttTributosRT.

    IF NOT VALID-HANDLE(h-reapi419) THEN
        RUN rep/reapi419.p PERSISTENT SET h-reapi419.

    EMPTY TEMP-TABLE tt-docum.
    EMPTY TEMP-TABLE tt-item-docum.
    EMPTY TEMP-TABLE tt-tribut-item-doc.
    EMPTY TEMP-TABLE tt-ct-trib-item-doc.
    
    ASSIGN i-seq-item = 0.

    CASE pTable:
        WHEN "cotacao-item":U THEN
            FOR FIRST cotacao-item NO-LOCK
                WHERE ROWID(cotacao-item) = pRowid:
                FOR FIRST ordem-compra NO-LOCK
                    WHERE ordem-compra.numero-ordem = cotacao-item.numero-ordem:
                    FOR FIRST estabelec NO-LOCK
                        WHERE estabelec.cod-estabel = ordem-compra.cod-estabel: END.           
                END.
                ASSIGN i-cod-emitente = cotacao-item.cod-emitente
                       i-seq-item     = cotacao-item.seq-cotac - 1.
            END.
        
        WHEN "ordem-compra":U THEN
            FOR FIRST ordem-compra NO-LOCK
                WHERE ROWID(ordem-compra) = pRowid:
                FOR FIRST estabelec NO-LOCK
                    WHERE estabelec.cod-estabel = ordem-compra.cod-estabel: END.           
                ASSIGN i-cod-emitente = ordem-compra.cod-emitente.
            END.
        
        WHEN "pedido-compr":U THEN
            FOR FIRST pedido-compr NO-LOCK
                WHERE ROWID(pedido-compr) = pRowid:
                FOR FIRST estabelec NO-LOCK
                    WHERE estabelec.cod-estabel = pedido-compr.cod-estabel: END.           
                ASSIGN i-cod-emitente = pedido-compr.cod-emitente.
            END.
    END CASE.
    
    CREATE tt-docum.
    ASSIGN tt-docum.cod-estabel         = IF AVAIL estabelec THEN estabelec.cod-estabel ELSE ""
           tt-docum.cod-emitente        = i-cod-emitente
           tt-docum.serie-docto         = "1"
           tt-docum.nat-operacao        = pNatOper
           tt-docum.nro-docto           = "0000001"
           tt-docum.dt-emissao          = TODAY
           tt-docum.dt-trans            = TODAY
           tt-docum.esp-docto           = 21
           tt-docum.cod-observa         = 1
           tt-docum.cidade-fato-gerador = IF AVAIL estabelec THEN estabelec.cidade ELSE ""
           tt-docum.uf-fato-gerador     = IF AVAIL estabelec THEN estabelec.estado ELSE ""
           tt-docum.cod-tipo-ente-gov   = IF AVAIL estabelec THEN INT(SUBSTRING(estabelec.char-1,400,1)) ELSE 0.
    
    IF AVAIL estabelec THEN
        ASSIGN tt-docum.cidade-fato-gerador = estabelec.cidade
               tt-docum.uf-fato-gerador     = estabelec.estado. 

    CASE pTable:
        WHEN "cotacao-item":U THEN DO:
            RUN create-tt-item-docum (INPUT cotacao-item.numero-ordem,
                                      INPUT cotacao-item.it-codigo,
                                      INPUT pNatOper,
                                      INPUT cotacao-item.preco-fornec).
            
            FOR EACH cotacao-item-trib NO-LOCK
               WHERE cotacao-item-trib.numero-ordem = cotacao-item.numero-ordem
                 AND cotacao-item-trib.cod-emitente = cotacao-item.cod-emitente
                 AND cotacao-item-trib.it-codigo    = cotacao-item.it-codigo
                 AND cotacao-item-trib.seq-cotac    = cotacao-item.seq-cotac:
                
                IF LOOKUP(cotacao-item-trib.nom-trib,"CBS,IBS UF,IBS Mun,IS":U) = 0 
                OR LOOKUP(cotacao-item-trib.cod-campo,"BASE,VALOR,COD TRIB":U) <> 0 THEN
                    NEXT.
                    
                RUN create-tt-tribut-item-doc (INPUT cotacao-item-trib.nom-trib,
                                               INPUT cotacao-item-trib.cod-campo,
                                               INPUT cotacao-item-trib.cod-conteudo).
            END.
        END.
        WHEN "ordem-compra":U THEN DO:
            RUN create-tt-item-docum (INPUT ordem-compra.numero-ordem,
                                      INPUT ordem-compra.it-codigo,
                                      INPUT pNatOper,
                                      INPUT ordem-compra.preco-fornec).
            
            FOR EACH ordem-compra-trib NO-LOCK
               WHERE ordem-compra-trib.numero-ordem = ordem-compra.numero-ordem:
                
                IF LOOKUP(ordem-compra-trib.nom-trib,"CBS,IBS UF,IBS Mun,IS":U) = 0 
                OR LOOKUP(ordem-compra-trib.cod-campo,"BASE,VALOR,COD TRIB":U) <> 0 THEN
                    NEXT.
                    
                RUN create-tt-tribut-item-doc (INPUT ordem-compra-trib.nom-trib,
                                               INPUT ordem-compra-trib.cod-campo,
                                               INPUT ordem-compra-trib.cod-conteudo).
            END.
        END.
        WHEN "pedido-compr":U THEN DO:
            FOR EACH ordem-compra NO-LOCK
                WHERE ordem-compra.num-pedido = pedido-compr.num-pedido:
                
                FIND FIRST ordem-compra-trib NO-LOCK
                     WHERE ordem-compra-trib.numero-ordem = ordem-compra.numero-ordem
                       AND ordem-compra-trib.nom-trib     = "NATUREZA":U
                       AND ordem-compra-trib.cod-campo    = "NATUREZA":U
                       AND ordem-compra-trib.cod-conteudo <> "" NO-ERROR.
                       
                RUN create-tt-item-docum (INPUT ordem-compra.numero-ordem,
                                          INPUT ordem-compra.it-codigo,
                                          INPUT IF AVAIL ordem-compra-trib THEN ordem-compra-trib.cod-conteudo ELSE pNatOper,
                                          INPUT ordem-compra.preco-fornec).
                
                FOR EACH ordem-compra-trib NO-LOCK
                   WHERE ordem-compra-trib.numero-ordem = ordem-compra.numero-ordem:
                    
                    IF LOOKUP(ordem-compra-trib.nom-trib,"CBS,IBS UF,IBS Mun,IS":U) = 0 
                    OR LOOKUP(ordem-compra-trib.cod-campo,"BASE,VALOR,COD TRIB":U) <> 0 THEN
                        NEXT.
                        
                    RUN create-tt-tribut-item-doc (INPUT ordem-compra-trib.nom-trib,
                                                   INPUT ordem-compra-trib.cod-campo,
                                                   INPUT ordem-compra-trib.cod-conteudo).
                END.
            END.
        END.
    END CASE.
    
    RUN setDtRefer             IN h-reapi419 (INPUT TODAY).
    RUN setBuscaAliqTribut     IN h-reapi419 (INPUT YES).
    
    IF CAN-FIND(FIRST tt-tribut-item-doc) THEN
        RUN setBuscaTribRT     IN h-reapi419 (INPUT NO).
        
    RUN setBuscaDescIcms       IN h-reapi419 (INPUT NO).
    RUN setRecalcCST           IN h-reapi419 (INPUT NO).
    RUN setRecalcSn            IN h-reapi419 (INPUT NO).
    RUN setImprimeChaveCenario IN h-reapi419 (INPUT NO).
    RUN setImprimeMemoriaCalc  IN h-reapi419 (INPUT NO).
    
    RUN setTtDocumento         IN h-reapi419 (INPUT TABLE tt-docum).
    RUN setTtItemDocumento     IN h-reapi419 (INPUT TABLE tt-item-docum).
    RUN setTtImpostoItem       IN h-reapi419 (INPUT TABLE tt-tribut-item-doc).
    
    RUN piExecutaCalculo       IN h-reapi419.
    
    EMPTY TEMP-TABLE tt-tribut-item-doc.
    RUN getTtImpostoItem       IN h-reapi419 (OUTPUT TABLE tt-tribut-item-doc).
    
    log-manager:write-message(">>> percorrer tribut-item-doc") no-error.
    for each tt-tribut-item-doc:
        log-manager:write-message(">>> tt-tribut-item-doc.nom-trib: " + string(tt-tribut-item-doc.nom-trib)) no-error.
    end.
                
    FOR FIRST tt-docum NO-LOCK:
    
        FOR EACH tt-item-docum NO-LOCK
           WHERE tt-item-docum.serie-docto  = tt-docum.serie-docto
             AND tt-item-docum.nro-docto    = tt-docum.nro-docto
             AND tt-item-docum.cod-emitente = tt-docum.cod-emitente
             AND tt-item-docum.nat-operacao = tt-docum.nat-operacao:
          
            FOR FIRST tt-item-docum-aux NO-LOCK
                WHERE tt-item-docum-aux.serie-docto  = tt-item-docum.serie-docto
                  AND tt-item-docum-aux.nro-docto    = tt-item-docum.nro-docto
                  AND tt-item-docum-aux.cod-emitente = tt-item-docum.cod-emitente
                  AND tt-item-docum-aux.nat-operacao = tt-item-docum.nat-operacao
                  AND tt-item-docum-aux.sequencia    = tt-item-docum.sequencia: END.
                  
            FOR EACH tt-tribut-item-doc NO-LOCK
               WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto
                 AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto
                 AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente
                 AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao
                 AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia:
                
                log-manager:write-message(">>> tributo: " + string(tt-tribut-item-doc.nom-trib)) no-error.
                
                IF LOOKUP(tt-tribut-item-doc.nom-trib,"CBS,IBS UF,IBS Mun,IS":U) = 0 THEN
                    NEXT.
                
                CASE pTable:
                    WHEN "cotacao-item":U THEN
                        RUN create-ttTributosRT (INPUT cotacao-item.numero-ordem,
                                                 INPUT cotacao-item.cod-emitente,
                                                 INPUT cotacao-item.it-codigo,
                                                 INPUT cotacao-item.seq-cotac,
                                                 INPUT tt-tribut-item-doc.nom-trib,
                                                 INPUT tt-tribut-item-doc.cod-campo,
                                                 INPUT tt-tribut-item-doc.cod-conteudo).
                    WHEN "ordem-compra":U THEN
                        RUN create-ttTributosRT (INPUT ordem-compra.numero-ordem,
                                                 INPUT 0,
                                                 INPUT "",
                                                 INPUT 0,
                                                 INPUT tt-tribut-item-doc.nom-trib,
                                                 INPUT tt-tribut-item-doc.cod-campo,
                                                 INPUT tt-tribut-item-doc.cod-conteudo).
                    WHEN "pedido-compr":U THEN
                        RUN create-ttTributosRT (INPUT tt-item-docum-aux.numero-ordem,
                                                 INPUT 0,
                                                 INPUT "",
                                                 INPUT 0,
                                                 INPUT tt-tribut-item-doc.nom-trib,
                                                 INPUT tt-tribut-item-doc.cod-campo,
                                                 INPUT tt-tribut-item-doc.cod-conteudo).
                END CASE.
            END.
        END. /*FOR EACH tt-item-docum*/
    END. /*FOR FIRST tt-docum*/
    
    IF VALID-HANDLE (h-reapi419) THEN
        RUN piFinaliza IN h-reapi419.

    RETURN "OK":U.
END PROCEDURE.


PROCEDURE create-tt-item-docum:
/*------------------------------------------------------------------------------
  Purpose: Gerar tabela tt-item-docum para enviar para o configurador    
  Parameters: pOrdem: N£mero ordem de compra
              pItCodigo: c¢digo do item
              pNatureza: c¢digo da Natureza de opera‡Æo
              pPreco: Pre‡o unit rio 
  Notes:       
------------------------------------------------------------------------------*/
    DEF INPUT PARAM pOrdem    LIKE ordem-compra.numero-ordem NO-UNDO.
    DEF INPUT PARAM pItCodigo LIKE ordem-compra.it-codigo    NO-UNDO.
    DEF INPUT PARAM pNatureza AS CHAR                        NO-UNDO.
    DEF INPUT PARAM pPreco    LIKE ordem-compra.preco-fornec NO-UNDO.
    
    FOR FIRST ITEM NO-LOCK
        WHERE ITEM.it-codigo = pItCodigo: END.
        
    ASSIGN i-seq-item = i-seq-item + 1.  
    
    CREATE tt-item-docum.
    ASSIGN tt-item-docum.cod-emitente = tt-docum.cod-emitente
           tt-item-docum.serie-docto  = tt-docum.serie-docto
           tt-item-docum.nat-operacao = tt-docum.nat-operacao
           tt-item-docum.nro-docto    = tt-docum.nro-docto
           tt-item-docum.sequencia    = i-seq-item
           tt-item-docum.it-codigo    = pItcodigo
           tt-item-docum.nat-of       = pNatureza
           tt-item-docum.class-fiscal = ITEM.class-fiscal
           tt-item-docum.quantidade   = 0
           tt-item-docum.qt-do-forn   = 0
           tt-item-docum.un           = ITEM.un
           tt-item-docum.preco-unit   = 0
           tt-item-docum.preco-total  = pPreco
           tt-item-docum.despesas     = 0
           tt-item-docum.desconto     = 0
           tt-item-docum.frete        = 0
           tt-item-docum.pedagio      = 0
           tt-item-docum.peso-liquido = 0
           tt-item-docum.icms-retido  = NO.

    CREATE tt-item-docum-aux.
    ASSIGN tt-item-docum-aux.cod-emitente = tt-docum.cod-emitente
           tt-item-docum-aux.serie-docto  = tt-docum.serie-docto
           tt-item-docum-aux.nat-operacao = tt-docum.nat-operacao
           tt-item-docum-aux.nro-docto    = tt-docum.nro-docto
           tt-item-docum-aux.sequencia    = i-seq-item
           tt-item-docum-aux.numero-ordem = pOrdem.
           
    RETURN "OK":U.
END PROCEDURE.


PROCEDURE create-tt-tribut-item-doc:
/*------------------------------------------------------------------------------
  Purpose: Gerar tabela tt-tribut-item-doc para enviar para o configurador    
  Parameters: pTabela: Nome da Tabela (cotacao-item, ordem-compra, pedido-compr)
  Notes:       
------------------------------------------------------------------------------*/
    DEF INPUT PARAM pNomTrib     AS CHAR NO-UNDO.
    DEF INPUT PARAM pCodCampo    AS CHAR NO-UNDO.
    DEF INPUT PARAM pCodConteudo AS CHAR NO-UNDO.
    
    log-manager:write-message(">>> tt-item-docum.sequencia: " + string(tt-item-docum.sequencia)) no-error.
    log-manager:write-message(">>> tt-item-docum.nat-operacao: " + string(tt-item-docum.nat-operacao)) no-error.
    log-manager:write-message(">>> tt-item-docum.cod-emitente: " + string(tt-item-docum.cod-emitente)) no-error.
    FIND FIRST tt-tribut-item-doc
         WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto   
           AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto     
           AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente  
           AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao  
           AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
           AND tt-tribut-item-doc.nom-trib          = pNomTrib
           AND tt-tribut-item-doc.cod-campo         = pCodCampo NO-ERROR.
    
    IF NOT AVAIL tt-tribut-item-doc THEN DO:
        CREATE tt-tribut-item-doc.
        ASSIGN tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto   
               tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto     
               tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente  
               tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao  
               tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
               tt-tribut-item-doc.nom-trib          = pNomTrib
               tt-tribut-item-doc.cod-campo         = pCodCampo.
    END.
    
    ASSIGN tt-tribut-item-doc.cod-conteudo = pCodConteudo.

    RETURN "OK":U.
END PROCEDURE.


PROCEDURE create-ttTributosRT:
/*------------------------------------------------------------------------------
  Purpose: Gerar tabela ttTributosRT com os tributos da RT que foram calculados 
           pelo configurador.
  Parameters: pNumeroOrdem: N£mero ordem de compra
              pCodEmitente: C¢digo do emitente
              pItCodigo: c¢digo do item
              pSequencia: Sequˆncia da cotacao
              pNomTrib: Nome do tributo (CBS, IBS UF, IBS Mun, IS)
              pCodCampo: c¢digo do campo
              pConteudo: Valor do campo
  Notes:       
------------------------------------------------------------------------------*/
    DEF INPUT PARAM pNumeroOrdem  LIKE cotacao-item.numero-ordem        NO-UNDO.
    DEF INPUT PARAM pCodEmitente  LIKE cotacao-item.cod-emitente        NO-UNDO.
    DEF INPUT PARAM pItCodigo     LIKE cotacao-item.it-codigo           NO-UNDO.
    DEF INPUT PARAM pSequencia    LIKE cotacao-item.seq-cotac           NO-UNDO.
    DEF INPUT PARAM pNomTribut    LIKE cotacao-item-trib.nom-trib       NO-UNDO.
    DEF INPUT PARAM pCodCampo     LIKE cotacao-item-trib.cod-campo      NO-UNDO.
    DEF INPUT PARAM pConteudo     LIKE cotacao-item-trib.cod-conteudo   NO-UNDO.
 
    FIND FIRST ttTributosRT 
         WHERE ttTributosRT.numero-ordem  = pNumeroOrdem
           AND ttTributosRT.cod-emitente  = pCodEmitente
           AND ttTributosRT.it-codigo     = pItCodigo
           AND ttTributosRT.seq-cotac     = pSequencia
           AND ttTributosRT.nom-trib      = pNomTribut
           AND ttTributosRT.cod-campo     = pCodCampo  NO-ERROR.
    IF NOT AVAIL ttTributosRT THEN DO:
       CREATE ttTributosRT.
       ASSIGN ttTributosRT.numero-ordem  = pNumeroOrdem
              ttTributosRT.cod-emitente  = pCodEmitente
              ttTributosRT.it-codigo     = pItCodigo
              ttTributosRT.seq-cotac     = pSequencia
              ttTributosRT.nom-trib      = pNomTribut
              ttTributosRT.cod-campo     = pCodCampo.
    END.
    
    ASSIGN ttTributosRT.cod-conteudo = pConteudo.

    RETURN "OK":U.
END PROCEDURE.


