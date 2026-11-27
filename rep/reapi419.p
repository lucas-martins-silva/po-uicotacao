/********************************************************************************
** Copyright DATASUL S.A. (1997)
** Todos os Direitos Reservados.
**
** Este fonte e de propriedade exclusiva da DATASUL, sua reproducao
** parcial ou total por qualquer meio, so podera ser feita mediante
** autorizacao expressa.
*******************************************************************************/
USING rep.imp.*.

{include/i-prgvrs.i reapi419 2.00.00.043 } /*** "010043" 09/11/2026 16:43:27 ***/
{include/i-license-manager.i reapi419 MRE}

/*******************************************************************************
**
**       Programa: REAPI419
**
**       Data....: Junho de 2021
**
**       Objetivo: Simulador Impostos Entrada
**
**       Versao..: 1.00.000
**
*******************************************************************************/

{utp/ut-glob.i}
{rep/reapi419.i}

DEF TEMP-TABLE tb-wt-docto              NO-UNDO LIKE wt-docto.
DEF TEMP-TABLE tb-wt-it-docto           NO-UNDO LIKE wt-it-docto.
DEF TEMP-TABLE tb-wt-it-imposto         NO-UNDO LIKE wt-it-imposto.
DEF TEMP-TABLE tb-ct-trib-wt-item-docto NO-UNDO LIKE ct-trib-wt-item-docto.

{dibo/bodi613calc.i3}  //defini‡Æo da tb-wt-it-impostoCBSIBS
{dibo/bodi01141.i tt-relacto-tributo} /*temp-table do cdapi1005*/

DEF TEMP-TABLE tt-sit-tribut NO-UNDO
    FIELD cdn-tribut     AS INT
    FIELD cdn-sit-tribut AS INT
    FIELD seq-tab-comb   AS INT.

DEF TEMP-TABLE tt-retorna-rowid NO-UNDO
    FIELD cdn-tribut            AS INT
    FIELD rw-sit-tribut-relacto AS ROWID.

DEF BUFFER b-natur-oper FOR natur-oper. /*Buffer aux p/ natureza fiscal itens*/
DEF BUFFER b-emit-estab FOR emitente.

DEFINE VARIABLE h-bodi317im2bra   AS HANDLE  NO-UNDO.
DEFINE VARIABLE h-cdapi995        AS HANDLE  NO-UNDO.
DEFINE VARIABLE h-bodi613calc2    AS HANDLE  NO-UNDO.
DEFINE VARIABLE h-cdcfgfiscal     AS HANDLE  NO-UNDO.
DEFINE VARIABLE h-cd4337          AS HANDLE  NO-UNDO.
DEFINE VARIABLE h-cd4338          AS HANDLE  NO-UNDO.
DEFINE VARIABLE h-reapi414        AS HANDLE  NO-UNDO.
DEFINE VARIABLE h-cdapi1001       AS HANDLE  NO-UNDO. 
DEFINE VARIABLE l-procedimento-ok AS LOGICAL NO-UNDO.

DEFINE VARIABLE dt-refer           AS DATE     INITIAL TODAY NO-UNDO.
DEFINE VARIABLE l-busca-aliq-trib  AS LOGICAL  INITIAL YES   NO-UNDO.
DEFINE VARIABLE l-busca-trib-rt    AS LOGICAL  INITIAL YES   NO-UNDO.
DEFINE VARIABLE l-busca-desc-icms  AS LOGICAL  INITIAL YES   NO-UNDO.
DEFINE VARIABLE l-recalc-cst       AS LOGICAL  INITIAL YES   NO-UNDO.
DEFINE VARIABLE l-recal-simp-nac   AS LOGICAL  INITIAL YES   NO-UNDO.
DEFINE VARIABLE imp-chave-cenario  AS LOGICAL  INITIAL NO    NO-UNDO.
DEFINE VARIABLE imp-mem-calc       AS LOGICAL  INITIAL NO    NO-UNDO.
DEFINE VARIABLE separarOrigemDoCST AS LOGICAL  INITIAL NO    NO-UNDO.
DEFINE VARIABLE l-piInicializa     AS LOGICAL  INITIAL NO    NO-UNDO.
DEFINE VARIABLE lSujTribMonofasica AS LOGICAL  INITIAL NO    NO-UNDO.
DEFINE VARIABLE de-valor-un-pis    AS DEC                    NO-UNDO.
DEFINE VARIABLE de-valor-un-cofins AS DEC                    NO-UNDO.
DEFINE VARIABLE de-valor-ipi-unid  LIKE item.valor-ipi-beb   NO-UNDO.

DEF VAR l-NT2024002 AS LOG INITIAL NO NO-UNDO.
ASSIGN l-NT2024002 = CAN-FIND (FIRST funcao no-lock 
                               WHERE funcao.cd-funcao = "spp-NT2024002"
                                 AND funcao.ativo     = YES). 

PROCEDURE setDtRefer:
    DEFINE INPUT PARAM pDtReferCalc AS DATE NO-UNDO.
    ASSIGN dt-refer = pDtReferCalc.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setBuscaAliqTribut:
    DEFINE INPUT PARAM pBuscaAliqTribut AS LOGICAL NO-UNDO.
    ASSIGN l-busca-aliq-trib = pBuscaAliqTribut.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setbuscaTribRT:
    DEFINE INPUT PARAM pBuscaTribRT AS LOGICAL NO-UNDO.
    ASSIGN l-busca-trib-rt = pBuscaTribRT.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setBuscaDescIcms:
    DEFINE INPUT PARAM pBuscaDescIcms AS LOGICAL NO-UNDO.
    ASSIGN l-busca-desc-icms = pBuscaDescIcms.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setRecalcCST:
    DEFINE INPUT PARAM pRecalcCST AS LOGICAL NO-UNDO.
    ASSIGN l-recalc-cst = pRecalcCST.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setRecalcSn:
    DEFINE INPUT PARAM pRecalcSn AS LOGICAL NO-UNDO.
    ASSIGN l-recal-simp-nac = pRecalcSn.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setImprimeChaveCenario:
    DEFINE INPUT PARAM pImprimeChaveCenario AS LOGICAL NO-UNDO.
    ASSIGN imp-chave-cenario = pImprimeChaveCenario.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setImprimeMemoriaCalc:
    DEFINE INPUT PARAM pImprimeMemoriaCalc AS LOGICAL NO-UNDO.
    ASSIGN imp-mem-calc = pImprimeMemoriaCalc.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setSepararOrigemDoCST:
    DEFINE INPUT PARAM pSepararOrigemDoCST AS LOGICAL NO-UNDO.
    ASSIGN separarOrigemDoCST = pSepararOrigemDoCST.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setTtDocumento:
    DEFINE INPUT PARAM TABLE FOR tt-docum.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setTtItemDocumento:
    DEFINE INPUT PARAM TABLE FOR tt-item-docum.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setTtImpostoItem:
    DEFINE INPUT PARAM TABLE FOR tt-tribut-item-doc.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE getTtImpostoItem:
    DEFINE OUTPUT PARAM TABLE FOR tt-tribut-item-doc.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE getTtCtTribItemDoc:
    DEFINE OUTPUT PARAM TABLE FOR tt-ct-trib-item-doc.

    RETURN "OK":U.
END PROCEDURE.


PROCEDURE piExecutaCalculo:

    DEF VAR de-valor-desc-icms  AS DECIMAL                             NO-UNDO.
    DEF VAR de-vl-simplesnac    AS DECIMAL                             NO-UNDO.
    DEF VAR cd-trib-ipi-aux     LIKE item-doc-est.cd-trib-ipi          NO-UNDO.
    DEF VAR cd-trib-icm-aux     LIKE item-doc-est.cd-trib-icm          NO-UNDO.
    DEF VAR cd-trib-iss-aux     LIKE item-doc-est.cd-trib-iss          NO-UNDO.
    DEF VAR cd-trib-pis         LIKE item-doc-est.idi-tributac-pis     NO-UNDO.
    DEF VAR cd-trib-cofins      LIKE item-doc-est.idi-tributac-cofins  NO-UNDO.
    DEF VAR de-aliq-ipi-aux     LIKE item-doc-est.aliquota-ipi         NO-UNDO.
    DEF VAR de-aliq-icm-aux     LIKE item-doc-est.aliquota-icm         NO-UNDO.
    DEF VAR de-aliq-iss-aux     LIKE item-doc-est.aliquota-iss         NO-UNDO.
    DEF VAR de-aliquota-pis     AS DEC FORMAT ">>9.9999"               NO-UNDO.      
    DEF VAR de-aliquota-cofins  AS DEC FORMAT ">>9.9999"               NO-UNDO.
    DEF VAR de-perc-red-ipi-aux LIKE natur-oper.perc-red-ipi           NO-UNDO.
    DEF VAR de-perc-red-icm-aux LIKE natur-oper.perc-red-icm           NO-UNDO.
    DEF VAR de-perc-red-pis     AS DEC FORMAT ">>9.9999"               NO-UNDO.
    DEF VAR de-perc-red-cofins  AS DEC FORMAT ">>9.9999"               NO-UNDO.
    DEF VAR l-retido-aux        LIKE item-doc-est.log-2                NO-UNDO.
    DEF VAR de-base-pis         LIKE item-doc-est.base-pis             NO-UNDO.
    DEF VAR de-base-cofins      LIKE item-doc-est.val-base-calc-cofins NO-UNDO.
    DEF VAR de-vl-pis           LIKE item-doc-est.valor-pis            NO-UNDO.
    DEF VAR de-vl-cofins        LIKE item-doc-est.val-cofins           NO-UNDO.
    DEF VAR cd-trib-aux         AS INT FORMAT "9"                      NO-UNDO.
    DEF VAR de-aliq-aux         AS DEC FORMAT ">>9.9999"               NO-UNDO.      

    IF NOT l-piInicializa THEN
        RUN piInicializa.

    RUN piLimpaTtCalc.

    FOR FIRST tt-docum NO-LOCK:

         FIND FIRST natur-oper NO-LOCK 
              WHERE natur-oper.nat-operacao = tt-docum.nat-operacao NO-ERROR.
         
         FIND FIRST emitente NO-LOCK
              WHERE emitente.cod-emitente = tt-docum.cod-emitente NO-ERROR.
         
         FIND FIRST estabelec NO-LOCK
              WHERE estabelec.cod-estabel = tt-docum.cod-estabel NO-ERROR.
         
         IF NOT AVAIL natur-oper OR 
            NOT AVAIL emitente   OR 
            NOT AVAIL estabelec  THEN 
             RETURN "NOK":U.

         IF (AVAIL natur-oper AND natur-oper.tipo-compra = 3) OR /*Devolucao Cliente*/
            (AVAIL natur-oper AND natur-oper.tp-oper-terc = 5) THEN /*Devolucao Consignacao*/
             FIND FIRST b-emit-estab NO-LOCK
                  WHERE b-emit-estab.cod-emitente = tt-docum.cod-emitente NO-ERROR.
         ELSE 
             FIND FIRST b-emit-estab NO-LOCK 
                  WHERE b-emit-estab.cod-emitente = estabelec.cod-emitente NO-ERROR.

         RUN createTbWtDocto (INPUT tt-docum.cod-emitente,
                              INPUT tt-docum.nro-docto,   
                              INPUT tt-docum.nat-operacao,
                              INPUT tt-docum.serie-docto,
                              INPUT tt-docum.cod-estabel, 
                              INPUT dt-refer,
                              INPUT tt-docum.esp-docto,
                              INPUT tt-docum.estab-de-or). 

         FOR EACH tt-item-docum NO-LOCK
            WHERE tt-item-docum.serie-docto  = tt-docum.serie-docto  
              AND tt-item-docum.nro-docto    = tt-docum.nro-docto    
              AND tt-item-docum.cod-emitente = tt-docum.cod-emitente 
              AND tt-item-docum.nat-operacao = tt-docum.nat-operacao:
          
             IF tt-item-docum.nat-of <> "" THEN 
                 FIND FIRST b-natur-oper WHERE b-natur-oper.nat-operacao = tt-item-docum.nat-of NO-LOCK NO-ERROR.
             ELSE 
                 FIND FIRST b-natur-oper WHERE b-natur-oper.nat-operacao = tt-item-docum.nat-operacao NO-LOCK NO-ERROR.

             RUN createTbWtItDocto (INPUT tt-item-docum.sequencia,     
                                    INPUT tt-item-docum.it-codigo,     
                                    INPUT tt-item-docum.quantidade,    
                                    INPUT tt-item-docum.qt-do-forn,
                                    INPUT tt-item-docum.preco-total,
                                    INPUT (tt-item-docum.desconto + tt-item-docum.val-desc-icms),   
                                    INPUT IF b-natur-oper.log-icms-presmdo THEN 0 ELSE (tt-item-docum.despesas - tt-item-docum.pedagio),   
                                    INPUT IF b-natur-oper.log-icms-presmdo THEN 0 ELSE tt-item-docum.frete,
                                    INPUT tt-item-docum.pedagio,
                                    INPUT IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-item-docum.nat-operacao,
                                    INPUT tt-item-docum.serie-comp,
                                    INPUT tt-item-docum.nro-comp,
                                    INPUT tt-item-docum.nat-comp,
                                    INPUT tt-item-docum.seq-comp,
                                    INPUT tt-item-docum.data-comp,
                                    INPUT tt-item-docum.class-fiscal,
                                    INPUT tt-item-docum.un,
                                    INPUT tt-item-docum.peso-liquido). 

             ASSIGN l-retido-aux = tt-item-docum.icms-retido.
           
             FOR EACH tt-tribut-item-doc NO-LOCK
                WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto   
                  AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto     
                  AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente  
                  AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao  
                  AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
                  AND tt-tribut-item-doc.cod-campo         = AtributoImposto:ALIQUOTA:
                 CASE tt-tribut-item-doc.nom-trib:
                     WHEN "IPI"    THEN ASSIGN de-aliq-ipi-aux    = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "ICMS"   THEN ASSIGN de-aliq-icm-aux    = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "ISS"    THEN ASSIGN de-aliq-iss-aux    = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "PIS"    THEN ASSIGN de-aliquota-pis    = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "COFINS" THEN ASSIGN de-aliquota-cofins = dec(tt-tribut-item-doc.cod-conteudo).
                 END CASE.
             END.

             FOR EACH tt-tribut-item-doc NO-LOCK
                WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto   
                  AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto     
                  AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente  
                  AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao  
                  AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
                  AND tt-tribut-item-doc.cod-campo         = AtributoImposto:COD-TRIB:
                 CASE tt-tribut-item-doc.nom-trib:
                     WHEN "IPI"    THEN ASSIGN cd-trib-ipi-aux = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "ICMS"   THEN ASSIGN cd-trib-icm-aux = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "ISS"    THEN ASSIGN cd-trib-iss-aux = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "PIS"    THEN ASSIGN cd-trib-pis     = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "COFINS" THEN ASSIGN cd-trib-cofins  = dec(tt-tribut-item-doc.cod-conteudo).
                 END CASE.
             END.

             FOR EACH tt-tribut-item-doc NO-LOCK
                WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto   
                  AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto     
                  AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente  
                  AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao  
                  AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
                  AND tt-tribut-item-doc.cod-campo         = AtributoImposto:PERC-REDUC-BC:
                 CASE tt-tribut-item-doc.nom-trib:
                     WHEN "IPI"  THEN ASSIGN de-perc-red-ipi-aux = dec(tt-tribut-item-doc.cod-conteudo).
                     WHEN "ICMS" THEN ASSIGN de-perc-red-icm-aux = dec(tt-tribut-item-doc.cod-conteudo).
                 END CASE.
             END.

             IF  l-NT2024002
             AND b-natur-oper.tipo-compra = 9 THEN DO: /*Nota cr‚dito/d‚bito*/ 
                ASSIGN de-aliq-ipi-aux     = 0
                       de-aliq-icm-aux     = 0
                       de-aliq-iss-aux     = 0
                       de-aliquota-pis     = 0
                       de-aliquota-cofins  = 0
                       de-perc-red-ipi-aux = 0
                       de-perc-red-icm-aux = 0
                       cd-trib-ipi-aux     = 2  /*isento*/
                       cd-trib-icm-aux     = 2  /*isento*/
                       cd-trib-iss-aux     = 2  /*isento*/
                       cd-trib-pis         = 2   /*isento*/
                       cd-trib-cofins      = 2. /*isento*/
                       
                       
             END.  
             
             IF l-busca-aliq-trib THEN DO:
                 RUN busca-aliq-trib-red (INPUT  tt-item-docum.it-codigo,   
                                          INPUT  tt-item-docum.nro-comp,
                                          INPUT  tt-item-docum.serie-comp,
                                          INPUT  tt-item-docum.seq-comp,
                                          INPUT  tt-docum.cod-estabel,  
                                          INPUT  tt-item-docum.class-fiscal,
                                          INPUT  IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-item-docum.nat-operacao,
                                          INPUT  dt-refer,
                                          INPUT  tt-docum.cod-observa,
                                          INPUT  tt-item-docum.quantidade,
                                          INPUT-OUTPUT cd-trib-ipi-aux,
                                          INPUT-OUTPUT cd-trib-icm-aux,
                                          INPUT-OUTPUT cd-trib-iss-aux,
                                          INPUT-OUTPUT cd-trib-pis,      
                                          INPUT-OUTPUT cd-trib-cofins,   
                                          INPUT-OUTPUT de-aliq-ipi-aux,
                                          INPUT-OUTPUT de-aliq-icm-aux,
                                          INPUT-OUTPUT de-aliq-iss-aux,         
                                          INPUT-OUTPUT de-aliquota-pis,      
                                          INPUT-OUTPUT de-aliquota-cofins,
                                          INPUT-OUTPUT de-perc-red-ipi-aux,
                                          INPUT-OUTPUT de-perc-red-icm-aux,
                                          INPUT-OUTPUT de-perc-red-pis,
                                          INPUT-OUTPUT de-perc-red-cofins,
                                          OUTPUT l-retido-aux,
                                          OUTPUT de-valor-un-pis,
                                          OUTPUT de-valor-un-cofins). 
                 IF  l-NT2024002
                 AND natur-oper.tipo-compra = 9 THEN DO: /*Nota cr‚dito/d‚bito*/ 
                    ASSIGN de-aliq-ipi-aux     = 0
                           de-aliq-icm-aux     = 0
                           de-aliq-iss-aux     = 0
                           de-aliquota-pis     = 0
                           de-aliquota-cofins  = 0
                           de-perc-red-ipi-aux = 0
                           de-perc-red-icm-aux = 0
                           cd-trib-ipi-aux     = 2  /*isento*/
                           cd-trib-icm-aux     = 2  /*isento*/
                           cd-trib-iss-aux     = 2  /*isento*/
                           cd-trib-pis         = 2   /*isento*/
                           cd-trib-cofins      = 2. /*isento*/
                           
                           
                 END.
                 IF l-busca-trib-rt THEN
                    RUN sugereAliquotasCBSIBS.                        
             END.
             ELSE DO:
                 /*Dev Cliente e Dev Consignacao: Nao sobrepor o que buscou da NF de saida*/                                     
                 IF (natur-oper.tipo-compra = 3 OR natur-oper.tp-oper-terc = 5) AND tt-item-docum.nro-comp <> "" THEN DO: 
                     FOR FIRST it-nota-fisc NO-LOCK
                         WHERE it-nota-fisc.cod-estabel = tt-docum.cod-estabel
                           AND it-nota-fisc.serie       = tt-item-docum.serie-comp
                           AND it-nota-fisc.nr-nota-fis = tt-item-docum.nro-comp
                           AND it-nota-fisc.nr-seq-fat  = tt-item-docum.seq-comp:
                           ASSIGN de-valor-un-pis     = IF it-nota-fisc.idi-forma-calc-pis    = 2 THEN it-nota-fisc.val-unit-pis    ELSE 0
                                  de-valor-un-cofins  = IF it-nota-fisc.idi-forma-calc-cofins = 2 THEN it-nota-fisc.val-unit-cofins ELSE 0
                                  de-perc-red-pis    = DEC(SUBSTRING(it-nota-fisc.char-2,86,5)) 
                                  de-perc-red-cofins = DEC(SUBSTRING(it-nota-fisc.char-2,91,5)).

                          IF de-valor-un-pis <> 0 OR de-valor-un-cofins <> 0 THEN DO:
                              FOR FIRST ext-it-nota-fisc NO-LOCK
                                  WHERE ext-it-nota-fisc.cod-estabel = it-nota-fisc.cod-estabel
                                    AND ext-it-nota-fisc.serie       = it-nota-fisc.serie      
                                    AND ext-it-nota-fisc.nr-nota-fis = it-nota-fisc.nr-nota-fis
                                    AND ext-it-nota-fisc.nr-seq-fat  = it-nota-fisc.nr-seq-fat 
                                    AND ext-it-nota-fisc.it-codigo   = it-nota-fisc.it-codigo
                                    AND ext-it-nota-fisc.cod-param   = "inf-PIS/COFINS":U: 

                                 FOR FIRST ITEM NO-LOCK
                                     WHERE ITEM.it-codigo = it-nota-fisc.it-codigo: END.

                                 FOR FIRST item-dist NO-LOCK
                                     WHERE item-dist.it-codigo = it-nota-fisc.it-codigo: 
                                     IF TRIM(SUBSTRING(item-dist.char-2,27,6)) <> "" AND /*Unid Pis*/
                                        TRIM(SUBSTRING(item-dist.char-2,27,6)) <> item.un THEN
                                         ASSIGN de-valor-un-pis = ROUND((ext-it-nota-fisc.val-livre-3 / it-nota-fisc.qt-faturada[1] * tt-item-docum.quantidade), 2).

                                     IF TRIM(SUBSTRING(item-dist.char-2,21,6)) <> "" AND /*Unid Cofins*/
                                        TRIM(SUBSTRING(item-dist.char-2,21,6)) <> item.un THEN
                                         ASSIGN de-valor-un-cofins = ROUND((ext-it-nota-fisc.val-livre-6 / it-nota-fisc.qt-faturada[1] * tt-item-docum.quantidade), 2).
                                 END.
                              END.
                          END. 
                     END. 
                 END.
                 ELSE DO:
                     FIND FIRST ITEM NO-LOCK
                          WHERE ITEM.it-codigo = tt-item-docum.it-codigo NO-ERROR.

                     RUN pi-tributa-aliquota-pis IN h-cd4337 (BUFFER estabelec,
                                                              BUFFER item,
                                                              BUFFER emitente,
                                                              BUFFER natur-oper,
                                                              INPUT  dt-refer,
                                                              OUTPUT cd-trib-aux,
                                                              OUTPUT de-aliq-aux,
                                                              OUTPUT de-valor-un-pis,
                                                              OUTPUT de-perc-red-pis).

                     RUN pi-tributa-aliquota-cofins IN h-cd4337 (BUFFER estabelec,
                                                                 BUFFER item,
                                                                 BUFFER emitente,
                                                                 BUFFER natur-oper,
                                                                 INPUT  dt-refer,
                                                                 OUTPUT cd-trib-aux,
                                                                 OUTPUT de-aliq-aux,
                                                                 OUTPUT de-valor-un-cofins,
                                                                 OUTPUT de-perc-red-cofins).                                                                                           
                 END.
             END.

             RUN createTbWtItImposto (INPUT tt-item-docum.sequencia,
                                      INPUT de-aliq-ipi-aux,
                                      INPUT de-aliq-icm-aux,
                                      INPUT de-aliq-iss-aux,
                                      INPUT cd-trib-ipi-aux,
                                      INPUT cd-trib-icm-aux,
                                      INPUT cd-trib-iss-aux,
                                      INPUT l-retido-aux,
                                      INPUT de-perc-red-ipi-aux,
                                      INPUT de-perc-red-icm-aux,
                                      INPUT b-natur-oper.perc-red-iss).
                                      
             RUN createTempTableImpostosCBSIBS.

             IF tt-docum.cod-observa <> 4 THEN DO: /*Nao eh servico*/

                 IF l-busca-desc-icms THEN DO:
                     RUN calculaDescICMS (INPUT  tt-item-docum.sequencia,
                                          INPUT  tt-docum.cod-observa,
                                          INPUT  tt-item-docum.preco-total,
                                          INPUT  tt-item-docum.desconto,
                                          INPUT  tt-item-docum.serie-docto,
                                          INPUT  tt-item-docum.nro-docto,
                                          INPUT  tt-item-docum.cod-emitente,
                                          INPUT  tt-item-docum.nat-operacao,
                                          OUTPUT tt-item-docum.val-desc-icms).
                 END.

                 ASSIGN de-valor-desc-icms = tt-item-docum.val-desc-icms.
             END.

             ASSIGN de-vl-simplesnac = 0.
             FOR EACH tt-tribut-item-doc NO-LOCK
                WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto   
                  AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto     
                  AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente  
                  AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao  
                  AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
                  AND tt-tribut-item-doc.nom-trib          = rep.imp.Imposto:SIMPLES
                  AND tt-tribut-item-doc.cod-campo         = AtributoImposto:VALOR:
                 ASSIGN de-vl-simplesnac = DEC(tt-tribut-item-doc.cod-conteudo).
             END.

             RUN calc-ipi-iss-icms (INPUT tt-item-docum.sequencia,                                                                  
                                    INPUT tt-docum.cod-observa,
                                    INPUT IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-item-docum.nat-operacao,    
                                    INPUT tt-item-docum.nro-comp,                                                                   
                                    INPUT tt-item-docum.serie-comp,                                                                 
                                    INPUT tt-docum.cod-estabel).

             RUN calc-pis-cofins (INPUT  IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-item-docum.nat-operacao,    
                                  INPUT  tt-item-docum.nro-comp,
                                  INPUT  tt-item-docum.serie-comp,                                                                 
                                  INPUT  tt-docum.cod-estabel,
                                  INPUT  tt-item-docum.seq-comp,
                                  INPUT  tt-item-docum.quantidade,  
                                  INPUT  DEC(tt-item-docum.preco-total),
                                  INPUT  tt-item-docum.despesas,   
                                  INPUT  DEC(tt-item-docum.desconto + tt-item-docum.val-desc-icms),
                                  INPUT  cd-trib-ipi-aux,
                                  INPUT  de-vl-simplesnac,
                                  INPUT  cd-trib-pis,   
                                  INPUT  cd-trib-cofins,
                                  INPUT  de-aliquota-pis,   
                                  INPUT  de-aliquota-cofins,
                                  INPUT  de-perc-red-pis,   
                                  INPUT  de-perc-red-cofins,
                                  INPUT  de-valor-un-pis,
                                  INPUT  de-valor-un-cofins,
                                  OUTPUT de-base-pis,
                                  OUTPUT de-base-cofins,
                                  OUTPUT de-vl-pis,
                                  OUTPUT de-vl-cofins).

             FOR EACH tb-wt-it-docto EXCLUSIVE-LOCK 
                 WHERE tb-wt-it-docto.seq-wt-docto    = 1
                   AND tb-wt-it-docto.seq-wt-it-docto = tt-item-docum.sequencia:
                 ASSIGN OVERLAY(tb-wt-it-docto.char-1,100,7) = STRING(de-aliquota-pis)   
                        OVERLAY(tb-wt-it-docto.char-1,107,7) = STRING(de-aliquota-cofins)
                        OVERLAY(tb-wt-it-docto.char-2,86,5) = STRING(de-perc-red-pis)
                        OVERLAY(tb-wt-it-docto.char-2,91,5) = STRING(de-perc-red-cofins)
                        OVERLAY(tb-wt-it-docto.char-2,96,1) = STRING(cd-trib-pis)
                        OVERLAY(tb-wt-it-docto.char-2,97,1) = STRING(cd-trib-cofins).
             END.  
                 
             FOR EACH tb-wt-it-imposto EXCLUSIVE-LOCK:
                ASSIGN tb-wt-it-imposto.vl-pis               = de-vl-pis
                       tb-wt-it-imposto.vl-cofins            = de-vl-cofins.
             END.    
           
             RUN calc-config-trib (INPUT tt-item-docum.sequencia).
            
             RUN gravaTtImposto (INPUT tt-item-docum.serie-docto, 
                                 INPUT tt-item-docum.nro-docto,   
                                 INPUT tt-item-docum.cod-emitente,
                                 INPUT tt-item-docum.nat-operacao,
                                 INPUT tt-item-docum.sequencia,
                                 INPUT tt-item-docum.it-codigo,
                                 INPUT IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-item-docum.nat-operacao,
                                 INPUT tt-docum.cod-observa,
                                 INPUT tt-item-docum.nro-comp,
                                 INPUT cd-trib-icm-aux, 
                                 INPUT de-aliquota-pis,
                                 INPUT de-aliquota-cofins,
                                 INPUT de-base-pis,
                                 INPUT de-base-cofins,
                                 INPUT de-vl-pis,
                                 INPUT de-vl-cofins).
                    
             IF l-recalc-cst THEN DO:
                 RUN calculo-cst (INPUT tt-item-docum.it-codigo,          
                                  INPUT tt-item-docum.sequencia,          
                                  INPUT tt-docum.cod-estabel,           
                                  INPUT IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-item-docum.nat-operacao,
                                  INPUT tt-item-docum.class-fiscal,       
                                  INPUT dt-refer,
                                  INPUT tt-item-docum.serie-docto,           
                                  INPUT tt-item-docum.nro-docto,             
                                  INPUT tt-item-docum.cod-emitente,          
                                  INPUT tt-item-docum.nat-operacao,          
                                  INPUT cd-trib-icm-aux,
                                  INPUT cd-trib-ipi-aux,        
                                  INPUT de-aliq-ipi-aux,       
                                  INPUT cd-trib-pis,      
                                  INPUT de-aliquota-pis,          
                                  INPUT cd-trib-cofins,   
                                  INPUT de-aliquota-cofins,        
                                  INPUT l-retido-aux,
                                  INPUT tt-item-docum.serie-comp,         
                                  INPUT tt-item-docum.nro-comp,
                                  INPUT tt-item-docum.seq-comp).
                                  
                 RUN retornaInfoRelacClassTrib.                 
             END. /*IF l-recalc-cst THEN*/

             IF l-recal-simp-nac AND 
                SUBSTRING(emitente.char-1,133,1) = "S":U  AND /*Optante do Simples Nacional*/
                tt-docum.cod-observa <> 3 THEN DO: /*diferente de devolucao*/
                 
                 RUN sugere-simples-nacional (INPUT tt-item-docum.it-codigo,
                                              INPUT tt-docum.cod-estabel,
                                              INPUT IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-item-docum.nat-operacao,
                                              INPUT tt-item-docum.class-fiscal,
                                              INPUT dt-refer,
                                              INPUT tt-item-docum.serie-docto,
                                              INPUT tt-item-docum.nro-docto,
                                              INPUT tt-item-docum.cod-emitente,            
                                              INPUT tt-item-docum.nat-operacao,            
                                              INPUT tt-item-docum.sequencia).

                 IF CAN-FIND (FIRST funcao
                              WHERE funcao.cd-funcao = "spp-deduz-sn-pis-cofins":U
                                AND funcao.ativo) THEN DO:
                     FOR EACH tt-tribut-item-doc NO-LOCK
                        WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto   
                          AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto     
                          AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente  
                          AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao  
                          AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
                          AND tt-tribut-item-doc.nom-trib          = rep.imp.Imposto:SIMPLES
                          AND tt-tribut-item-doc.cod-campo         = AtributoImposto:VALOR:
                         ASSIGN de-vl-simplesnac = DEC(tt-tribut-item-doc.cod-conteudo).
                     END.

                     RUN calc-pis-cofins (INPUT  IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-item-docum.nat-operacao,    
                                          INPUT  tt-item-docum.nro-comp,
                                          INPUT  tt-item-docum.serie-comp,                                                                 
                                          INPUT  tt-docum.cod-estabel,
                                          INPUT  tt-item-docum.seq-comp,
                                          INPUT  tt-item-docum.quantidade,  
                                          INPUT  DEC(tt-item-docum.preco-total),
                                          INPUT  tt-item-docum.despesas,   
                                          INPUT  DEC(tt-item-docum.desconto + tt-item-docum.val-desc-icms),
                                          INPUT  cd-trib-ipi-aux,
                                          INPUT  de-vl-simplesnac,
                                          INPUT  cd-trib-pis,   
                                          INPUT  cd-trib-cofins,
                                          INPUT  de-aliquota-pis,   
                                          INPUT  de-aliquota-cofins,
                                          INPUT  de-perc-red-pis,   
                                          INPUT  de-perc-red-cofins,
                                          INPUT  de-valor-un-pis,
                                          INPUT  de-valor-un-cofins,
                                          OUTPUT de-base-pis,
                                          OUTPUT de-base-cofins,
                                          OUTPUT de-vl-pis,
                                          OUTPUT de-vl-cofins).

                     RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,  
                                                INPUT tt-item-docum.nro-docto,    
                                                INPUT tt-item-docum.cod-emitente,
                                                INPUT tt-item-docum.nat-operacao,
                                                INPUT tt-item-docum.sequencia,     
                                                INPUT rep.imp.Imposto:PIS,
                                                INPUT AtributoImposto:BASE,
                                                INPUT STRING(de-base-pis)).

                     RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                                INPUT tt-item-docum.nro-docto,   
                                                INPUT tt-item-docum.cod-emitente,
                                                INPUT tt-item-docum.nat-operacao,
                                                INPUT tt-item-docum.sequencia,    
                                                INPUT rep.imp.Imposto:PIS,
                                                INPUT AtributoImposto:VALOR,
                                                INPUT STRING(de-vl-pis)).

                     RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                                INPUT tt-item-docum.nro-docto,   
                                                INPUT tt-item-docum.cod-emitente,
                                                INPUT tt-item-docum.nat-operacao,
                                                INPUT tt-item-docum.sequencia,    
                                                INPUT rep.imp.Imposto:COFINS,
                                                INPUT AtributoImposto:BASE,
                                                INPUT STRING(de-base-cofins)).

                     RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                                INPUT tt-item-docum.nro-docto,   
                                                INPUT tt-item-docum.cod-emitente,
                                                INPUT tt-item-docum.nat-operacao,
                                                INPUT tt-item-docum.sequencia,    
                                                INPUT rep.imp.Imposto:COFINS,
                                                INPUT AtributoImposto:VALOR,
                                                INPUT STRING(de-vl-cofins)).
                 END. /*IF CAN-FIND (FIRST funcao*/
             END. /*IF l-recal-simp-nac*/
             
             RUN calculaDescBasePisCofins (INPUT tt-item-docum.serie-docto,  
                                           INPUT tt-item-docum.nro-docto,    
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia).

         END. /*FOR EACH tt-item-docum*/
    END. /*FOR FIRST tt-docum*/

    RETURN "OK":U.

END PROCEDURE.

PROCEDURE piInicializa:

    ASSIGN l-piInicializa = YES.
    
    IF NOT VALID-HANDLE(h-cdapi995) THEN
        RUN cdp/cdapi995.p PERSISTENT SET h-cdapi995.
    
    IF NOT VALID-HANDLE(h-cd4337) THEN 
        RUN cdp/cd4337.p PERSISTENT SET h-cd4337.
    
    IF NOT VALID-HANDLE(h-cd4338) THEN 
        RUN cdp/cd4338.p PERSISTENT SET h-cd4338.
    
    IF NOT VALID-HANDLE(h-reapi414) THEN 
        RUN rep/reapi414.p PERSISTENT SET h-reapi414.
    
    IF NOT VALID-HANDLE(h-cdapi1001) THEN
        RUN cdp/cdapi1001.p PERSISTENT SET h-cdapi1001.
    
    IF NOT VALID-HANDLE(h-bodi317im2bra) THEN 
        RUN dibo/bodi317im2bra.p PERSISTENT SET h-bodi317im2bra.
    
    IF NOT VALID-HANDLE(h-cdcfgfiscal) then 
        RUN cdp/cdcfgfiscal.p PERSISTENT SET h-cdcfgfiscal. 
    
    IF NOT VALID-HANDLE(h-bodi613calc2) THEN
        RUN dibo/bodi613calc2.p PERSISTENT SET h-bodi613calc2.
    
    RUN pi-recebe-handle IN h-bodi317im2bra (INPUT "h-bodi613calc2", INPUT h-bodi613calc2).
    RUN pi-recebe-handle IN h-bodi317im2bra (INPUT "h-cdcfgfiscal", INPUT h-cdcfgfiscal).
    
    RUN pi-recebe-handle IN h-bodi613calc2 (INPUT "h-cdcfgfiscal", INPUT h-cdcfgfiscal).
    
    RETURN "OK":U.
    
END PROCEDURE.

PROCEDURE piFinaliza:

    IF VALID-HANDLE (h-cdapi995) THEN
        RUN pi-finalizar IN h-cdapi995.
    
    IF VALID-HANDLE (h-cd4337) THEN
        DELETE PROCEDURE h-cd4337.
    
    IF VALID-HANDLE (h-cd4338) THEN
        DELETE PROCEDURE h-cd4338.
    
    IF VALID-HANDLE (h-reapi414) THEN
        DELETE PROCEDURE h-reapi414.
    
    IF VALID-HANDLE(h-cdapi1001) THEN
        DELETE PROCEDURE h-cdapi1001.
    
    IF VALID-HANDLE(h-bodi317im2bra) THEN 
       DELETE PROCEDURE h-bodi317im2bra.
    
    IF VALID-HANDLE(h-bodi613calc2) THEN
       DELETE PROCEDURE h-bodi613calc2.
    
    IF VALID-HANDLE(h-cdcfgfiscal) THEN
       DELETE PROCEDURE h-cdcfgfiscal.

    DELETE PROCEDURE THIS-PROCEDURE.
    
    RETURN "OK":U.
    
END PROCEDURE.

PROCEDURE piLimpaTtCalc:

    EMPTY TEMP-TABLE tb-wt-docto.
    EMPTY TEMP-TABLE tb-wt-it-docto.
    EMPTY TEMP-TABLE tb-wt-it-imposto.
    EMPTY TEMP-TABLE tb-ct-trib-wt-item-docto.
    EMPTY TEMP-TABLE tb-wt-it-impostoCBSIBS.

    RETURN "OK":U.
    
END PROCEDURE.

PROCEDURE createTbWtDocto: 
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Criacao da temp-table tb-wt-docto para calculo dos impostos.      
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piCodEmitente  LIKE docum-est.cod-emitente  NO-UNDO.
    DEF INPUT PARAM piNroDocto     LIKE docum-est.nro-docto     NO-UNDO.
    DEF INPUT PARAM piNatOperacao  LIKE docum-est.nat-operacao  NO-UNDO.
    DEF INPUT PARAM piSerieDocto   LIKE docum-est.serie-docto   NO-UNDO.
    DEF INPUT PARAM piCodEstabel   LIKE docum-est.cod-estabel   NO-UNDO.
    DEF INPUT PARAM piDtTrans      LIKE docum-est.dt-trans      NO-UNDO.
    DEF INPUT PARAM piEspDocto     LIKE docum-est.esp-docto     NO-UNDO.
    DEF INPUT PARAM piEstabDeOr    LIKE docum-est.estab-de-or   NO-UNDO.

    FOR FIRST natur-oper NO-LOCK 
        WHERE natur-oper.nat-operacao = piNatOperacao: END.

    FOR FIRST emitente NO-LOCK
        WHERE emitente.cod-emitente = piCodEmitente: END.

    FIND FIRST tb-wt-docto EXCLUSIVE-LOCK 
         WHERE tb-wt-docto.seq-wt-docto = 1 NO-ERROR.
        
    IF NOT AVAIL tb-wt-docto THEN DO:
        CREATE tb-wt-docto.
        ASSIGN tb-wt-docto.seq-wt-docto = 1
               tb-wt-docto.cod-emitente = piCodEmitente
               tb-wt-docto.nr-nota      = piNroDocto   
               tb-wt-docto.nat-operacao = piNatOperacao
               tb-wt-docto.serie        = piSerieDocto.
    END.

    ASSIGN tb-wt-docto.cod-des-merc         = IF natur-oper.consum-final THEN 2 ELSE 1
           tb-wt-docto.cod-estabel          = piCodEstabel
           tb-wt-docto.dt-emis-nota         = piDtTrans
           tb-wt-docto.esp-docto            = piEspDocto
           tb-wt-docto.ind-tip-nota         = 8
           tb-wt-docto.nome-abrev           = emitente.nome-abrev
           tb-wt-docto.nr-prog              = 176
           OVERLAY(tb-wt-docto.char-1,88,5) = piEstabDeOr.

    /* Devolucao de Cliente, Transferencia ou Devolucao de Consignacao */
    IF natur-oper.tipo-compra = 3 OR 
       natur-oper.transf OR 
       (natur-oper.terceiros AND natur-oper.tp-oper-terc = 5) THEN DO:
        ASSIGN tb-wt-docto.cidade = emitente.cidade
               tb-wt-docto.estado = emitente.estado
               tb-wt-docto.pais   = emitente.pais.
    END.
    ELSE DO:
        FOR FIRST estabelec NO-LOCK
            WHERE estabelec.cod-estabel = piCodEstabel: END.

        ASSIGN tb-wt-docto.cidade = estabelec.cidade
               tb-wt-docto.estado = estabelec.estado
               tb-wt-docto.pais   = estabelec.pais.
    END.

    IF VALID-HANDLE(h-bodi317im2bra) THEN DO:
        RUN enviaTbWtDocto  IN h-bodi317im2bra (INPUT TABLE tb-wt-docto).
        RUN localizaWtDocto IN h-bodi317im2bra (INPUT 1, OUTPUT l-procedimento-ok).
    END.
        
    RETURN "OK":U.        

END PROCEDURE.

PROCEDURE createTbWtItDocto: 
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Criacao da temp-table tb-wt-it-docto para calculo dos impostos.      
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piSequencia    LIKE item-doc-est.sequencia      NO-UNDO.
    DEF INPUT PARAM piItem         LIKE item-doc-est.it-codigo      NO-UNDO.
    DEF INPUT PARAM piQuantidade   LIKE item-doc-est.quantidade     NO-UNDO.
    DEF INPUT PARAM piQtDoForn     LIKE item-doc-est.qt-do-forn     NO-UNDO.
    DEF INPUT PARAM piPrecoTotal   LIKE item-doc-est.preco-total[1] NO-UNDO.
    DEF INPUT PARAM piDesconto     LIKE item-doc-est.desconto[1]    NO-UNDO.
    DEF INPUT PARAM piDespesa      LIKE item-doc-est.despesas[1]    NO-UNDO.
    DEF INPUT PARAM piFrete        LIKE item-doc-est.pr-total-cmi   NO-UNDO.
    DEF INPUT PARAM piPedagio      LIKE item-doc-est.pr-total-cmi   NO-UNDO.
    DEF INPUT PARAM piNatFiscal    LIKE item-doc-est.nat-of         NO-UNDO.
    DEF INPUT PARAM piSerieComp    LIKE item-doc-est.serie-comp     NO-UNDO.
    DEF INPUT PARAM piNroComp      LIKE item-doc-est.nro-comp       NO-UNDO.
    DEF INPUT PARAM piNatComp      LIKE item-doc-est.nat-comp       NO-UNDO.
    DEF INPUT PARAM piSeqComp      LIKE item-doc-est.seq-comp       NO-UNDO.
    DEF INPUT PARAM piDataComp     LIKE item-doc-est.data-comp      NO-UNDO.
    DEF INPUT PARAM piClassFiscal  LIKE item-doc-est.class-fiscal   NO-UNDO.
    DEF INPUT PARAM piunForn       LIKE item-doc-est.un             NO-UNDO.
    DEF INPUT PARAM piPesoLiquido  LIKE item-doc-est.peso-liquido   NO-UNDO.

    FIND FIRST tb-wt-it-docto EXCLUSIVE-LOCK 
         WHERE tb-wt-it-docto.seq-wt-docto    = 1
           AND tb-wt-it-docto.seq-wt-it-docto = piSequencia NO-ERROR.
    IF NOT AVAIL tb-wt-it-docto THEN DO:
        CREATE tb-wt-it-docto.
        ASSIGN tb-wt-it-docto.seq-wt-docto    = 1
               tb-wt-it-docto.seq-wt-it-docto = piSequencia.
    END.               

    ASSIGN tb-wt-it-docto.calcula         = YES 
           tb-wt-it-docto.it-codigo       = piItem
           tb-wt-it-docto.nr-sequencia    = piSequencia
           tb-wt-it-docto.nr-seq-nota     = 1
           tb-wt-it-docto.nat-operacao    = piNatFiscal 
           tb-wt-it-docto.quantidade[1]   = piQuantidade
           tb-wt-it-docto.quantidade[2]   = piQtDoForn
           tb-wt-it-docto.vl-merc-ori     = piPrecoTotal
           tb-wt-it-docto.vl-merc-liq     = tb-wt-it-docto.vl-merc-ori - piDesconto 
           tb-wt-it-docto.vl-despes-it    = piDespesa
           tb-wt-it-docto.vl-frete        = piFrete
           tb-wt-it-docto.vl-seguro       = piDespesa - piFrete
           tb-wt-it-docto.vl-preori       = IF tb-wt-it-docto.quantidade[1] <> 0 THEN 
                                               (tb-wt-it-docto.vl-merc-ori / tb-wt-it-docto.quantidade[1])
                                            ELSE tb-wt-it-docto.vl-merc-ori    
           tb-wt-it-docto.vl-preuni       = IF tb-wt-it-docto.quantidade[1] <> 0 THEN 
                                               (tb-wt-it-docto.vl-merc-liq / tb-wt-it-docto.quantidade[1])
                                            ELSE tb-wt-it-docto.vl-merc-liq
           tb-wt-it-docto.vl-merc-s-icms  = tb-wt-it-docto.vl-merc-liq
           tb-wt-it-docto.vl-merc-tab     = tb-wt-it-docto.vl-merc-liq.

    ASSIGN OVERLAY(tb-wt-it-docto.char-1,33,16) = STRING(piPedagio)
           tb-wt-it-docto.peso-liq-it-inf       = piPesoLiquido
           tb-wt-it-docto.serie-comp            = piSerieComp  
           tb-wt-it-docto.nro-comp              = piNroComp    
           tb-wt-it-docto.nat-comp              = piNatComp    
           tb-wt-it-docto.seq-comp              = piSeqComp    
           tb-wt-it-docto.data-comp             = piDataComp   
           tb-wt-it-docto.class-fiscal          = piClassFiscal
           tb-wt-it-docto.un[2]                 = piunForn.

    FOR FIRST item FIELDS(un tipo-contr cod-servico)
        WHERE item.it-codigo = piItem NO-LOCK: END.
    ASSIGN tb-wt-it-docto.un[1] = IF AVAIL item THEN item.un else "".
                              
    IF VALID-HANDLE(h-bodi317im2bra) THEN DO:
        RUN enviaTbWtItDocto  IN h-bodi317im2bra (INPUT TABLE tb-wt-it-docto).
        RUN localizaWtItDocto IN h-bodi317im2bra (INPUT 1,
                                                  INPUT tb-wt-it-docto.seq-wt-it-docto,
                                                  OUTPUT l-procedimento-ok ).
    END.

    RETURN "OK":U.

END PROCEDURE.

PROCEDURE createTbWtItImposto: 
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Criacao da temp-table tb-wt-it-imposto para calculo dos impostos.      
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piSequencia   LIKE item-doc-est.sequencia    NO-UNDO.
    DEF INPUT PARAM piAliquotaIPI LIKE item-doc-est.aliquota-ipi NO-UNDO.
    DEF INPUT PARAM piAliquotaICM LIKE item-doc-est.aliquota-icm NO-UNDO.
    DEF INPUT PARAM piAliquotaISS LIKE item-doc-est.aliquota-iss NO-UNDO.
    DEF INPUT PARAM piTribIPI     LIKE item-doc-est.cd-trib-ipi  NO-UNDO.
    DEF INPUT PARAM piTribICM     LIKE item-doc-est.cd-trib-icm  NO-UNDO.
    DEF INPUT PARAM piTribISS     LIKE item-doc-est.cd-trib-iss  NO-UNDO.
    DEF INPUT PARAM piICMRet      LIKE item-doc-est.log-2        NO-UNDO.
    DEF INPUT PARAM pdePercIPI    AS DEC                         NO-UNDO.
    DEF INPUT PARAM pdePercICM    AS DEC                         NO-UNDO.
    DEF INPUT PARAM pdePercISS    AS DEC                         NO-UNDO.
    
    FIND FIRST tb-wt-it-imposto EXCLUSIVE-LOCK 
         WHERE tb-wt-it-imposto.seq-wt-docto    = 1
           AND tb-wt-it-imposto.seq-wt-it-docto = piSequencia NO-ERROR.

    IF NOT AVAIL tb-wt-it-imposto THEN DO:
        CREATE tb-wt-it-imposto.
        ASSIGN tb-wt-it-imposto.seq-wt-docto    = 1
               tb-wt-it-imposto.seq-wt-it-docto = piSequencia.
    END.  
        
    ASSIGN tb-wt-it-imposto.perc-red-icm = pdePercICM
           tb-wt-it-imposto.perc-red-ipi = pdePercIPI
           tb-wt-it-imposto.perc-red-iss = pdePercISS
           tb-wt-it-imposto.aliquota-ipi = piAliquotaIPI
           tb-wt-it-imposto.aliquota-icm = piAliquotaICM
           tb-wt-it-imposto.aliquota-iss = piAliquotaISS
           tb-wt-it-imposto.cd-trib-ipi  = piTribIPI
           tb-wt-it-imposto.cd-trib-icm  = piTribICM
           tb-wt-it-imposto.cd-trib-iss  = piTribISS
           tb-wt-it-imposto.ind-icm-ret  = piICMRet.                     

    IF VALID-HANDLE(h-bodi317im2bra) THEN DO:
        RUN enviaTbWtItImposto  IN h-bodi317im2bra (INPUT TABLE tb-wt-it-imposto).
        RUN localizaWtItImposto IN h-bodi317im2bra (INPUT  1,
                                                    INPUT  tb-wt-it-docto.seq-wt-it-docto,
                                                    OUTPUT l-procedimento-ok).
    END.

    RETURN "OK":U.

END PROCEDURE.

PROCEDURE busca-aliq-trib-red: 
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Busca aliquota, percentual de redu‡Æo e tributa‡Æo dos cadastros.      
------------------------------------------------------------------------------*/

    DEF INPUT        PARAM piItCodigo       LIKE item-doc-est.it-codigo           NO-UNDO.
    DEF INPUT        PARAM piNroComp        LIKE item-doc-est.nro-comp            NO-UNDO.
    DEF INPUT        PARAM piSerieComp      LIKE item-doc-est.serie-comp          NO-UNDO.
    DEF INPUT        PARAM piSeqComp        LIKE item-doc-est.seq-comp            NO-UNDO.
    DEF INPUT        PARAM piCodEstabel     LIKE docum-est.cod-estabel            NO-UNDO.
    DEF INPUT        PARAM piClassFiscal    LIKE item-doc-est.class-fiscal        NO-UNDO.
    DEF INPUT        PARAM piNatFiscal      LIKE item-doc-est.nat-of              NO-UNDO.
    DEF INPUT        PARAM piDtTrans        LIKE docum-est.dt-trans               NO-UNDO.
    DEF INPUT        PARAM piCodObserva     LIKE docum-est.cod-observa            NO-UNDO.
    DEF INPUT        PARAM piQuantidade     LIKE item-doc-est.quantidade          NO-UNDO.
    DEF INPUT-OUTPUT PARAM pcd-trib-ipi     LIKE item-doc-est.cd-trib-ipi         NO-UNDO.
    DEF INPUT-OUTPUT PARAM pcd-trib-icm     LIKE item-doc-est.cd-trib-icm         NO-UNDO.
    DEF INPUT-OUTPUT PARAM pcd-trib-iss     LIKE item-doc-est.cd-trib-iss         NO-UNDO.
    DEF INPUT-OUTPUT PARAM pcd-trib-pis     LIKE item-doc-est.idi-tributac-pis    NO-UNDO.
    DEF INPUT-OUTPUT PARAM pcd-trib-cofins  LIKE item-doc-est.idi-tributac-cofins NO-UNDO.
    DEF INPUT-OUTPUT PARAM pde-aliq-ipi     LIKE item-doc-est.aliquota-ipi        NO-UNDO.
    DEF INPUT-OUTPUT PARAM pde-aliq-icm     LIKE item-doc-est.aliquota-icm        NO-UNDO.
    DEF INPUT-OUTPUT PARAM pde-aliq-iss     LIKE item-doc-est.aliquota-iss        NO-UNDO.
    DEF INPUT-OUTPUT PARAM pde-aliq-pis     AS DEC FORMAT ">>9.9999"              NO-UNDO.
    DEF INPUT-OUTPUT PARAM pde-aliq-cofins  AS DEC FORMAT ">>9.9999"              NO-UNDO.
    DEF INPUT-OUTPUT PARAM pperc-red-ipi    LIKE natur-oper.perc-red-ipi          NO-UNDO.
    DEF INPUT-OUTPUT PARAM pperc-red-icm    LIKE natur-oper.perc-red-icm          NO-UNDO.
    DEF INPUT-OUTPUT PARAM pperc-red-pis    AS DEC FORMAT ">>9.99"                NO-UNDO.
    DEF INPUT-OUTPUT PARAM pperc-red-cofins AS DEC FORMAT ">>9.99"                NO-UNDO.
    DEF OUTPUT       PARAM pl-retido        LIKE item-doc-est.log-2               NO-UNDO.
    DEF OUTPUT       PARAM pval-un-pis      AS DEC                                NO-UNDO.
    DEF OUTPUT       PARAM pval-un-cofins   AS DEC                                NO-UNDO.
    
    DEF VAR d-val-base-pis    AS DEC NO-UNDO.
    DEF VAR d-val-base-cofins AS DEC NO-UNDO.
    DEF VAR d-val-pis         AS DEC NO-UNDO.
    DEF VAR d-val-cofins      AS DEC NO-UNDO.
                                       
    FOR FIRST ITEM FIELDS(aliquota-ipi it-codigo char-1)
        WHERE item.it-codigo = piItCodigo NO-LOCK: END.

    FOR FIRST param-re FIELDS(orig-aliq-ip)
        WHERE param-re.usuario = c-seg-usuario NO-LOCK: END.

    FOR FIRST classif-fisc FIELDS(aliquota-ipi) 
        WHERE classif-fisc.class-fiscal = piClassFiscal NO-LOCK: END.

    FOR FIRST natur-oper NO-LOCK      
        WHERE natur-oper.nat-operacao = piNatFiscal: END.
    
    {inbo/boin176.m73 "piItCodigo"}

    IF  natur-oper.log-icms-substto-antecip AND NOT lSujTribMonofasica THEN
        ASSIGN pl-retido = IF natur-oper.tipo-compra <= 3 AND NOT natur-oper.terceiros THEN YES ELSE NO.
    ELSE
        ASSIGN pl-retido = IF natur-oper.subs-trib THEN YES ELSE NO.

    IF  natur-oper.tipo-compra <> 3 OR /*nao eh devolucao*/
       (natur-oper.tipo-compra = 3 AND piNroComp = "") THEN /*devolucao sem nota de origem*/
        assign pperc-red-ipi = natur-oper.perc-red-ipi
               pperc-red-icm = natur-oper.perc-red-icm.

    IF  natur-oper.tipo-compra <> 3 OR 
       (natur-oper.tipo-compra = 3 AND piNroComp = "") THEN DO: /*devolucao sem nota de origem*/

        RUN codigoTributacaoIPI IN h-bodi317im2bra (INPUT  piItCodigo,
                                                    INPUT  piNatFiscal, 
                                                    OUTPUT pcd-trib-ipi,
                                                    OUTPUT l-procedimento-ok).            

        RUN codigoTributacaoICMS IN h-bodi317im2bra (INPUT  piItCodigo,
                                                     INPUT  piNatFiscal, 
                                                     OUTPUT pcd-trib-icm,
                                                     OUTPUT l-procedimento-ok).  
    END.

    IF piCodObserva = 4 THEN DO: /*servico*/
        RUN codigoTributacaoISS IN h-bodi317im2bra (INPUT  piItCodigo,
                                                    INPUT  piNatFiscal, 
                                                    OUTPUT pcd-trib-iss,
                                                    OUTPUT l-procedimento-ok).   

        ASSIGN pde-aliq-iss = item.aliquota-iss. 
    END.

    IF (natur-oper.tipo-compra <> 3 OR
        (natur-oper.tipo-compra = 3 AND piNroComp = "")) AND
       (NOT natur-oper.terceiros OR 
        (natur-oper.terceiros AND natur-oper.tp-oper-terc <> 2 AND natur-oper.tp-oper-terc <> 5)) THEN DO: /*Nao pode se Ret.Benef., nem Devol.Consig.*/

        IF AVAIL param-re AND 
           param-re.orig-aliq-ip = 1 AND /*busca aliquota classificacao*/
           AVAIL classif-fisc THEN
            ASSIGN pde-aliq-ipi = classif-fisc.aliquota-ipi.
        ELSE 
            ASSIGN pde-aliq-ipi = item.aliquota-ipi.

        RUN calculaAliquotaICMS in h-bodi317im2bra (INPUT (IF AVAIL b-emit-estab THEN b-emit-estab.contrib-icms ELSE YES),
                                                    INPUT (IF AVAIL b-emit-estab THEN b-emit-estab.natureza ELSE 2), 
                                                    INPUT (IF natur-oper.tipo-compra = 3  /* Devolucao Cliente */
                                                           OR natur-oper.tp-oper-terc = 5 /* Devolucao Consignacao */
                                                           OR natur-oper.transf           /* Transferencia */
                                                           THEN estabelec.estado
                                                           ELSE emitente.estado),
                                                    INPUT (IF natur-oper.tipo-compra = 3  /* Devolucao Cliente */
                                                           OR natur-oper.tp-oper-terc = 5 /* Devolucao Consignacao */
                                                           THEN estabelec.pais 
                                                           ELSE emitente.pais),
                                                    INPUT (IF natur-oper.tipo-compra = 3  /* Devolucao Cliente */
                                                          OR natur-oper.tp-oper-terc = 5 /* Devolucao Consignacao */  
                                                          OR natur-oper.transf           /* Transferencia */
                                                          THEN emitente.estado
                                                          ELSE estabelec.estado),
                                                    INPUT piItCodigo,
                                                    INPUT piNatFiscal, 
                                                    OUTPUT pde-aliq-icm,
                                                    OUTPUT l-procedimento-ok).
    END.

    IF  natur-oper.tipo-compra <> 3 AND natur-oper.tp-oper-terc <> 5 OR /*Nao for Devolucao ou devolu‡Æo consigna‡Æo*/    
       (natur-oper.tipo-compra = 3  AND piNroComp = "")  THEN DO: /*Devolucao sem nota de origem*/

        RUN pi-tributa-aliquota-pis IN h-cd4337 (BUFFER estabelec,
                                                 BUFFER item,
                                                 BUFFER emitente,
                                                 BUFFER natur-oper,
                                                 INPUT  piDtTrans,
                                                 OUTPUT pcd-trib-pis,
                                                 OUTPUT pde-aliq-pis,
                                                 OUTPUT pval-un-pis,
                                                 OUTPUT pperc-red-pis).
    
        RUN pi-tributa-aliquota-cofins IN h-cd4337 (BUFFER estabelec,
                                                    BUFFER item,
                                                    BUFFER emitente,
                                                    BUFFER natur-oper,
                                                    INPUT  piDtTrans,
                                                    OUTPUT pcd-trib-cofins,
                                                    OUTPUT pde-aliq-cofins,
                                                    OUTPUT pval-un-cofins,
                                                    OUTPUT pperc-red-cofins).                                               
    END.
    
    /*Dev Cliente e Dev Consignacao: Nao sobrepor o que buscou da NF de saida*/                                     
    IF (natur-oper.tipo-compra = 3 OR natur-oper.tp-oper-terc = 5) AND piNroComp <> "" THEN DO: 
        FOR FIRST it-nota-fisc NO-LOCK
            WHERE it-nota-fisc.cod-estabel = piCodEstabel
              AND it-nota-fisc.serie       = piSerieComp
              AND it-nota-fisc.nr-nota-fis = piNroComp
              AND it-nota-fisc.nr-seq-fat  = piSeqComp:
               
              RUN piBuscaPisCofins IN h-cdapi995 (INPUT  "it-nota-fisc",
                                                  INPUT  ROWID(it-nota-fisc),
                                                  INPUT  NO,
                                                  INPUT  NO,
                                                  OUTPUT pde-aliq-pis,
                                                  OUTPUT d-val-base-pis,
                                                  OUTPUT d-val-pis,
                                                  OUTPUT pde-aliq-cofins,
                                                  OUTPUT d-val-base-cofins,
                                                  OUTPUT d-val-cofins).
                                                  
              ASSIGN pcd-trib-pis        = INT(SUBSTRING(it-nota-fisc.char-2,96,1))
                     pcd-trib-cofins     = INT(SUBSTRING(it-nota-fisc.char-2,97,1))
                     pval-un-pis         = IF it-nota-fisc.idi-forma-calc-pis    = 2 THEN it-nota-fisc.val-unit-pis    ELSE 0
                     pval-un-cofins      = IF it-nota-fisc.idi-forma-calc-cofins = 2 THEN it-nota-fisc.val-unit-cofins ELSE 0
                     pperc-red-pis       = DEC(SUBSTRING(it-nota-fisc.char-2,86,5)) 
                     pperc-red-cofins    = DEC(SUBSTRING(it-nota-fisc.char-2,91,5)).

              IF pval-un-pis <> 0 OR pval-un-cofins <> 0 THEN DO:
                  FOR FIRST ext-it-nota-fisc NO-LOCK
                      WHERE ext-it-nota-fisc.cod-estabel = it-nota-fisc.cod-estabel
                        AND ext-it-nota-fisc.serie       = it-nota-fisc.serie      
                        AND ext-it-nota-fisc.nr-nota-fis = it-nota-fisc.nr-nota-fis
                        AND ext-it-nota-fisc.nr-seq-fat  = it-nota-fisc.nr-seq-fat 
                        AND ext-it-nota-fisc.it-codigo   = it-nota-fisc.it-codigo
                        AND ext-it-nota-fisc.cod-param   = "inf-PIS/COFINS":U: 

                     FOR FIRST ITEM NO-LOCK
                         WHERE ITEM.it-codigo = it-nota-fisc.it-codigo: END.
             
                     FOR FIRST item-dist NO-LOCK
                         WHERE item-dist.it-codigo = it-nota-fisc.it-codigo: 
                         IF TRIM(SUBSTRING(item-dist.char-2,27,6)) <> "" AND /*Unid Pis*/
                            TRIM(SUBSTRING(item-dist.char-2,27,6)) <> item.un THEN
                             ASSIGN pval-un-pis = ROUND((ext-it-nota-fisc.val-livre-3 / it-nota-fisc.qt-faturada[1] * piQuantidade), 2).

                         IF TRIM(SUBSTRING(item-dist.char-2,21,6)) <> "" AND /*Unid Cofins*/
                            TRIM(SUBSTRING(item-dist.char-2,21,6)) <> item.un THEN
                             ASSIGN pval-un-cofins = ROUND((ext-it-nota-fisc.val-livre-6 / it-nota-fisc.qt-faturada[1] * piQuantidade), 2).
                     END.
                  END.
              END. 
                     
              IF pval-un-pis    <> 0 THEN ASSIGN pde-aliq-pis    = 0.
              IF pval-un-cofins <> 0 THEN ASSIGN pde-aliq-cofins = 0.                      
        END. 
    END.

    RETURN "OK":U.

END PROCEDURE.

PROCEDURE calc-ipi-iss-icms:
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Chamada de calculo dos impostos pelo padrÆo (sem config trib).
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piSequencia   LIKE item-doc-est.sequencia      NO-UNDO.
    DEF INPUT PARAM piCodObserva  LIKE docum-est.cod-observa       NO-UNDO.
    DEF INPUT PARAM piNatFiscal   LIKE item-doc-est.nat-of         NO-UNDO.
    DEF INPUT PARAM piNroComp     LIKE item-doc-est.nro-comp       NO-UNDO.
    DEF INPUT PARAM piSerieComp   LIKE item-doc-est.serie-comp     NO-UNDO.
    DEF INPUT PARAM piCodEstabel  LIKE docum-est.cod-estabel       NO-UNDO.

    FOR FIRST natur-oper NO-LOCK      
        WHERE natur-oper.nat-operacao = piNatFiscal: END.
        
    FOR FIRST tb-wt-it-docto NO-LOCK
        WHERE tb-wt-it-docto.seq-wt-docto    = 1
          AND tb-wt-it-docto.seq-wt-it-docto = piSequencia: END.

    FOR FIRST tb-wt-it-imposto NO-LOCK
        WHERE tb-wt-it-imposto.seq-wt-docto    = 1
          AND tb-wt-it-imposto.seq-wt-it-docto = piSequencia: END.

    RUN localizaWtDocto     IN h-bodi317im2bra (INPUT 1, OUTPUT l-procedimento-ok ).
    RUN localizaWtItDocto   IN h-bodi317im2bra (INPUT 1,
                                                INPUT tb-wt-it-docto.seq-wt-it-docto,
                                                OUTPUT l-procedimento-ok ).
    RUN localizaWtItImposto IN h-bodi317im2bra (INPUT 1,
                                                INPUT tb-wt-it-docto.seq-wt-it-docto,
                                                OUTPUT l-procedimento-ok ).

    IF piCodObserva <> 4 THEN DO: /*nao eh servico*/
        RUN calculaIPI IN h-bodi317im2bra (INPUT (piCodObserva = 2), OUTPUT l-procedimento-ok) .
        
        IF tb-wt-it-imposto.cd-trib-ipi <> 2 THEN DO: /*Isento*/
            FOR FIRST ITEM FIELDS(valor-ipi-beb) NO-LOCK
                WHERE item.it-codigo = tb-wt-it-docto.it-codigo:
                ASSIGN de-valor-ipi-unid = item.valor-ipi-beb.
            END.            
        END.    
    END.
    ELSE DO:
        IF AVAIL natur-oper AND 
           natur-oper.usa-pick AND /*Escrituracao IPI Frete*/
           natur-oper.tipo-compra = 2 /*Frete*/ THEN DO:
            RUN calculaIPI IN h-bodi317im2bra (INPUT (piCodObserva = 2), OUTPUT l-procedimento-ok).
        END.

        RUN calculaISS IN h-bodi317im2bra (OUTPUT l-procedimento-ok).            
    END.

    IF piCodObserva = 3 AND piNroComp <> "" THEN DO: /*Devolucao de cliente*/
        FOR FIRST nota-fiscal FIELDS(cidade-cif) NO-LOCK
            WHERE nota-fiscal.nr-nota-fis = piNroComp
              AND nota-fiscal.serie       = piSerieComp
              AND nota-fiscal.cod-estabel = piCodEstabel:

            FIND FIRST tb-wt-docto EXCLUSIVE-LOCK NO-ERROR.
            ASSIGN tb-wt-docto.cidade-cif = nota-fiscal.cidade-cif.

            RUN enviaTbWtDocto  IN h-bodi317im2bra (INPUT TABLE tb-wt-docto).
            RUN localizaWtDocto IN h-bodi317im2bra (INPUT 1, OUTPUT l-procedimento-ok).
        END.
    END. 

    RUN calculaICMS IN h-bodi317im2bra (INPUT 1, OUTPUT l-procedimento-ok).

    RUN calculaICMSComplementar IN h-bodi317im2bra (INPUT 1, OUTPUT l-procedimento-ok) .

    IF  natur-oper.tipo-compra <> 2 AND /*Frete*/   
       ( piCodObserva <> 3 OR  /*Devolucao Cliente*/
        (piCodObserva = 3  AND piNroComp = "")) THEN /*devolucao sem nota de origem*/
        RUN calculaICMSSubstituto IN h-bodi317im2bra (INPUT 1,
                                                      (IF AVAIL b-emit-estab THEN b-emit-estab.insc-subs-trib ELSE " "),
                                                      OUTPUT l-procedimento-ok).

    RUN retornaTbWtDocto     IN h-bodi317im2bra (OUTPUT TABLE tb-wt-docto).
    RUN retornaTbWtItDocto   IN h-bodi317im2bra (OUTPUT TABLE tb-wt-it-docto).
    RUN retornaTbWtItImposto IN h-bodi317im2bra (OUTPUT TABLE tb-wt-it-imposto).

    RETURN "OK":U.

END PROCEDURE.

PROCEDURE calc-pis-cofins: 
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Chamada de calculo dos impostos pelo padrÆo (sem config trib).
------------------------------------------------------------------------------*/

    DEF INPUT  PARAM piNatFiscal       LIKE item-doc-est.nat-of               NO-UNDO.
    DEF INPUT  PARAM piNroComp         LIKE item-doc-est.nro-comp             NO-UNDO.
    DEF INPUT  PARAM piSerieComp       LIKE item-doc-est.serie-comp           NO-UNDO.
    DEF INPUT  PARAM piCodEstabel      LIKE docum-est.cod-estabel             NO-UNDO.
    DEF INPUT  PARAM piSeqComp         LIKE item-doc-est.seq-comp             NO-UNDO.
    DEF INPUT  PARAM piQuantidade      LIKE item-doc-est.quantidade           NO-UNDO.
    DEF INPUT  PARAM piPrecoTotal      LIKE item-doc-est.preco-total[1]       NO-UNDO.
    DEF INPUT  PARAM piDespesa         LIKE item-doc-est.despesas[1]          NO-UNDO.
    DEF INPUT  PARAM piDesconto        LIKE item-doc-est.desconto[1]          NO-UNDO.
    DEF INPUT  PARAM piCdTribIpi       LIKE item-doc-est.cd-trib-ipi          NO-UNDO.
    DEF INPUT  PARAM piValSimpNac      AS DECIMAL                             NO-UNDO.
    DEF INPUT  PARAM piCdTribPis       LIKE item-doc-est.idi-tributac-pis     NO-UNDO.
    DEF INPUT  PARAM piCdTribCofins    LIKE item-doc-est.idi-tributac-cofins  NO-UNDO.
    DEF INPUT  PARAM piAliquotaPis     AS DEC FORMAT ">>9.9999"               NO-UNDO.
    DEF INPUT  PARAM piAliquotaCofins  AS DEC FORMAT ">>9.9999"               NO-UNDO.
    DEF INPUT  PARAM piPercRedPis      AS DEC FORMAT ">>9.99"                 NO-UNDO.
    DEF INPUT  PARAM piPercRedCofins   AS DEC FORMAT ">>9.99"                 NO-UNDO.
    DEF INPUT  PARAM piValUnPis        AS DEC                                 NO-UNDO.
    DEF INPUT  PARAM piValUnCofins     AS DEC                                 NO-UNDO.
    DEF OUTPUT PARAM poBasePis         LIKE item-doc-est.base-pis             NO-UNDO.
    DEF OUTPUT PARAM poBaseCofins      LIKE item-doc-est.val-base-calc-cofins NO-UNDO.
    DEF OUTPUT PARAM poValorPis        LIKE item-doc-est.valor-pis            NO-UNDO.
    DEF OUTPUT PARAM poValorCofins     LIKE item-doc-est.val-cofins           NO-UNDO.

    DEF VAR de-it-preco-total AS DECIMAL NO-UNDO.

    FOR FIRST natur-oper NO-LOCK      
        WHERE natur-oper.nat-operacao = piNatFiscal: END.

    FIND FIRST tb-wt-it-imposto NO-LOCK NO-ERROR.

    ASSIGN de-it-preco-total = piPrecoTotal.
    IF CAN-FIND (FIRST funcao
                 WHERE funcao.cd-funcao = "spp-deduz-sn-pis-cofins":U
                   AND funcao.ativo) THEN
        assign de-it-preco-total = piPrecoTotal - piValSimpNac.

    RUN pi-calcula-pis IN h-cd4338 (INPUT  piCdTribPis,
                                    INPUT  piAliquotaPis,
                                    INPUT  piValUnPis,
                                    INPUT  piPercRedPis,
                                    INPUT  piCdTribIpi,
                                    INPUT  tb-wt-it-imposto.vl-ipi-it,
                                    INPUT  de-it-preco-total,
                                    INPUT  piDespesa,
                                    INPUT  piDesconto,
                                    INPUT  piQuantidade,
                                    BUFFER natur-oper,
                                    OUTPUT poBasePis,
                                    OUTPUT poValorPis).
    
    RUN pi-calcula-cofins IN h-cd4338 (INPUT  piCdTribCofins,
                                       INPUT  piAliquotaCofins,
                                       INPUT  piValUnCofins,
                                       INPUT  piPercRedCofins,
                                       INPUT  piCdTribIpi,
                                       INPUT  tb-wt-it-imposto.vl-ipi-it,
                                       INPUT  de-it-preco-total,
                                       INPUT  piDespesa,
                                       INPUT  piDesconto,
                                       INPUT  piQuantidade,
                                       BUFFER natur-oper,
                                       OUTPUT poBaseCofins,
                                       OUTPUT poValorCofins).
                                                              
    /*Dev Cliente e Dev Consignacao: Nao sobrepor o que buscou da NF de saida*/                                     
    IF (natur-oper.tipo-compra = 3 OR natur-oper.tp-oper-terc = 5) AND piNroComp <> "" THEN DO: 
        FOR FIRST it-nota-fisc NO-LOCK
            WHERE it-nota-fisc.cod-estabel = piCodEstabel
              AND it-nota-fisc.serie       = piSerieComp
              AND it-nota-fisc.nr-nota-fis = piNroComp
              AND it-nota-fisc.nr-seq-fat  = piSeqComp:
               
              RUN piBuscaPisCofins IN h-cdapi995 (INPUT  "it-nota-fisc",
                                                  INPUT  ROWID(it-nota-fisc),
                                                  INPUT  NO,
                                                  INPUT  NO,
                                                  OUTPUT piAliquotaPis,
                                                  OUTPUT poBasePis,
                                                  OUTPUT poValorPis,
                                                  OUTPUT piAliquotaCofins,
                                                  OUTPUT poBaseCofins,
                                                  OUTPUT poValorCofins).
        END. 
    END.

    RETURN "OK":U.        

END PROCEDURE.

PROCEDURE calc-config-trib:
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Chamada de calculo dos impostos pelo configurador de tributos.      
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piSequencia LIKE item-doc-est.sequencia NO-UNDO.

    /*Manipular a serie para que a bodi613calc nao crie registro na nota-fisc-adc e item-nf-adc para a simula‡Æo de nota*/
    FOR EACH tb-wt-docto EXCLUSIVE-LOCK 
       WHERE tb-wt-docto.seq-wt-docto = 1:
        ASSIGN tb-wt-docto.serie = "Pedido".
    END.
    
    RUN enviaTbWtDocto           IN h-bodi613calc2 (INPUT TABLE tb-wt-docto).
    RUN enviaTbWtItDocto         IN h-bodi613calc2 (INPUT TABLE tb-wt-it-docto).            
    RUN enviaTbWtItImposto       IN h-bodi613calc2 (INPUT TABLE tb-wt-it-imposto).
    RUN enviaTbWtItImpostoCBSIBS IN h-bodi613calc2 (INPUT TABLE tb-wt-it-impostoCBSIBS).

    RUN enviaTbWtDocto     IN h-bodi317im2bra (INPUT TABLE tb-wt-docto).
    RUN enviaTbWtItDocto   IN h-bodi317im2bra (INPUT TABLE tb-wt-it-docto).            
    RUN enviaTbWtItImposto IN h-bodi317im2bra (INPUT TABLE tb-wt-it-imposto).            

    RUN localizaWtDocto IN h-bodi317im2bra (INPUT 1, OUTPUT l-procedimento-ok).
    RUN localizaWtDocto IN h-bodi613calc2  (INPUT 1, OUTPUT l-procedimento-ok).

    RUN pi-recebe-handle IN h-bodi317im2bra (INPUT "h-bodi613calc2", INPUT h-bodi613calc2).
      
    RUN trataConfigTributos IN h-bodi317im2bra.
    
    RUN retornaTbCtTribWtItemDocto IN h-bodi613calc2 (OUTPUT TABLE tb-ct-trib-wt-item-docto).

    RUN retornaTbWtItImposto IN h-bodi613calc2 (OUTPUT TABLE tb-wt-it-imposto). 

    RUN clearTtDwfTabGener IN  h-bodi613calc2.
	
    RETURN "OK":U.        

END PROCEDURE.

PROCEDURE createTtTributItemDoc:
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Cria tt-tribut-item-doc.
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piSerieDocto  LIKE docum-est.serie-docto            NO-UNDO.
    DEF INPUT PARAM piNroDocto    LIKE docum-est.nro-docto              NO-UNDO.
    DEF INPUT PARAM piCodEmitente LIKE docum-est.cod-emitente           NO-UNDO.
    DEF INPUT PARAM piNatOperacao LIKE docum-est.nat-operacao           NO-UNDO.
    DEF INPUT PARAM piSequencia   LIKE item-doc-est.sequencia           NO-UNDO.
    DEF INPUT PARAM piNomTribut   LIKE item-doc-est-tribut.nom-trib     NO-UNDO.
    DEF INPUT PARAM piCodCampo    LIKE item-doc-est-tribut.cod-campo    NO-UNDO.
    DEF INPUT PARAM piConteudo    LIKE item-doc-est-tribut.cod-conteudo NO-UNDO.
 
    FIND FIRST tt-tribut-item-doc EXCLUSIVE-LOCK
         WHERE tt-tribut-item-doc.cod-serie-docto  = piSerieDocto    
           AND tt-tribut-item-doc.cod-num-docto    = piNroDocto      
           AND tt-tribut-item-doc.cdn-emitente     = piCodEmitente   
           AND tt-tribut-item-doc.cod-natur-operac = piNatOperacao   
           AND tt-tribut-item-doc.num-seq          = piSequencia
           AND tt-tribut-item-doc.nom-trib         = piNomTribut               
           AND tt-tribut-item-doc.cod-campo        = piCodCampo  NO-ERROR.
    IF NOT AVAIL tt-tribut-item-doc THEN DO:
       CREATE tt-tribut-item-doc.
       ASSIGN tt-tribut-item-doc.cod-serie-docto  = piSerieDocto 
              tt-tribut-item-doc.cod-num-docto    = piNroDocto   
              tt-tribut-item-doc.cdn-emitente     = piCodEmitente
              tt-tribut-item-doc.cod-natur-operac = piNatOperacao
              tt-tribut-item-doc.num-seq          = piSequencia
              tt-tribut-item-doc.nom-trib         = piNomTribut
              tt-tribut-item-doc.cod-campo        = piCodCampo.
    END.
    
    ASSIGN tt-tribut-item-doc.cod-conteudo = piConteudo.
        
    RETURN "OK":U.

END PROCEDURE.

PROCEDURE gravaTtImposto:
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Grava Temp-tables usadas para a impressÆo.
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piSerieDocto       LIKE docum-est.serie-docto             NO-UNDO.
    DEF INPUT PARAM piNroDocto         LIKE docum-est.nro-docto               NO-UNDO.
    DEF INPUT PARAM piCodEmitente      LIKE docum-est.cod-emitente            NO-UNDO.
    DEF INPUT PARAM piNatOperacao      LIKE docum-est.nat-operacao            NO-UNDO.
    DEF INPUT PARAM piSequencia        LIKE item-doc-est.sequencia            NO-UNDO.
    DEF INPUT PARAM piItCodigo         LIKE item-doc-est.it-codigo            NO-UNDO.
    DEF INPUT PARAM piNatFiscal        LIKE item-doc-est.nat-of               NO-UNDO.
    DEF INPUT PARAM piCodObserva       LIKE docum-est.cod-observa             NO-UNDO.
    DEF INPUT PARAM piNroComp          LIKE item-doc-est.nro-comp             NO-UNDO.
    DEF INPUT PARAM piCdTribIcms       LIKE item-doc-est.cd-trib-icm          NO-UNDO.
    DEF INPUT PARAM de-aliquota-pis    AS DEC FORMAT ">>9.9999"               NO-UNDO.      
    DEF INPUT PARAM de-aliquota-cofins AS DEC FORMAT ">>9.9999"               NO-UNDO.
    DEF INPUT PARAM piBasePis          LIKE item-doc-est.base-pis             NO-UNDO.
    DEF INPUT PARAM piBaseCofins       LIKE item-doc-est.val-base-calc-cofins NO-UNDO.
    DEF INPUT PARAM piValorPis         LIKE item-doc-est.valor-pis            NO-UNDO.
    DEF INPUT PARAM piValorCofins      LIKE item-doc-est.val-cofins           NO-UNDO.
    
    DEF VAR c-ST-ou-STA        AS CHAR    NO-UNDO.
    DEF VAR i-modalid-st       AS INT     NO-UNDO.
    DEF VAR de-qtd-conv-pis    AS DECIMAL NO-UNDO.
    DEF VAR de-qtd-conv-cofins AS DECIMAL NO-UNDO.
    
    {inbo/boin176.m73 "piItCodigo"}
    
    FIND FIRST tb-wt-it-docto NO-LOCK
         WHERE tb-wt-it-docto.seq-wt-docto    = 1
           AND tb-wt-it-docto.seq-wt-it-docto = piSequencia NO-ERROR.

    FIND FIRST tb-wt-it-imposto NO-LOCK 
         WHERE tb-wt-it-imposto.seq-wt-docto    = 1
           AND tb-wt-it-imposto.seq-wt-it-docto = piSequencia NO-ERROR.

    IF AVAIL tb-wt-it-docto AND AVAIL tb-wt-it-imposto THEN DO:
    
        FOR FIRST natur-oper NO-LOCK      
            WHERE natur-oper.nat-operacao = piNatFiscal: END.

        /*** IPI inicio ***/
        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:IPI,
                                   INPUT AtributoImposto:ALIQUOTA,
                                   INPUT STRING(tb-wt-it-imposto.aliquota-ipi)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:IPI,
                                   INPUT AtributoImposto:COD-TRIB,
                                   INPUT STRING(tb-wt-it-imposto.cd-trib-ipi)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:IPI,
                                   INPUT AtributoImposto:PERC-REDUC-BC,
                                   INPUT STRING(tb-wt-it-imposto.perc-red-ipi)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:IPI,
                                   INPUT AtributoImposto:BASE-TRIB,
                                   INPUT STRING(tb-wt-it-imposto.vl-bipi-it)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:IPI,
                                   INPUT AtributoImposto:VALOR,
                                   INPUT STRING(tb-wt-it-imposto.vl-ipi-it)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:IPI,
                                   INPUT AtributoImposto:BASE-ISENTA,
                                   INPUT STRING(tb-wt-it-imposto.vl-ipint-it)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:IPI,
                                   INPUT AtributoImposto:BASE-OUTRAS,
                                   INPUT STRING(tb-wt-it-imposto.vl-ipiou-it)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:IPI,
                                   INPUT AtributoImposto:VALOR-OUTRAS,
                                   INPUT STRING(tb-wt-it-imposto.vl-ipi-outras)).
        
        IF de-valor-ipi-unid <> 0 THEN DO:
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,    
                                       INPUT rep.imp.Imposto:IPI,
                                       INPUT AtributoImposto:VALOR-UNID,
                                       INPUT STRING(de-valor-ipi-unid)).
        
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,    
                                       INPUT rep.imp.Imposto:IPI,
                                       INPUT AtributoImposto:QUANT-UNID,
                                       INPUT STRING(tb-wt-it-docto.quantidade[1])).
        END.        
                                   
        /*** IPI fim ***/

        /*** ISS inicio ***/
        IF piCodObserva = 4 THEN DO: /*Servi‡o*/
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ISS,
                                       INPUT AtributoImposto:ALIQUOTA,
                                       INPUT STRING(tb-wt-it-imposto.aliquota-iss)).

            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ISS,
                                       INPUT AtributoImposto:COD-TRIB,
                                       INPUT STRING(tb-wt-it-imposto.cd-trib-iss)).

            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ISS,
                                       INPUT AtributoImposto:PERC-REDUC-BC,
                                       INPUT STRING(tb-wt-it-imposto.perc-red-iss)).

            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ISS,
                                       INPUT AtributoImposto:BASE-TRIB,
                                       INPUT STRING(tb-wt-it-imposto.vl-biss-it)).

            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ISS,
                                       INPUT AtributoImposto:VALOR,
                                       INPUT STRING(tb-wt-it-imposto.vl-iss-it)).

            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ISS,
                                       INPUT AtributoImposto:BASE-ISENTA,
                                       INPUT STRING(tb-wt-it-imposto.vl-issnt-it)).

            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ISS,
                                       INPUT AtributoImposto:BASE-OUTRAS,
                                       INPUT STRING(tb-wt-it-imposto.vl-issou-it)).
        END.
        /*** ISS fim ***/

        /*** ICMS inicio ***/
        if tb-wt-it-imposto.cd-trib-icm = 1 and  //Tributado
           avail natur-oper and
           natur-oper.log-livre-6 then           //Convˆnio 109/24
            assign tb-wt-it-imposto.vl-bicms-it     = 0
                   tb-wt-it-imposto.vl-icmsnt-it    = 0
                   tb-wt-it-imposto.vl-icmsou-it    = 0
                   tb-wt-it-imposto.aliquota-icm    = 0.        
        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:ALIQUOTA,
                                   INPUT STRING(tb-wt-it-imposto.aliquota-icm)).

        IF piCdTribIcms <> 5 THEN  
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ICMS,
                                       INPUT AtributoImposto:COD-TRIB,
                                       INPUT piCdTribIcms). 

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:PERC-REDUC-BC,
                                   INPUT STRING(tb-wt-it-imposto.perc-red-icm)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:BASE-TRIB,
                                   INPUT STRING(tb-wt-it-imposto.vl-bicms-it)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:VALOR,
                                   INPUT STRING(tb-wt-it-imposto.vl-icms-it)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:BASE-ISENTA,
                                   INPUT STRING(tb-wt-it-imposto.vl-icmsnt-it)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:BASE-OUTRAS,
                                   INPUT STRING(tb-wt-it-imposto.vl-icmsou-it)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:VALOR-OUTRAS,
                                   INPUT STRING(tb-wt-it-imposto.vl-icms-outras)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:PERC-DIFER,
                                   INPUT STRING(tb-wt-it-imposto.val-perc-icms-diferim)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS,
                                   INPUT AtributoImposto:VALOR-DIFER,
                                   INPUT STRING(tb-wt-it-imposto.val-diferim-icms-item)).
        /*** ICMS fim ***/

        /*** ICMS Compl inicio ***/
        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS-COMPL,
                                   INPUT AtributoImposto:BASE,
                                   INPUT SUBSTR(tb-wt-it-imposto.char-1,296,20)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS-COMPL,
                                   INPUT AtributoImposto:VALOR,
                                   INPUT STRING(tb-wt-it-imposto.icm-complem)).
        /*** ICMS Compl fim ***/

        IF natur-oper.log-contrib-st-antec OR /*Contrib Substituido Antecip*/
           natur-oper.log-icms-substto-antecip /*ICMS Subs Trib Antecip*/ THEN
            ASSIGN c-ST-ou-STA = " STA":U.
        ELSE
            ASSIGN c-ST-ou-STA = " ST":U.

        /*** ICMS ST inicio ***/
        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS + c-ST-ou-STA,
                                   INPUT AtributoImposto:ALIQUOTA,
                                   INPUT STRING(dec(SUBSTRING(tb-wt-it-imposto.char-1,71,6)))).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS + c-ST-ou-STA,
                                   INPUT AtributoImposto:PERC-REDUC-BC,
                                   INPUT SUBSTRING(tb-wt-it-imposto.char-1,344,7)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:ICMS + c-ST-ou-STA,
                                   INPUT AtributoImposto:PERC-MVA-ST,
                                   INPUT STRING(tb-wt-it-imposto.dec-1)).

        IF piNroComp = " " OR natur-oper.tipo-compra <> 3 THEN DO: /* Devol Cli Sem nota relacionada*/  
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ICMS + c-ST-ou-STA,
                                       INPUT AtributoImposto:BASE,
                                       INPUT STRING(tb-wt-it-imposto.vl-bsubs-it)).

            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,   
                                       INPUT rep.imp.Imposto:ICMS + c-ST-ou-STA,
                                       INPUT AtributoImposto:VALOR,
                                       INPUT STRING(tb-wt-it-imposto.vl-icmsub-it)).
        END.

        /* Retornando sempre conforme os c¢digos do XML da NF-e */
        IF SUBSTRING(tb-wt-it-imposto.char-1,97,1) <> "" AND SUBSTRING(tb-wt-it-imposto.char-1,97,1) <> "0" THEN DO:
            CASE SUBSTRING(tb-wt-it-imposto.char-1,97,1): // Modalidade base c lculo ST/STA
                WHEN "N":U THEN ASSIGN i-modalid-st = 4.
                WHEN "S":U THEN ASSIGN i-modalid-st = 5.
                WHEN "V":U THEN ASSIGN i-modalid-st = 6.
                OTHERWISE DO:
                    ASSIGN i-modalid-st = int(SUBSTRING(tb-wt-it-imposto.char-1,97,1)) - 1.
                END.
            END CASE.
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                    INPUT piNroDocto,   
                                    INPUT piCodEmitente,
                                    INPUT piNatOperacao,
                                    INPUT piSequencia,   
                                    INPUT rep.imp.Imposto:ICMS + c-ST-ou-STA,
                                    INPUT AtributoImposto:MODALIDADE-BC,
                                    INPUT STRING(i-modalid-st)).
        END.
        /*** ICMS ST fim ***/
        
        /*** PIS inicio ***/
        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:PIS,
                                   INPUT AtributoImposto:ALIQUOTA,
                                   INPUT STRING(de-aliquota-pis)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:PIS,
                                   INPUT AtributoImposto:COD-TRIB,
                                   INPUT SUBSTRING(tb-wt-it-docto.char-2,96,1)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:PIS,
                                   INPUT AtributoImposto:BASE,
                                   INPUT STRING(piBasePis)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:PIS,
                                   INPUT AtributoImposto:VALOR,
                                   INPUT STRING(piValorPis)).
                 
        IF de-valor-un-pis <> 0 THEN DO:
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,    
                                       INPUT rep.imp.Imposto:PIS,
                                       INPUT AtributoImposto:VALOR-UNID,
                                       INPUT STRING(de-valor-un-pis)).
        
            RUN pi-retorna-qtd-conv-pis IN h-cd4337 (INPUT  tb-wt-it-docto.quantidade[1],
                                                     OUTPUT de-qtd-conv-pis).
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,    
                                       INPUT rep.imp.Imposto:PIS,
                                       INPUT AtributoImposto:QUANT-UNID,
                                       INPUT STRING(de-qtd-conv-pis)).
        END.        
        /*** PIS fim ***/

        /*** COFINS inicio ***/
        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:COFINS,
                                   INPUT AtributoImposto:ALIQUOTA,
                                   INPUT STRING(de-aliquota-cofins)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:COFINS,
                                   INPUT AtributoImposto:COD-TRIB,
                                   INPUT SUBSTRING(tb-wt-it-docto.char-2,97,1)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:COFINS,
                                   INPUT AtributoImposto:BASE,
                                   INPUT STRING(piBaseCofins)).

        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNroDocto,   
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:COFINS,
                                   INPUT AtributoImposto:VALOR,
                                   INPUT STRING(piValorCofins)).
                 
        IF de-valor-un-cofins <> 0 THEN DO:                 
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,    
                                       INPUT rep.imp.Imposto:COFINS,
                                       INPUT AtributoImposto:VALOR-UNID,
                                       INPUT STRING(de-valor-un-cofins)).
        
            RUN pi-retorna-qtd-conv-cofins in h-cd4337 (INPUT  tb-wt-it-docto.quantidade[1],
                                                        OUTPUT de-qtd-conv-cofins).                                                                      
            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                       INPUT piNroDocto,   
                                       INPUT piCodEmitente,
                                       INPUT piNatOperacao,
                                       INPUT piSequencia,    
                                       INPUT rep.imp.Imposto:COFINS,
                                       INPUT AtributoImposto:QUANT-UNID,
                                       INPUT STRING(de-qtd-conv-cofins)).
        END.                           
        /*** COFINS fim ***/

        FOR EACH tb-ct-trib-wt-item-docto NO-LOCK
           WHERE tb-ct-trib-wt-item-docto.num-seq-wt-docto      = tb-wt-it-imposto.seq-wt-docto
             AND tb-ct-trib-wt-item-docto.num-seq-wt-item-docto = tb-wt-it-imposto.seq-wt-it-docto:

            CASE tb-ct-trib-wt-item-docto.cod-tip-trib:
                WHEN "FCP" THEN DO:
                    IF piNroComp = " " OR natur-oper.tipo-compra <> 3 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:FCP,
                                                   INPUT AtributoImposto:ALIQUOTA,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:FCP,
                                                   INPUT AtributoImposto:BASE,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:FCP,
                                                   INPUT AtributoImposto:VALOR,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                WHEN "FCP_PercDif" THEN DO:
                    IF piNroComp = " " OR natur-oper.tipo-compra <> 3 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:FCP,
                                                   INPUT AtributoImposto:PERC-DIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                WHEN "FCP_ValDif" THEN DO:
                    IF piNroComp = " " OR natur-oper.tipo-compra <> 3 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:FCP,
                                                   INPUT AtributoImposto:VALOR-DIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.    
                WHEN "FCP ST" THEN DO:
                    IF piNroComp = " " OR natur-oper.tipo-compra <> 3 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:FCP + c-ST-ou-STA,
                                                   INPUT AtributoImposto:ALIQUOTA,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:FCP + c-ST-ou-STA,
                                                   INPUT AtributoImposto:BASE,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:FCP + c-ST-ou-STA,
                                                   INPUT AtributoImposto:VALOR,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
        
                WHEN "PIS" THEN DO:
                    IF tb-ct-trib-wt-item-docto.val-aliq <> 0 THEN
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:PIS,
                                                   INPUT AtributoImposto:ALIQUOTA,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                               INPUT piNroDocto,   
                                               INPUT piCodEmitente,
                                               INPUT piNatOperacao,
                                               INPUT piSequencia,   
                                               INPUT rep.imp.Imposto:PIS,
                                               INPUT AtributoImposto:BASE,
                                               INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                               INPUT piNroDocto,   
                                               INPUT piCodEmitente,
                                               INPUT piNatOperacao,
                                               INPUT piSequencia,   
                                               INPUT rep.imp.Imposto:PIS,
                                               INPUT AtributoImposto:VALOR,
                                               INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                END.

                WHEN "COFINS" THEN DO:
                    IF tb-ct-trib-wt-item-docto.val-aliq <> 0 THEN
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:COFINS,
                                                   INPUT AtributoImposto:ALIQUOTA,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                               INPUT piNroDocto,   
                                               INPUT piCodEmitente,
                                               INPUT piNatOperacao,
                                               INPUT piSequencia,   
                                               INPUT rep.imp.Imposto:COFINS,
                                               INPUT AtributoImposto:BASE,
                                               INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                               INPUT piNroDocto,   
                                               INPUT piCodEmitente,
                                               INPUT piNatOperacao,
                                               INPUT piSequencia,   
                                               INPUT rep.imp.Imposto:COFINS,
                                               INPUT AtributoImposto:VALOR,
                                               INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                END.                                           
                                          
                WHEN "PIS_ValUnit" THEN DO:
                    IF tb-ct-trib-wt-item-docto.val-trib <> 0 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:PIS,
                                                   INPUT AtributoImposto:BASE,
                                                   INPUT STRING(0)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:PIS,
                                                   INPUT AtributoImposto:VALOR-UNID,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                                                                               
                WHEN "COFINS_ValUnit" THEN DO:
                    IF tb-ct-trib-wt-item-docto.val-trib <> 0 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:COFINS,
                                                   INPUT AtributoImposto:BASE,
                                                   INPUT STRING(0)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:COFINS,
                                                   INPUT AtributoImposto:VALOR-UNID,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                
                WHEN "IPI_ValUnit" THEN DO:
                    IF tb-ct-trib-wt-item-docto.val-trib <> 0 THEN DO:
                       
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IPI,
                                                   INPUT AtributoImposto:VALOR-UNID,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                    END.
                END.
                
                WHEN "CBS" THEN DO:
                    IF l-NT2024002 THEN DO:                
                        IF lSujTribMonofasica THEN DO:
                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:BASE-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:ALIQ-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:VALOR-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).

                            /*Sem formula de mono retencao a aliquota retorna zerada do configurador*/
                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:ALIQ-MONO-RET,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-4)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:ALIQ-COMBPETRO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-1)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:VREF-COMBPETRO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-3)).
                        END.
                        ELSE DO:
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:COD-TRIB,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.idi-cod-tributac)).                                                   

                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:BASE,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)). 
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:ALIQUOTA,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)). 
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:ALIQ-RED,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-perc-reduc)).
                        
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:ALIQ-EFETIVA,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).
                    
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:CBS,
                                                       INPUT AtributoImposto:VALOR,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).                                                        
                        END.
                    END.
                END.
                when "CBS_ALCZFM" then do: 
                    if l-NT2024002 then do:
                        run createTtTributItemDoc (input piSerieDocto, 
                                                   input piNroDocto,   
                                                   input piCodEmitente,
                                                   input piNatOperacao,
                                                   input piSequencia,   
                                                   input rep.imp.Imposto:CBS,
                                                   input AtributoImposto:BASE-ALCZFM,
                                                   input string(tb-ct-trib-wt-item-docto.val-base-calc)).
                        run createTtTributItemDoc (input piSerieDocto, 
                                                   input piNroDocto,   
                                                   input piCodEmitente,
                                                   input piNatOperacao,
                                                   input piSequencia,   
                                                   input rep.imp.Imposto:CBS,
                                                   input AtributoImposto:ALIQ-EFETIVA-ALCZFM,
                                                   input string(tb-ct-trib-wt-item-docto.val-aliq)).
                        run createTtTributItemDoc (input piSerieDocto, 
                                                   input piNroDocto,   
                                                   input piCodEmitente,
                                                   input piNatOperacao,
                                                   input piSequencia,   
                                                   input rep.imp.Imposto:CBS,
                                                   input AtributoImposto:VALOR-ALCZFM,
                                                   input string(tb-ct-trib-wt-item-docto.val-trib)).
                    end.
                end.                
                WHEN "CBS_Reten" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:BASE-MONO-RET,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-MONO-RET,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:VALOR-MONO-RET,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                WHEN "BioDifer_CBS" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:BASE-BIODIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:VALOR-BIODIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-BIOCOMB,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-1)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:VREF-BIOCOMB,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-3)).
                    END.
                END.
                WHEN "qBioComb" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:QTDE-BIOCOMB,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:QTDE-BIOCOMB,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:PERC-MISTURA,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-1)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:PERC-MISTURA,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-1)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:PERC-MISTURA-OBRIG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:PERC-MISTURA-OBRIG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).
                    END.
                END.
                WHEN "qCombPetro" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:QTDE-COMBPETRO,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:QTDE-COMBPETRO,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                WHEN "CBS_Reg" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:BASE-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)). 
                                                   
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQUOTA-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-RED-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-perc-reduc)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).                                                   
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:VALOR-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).   
                    END.
                END.
                WHEN "CBS_PercDif" THEN DO:
                    IF l-NT2024002 THEN
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:PERC-DIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                END.
                WHEN "CBS_ValDif" THEN DO:
                    IF l-NT2024002 THEN
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:VALOR-DIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                END.
                WHEN "CBS ValCP"  THEN DO:
                    IF l-NT2024002 
                    AND (   natur-oper.cod-model-nf-eletro = '55'
                         OR natur-oper.cod-model-nf-eletro = '56') THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:BASE-CP,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)). 
                                                      
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:VALOR-CP,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
    
                    END.
                END.
                WHEN "CBS PercCP" THEN DO:
                    IF l-NT2024002 
                    AND (   natur-oper.cod-model-nf-eletro = '55'
                         OR natur-oper.cod-model-nf-eletro = '56')  THEN 
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:PERC-CP,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                                                   
                END.
                WHEN "IBS ValCP"  THEN DO:
                    IF l-NT2024002  
                    AND (   natur-oper.cod-model-nf-eletro = '55'
                         OR natur-oper.cod-model-nf-eletro = '56') THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:BASE-CP,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)). 
                                                      
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,      
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:VALOR-CP,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).  
                                                   
                    END.
                END.
                WHEN "IBS PercCP" THEN DO:
                    IF l-NT2024002  
                    AND (   natur-oper.cod-model-nf-eletro = '55'
                         OR natur-oper.cod-model-nf-eletro = '56') THEN
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:PERC-CP,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                END.
                WHEN "IBSUF" THEN DO:
                    IF l-NT2024002 THEN DO:
                        IF lSujTribMonofasica THEN DO:
                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:BASE-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:ALIQ-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:VALOR-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).

                            /*Sem formula de mono retencao a aliquota retorna zerada do configurador*/
                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:ALIQ-MONO-RET,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-4)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:ALIQ-COMBPETRO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-1)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:VREF-COMBPETRO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-3)).
                        END.
                        ELSE DO:
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                        INPUT AtributoImposto:COD-TRIB,
                                                        INPUT STRING(tb-ct-trib-wt-item-docto.idi-cod-tributac)).                                                                                                     
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:BASE,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).                                                
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:ALIQUOTA,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)). 
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:ALIQ-RED,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-perc-reduc)).
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:ALIQ-EFETIVA,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).
                    
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-UF,
                                                       INPUT AtributoImposto:VALOR,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                        END.
                    END.
                END.
                WHEN "IBS_Reten" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:BASE-MONO-RET,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-MONO-RET,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:VALOR-MONO-RET,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                WHEN "BioDifer_IBS" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:BASE-BIODIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:VALOR-BIODIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-BIOCOMB,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-1)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:VREF-BIOCOMB,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-3)).
                    END.
                END.
                WHEN "IBSUF_Reg" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:BASE-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)). 
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQUOTA-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-RED-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-perc-reduc)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).                                                   
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:VALOR-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).  
                    END.
                END.
                WHEN "IBSUF_PercDif" THEN DO:
                    IF l-NT2024002 THEN
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:PERC-DIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                END.
                WHEN "IBSUF_ValDif" THEN DO:
                    IF l-NT2024002 THEN            
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:VALOR-DIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                END.
                
                WHEN "IBSMun" THEN DO:            
                    IF l-NT2024002 THEN DO:
                        IF lSujTribMonofasica THEN DO:
                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:BASE-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:ALIQ-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                            RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                       INPUT piNroDocto,
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:VALOR-MONO,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                        END.
                        ELSE DO:
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:COD-TRIB,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.idi-cod-tributac)).
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:BASE,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)). 
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:ALIQUOTA,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)). 
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:ALIQ-RED,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-perc-reduc)).
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:ALIQ-EFETIVA,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)). 
                                                      
                            RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                       INPUT piNroDocto,   
                                                       INPUT piCodEmitente,
                                                       INPUT piNatOperacao,
                                                       INPUT piSequencia,   
                                                       INPUT rep.imp.Imposto:IBS-MUN,
                                                       INPUT AtributoImposto:VALOR,
                                                       INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                        END.
                    END.
                END.
                WHEN "IBSMUN_Reg" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:BASE-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)). 
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:ALIQUOTA-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:ALIQ-RED-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-perc-reduc)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).                                                   
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:VALOR-REG,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).   
                    END.
                END.
                WHEN "IBSMUN_PercDif" THEN DO:
                    IF l-NT2024002 THEN
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:PERC-DIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                END.
                WHEN "IBSMUN_ValDif" THEN DO:
                    IF l-NT2024002 THEN            
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:VALOR-DIFER,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                END.

                /* Retorno do configurador de tributos das informa‡äes de al¡quota e valor da compra governamental */
                WHEN "CBS_GOV" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:BASE-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:PERC-RED-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-3)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:VALOR-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                WHEN "IBSUF_GOV" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:BASE-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:PERC-RED-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-3)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:VALOR-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.
                WHEN "IBSMUN_GOV" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:BASE-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:ALIQ-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:PERC-RED-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-3)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).

                        RUN createTtTributItemDoc (INPUT piSerieDocto,
                                                   INPUT piNroDocto,
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:VALOR-GOV,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)).
                    END.
                END.

                /* IS */
                WHEN "IS" THEN DO:
                    IF l-NT2024002 THEN DO:
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IS,
                                                   INPUT AtributoImposto:COD-TRIB,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.idi-cod-tributac)).
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IS,
                                                   INPUT AtributoImposto:BASE,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-base-calc)). 
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IS,
                                                   INPUT AtributoImposto:ALIQUOTA,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-aliq)). 
                                                      
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IS,
                                                   INPUT AtributoImposto:ALIQ-ESPEC-UN,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-2)).
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IS,
                                                   INPUT AtributoImposto:QTDE-TRIBUT,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-livre-3)). 
                                                   
                        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                                   INPUT piNroDocto,   
                                                   INPUT piCodEmitente,
                                                   INPUT piNatOperacao,
                                                   INPUT piSequencia,   
                                                   INPUT rep.imp.Imposto:IS,
                                                   INPUT AtributoImposto:VALOR,
                                                   INPUT STRING(tb-ct-trib-wt-item-docto.val-trib)). 
                    END.
                END.                
                
            END CASE.
            
            CREATE tt-ct-trib-item-doc.
            ASSIGN tt-ct-trib-item-doc.cdn-emitente              = piCodEmitente
                   tt-ct-trib-item-doc.cod-ser-docto             = piSerieDocto
                   tt-ct-trib-item-doc.cod-docto                 = piNroDocto
                   tt-ct-trib-item-doc.cod-natur-operac          = piNatOperacao
                   tt-ct-trib-item-doc.num-seq                   = piSequencia 
                   tt-ct-trib-item-doc.cod-item                  = piItCodigo
                   tt-ct-trib-item-doc.num-ct-trib               = tb-ct-trib-wt-item-docto.num-seq
                   tt-ct-trib-item-doc.cod-tip-trib              = tb-ct-trib-wt-item-docto.cod-tip-trib
                   tt-ct-trib-item-doc.cod-configur-trib         = tb-ct-trib-wt-item-docto.cod-configur-trib.

            ASSIGN tt-ct-trib-item-doc.cod-chave-cenar           = tb-ct-trib-wt-item-docto.cod-chave-cenar
                   tt-ct-trib-item-doc.idi-cod-tributac          = tb-ct-trib-wt-item-docto.idi-cod-tributac
                   tt-ct-trib-item-doc.val-aliq                  = tb-ct-trib-wt-item-docto.val-aliq
                   tt-ct-trib-item-doc.val-base                  = tb-ct-trib-wt-item-docto.val-base-calc
                   tt-ct-trib-item-doc.val-trib                  = tb-ct-trib-wt-item-docto.val-trib
                   tt-ct-trib-item-doc.val-perc-reduc            = tb-ct-trib-wt-item-docto.val-perc-reduc
                   tt-ct-trib-item-doc.val-fix-trib              = tb-ct-trib-wt-item-docto.val-fix-trib
                   tt-ct-trib-item-doc.val-quant-fix             = tb-ct-trib-wt-item-docto.val-quant-fix
                   tt-ct-trib-item-doc.cod-sit-tributar          = tb-ct-trib-wt-item-docto.cod-sit-tributar
                   tt-ct-trib-item-doc.cod-memo-calc-base        = tb-ct-trib-wt-item-docto.cod-memo-calc-base
                   tt-ct-trib-item-doc.cod-memo-calc-trib        = tb-ct-trib-wt-item-docto.cod-memo-calc-trib.
        
            FOR FIRST ct-configur-trib NO-LOCK
                WHERE ct-configur-trib.cod-configur-trib = tb-ct-trib-wt-item-docto.cod-configur-trib:
                ASSIGN tt-ct-trib-item-doc.cod-formul-base-calc  = ct-configur-trib.cod-formul-base-calc
                       tt-ct-trib-item-doc.cod-formul-trib       = ct-configur-trib.cod-formul-trib.
            END.
        END. /* for each tb-ct-trib-wt-item-docto */
    END. /*IF AVAIL tb-wt-it-imposto*/
    
    RETURN "OK":U.        

END PROCEDURE.


PROCEDURE calculo-cst:
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Cria recalcula CST IPI, ICMS, PIS e COFINS.
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piItCodigo     LIKE item-doc-est.it-codigo             NO-UNDO.
    DEF INPUT PARAM piSequencia    LIKE item-doc-est.sequencia             NO-UNDO.
    DEF INPUT PARAM piCodEstabel   LIKE docum-est.cod-estabel              NO-UNDO.
    DEF INPUT PARAM piNatFiscal    LIKE item-doc-est.nat-of                NO-UNDO.
    DEF INPUT PARAM piClassFiscal  LIKE item-doc-est.class-fiscal          NO-UNDO.
    DEF INPUT PARAM piDtEmissao    LIKE docum-est.dt-emissao               NO-UNDO.
    DEF INPUT PARAM piSerieDocto   LIKE docum-est.serie-docto              NO-UNDO.
    DEF INPUT PARAM piNroDocto     LIKE docum-est.nro-docto                NO-UNDO.
    DEF INPUT PARAM piCodEmitente  LIKE docum-est.cod-emitente             NO-UNDO.
    DEF INPUT PARAM piNatOperacao  LIKE docum-est.nat-operacao             NO-UNDO.
    DEF INPUT PARAM piCdTribIcms   LIKE item-doc-est.cd-trib-icm           NO-UNDO.
    DEF INPUT PARAM piCdTribIpi    LIKE item-doc-est.cd-trib-ipi           NO-UNDO.
    DEF INPUT PARAM piAliqIpi      LIKE item-doc-est.aliquota-ipi          NO-UNDO.
    DEF INPUT PARAM piCdTribPis    LIKE item-doc-est.idi-tributac-pis      NO-UNDO.
    DEF INPUT PARAM piAliqPis      AS DECIMAL FORMAT ">>9.9999"            NO-UNDO.
    DEF INPUT PARAM piCdTribCofins LIKE item-doc-est.idi-tributac-cofins   NO-UNDO.
    DEF INPUT PARAM piAliqCofins   AS DECIMAL FORMAT ">>9.9999"            NO-UNDO.
    DEF INPUT PARAM piRetido       LIKE item-doc-est.log-2                 NO-UNDO.
    DEF INPUT PARAM piSerieComp    LIKE item-doc-est.serie-comp            NO-UNDO.
    DEF INPUT PARAM piNroComp      LIKE item-doc-est.nro-comp              NO-UNDO.
    DEF INPUT PARAM piSeqComp      LIKE item-doc-est.seq-comp              NO-UNDO.

    DEF VAR cod-sit-tribut-icms   AS CHARACTER       NO-UNDO.
    DEF VAR cod-sit-tribut-ipi    AS CHARACTER       NO-UNDO.
    DEF VAR cod-sit-tribut-pis    AS CHARACTER       NO-UNDO.
    DEF VAR cod-sit-tribut-cofins AS CHARACTER       NO-UNDO.
    DEF VAR i-origem              AS INT FORMAT "9"  NO-UNDO.
    DEF VAR i-cod-cst             AS INT FORMAT "99" NO-UNDO.

    FOR FIRST emitente FIELDS(cod-gr-forn) NO-LOCK
        WHERE emitente.cod-emitente = piCodEmitente: END.

    RUN setTipoNota         IN h-reapi414 (INPUT 1). /*1-Entrada, 2-Saida*/
    RUN setCodEstabel       IN h-reapi414 (INPUT piCodEstabel).
    RUN setCodNatOperacao   IN h-reapi414 (INPUT piNatFiscal).
    RUN setNcm              IN h-reapi414 (INPUT piClassFiscal).
    RUN setItCodigo         IN h-reapi414 (INPUT piItCodigo).
    RUN setCodGrupEmit      IN h-reapi414 (INPUT emitente.cod-gr-forn).
    RUN setCodEmitente      IN h-reapi414 (INPUT piCodEmitente).
    RUN setDtEmissao        IN h-reapi414 (INPUT piDtEmissao).
    RUN posicionarRegistros IN h-reapi414 (INPUT ?).
    RUN calcCSTCD0303       IN h-reapi414.

    RUN calcCSTIPI          IN h-reapi414 (INPUT piCdTribIpi,    INPUT piAliqIpi).
    RUN calcCSTPIS          IN h-reapi414 (INPUT piCdTribPis,    INPUT piAliqPis).
    RUN calcCSTCOFINS       IN h-reapi414 (INPUT piCdTribCofins, INPUT piAliqCofins).
    
    RUN getCodSitTribIPI    IN h-reapi414 (OUTPUT cod-sit-tribut-ipi).
    RUN getCodSitTribPIS    IN h-reapi414 (OUTPUT cod-sit-tribut-pis).
    RUN getCodSitTribCOFINS IN h-reapi414 (OUTPUT cod-sit-tribut-cofins).
    
    
   
    RUN rep/re1909.p (INPUT  piItCodigo,
                      INPUT  piCodEstabel,
                      INPUT  piNatFiscal,
                      INPUT  piCdTribIcms,
                      INPUT  piRetido,
                      INPUT  0,
                      INPUT  piSerieDocto,
                      INPUT  piNroDocto,
                      INPUT  piSequencia,
                      INPUT  "",
                      INPUT  0,
                      INPUT  piSerieComp,
                      INPUT  piNroComp,
                      INPUT  piSeqComp,
                      OUTPUT i-origem,
                      OUTPUT i-cod-cst).

    ASSIGN cod-sit-tribut-icms = STRING(i-origem,"9") + STRING(i-cod-cst, "99").
      
    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNroDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,
                               INPUT rep.imp.Imposto:ICMS,
                               INPUT AtributoImposto:ORIGEM,
                               INPUT STRING(i-origem, "9")).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNroDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,
                               INPUT rep.imp.Imposto:ICMS,
                               INPUT AtributoImposto:CST,
                               INPUT IF separarOrigemDoCST THEN STRING(i-cod-cst, "99") ELSE cod-sit-tribut-icms).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNroDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,
                               INPUT rep.imp.Imposto:IPI,
                               INPUT AtributoImposto:CST,
                               INPUT cod-sit-tribut-ipi).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNroDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,
                               INPUT rep.imp.Imposto:PIS,
                               INPUT AtributoImposto:CST,
                               INPUT cod-sit-tribut-pis).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNroDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,
                               INPUT rep.imp.Imposto:COFINS,
                               INPUT AtributoImposto:CST,
                               INPUT cod-sit-tribut-cofins).
    
    RETURN "OK":U.

END PROCEDURE.


PROCEDURE sugere-simples-nacional:
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Sugere as informacoes do Simples Nacional para os itens da nota.
------------------------------------------------------------------------------*/
    
    DEF INPUT PARAM piItCodigo    LIKE item-doc-est.it-codigo             NO-UNDO.
    DEF INPUT PARAM piCodEstabel  LIKE docum-est.cod-estabel              NO-UNDO.
    DEF INPUT PARAM piNatFiscal   LIKE item-doc-est.nat-of                NO-UNDO.
    DEF INPUT PARAM piClassFiscal LIKE item-doc-est.class-fiscal          NO-UNDO.
    DEF INPUT PARAM piDtEmissao   LIKE docum-est.dt-emissao               NO-UNDO.
    DEF INPUT PARAM piSerieDocto  LIKE item-doc-est.serie-docto           NO-UNDO.
    DEF INPUT PARAM piNrDocto     LIKE item-doc-est.nro-docto             NO-UNDO.
    DEF INPUT PARAM piCodEmitente LIKE item-doc-est.cod-emitente          NO-UNDO.
    DEF INPUT PARAM piNatOperacao LIKE item-doc-est.nat-operacao          NO-UNDO.
    DEF INPUT PARAM piSequencia   LIKE item-doc-est.sequencia             NO-UNDO.

    DEF VAR de-aliq-icms-sn     AS DECIMAL NO-UNDO.
    DEF VAR de-base-icms-sn     AS DECIMAL NO-UNDO.
    DEF VAR de-vl-icms-sn       AS DECIMAL NO-UNDO.
    DEF VAR c-cod-CSOSN         AS CHAR    NO-UNDO.
    DEF VAR i-cod-orig          AS INT     NO-UNDO.
    DEF VAR rw-sit-relacto      AS ROWID   NO-UNDO.

    FOR FIRST item FIELDS(codigo-orig) NO-LOCK
        WHERE item.it-codigo = piItCodigo:
        ASSIGN i-cod-orig = item.codigo-orig.
    END.
        
    FOR FIRST item-uni-estab FIELDS(char-2) NO-LOCK
        WHERE item-uni-estab.it-codigo   = piCodEstabel
          AND item-uni-estab.cod-estabel = piItCodigo:
        IF TRIM(SUBSTRING(item-uni-estab.char-2,18,3)) <> "":U THEN
           ASSIGN i-cod-orig = INT(TRIM(SUBSTRING(item-uni-estab.char-2,18,3))).
    END.
    
    EMPTY TEMP-TABLE tt-sit-tribut.
    EMPTY TEMP-TABLE tt-retorna-rowid.  
    ASSIGN rw-sit-relacto = ?.   

    FOR FIRST emitente FIELDS(cod-gr-cli) NO-LOCK
        WHERE emitente.cod-emitente = piCodEmitente: END.
        
    FIND FIRST b-natur-oper WHERE b-natur-oper.nat-operacao = piNatFiscal NO-LOCK NO-ERROR.
    
    RUN pi-seta-tributos IN h-cdapi1001 (input "4"). 
    
    RUN pi-retorna-sit-tribut IN h-cdapi1001 (INPUT  1, /*entrada*/
                                              INPUT  piCodEstabel,
                                              INPUT  piNatFiscal,
                                              INPUT  piClassFiscal,
                                              INPUT  piItCodigo,
                                              INPUT  emitente.cod-gr-cli,
                                              INPUT  piCodEmitente,
                                              INPUT  piDtEmissao,
                                              OUTPUT TABLE tt-sit-tribut).
                                              
    RUN pi-retorna-rowid in h-cdapi1001 (OUTPUT TABLE tt-retorna-rowid).
    
    FOR FIRST tt-retorna-rowid NO-LOCK
        WHERE tt-retorna-rowid.cdn-tribut = 4:
        ASSIGN rw-sit-relacto = tt-retorna-rowid.rw-sit-tribut-relacto.
    END.
                                      
    IF c-cod-CSOSN = "" THEN
       ASSIGN c-cod-CSOSN = STRING(i-cod-orig) + "900". /* CSOSN Outras */

    FOR EACH tt-sit-tribut NO-LOCK
       WHERE tt-sit-tribut.cdn-tribut = 4:
        IF tt-sit-tribut.cdn-sit-tribut <> 0 THEN DO:
            ASSIGN c-cod-CSOSN = STRING(i-cod-orig) + STRING(tt-sit-tribut.cdn-sit-tribut,"999"). /** CSOSN **/
            FOR FIRST sit-tribut-relacto NO-LOCK
                WHERE ROWID(sit-tribut-relacto) = rw-sit-relacto:
               ASSIGN de-aliq-icms-sn = sit-tribut-relacto.val-livre-1.
            END. 
        END.    
    END.
    
    
    ASSIGN de-base-icms-sn = 0.       
    FOR EACH tt-tribut-item-doc NO-LOCK
       WHERE tt-tribut-item-doc.cod-serie-docto   = piSerieDocto
         AND tt-tribut-item-doc.cod-num-docto     = piNrDocto
         AND tt-tribut-item-doc.cdn-emitente      = piCodEmitente
         AND tt-tribut-item-doc.cod-natur-operac  = piNatOperacao
         AND tt-tribut-item-doc.num-seq           = piSequencia
         AND tt-tribut-item-doc.nom-trib          = rep.imp.Imposto:ICMS:
        CASE tt-tribut-item-doc.cod-campo:
            WHEN AtributoImposto:BASE-TRIB   THEN ASSIGN de-base-icms-sn = (de-base-icms-sn + dec(tt-tribut-item-doc.cod-conteudo)).
            WHEN AtributoImposto:BASE-ISENTA THEN ASSIGN de-base-icms-sn = (de-base-icms-sn + dec(tt-tribut-item-doc.cod-conteudo)).
            WHEN AtributoImposto:BASE-OUTRAS THEN ASSIGN de-base-icms-sn = (de-base-icms-sn + dec(tt-tribut-item-doc.cod-conteudo)).
        END CASE.
    END.

    IF rw-sit-relacto <> ? THEN 
       ASSIGN de-vl-icms-sn = ROUND(de-base-icms-sn * (de-aliq-icms-sn / 100),2). /*Vl Cred ICMS SN*/
        
     IF  l-NT2024002
     AND b-natur-oper.tipo-compra = 9 THEN  /*Nota cr‚dito/d‚bito*/
        ASSIGN c-cod-CSOSN = STRING(i-cod-orig) + "400"
               de-aliq-icms-sn = 0
               de-base-icms-sn = 0
               de-vl-icms-sn   = 0.        
    
    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNrDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,   
                               INPUT rep.imp.Imposto:SIMPLES,
                               INPUT AtributoImposto:ALIQUOTA,
                               INPUT STRING(de-aliq-icms-sn)).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNrDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,   
                               INPUT rep.imp.Imposto:SIMPLES,
                               INPUT AtributoImposto:BASE,
                               INPUT STRING(de-base-icms-sn)).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNrDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,   
                               INPUT rep.imp.Imposto:SIMPLES,
                               INPUT AtributoImposto:VALOR,
                               INPUT STRING(de-vl-icms-sn)).

    IF LENGTH(c-cod-CSOSN) = 4 THEN
        RUN createTtTributItemDoc (INPUT piSerieDocto, 
                                   INPUT piNrDocto,
                                   INPUT piCodEmitente,
                                   INPUT piNatOperacao,
                                   INPUT piSequencia,   
                                   INPUT rep.imp.Imposto:SIMPLES,
                                   INPUT AtributoImposto:ORIGEM,
                                   INPUT STRING(i-cod-orig)).

    IF separarOrigemDoCST AND LENGTH(c-cod-CSOSN) = 4 THEN
        ASSIGN c-cod-CSOSN = SUBSTRING(c-cod-CSOSN, 2, 3).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNrDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,   
                               INPUT rep.imp.Imposto:SIMPLES,
                               INPUT AtributoImposto:CSOSN,
                               INPUT c-cod-CSOSN).

    RETURN "OK":U.

END PROCEDURE.


PROCEDURE calculaDescICMS:
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Calcula os valores de ICMS Desoenrado.
------------------------------------------------------------------------------*/

    DEF INPUT  PARAM piSequencia       LIKE item-doc-est.sequencia      NO-UNDO.
    DEF INPUT  PARAM piCodObserva      LIKE docum-est.cod-observa       NO-UNDO.
    DEF INPUT  PARAM piPreco-total     LIKE item-doc-est.preco-total[1] NO-UNDO.
    DEF INPUT  PARAM piDesconto        LIKE item-doc-est.desconto[1]    NO-UNDO.
    DEF INPUT  PARAM piSerieDocto      LIKE item-doc-est.serie-docto    NO-UNDO.
    DEF INPUT  PARAM piNrDocto         LIKE item-doc-est.nro-docto      NO-UNDO.
    DEF INPUT  PARAM piCodEmitente     LIKE item-doc-est.cod-emitente   NO-UNDO.
    DEF INPUT  PARAM piNatOperacao     LIKE item-doc-est.nat-operacao   NO-UNDO.
    DEF OUTPUT PARAM pde-val-desc-icms AS DECIMAL                       NO-UNDO.

    DEFINE VARIABLE de-perc-desc-icms   AS DECIMAL                      NO-UNDO.
    DEFINE VARIABLE l-aplica-desc-icms  AS LOGICAL      INITIAL NO      NO-UNDO.
    DEFINE VARIABLE c-estado            AS CHARACTER                    NO-UNDO.

    RUN localizaWtDocto     IN h-bodi317im2bra (INPUT 1,
                                                OUTPUT l-procedimento-ok).
    RUN localizaWtItDocto   IN h-bodi317im2bra (INPUT 1,
                                                INPUT piSequencia,
                                                OUTPUT l-procedimento-ok).
    RUN localizaWtItImposto IN h-bodi317im2bra (INPUT 1,
                                                INPUT piSequencia,
                                                OUTPUT l-procedimento-ok).
                                             
    RUN calculaIPI  IN h-bodi317im2bra (INPUT (piCodObserva = 2), OUTPUT l-procedimento-ok).
                                       
    RUN calculaICMS IN h-bodi317im2bra (INPUT 1, OUTPUT l-procedimento-ok).
                                        
    RUN localizaWtItDocto   IN h-bodi317im2bra (INPUT 1,
                                                INPUT piSequencia,
                                                OUTPUT l-procedimento-ok).

    IF natur-oper.tipo-compra = 3 OR natur-oper.transf OR (natur-oper.terceiros AND natur-oper.tp-oper-terc = 5) THEN
        ASSIGN c-estado = emitente.estado.
    ELSE 
        ASSIGN c-estado = estabelec.estado.
                                        
    RUN calculaDescontoICMS IN h-bodi317im2bra (INPUT  (IF AVAIL b-emit-estab THEN b-emit-estab.contrib-icms ELSE YES), 
                                                INPUT  c-estado, 
                                                OUTPUT de-perc-desc-icms, 
                                                OUTPUT l-procedimento-ok).
                                                
    IF de-perc-desc-icms > 0 THEN
       ASSIGN pde-val-desc-icms  = ROUND((piPreco-total - piDesconto) * de-perc-desc-icms / 100, 2)
              l-aplica-desc-icms = YES.
              
    RUN calc-config-trib (INPUT piSequencia).
  
    FOR EACH tb-ct-trib-wt-item-docto NO-LOCK
       WHERE tb-ct-trib-wt-item-docto.num-seq-wt-docto      = 1
         AND tb-ct-trib-wt-item-docto.num-seq-wt-item-docto = piSequencia:
        IF tb-ct-trib-wt-item-docto.cod-tip-trib = "ICMS Desonerado" THEN DO:
            FOR FIRST ct-configur-trib
                WHERE ct-configur-trib.cod-configur-trib = tb-ct-trib-wt-item-docto.cod-configur-trib NO-LOCK: /*Aplicar como desconto*/
                  ASSIGN l-aplica-desc-icms = ct-configur-trib.log-livre-4. /*Aplicar como desconto*/
            END.
            ASSIGN pde-val-desc-icms = tb-ct-trib-wt-item-docto.val-trib.
        END.
    END.
                                                    
    IF pde-val-desc-icms > 0 then do:
        IF l-aplica-desc-icms THEN DO:
            FIND FIRST tb-wt-it-docto EXCLUSIVE-LOCK
                 WHERE tb-wt-it-docto.seq-wt-docto    = 1
                   AND tb-wt-it-docto.seq-wt-it-docto = piSequencia NO-ERROR.
            IF AVAIL tb-wt-it-docto THEN DO:
                ASSIGN tb-wt-it-docto.vl-merc-liq = (piPreco-total - piDesconto - pde-val-desc-icms)
                       tb-wt-it-docto.vl-preuni   = IF tb-wt-it-docto.quantidade[1] <> 0 THEN
                                                        (tb-wt-it-docto.vl-merc-liq / tb-wt-it-docto.quantidade[1])
                                                    ELSE tb-wt-it-docto.vl-merc-liq.
                                                        
                RUN enviaTbWtItDocto  IN h-bodi317im2bra (INPUT TABLE tb-wt-it-docto).
                RUN localizaWtItDocto IN h-bodi317im2bra (INPUT 1,
                                                          INPUT piSequencia,
                                                          OUTPUT l-procedimento-ok ).
            END. /*if avail tb-wt-it-docto */
        END. /*if l-aplica-desc-icms */
    END. /*if pde-val-desc-icms > 0*/                                         

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNrDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,   
                               INPUT rep.imp.Imposto:ICMS,
                               INPUT AtributoImposto:ALIQ-DESON,
                               INPUT STRING(de-perc-desc-icms)).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNrDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,   
                               INPUT rep.imp.Imposto:ICMS,
                               INPUT AtributoImposto:VALOR-DESON,
                               INPUT STRING(pde-val-desc-icms)).

    RUN createTtTributItemDoc (INPUT piSerieDocto, 
                               INPUT piNrDocto,
                               INPUT piCodEmitente,
                               INPUT piNatOperacao,
                               INPUT piSequencia,   
                               INPUT rep.imp.Imposto:ICMS,
                               INPUT AtributoImposto:DEDUZ-DESON,
                               INPUT IF l-aplica-desc-icms THEN "1":U ELSE "0":U).

    RETURN "OK":U.

END PROCEDURE.

PROCEDURE calculaDescBasePisCofins:
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes: Calcula os valores de desconto da base do PIS/COFINS.
------------------------------------------------------------------------------*/

    DEF INPUT PARAM piSerieDocto  LIKE item-doc-est.serie-docto           NO-UNDO.
    DEF INPUT PARAM piNrDocto     LIKE item-doc-est.nro-docto             NO-UNDO.
    DEF INPUT PARAM piCodEmitente LIKE item-doc-est.cod-emitente          NO-UNDO.
    DEF INPUT PARAM piNatOperacao LIKE item-doc-est.nat-operacao          NO-UNDO.
    DEF INPUT PARAM piSequencia   LIKE item-doc-est.sequencia             NO-UNDO.

    DEF VARIABLE l-conf-desc-icms           AS LOGICAL INITIAL NO NO-UNDO.
    DEF VARIABLE l-conf-desc-comp           AS LOGICAL INITIAL NO NO-UNDO.
    DEF VARIABLE l-conf-trib-icms           AS LOGICAL INITIAL NO NO-UNDO.
    DEF VARIABLE l-conf-desc-fcp            AS LOGICAL INITIAL NO NO-UNDO.
    DEF VARIABLE i-cd-trib-icms             LIKE item-doc-est.cd-trib-icm  NO-UNDO.
    DEF VARIABLE val-desc-icms-bc-pis       AS DECIMAL INITIAL 0  NO-UNDO.
    DEF VARIABLE val-desc-icms-bc-cofins    AS DECIMAL INITIAL 0  NO-UNDO.

    /* Simples Nacional */
    IF CAN-FIND (FIRST funcao
                 WHERE funcao.cd-funcao = "spp-deduz-sn-pis-cofins":U
                   AND funcao.ativo) THEN DO:
        FOR FIRST tt-tribut-item-doc NO-LOCK
            WHERE tt-tribut-item-doc.cod-serie-docto  = piSerieDocto
              AND tt-tribut-item-doc.cod-num-docto    = piNrDocto      
              AND tt-tribut-item-doc.cdn-emitente     = piCodEmitente   
              AND tt-tribut-item-doc.cod-natur-operac = piNatOperacao   
              AND tt-tribut-item-doc.num-seq          = piSequencia
              AND tt-tribut-item-doc.nom-trib         = rep.imp.Imposto:SIMPLES
              AND tt-tribut-item-doc.cod-campo        = AtributoImposto:VALOR:
            ASSIGN val-desc-icms-bc-cofins = DECIMAL(tt-tribut-item-doc.cod-conteudo)
                   val-desc-icms-bc-pis    = DECIMAL(tt-tribut-item-doc.cod-conteudo).
        END.
    END.    
    
    /*Desconto ICMS da base de calculo do PIS/COFINS*/    
    FOR EACH tt-ct-trib-item-doc NO-LOCK
        WHERE tt-ct-trib-item-doc.cdn-emitente     = piCodEmitente   
          AND tt-ct-trib-item-doc.cod-ser-docto    = piSerieDocto    
          AND tt-ct-trib-item-doc.cod-docto        = piNrDocto      
          AND tt-ct-trib-item-doc.cod-natur-operac = piNatOperacao   
          AND tt-ct-trib-item-doc.num-seq          = piSequencia
          AND (tt-ct-trib-item-doc.cod-tip-trib    = "COFINS" OR tt-ct-trib-item-doc.cod-tip-trib = "PIS"):          
          
        FOR FIRST ct-formul NO-LOCK
            WHERE ct-formul.cod-formul = tt-ct-trib-item-doc.cod-formul-base-calc:
            
            ASSIGN l-conf-desc-icms = IF ct-formul.des-compos-formul MATCHES "*" + "VAL_ICMS"      + "*" THEN YES ELSE NO.
            ASSIGN l-conf-trib-icms = IF ct-formul.des-compos-formul MATCHES "*" + "COD_TRIB_ICMS" + "*" THEN YES ELSE NO.
            ASSIGN l-conf-desc-comp = IF ct-formul.des-compos-formul MATCHES "*" + "VAL_ICMS_COMP" + "*" THEN YES ELSE NO.
            ASSIGN l-conf-desc-fcp  = IF ct-formul.des-compos-formul MATCHES "*" + "VAL_FCP"       + "*" THEN YES ELSE NO.
            
            IF l-conf-desc-icms THEN DO:            
                FOR FIRST tt-tribut-item-doc NO-LOCK
                    WHERE tt-tribut-item-doc.cod-serie-docto  = piSerieDocto    
                      AND tt-tribut-item-doc.cod-num-docto    = piNrDocto      
                      AND tt-tribut-item-doc.cdn-emitente     = piCodEmitente   
                      AND tt-tribut-item-doc.cod-natur-operac = piNatOperacao   
                      AND tt-tribut-item-doc.num-seq          = piSequencia
                      AND tt-tribut-item-doc.nom-trib         = rep.imp.Imposto:ICMS
                      AND tt-tribut-item-doc.cod-campo        = AtributoImposto:COD-TRIB:
                    ASSIGN i-cd-trib-icms = INTEGER(tt-tribut-item-doc.cod-conteudo).
                END.            
            
                IF NOT l-conf-trib-icms OR (l-conf-trib-icms AND i-cd-trib-icms <> 3) THEN DO:                    
                    FOR FIRST tt-tribut-item-doc NO-LOCK
                        WHERE tt-tribut-item-doc.cod-serie-docto  = piSerieDocto    
                          AND tt-tribut-item-doc.cod-num-docto    = piNrDocto      
                          AND tt-tribut-item-doc.cdn-emitente     = piCodEmitente   
                          AND tt-tribut-item-doc.cod-natur-operac = piNatOperacao   
                          AND tt-tribut-item-doc.num-seq          = piSequencia
                          AND tt-tribut-item-doc.nom-trib         = rep.imp.Imposto:ICMS
                          AND tt-tribut-item-doc.cod-campo        = AtributoImposto:VALOR:
                        
                        IF tt-ct-trib-item-doc.cod-tip-trib = "COFINS" THEN
                            ASSIGN val-desc-icms-bc-cofins = DECIMAL(tt-tribut-item-doc.cod-conteudo).
                        IF tt-ct-trib-item-doc.cod-tip-trib = "PIS" THEN
                            ASSIGN val-desc-icms-bc-pis = DECIMAL(tt-tribut-item-doc.cod-conteudo).                       
                    END.                 
                END.

                IF l-conf-desc-fcp THEN DO:
                    IF NOT l-conf-trib-icms OR (l-conf-trib-icms AND i-cd-trib-icms <> 3) THEN DO:                        
                        FOR FIRST tt-tribut-item-doc NO-LOCK
                            WHERE tt-tribut-item-doc.cod-serie-docto  = piSerieDocto    
                              AND tt-tribut-item-doc.cod-num-docto    = piNrDocto      
                              AND tt-tribut-item-doc.cdn-emitente     = piCodEmitente   
                              AND tt-tribut-item-doc.cod-natur-operac = piNatOperacao   
                              AND tt-tribut-item-doc.num-seq          = piSequencia
                              AND tt-tribut-item-doc.nom-trib         = rep.imp.Imposto:FCP
                              AND tt-tribut-item-doc.cod-campo        = AtributoImposto:VALOR:
                            
                            IF tt-ct-trib-item-doc.cod-tip-trib = "COFINS" THEN
                                ASSIGN val-desc-icms-bc-cofins = val-desc-icms-bc-cofins + DECIMAL(tt-tribut-item-doc.cod-conteudo).
                            IF tt-ct-trib-item-doc.cod-tip-trib = "PIS" THEN
                                ASSIGN val-desc-icms-bc-pis = val-desc-icms-bc-pis + DECIMAL(tt-tribut-item-doc.cod-conteudo).                            
                        END.                     
                    END.                        
                END.

                IF (l-conf-desc-comp AND NOT l-conf-trib-icms) OR
                   (l-conf-desc-comp AND l-conf-trib-icms AND i-cd-trib-icms <> 3)  THEN DO:                    
                    FOR FIRST tt-tribut-item-doc NO-LOCK
                        WHERE tt-tribut-item-doc.cod-serie-docto  = piSerieDocto    
                          AND tt-tribut-item-doc.cod-num-docto    = piNrDocto      
                          AND tt-tribut-item-doc.cdn-emitente     = piCodEmitente   
                          AND tt-tribut-item-doc.cod-natur-operac = piNatOperacao   
                          AND tt-tribut-item-doc.num-seq          = piSequencia
                          AND tt-tribut-item-doc.nom-trib         = rep.imp.Imposto:ICMS-COMPL
                          AND tt-tribut-item-doc.cod-campo        = AtributoImposto:VALOR:
                        
                        IF tt-ct-trib-item-doc.cod-tip-trib = "COFINS" THEN
                           ASSIGN val-desc-icms-bc-cofins = val-desc-icms-bc-cofins + DECIMAL(tt-tribut-item-doc.cod-conteudo).
                        IF tt-ct-trib-item-doc.cod-tip-trib = "PIS" THEN
                           ASSIGN val-desc-icms-bc-pis = val-desc-icms-bc-pis + DECIMAL(tt-tribut-item-doc.cod-conteudo).
                    END.                   
                END.                    
            END.
        END. /*FOR FIRST ct-formul*/   
    END. /*FOR FIRST ct-trib-item-doc-est*/
    
    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                               INPUT tt-item-docum.nro-docto,   
                               INPUT tt-item-docum.cod-emitente,
                               INPUT tt-item-docum.nat-operacao,
                               INPUT tt-item-docum.sequencia,    
                               INPUT rep.imp.Imposto:PIS,
                               INPUT AtributoImposto:DESCONTO-BASE,
                               INPUT STRING(val-desc-icms-bc-pis)).
                               
    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                               INPUT tt-item-docum.nro-docto,   
                               INPUT tt-item-docum.cod-emitente,
                               INPUT tt-item-docum.nat-operacao,
                               INPUT tt-item-docum.sequencia,    
                               INPUT rep.imp.Imposto:COFINS,
                               INPUT AtributoImposto:DESCONTO-BASE,
                               INPUT STRING(val-desc-icms-bc-cofins)).    

    RETURN "OK":U.

END PROCEDURE.

PROCEDURE criaTTsAPartirMonitorNFe:
    DEF INPUT PARAMETER h-table-docto   AS HANDLE NO-UNDO. // doc-orig-nfe ou tt-doc-orig-nfe
    DEF INPUT PARAMETER h-table-itens   AS HANDLE NO-UNDO. // item-doc-orig-nfe ou tt-item-doc-orig-nfe

    DEF VAR vl-outros      LIKE item-doc-orig-nfe.vl-outros    NO-UNDO.
    DEF VAR vl-seguro      LIKE item-doc-orig-nfe.vl-seguro    NO-UNDO.
    DEF VAR i-tipo-oper    LIKE item-doc-orig-nfe.int-2        NO-UNDO. // tipo-opera‡Æo
	DEF VAR c-nat-operacao LIKE doc-orig-nfe.cod-natur-operac  NO-UNDO.

	ASSIGN c-nat-operacao = h-table-docto:BUFFER-FIELD("cod-natur-operac":U):BUFFER-VALUE.
	IF c-nat-operacao = "" OR c-nat-operacao = ? THEN
		ASSIGN c-nat-operacao = h-table-itens:BUFFER-FIELD("nat-operacao":U):BUFFER-VALUE.

    ASSIGN i-tipo-oper = h-table-itens:BUFFER-FIELD("int-2":U):BUFFER-VALUE.

    CREATE tt-docum.
    ASSIGN tt-docum.cod-estabel  = h-table-docto:BUFFER-FIELD("cod-estabel":U):BUFFER-VALUE
           tt-docum.cod-emitente = h-table-docto:BUFFER-FIELD("cod-emitente":U):BUFFER-VALUE
           tt-docum.serie-docto  = h-table-docto:BUFFER-FIELD("serie-docto":U):BUFFER-VALUE
           tt-docum.nat-operacao = c-nat-operacao
           tt-docum.nro-docto    = h-table-docto:BUFFER-FIELD("nro-docto":U):BUFFER-VALUE
           tt-docum.dt-emissao   = h-table-docto:BUFFER-FIELD("dt-emissao":U):BUFFER-VALUE
           tt-docum.dt-trans     = h-table-docto:BUFFER-FIELD("dt-transacao":U):BUFFER-VALUE
           tt-docum.cod-observa  = h-table-docto:BUFFER-FIELD("cod-observa":U):BUFFER-VALUE
           tt-docum.esp-docto    = IF i-tipo-oper = 3 THEN 20 /* NFD */
                                   ELSE IF i-tipo-oper = 4 THEN 23 /* NFT */
                                     ELSE 21. /* NFE */
    IF l-NT2024002 THEN DO:
        ASSIGN tt-docum.cidade-fato-gerador = h-table-docto:BUFFER-FIELD("cidade-fato-gerador":U):BUFFER-VALUE
               tt-docum.uf-fato-gerador     = h-table-docto:BUFFER-FIELD("uf-fato-gerador":U):BUFFER-VALUE
               tt-docum.cod-tipo-ente-gov   = h-table-docto:BUFFER-FIELD("cod-tipo-ente-gov":U):BUFFER-VALUE.
    END.

    CREATE tt-item-docum.
    ASSIGN tt-item-docum.cod-emitente = tt-docum.cod-emitente 
           tt-item-docum.serie-docto  = tt-docum.serie-docto  
           tt-item-docum.nat-operacao = tt-docum.nat-operacao
           tt-item-docum.nro-docto    = tt-docum.nro-docto    
           tt-item-docum.sequencia    = h-table-itens:BUFFER-FIELD("seq-item":U):BUFFER-VALUE
           tt-item-docum.it-codigo    = h-table-itens:BUFFER-FIELD("it-codigo":U):BUFFER-VALUE
           tt-item-docum.nat-of       = h-table-itens:BUFFER-FIELD("nat-operacao":U):BUFFER-VALUE
           tt-item-docum.class-fiscal = h-table-itens:BUFFER-FIELD("class-fiscal":U):BUFFER-VALUE
           tt-item-docum.quantidade   = h-table-itens:BUFFER-FIELD("qtd-interna":U):BUFFER-VALUE
           tt-item-docum.qt-do-forn   = h-table-itens:BUFFER-FIELD("qtd-comercial":U):BUFFER-VALUE
           tt-item-docum.un           = h-table-itens:BUFFER-FIELD("un-comercial":U):BUFFER-VALUE
           tt-item-docum.preco-unit   = h-table-itens:BUFFER-FIELD("preco-unit":U):BUFFER-VALUE
           tt-item-docum.preco-total  = h-table-itens:BUFFER-FIELD("preco-total":U):BUFFER-VALUE
           tt-item-docum.desconto     = IF h-table-itens:BUFFER-FIELD("vl-desconto":U):BUFFER-VALUE <> ? THEN h-table-itens:BUFFER-FIELD("vl-desconto":U):BUFFER-VALUE ELSE 0
           tt-item-docum.frete        = IF h-table-itens:BUFFER-FIELD("vl-frete":U):BUFFER-VALUE <> ? THEN h-table-itens:BUFFER-FIELD("vl-frete":U):BUFFER-VALUE ELSE 0
           vl-outros                  = IF h-table-itens:BUFFER-FIELD("vl-outros":U):BUFFER-VALUE <> ? THEN h-table-itens:BUFFER-FIELD("vl-outros":U):BUFFER-VALUE ELSE 0
           vl-seguro                  = IF h-table-itens:BUFFER-FIELD("vl-seguro":U):BUFFER-VALUE <> ? THEN h-table-itens:BUFFER-FIELD("vl-seguro":U):BUFFER-VALUE ELSE 0
           tt-item-docum.despesas     = tt-item-docum.frete + vl-outros + vl-seguro
           tt-item-docum.icms-retido  = NO.

    FOR FIRST natur-oper NO-LOCK
        WHERE natur-oper.nat-operacao = IF tt-item-docum.nat-of <> "" THEN tt-item-docum.nat-of ELSE tt-docum.nat-operacao:

        {inbo/boin176.m73 "tt-item-docum.it-codigo"}

        /* Verificar se marca ou nÆo o icms-retido */ 
        IF natur-oper.log-icms-substto-antecip AND NOT lSujTribMonofasica THEN
            ASSIGN tt-item-docum.icms-retido = IF natur-oper.tipo-compra <= 3 AND NOT natur-oper.terceiros THEN YES
                                               ELSE tt-item-docum.icms-retido.
        ELSE
            ASSIGN tt-item-docum.icms-retido = IF natur-oper.subs-trib AND natur-oper.tipo-compra = 2 THEN YES /* Frete */
                                               ELSE tt-item-docum.icms-retido.

        /* esp‚cie do documento */
        IF natur-oper.transf THEN
            ASSIGN tt-docum.esp-docto = 23. /* NFT */
        ELSE IF tt-docum.cod-observa = 3 OR natur-oper.tipo-compra = 3 THEN /* devolu‡Æo */
            ASSIGN tt-docum.esp-docto = 20. /* NFD */
    END.

    RETURN "OK":U.
END PROCEDURE.


PROCEDURE sugereAliquotasCBSIBS:

    DEF VAR h-cdapi1005         AS HANDLE                             NO-UNDO.
    DEF VAR dAliq               LIKE relacto-tributo.aliquota         NO-UNDO.
    DEF VAR dPercDifer          LIKE relacto-tributo.perc-diferido    NO-UNDO.
    DEF VAR dPercRed            LIKE relacto-tributo.perc-red         NO-UNDO.
    DEF VAR dPercCredPresum     LIKE relacto-tributo.perc-cred-presum NO-UNDO.
    DEF VAR dAliqDeson          LIKE relacto-tributo.aliquota         NO-UNDO. 
    DEF VAR dPercRedAliqGov     AS   DECIMAL                          NO-UNDO.   
    DEF VAR i-ano-emis-nf       AS   INTEGER                          NO-UNDO.
    
    /***Aliquotas CBS, IBS UF e IBS Mun*********************************/
    IF l-NT2024002 THEN DO:
       IF ((NOT natur-oper.tipo-compra = 3 AND /*Devolucao Cliente*/
             natur-oper.tp-oper-terc <> 2 AND /*Nao pode ser Ret.Benef.*/
             natur-oper.tp-oper-terc <> 5) OR /*nem devol.consig.*/
            (natur-oper.tipo-compra = 3 AND tt-item-docum.nro-comp = "")) THEN DO:    
            IF lSujTribMonofasica THEN DO:
                FOR FIRST param-monofasico NO-LOCK
                    WHERE param-monofasico.cod-anp = TRIM(SUBSTRING(item.char-1,268,20)): END.
                ASSIGN i-ano-emis-nf = YEAR(tt-docum.dt-emissao).
            END.

            /*Processo Suframa - sugestÆo para todos os tipos de nota, baseado no cadastro do item*/
            FIND FIRST reg-inf-compl NO-LOCK
                WHERE reg-inf-compl.cod-tab-inform   = "item-dist":U
                  AND reg-inf-compl.cod-campo-inform = "c-Proc-Suframa":U NO-ERROR.
            IF AVAIL reg-inf-compl THEN DO:
                FIND FIRST inf-compl NO-LOCK
                    WHERE inf-compl.cdn-identif = reg-inf-compl.cdn-identif
                      AND inf-compl.num-campo   = 0
                      AND inf-compl.cod-indice  = tt-item-docum.it-codigo NO-ERROR.
                IF AVAIL inf-compl AND inf-compl.des-campo <> "" THEN
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                               INPUT tt-item-docum.nro-docto,
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:CBS,
                                               INPUT AtributoImposto:PROCESSO-SUFRAMA,
                                               INPUT inf-compl.des-campo).
            END.

            IF NOT VALID-HANDLE(h-cdapi1005) THEN
                RUN cdp/cdapi1005.p PERSISTENT SET h-cdapi1005.    
                
            RUN emptyTtRelactoTributo IN h-cdapi1005. 
            RUN setDados              IN h-cdapi1005 (INPUT 1, /*Entrada*/
                                                      INPUT dt-refer,
                                                      INPUT tt-docum.cod-estabel,
                                                      INPUT tt-item-docum.nat-of,
                                                      INPUT tt-item-docum.it-codigo,
                                                      INPUT tt-item-docum.class-fiscal,
                                                      INPUT emitente.cod-gr-forn,
                                                      INPUT tt-item-docum.cod-emitente,
                                                      INPUT natur-oper.cod-cfop,
                                                      INPUT item.cod-servico,
                                                      INPUT tt-docum.cidade-fato-gerador,  /*cidade*/
                                                      INPUT tt-docum.uf-fato-gerador ). /*UF*/
            RUN setNBS IN h-cdapi1005  (INPUT IF tt-item-docum.cod-nbs <> ? AND tt-item-docum.cod-nbs <> '' THEN tt-item-docum.cod-nbs ELSE '*').                                                      
            RUN gerattcombinacao IN h-cdapi1005.

            ASSIGN dAliq           = 0
                   dPercDifer      = 0
                   dPercRed        = 0
                   dPercCredPresum = 0
                   dAliqDeson      = 0
                   dPercRedAliqGov = 0.
           
            RUN emptyTtRelactoTributo IN h-cdapi1005. 
            RUN setIndTributo         IN h-cdapi1005 (INPUT 1). /*CBS*/ 
            RUN buscarRelactotributo  IN h-cdapi1005.           
            RUN getTributo            IN h-cdapi1005 (OUTPUT dAliq,
                                                      OUTPUT dPercDifer,
                                                      OUTPUT dPercRed,
                                                      OUTPUT dPercCredPresum,
                                                      OUTPUT dAliqDeson,
                                                      OUTPUT dPercRedAliqGov).                                                      
                                                      
            IF lSujTribMonofasica THEN DO:
                IF AVAIL param-monofasico THEN DO:
                    /*Para o CBS, a partir de 2027 o calculo e por AdRem, aliquota configurada no CD0618*/
                    IF i-ano-emis-nf >= 2027 THEN DO:
                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-MONO,
                                                   INPUT STRING(param-monofasico.aliq-AdRemCBS)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:TIPO-CALC-MONO,
                                                   INPUT rep.list.TipoCalcMono:ADREM).
                    END.
                    ELSE DO:
                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-MONO,
                                                   INPUT STRING(dAliq)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:TIPO-CALC-MONO,
                                                   INPUT rep.list.TipoCalcMono:ADVALOREM).
                    END.

                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                               INPUT tt-item-docum.nro-docto,
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:CBS,
                                               INPUT AtributoImposto:ALIQ-MONO-RET,
                                               INPUT STRING(param-monofasico.aliq-AdRemCBS-reten)).
                END.
            END.
            ELSE DO:
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:CBS, 
                                           INPUT AtributoImposto:ALIQUOTA,
                                           INPUT STRING(dAliq)).
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:CBS, 
                                           INPUT AtributoImposto:PERC-DIFER, 
                                           INPUT STRING(dPercDifer)).
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:CBS, 
                                           INPUT AtributoImposto:ALIQ-RED,
                                           INPUT STRING(dPercRed)). 
                                       
                IF natur-oper.cod-model-nf-eletro = '55'
                OR natur-oper.cod-model-nf-eletro = '56'  THEN
                   RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                              INPUT tt-item-docum.nro-docto,   
                                              INPUT tt-item-docum.cod-emitente,
                                              INPUT tt-item-docum.nat-operacao,
                                              INPUT tt-item-docum.sequencia,
                                              INPUT rep.imp.Imposto:CBS, 
                                              INPUT AtributoImposto:PERC-CP,   
                                              INPUT STRING(dPercCredPresum)).
             
                IF tt-docum.cod-tipo-ente-gov > 0 then do:
            
                   RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                              INPUT tt-item-docum.nro-docto,
                                              INPUT tt-item-docum.cod-emitente,
                                              INPUT tt-item-docum.nat-operacao,
                                              INPUT tt-item-docum.sequencia,
                                              INPUT rep.imp.Imposto:CBS,
                                              INPUT AtributoImposto:ALIQ-GOV,
                                              INPUT STRING(dAliq)).
                END.

                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                           INPUT tt-item-docum.nro-docto,
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:CBS,
                                           INPUT AtributoImposto:PERC-RED-GOV,
                                           INPUT STRING(dPercRedAliqGov)).
                                           
                empty temp-table tt-relacto-tributo.
                run getTtRelactoTributo in h-cdapi1005 (output table tt-relacto-tributo).
                for first tt-relacto-tributo:
                    run createTtTributItemDoc (input tt-item-docum.serie-docto,
                                               input tt-item-docum.nro-docto,
                                               input tt-item-docum.cod-emitente,
                                               input tt-item-docum.nat-operacao,
                                               input tt-item-docum.sequencia,
                                               input rep.imp.Imposto:CBS,
                                               input AtributoImposto:ALIQ-EFETIVA-ALCZFM,
                                               input string(tt-relacto-tributo.perc-efet-alczfm)).
                end.                                           
            END.          
            
            ASSIGN dAliq           = 0
                   dPercDifer      = 0
                   dPercRed        = 0
                   dPercCredPresum = 0
                   dAliqDeson      = 0
                   dPercRedAliqGov = 0.
     
            RUN emptyTtRelactoTributo IN h-cdapi1005. 
            RUN setIndTributo         IN h-cdapi1005 (INPUT 2). /*IBS UF*/ 
            RUN buscarRelactotributo  IN h-cdapi1005.           
            RUN getTributo            IN h-cdapi1005 (OUTPUT dAliq,
                                                      OUTPUT dPercDifer,
                                                      OUTPUT dPercRed,
                                                      OUTPUT dPercCredPresum,
                                                      OUTPUT dAliqDeson,
                                                      OUTPUT dPercRedAliqGov).                    
            IF lSujTribMonofasica THEN DO:
                IF AVAIL param-monofasico THEN DO:
                    /*Para o IBS UF, a partir de 2029 o calculo e por AdRem, aliquota configurada no CD0618*/
                    IF i-ano-emis-nf >= 2029 THEN DO:
                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-MONO,
                                                   INPUT STRING(param-monofasico.aliq-AdRemIBS)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:TIPO-CALC-MONO,
                                                   INPUT rep.list.TipoCalcMono:ADREM).
                    END.
                    ELSE DO:
                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-MONO,
                                                   INPUT STRING(dAliq)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:TIPO-CALC-MONO,
                                                   INPUT rep.list.TipoCalcMono:ADVALOREM).
                    END.

                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                               INPUT tt-item-docum.nro-docto,
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-UF,
                                               INPUT AtributoImposto:ALIQ-MONO-RET,
                                               INPUT STRING(param-monofasico.aliq-AdRemIBS-reten)).
                END.
            END.
            ELSE DO:
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-UF,
                                           INPUT AtributoImposto:ALIQUOTA,
                                           INPUT STRING(dAliq)).
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-UF,
                                           INPUT AtributoImposto:PERC-DIFER,
                                           INPUT STRING(dPercDifer)).
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-UF,
                                           INPUT AtributoImposto:ALIQ-RED,
                                           INPUT STRING(dPercRed)).
                                       
                IF natur-oper.cod-model-nf-eletro = '55'
                OR natur-oper.cod-model-nf-eletro = '56'  THEN                          
                 RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-UF, 
                                           INPUT AtributoImposto:PERC-CP,   
                                           INPUT STRING(dPercCredPresum)). 

                IF tt-docum.cod-tipo-ente-gov > 0 THEN DO:
                   RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                              INPUT tt-item-docum.nro-docto,
                                              INPUT tt-item-docum.cod-emitente,
                                              INPUT tt-item-docum.nat-operacao,
                                              INPUT tt-item-docum.sequencia,
                                              INPUT rep.imp.Imposto:IBS-UF,
                                              INPUT AtributoImposto:ALIQ-GOV,
                                              INPUT STRING(dAliq)).
                END.

                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                           INPUT tt-item-docum.nro-docto,
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-UF,
                                           INPUT AtributoImposto:PERC-RED-GOV,
                                           INPUT STRING(dPercRedAliqGov)).
            END.

            ASSIGN dAliq           = 0
                   dPercDifer      = 0
                   dPercRed        = 0
                   dPercCredPresum = 0
                   dAliqDeson      = 0
                   dPercRedAliqGov = 0.
                       
            RUN emptyTtRelactoTributo IN h-cdapi1005.             
            RUN setIndTributo         IN h-cdapi1005 (INPUT 3). /*IBS MUN*/ 
            RUN buscarRelactotributo  IN h-cdapi1005.           
            RUN getTributo            IN h-cdapi1005 (OUTPUT dAliq,
                                                      OUTPUT dPercDifer,
                                                      OUTPUT dPercRed,
                                                      OUTPUT dPercCredPresum,
                                                      OUTPUT dAliqDeson,
                                                      OUTPUT dPercRedAliqGov).         
           
            IF lSujTribMonofasica THEN DO:
                /*Para o IBS MUN so ha calculo por AdValorem (ate 2028); nao ha AdRem nem retencao aqui*/
                IF i-ano-emis-nf < 2029 THEN DO:
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                               INPUT tt-item-docum.nro-docto,
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-MUN,
                                               INPUT AtributoImposto:ALIQ-MONO,
                                               INPUT STRING(dAliq)).

                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                               INPUT tt-item-docum.nro-docto,
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-MUN,
                                               INPUT AtributoImposto:TIPO-CALC-MONO,
                                               INPUT rep.list.TipoCalcMono:ADVALOREM).
                END.
            END.
            ELSE DO:
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-MUN,
                                           INPUT AtributoImposto:ALIQUOTA,
                                           INPUT STRING(dAliq)).
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-MUN,
                                           INPUT AtributoImposto:PERC-DIFER,
                                           INPUT STRING(dPercDifer)).
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-MUN,
                                           INPUT AtributoImposto:ALIQ-RED,
                                           INPUT STRING(dPercRed)).  

                IF tt-docum.cod-tipo-ente-gov > 0 THEN DO:
                   RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                              INPUT tt-item-docum.nro-docto,
                                              INPUT tt-item-docum.cod-emitente,
                                              INPUT tt-item-docum.nat-operacao,
                                              INPUT tt-item-docum.sequencia,
                                              INPUT rep.imp.Imposto:IBS-MUN,
                                              INPUT AtributoImposto:ALIQ-GOV,
                                              INPUT STRING(dAliq)).
                END.                                          

                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                           INPUT tt-item-docum.nro-docto,
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IBS-MUN,
                                           INPUT AtributoImposto:PERC-RED-GOV,
                                           INPUT STRING(dPercRedAliqGov)).
            END.

            /* IS */
            IF AVAIL ITEM AND SUBSTRING(item.char-1,289,1) = "S":U THEN DO:
                RUN emptyTtRelactoTributo IN h-cdapi1005.
                RUN setIndTributo         IN h-cdapi1005 (INPUT 4). /* IS */
                RUN buscarRelactotributo  IN h-cdapi1005.
                
                EMPTY TEMP-TABLE tt-relacto-tributo.
                
                /*retorna a temp-table com o dados que foram filtrados*/
                RUN getTtRelactoTributo   IN h-cdapi1005 (OUTPUT TABLE tt-relacto-tributo).  
               
                FOR FIRST tt-relacto-tributo: 

                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                               INPUT tt-item-docum.nro-docto,
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IS,
                                               INPUT AtributoImposto:ALIQUOTA,
                                               INPUT STRING(tt-relacto-tributo.aliquota)).
                                               
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IS,
                                               INPUT AtributoImposto:ALIQ-ESPEC-UN,
                                               INPUT STRING(tt-relacto-tributo.aliq-esp-por-unid-aprop-is)).
                                               
                END.
                
                RUN setQtdeUnTributavelIS (INPUT YES).
            END.                                       

            IF VALID-HANDLE(h-cdapi1005) THEN DO:
                DELETE PROCEDURE h-cdapi1005.
                ASSIGN h-cdapi1005 = ?.
            END.   
       END.            
       ELSE DO:
           IF ( natur-oper.tipo-compra = 3 AND tt-item-docum.nro-comp <> "" )  /*devolu‡Æo de cliente com origem*/
           OR tt-item-docum.nro-comp <> "" THEN DO:                         /*retorno terceiros*/
    
              for each  it-nota-fisc-trib no-lock 
                  where it-nota-fisc-trib.cod-estabel = tt-docum.cod-estabel
                    and it-nota-fisc-trib.serie       = tt-item-docum.serie-comp
                    and it-nota-fisc-trib.nr-nota-fis = tt-item-docum.nro-comp
                    and it-nota-fisc-trib.nr-seq-fat  = tt-item-docum.seq-comp
                    and it-nota-fisc-trib.it-codigo   = tt-item-docum.it-codigo:
                    
                 CASE  it-nota-fisc-trib.tip-tributo:
                  WHEN 1 THEN DO:  /*CSB*/
                   
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:CBS,
                                               INPUT AtributoImposto:ALIQUOTA,
                                               INPUT STRING(it-nota-fisc-trib.aliq-trib)).
                                               
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:CBS,
                                               INPUT AtributoImposto:PERC-DIFER,
                                               INPUT STRING(it-nota-fisc-trib.perc-red-aliq)).
                                               
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:CBS,
                                               INPUT AtributoImposto:ALIQ-RED,
                                               INPUT STRING(it-nota-fisc-trib.perc-red-aliq)).  

                    IF it-nota-fisc-trib.log-compra-gov THEN DO:
                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:PERC-RED-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.perc-red-aliq-gov)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.aliq-cheia-regul)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:CBS,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.aliq-regul)).
                    END.
                  END.
                  WHEN 2 THEN DO: /*IBS UF*/
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-UF,
                                               INPUT AtributoImposto:ALIQUOTA,
                                               INPUT STRING(it-nota-fisc-trib.aliq-trib)).
                                               
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-UF,
                                               INPUT AtributoImposto:PERC-DIFER,
                                               INPUT STRING(it-nota-fisc-trib.perc-red-aliq)).
                                               
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-UF,
                                               INPUT AtributoImposto:ALIQ-RED,
                                               INPUT STRING(it-nota-fisc-trib.perc-red-aliq)).  

                    IF it-nota-fisc-trib.log-compra-gov THEN DO:
                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:PERC-RED-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.perc-red-aliq-gov)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.aliq-cheia-regul)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-UF,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.aliq-regul)).
                    END.
                  END.
                  WHEN 3 THEN DO: /*IBS Mun*/
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-MUN,
                                               INPUT AtributoImposto:ALIQUOTA,
                                               INPUT STRING(it-nota-fisc-trib.aliq-trib)).
                                               
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-MUN,
                                               INPUT AtributoImposto:PERC-DIFER,
                                               INPUT STRING(it-nota-fisc-trib.perc-red-aliq)).
                                               
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IBS-MUN,
                                               INPUT AtributoImposto:ALIQ-RED,
                                               INPUT STRING(it-nota-fisc-trib.perc-red-aliq)).     

                    IF it-nota-fisc-trib.log-compra-gov THEN DO:
                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:PERC-RED-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.perc-red-aliq-gov)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:ALIQ-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.aliq-cheia-regul)).

                        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                                   INPUT tt-item-docum.nro-docto,
                                                   INPUT tt-item-docum.cod-emitente,
                                                   INPUT tt-item-docum.nat-operacao,
                                                   INPUT tt-item-docum.sequencia,
                                                   INPUT rep.imp.Imposto:IBS-MUN,
                                                   INPUT AtributoImposto:ALIQ-EFETIVA-GOV,
                                                   INPUT STRING(it-nota-fisc-trib.aliq-regul)).
                    END.
                  END.
                  WHEN 4 THEN DO: /*IS*/
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto,
                                               INPUT tt-item-docum.nro-docto,
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IS,
                                               INPUT AtributoImposto:ALIQUOTA,
                                               INPUT STRING(it-nota-fisc-trib.aliq-trib)).
                                               
                    RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                               INPUT tt-item-docum.nro-docto,   
                                               INPUT tt-item-docum.cod-emitente,
                                               INPUT tt-item-docum.nat-operacao,
                                               INPUT tt-item-docum.sequencia,
                                               INPUT rep.imp.Imposto:IS,
                                               INPUT AtributoImposto:ALIQ-ESPEC-UN,
                                               INPUT STRING(it-nota-fisc-trib.aliq-unid-med-aprop)).
                                               
                    RUN setQtdeUnTributavelIS (INPUT NO).
                  END.
                 END CASE.
              END.
           END.
       END.
    END.
    /*******************************************************************/

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE setQtdeUnTributavelIS:
    DEFINE INPUT PARAMETER pCalcQtdeTribIS    AS LOGICAL   NO-UNDO.

    DEF VAR de-indice-is    AS DECIMAL INITIAL 1                    NO-UNDO.
    DEF VAR de-qtde-tribut  LIKE item-doc-est.quantidade            NO-UNDO.
    
    /*Calcula a quantidade e unidade tribut vel do IS, caso o item tenha unidade tribut vel informada*/
    IF pCalcQtdeTribIS THEN DO:
        IF SUBSTRING(item.char-1,290,2) <> "" THEN DO:
            IF item.un <> SUBSTRING(item.char-1,290,2) THEN DO:
                FOR FIRST tab-conv-un NO-LOCK
                    WHERE tab-conv-un.un           = item.un
                      AND tab-conv-un.unid-med-for = SUBSTRING(item.char-1,290,2):

                    ASSIGN de-indice-is = tab-conv-un.fator-conver / IF tab-conv-un.num-casa-dec = 0 THEN 1
                                                                     ELSE EXP(10,tab-conv-un.num-casa-dec).
                
                END.
            END.
            
            ASSIGN de-qtde-tribut = tt-item-docum.quantidade * de-indice-is.
           
            RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                       INPUT tt-item-docum.nro-docto,   
                                       INPUT tt-item-docum.cod-emitente,
                                       INPUT tt-item-docum.nat-operacao,
                                       INPUT tt-item-docum.sequencia,
                                       INPUT rep.imp.Imposto:IS,
                                       INPUT AtributoImposto:QTDE-TRIBUT,
                                       INPUT STRING(de-qtde-tribut)).
           
            RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                       INPUT tt-item-docum.nro-docto,   
                                       INPUT tt-item-docum.cod-emitente,
                                       INPUT tt-item-docum.nat-operacao,
                                       INPUT tt-item-docum.sequencia,
                                       INPUT rep.imp.Imposto:IS,
                                       INPUT AtributoImposto:UN-TRIBUT,
                                       INPUT SUBSTRING(item.char-1,290,2)).
        END.
    END.
    ELSE DO: /*Copia quantidade e unidade tribut vel do IS da nota origem, realizado a devida proporcionalidade*/
        IF it-nota-fisc-trib.qtde-tribut > 0 THEN DO:
            FOR FIRST it-nota-fisc NO-LOCK
                WHERE it-nota-fisc.cod-estabel = it-nota-fisc-trib.cod-estabel
                  AND it-nota-fisc.serie       = it-nota-fisc-trib.serie
                  AND it-nota-fisc.nr-nota-fis = it-nota-fisc-trib.nr-nota-fis
                  AND it-nota-fisc.nr-seq-fat  = it-nota-fisc-trib.nr-seq-fat
                  AND it-nota-fisc.it-codigo   = it-nota-fisc-trib.it-codigo:   

                ASSIGN de-qtde-tribut = ROUND((it-nota-fisc-trib.qtde-tribut / it-nota-fisc.qt-faturada[1] * tt-item-docum.quantidade), 2).                 
                
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IS,
                                           INPUT AtributoImposto:QTDE-TRIBUT,
                                           INPUT STRING(de-qtde-tribut)).
               
                RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                           INPUT tt-item-docum.nro-docto,   
                                           INPUT tt-item-docum.cod-emitente,
                                           INPUT tt-item-docum.nat-operacao,
                                           INPUT tt-item-docum.sequencia,
                                           INPUT rep.imp.Imposto:IS,
                                           INPUT AtributoImposto:UN-TRIBUT,
                                           INPUT it-nota-fisc-trib.unid-med-tribut).
                                       
            END.
        END.
    END.
   
    RETURN "OK":U.
END.

PROCEDURE createTempTableImpostosCBSIBS:

    DEFINE VARIABLE c-cclasstrib-cbsibs AS CHARACTER NO-UNDO.

    FIND tb-wt-it-impostoCBSIBS EXCLUSIVE-LOCK 
        WHERE tb-wt-it-impostoCBSIBS.seq-wt-docto    = 1
          AND tb-wt-it-impostoCBSIBS.seq-wt-it-docto = tt-item-docum.sequencia NO-ERROR.
    IF NOT AVAIL tb-wt-it-impostoCBSIBS THEN DO:
        CREATE tb-wt-it-impostoCBSIBS.
        ASSIGN tb-wt-it-impostoCBSIBS.seq-wt-docto    = 1
               tb-wt-it-impostoCBSIBS.seq-wt-it-docto = tt-item-docum.sequencia.
    END. 
    
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS, INPUT AtributoImposto:ALIQUOTA,   OUTPUT tb-wt-it-impostoCBSIBS.aliquota-cbs).   
    if tb-wt-it-impostoCBSIBS.aliquota-cbs = 0 then 
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS, INPUT AtributoImposto:ALIQUOTA-REG,   OUTPUT tb-wt-it-impostoCBSIBS.aliquota-cbs). 
    
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS, INPUT AtributoImposto:ALIQ-RED,   OUTPUT tb-wt-it-impostoCBSIBS.perc-red-cbs).
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS, INPUT AtributoImposto:PERC-RED-GOV, OUTPUT tb-wt-it-impostoCBSIBS.perc-red-gov-cbs).
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS, INPUT AtributoImposto:PERC-DIFER, OUTPUT tb-wt-it-impostoCBSIBS.perc-difer-cbs).    
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS, INPUT AtributoImposto:ALIQ-EFETIVA-ALCZFM, OUTPUT tb-wt-it-impostoCBSIBS.perc-efet-alczfm-cbs).
           
    IF natur-oper.cod-model-nf-eletro = '55'
    OR natur-oper.cod-model-nf-eletro = '56'  THEN                          
       RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS, INPUT AtributoImposto:PERC-CP,       OUTPUT tb-wt-it-impostoCBSIBS.perc-cp-cbs).

    
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF, INPUT AtributoImposto:ALIQUOTA,   OUTPUT tb-wt-it-impostoCBSIBS.aliquota-ibsuf).  
    if  tb-wt-it-impostoCBSIBS.aliquota-ibsuf = 0 then 
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF, INPUT AtributoImposto:ALIQUOTA-REG,   OUTPUT tb-wt-it-impostoCBSIBS.aliquota-ibsuf).
    
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF, INPUT AtributoImposto:ALIQ-RED,   OUTPUT tb-wt-it-impostoCBSIBS.perc-red-ibsuf).
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF, INPUT AtributoImposto:PERC-RED-GOV, OUTPUT tb-wt-it-impostoCBSIBS.perc-red-gov-ibsuf).
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF, INPUT AtributoImposto:PERC-DIFER, OUTPUT tb-wt-it-impostoCBSIBS.perc-difer-ibsuf).
    
    IF natur-oper.cod-model-nf-eletro = '55'
    OR natur-oper.cod-model-nf-eletro = '56'  THEN                          
       RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF, INPUT AtributoImposto:PERC-CP,    OUTPUT tb-wt-it-impostoCBSIBS.perc-cp-ibsuf).

    
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-MUN, INPUT AtributoImposto:ALIQUOTA,   OUTPUT tb-wt-it-impostoCBSIBS.aliquota-ibsmun).
    if tb-wt-it-impostoCBSIBS.aliquota-ibsmun = 0 then 
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-MUN, INPUT AtributoImposto:ALIQUOTA-REG,   OUTPUT tb-wt-it-impostoCBSIBS.aliquota-ibsmun).   
    
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-MUN, INPUT AtributoImposto:ALIQ-RED,   OUTPUT tb-wt-it-impostoCBSIBS.perc-red-ibsmun).
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-MUN, INPUT AtributoImposto:PERC-RED-GOV, OUTPUT tb-wt-it-impostoCBSIBS.perc-red-gov-ibsmun).
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-MUN, INPUT AtributoImposto:PERC-DIFER, OUTPUT tb-wt-it-impostoCBSIBS.perc-difer-ibsmun).

    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IS, INPUT AtributoImposto:ALIQUOTA, OUTPUT tb-wt-it-impostoCBSIBS.aliquota-is).
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IS, INPUT AtributoImposto:ALIQ-ESPEC-UN, OUTPUT tb-wt-it-impostoCBSIBS.aliq-espec-is).
    RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IS, INPUT AtributoImposto:QTDE-TRIBUT,   OUTPUT tb-wt-it-impostoCBSIBS.qtde-tribut-is).

    ASSIGN tb-wt-it-impostoCBSIBS.tp-ente-gov = tt-docum.cod-tipo-ente-gov
           tb-wt-it-impostoCBSIBS.ano-emis-nf = IF tt-item-docum.data-comp <> ? THEN YEAR(tt-item-docum.data-comp) ELSE YEAR(tt-docum.dt-emissao).

    IF tt-docum.cod-tipo-ente-gov > 0 THEN DO:
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS,     INPUT AtributoImposto:ALIQ-GOV, OUTPUT tb-wt-it-impostoCBSIBS.aliquota-cbs).
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF,  INPUT AtributoImposto:ALIQ-GOV, OUTPUT tb-wt-it-impostoCBSIBS.aliquota-ibsuf).
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-MUN, INPUT AtributoImposto:ALIQ-GOV, OUTPUT tb-wt-it-impostoCBSIBS.aliquota-ibsmun).
    END.

    {inbo/boin176.m73 "tt-item-docum.it-codigo"}
    
    ASSIGN tb-wt-it-impostoCBSIBS.item-mono = (lSujTribMonofasica = YES).
    IF lSujTribMonofasica THEN DO:
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS,     INPUT AtributoImposto:ALIQ-MONO,     OUTPUT tb-wt-it-impostoCBSIBS.aliq-mono-cbs).
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:CBS,     INPUT AtributoImposto:ALIQ-MONO-RET, OUTPUT tb-wt-it-impostoCBSIBS.aliq-mono-ret-cbs).
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF,  INPUT AtributoImposto:ALIQ-MONO,     OUTPUT tb-wt-it-impostoCBSIBS.aliq-mono-ibsuf).
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-UF,  INPUT AtributoImposto:ALIQ-MONO-RET, OUTPUT tb-wt-it-impostoCBSIBS.aliq-mono-ret-ibsuf).
        RUN getValAtribTtTributItemDoc (INPUT rep.imp.Imposto:IBS-MUN, INPUT AtributoImposto:ALIQ-MONO,     OUTPUT tb-wt-it-impostoCBSIBS.aliq-mono-ibsmun).

        RUN getValAtribCharTtTributItemDoc (INPUT rep.imp.Imposto:CBS, INPUT AtributoImposto:C-CLASS-TRIB, OUTPUT c-cclasstrib-cbsibs).

        ASSIGN tb-wt-it-impostoCBSIBS.tem-biocombustivel = CAN-FIND(FIRST class-trib NO-LOCK
                                                                    WHERE class-trib.cod-cclass-trib = c-cclasstrib-cbsibs
                                                                      AND class-trib.ind-tributo = 1 /*CBS/IBS*/
                                                                      AND class-trib.biocombustivel = 1).

        /*Para o calculo por AdValorem do monofasico padrao sera utilizado a formula padrao do CBS,
          IBS UF e IBS MUN que utiliza a variavel de aliquota do programa relacionamento x tributos*/
        ASSIGN tb-wt-it-impostoCBSIBS.aliquota-cbs    = tb-wt-it-impostoCBSIBS.aliq-mono-cbs
               tb-wt-it-impostoCBSIBS.aliquota-ibsuf  = tb-wt-it-impostoCBSIBS.aliq-mono-ibsuf
               tb-wt-it-impostoCBSIBS.aliquota-ibsmun = tb-wt-it-impostoCBSIBS.aliq-mono-ibsmun.
    END.

    RETURN "OK":U.
END PROCEDURE.


PROCEDURE getValAtribTtTributItemDoc:

    DEFINE INPUT  PARAM pImposto    AS CHARACTER NO-UNDO.
    DEFINE INPUT  PARAM pAtributo   AS CHARACTER NO-UNDO.
    DEFINE OUTPUT PARAM pValorAtrib AS DECIMAL   NO-UNDO.

    FIND FIRST tt-tribut-item-doc NO-LOCK
         WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto
           AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto
           AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente
           AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao
           AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
           AND tt-tribut-item-doc.nom-trib          = pImposto
           AND tt-tribut-item-doc.cod-campo         = pAtributo NO-ERROR.   
    IF AVAIL tt-tribut-item-doc THEN
       ASSIGN pValorAtrib = dec(tt-tribut-item-doc.cod-conteudo). 
    ELSE    
       ASSIGN pValorAtrib = 0.

    RETURN "OK":U.        
END PROCEDURE.


PROCEDURE getValAtribCharTtTributItemDoc:

    DEFINE INPUT  PARAM pImposto        AS CHARACTER NO-UNDO.
    DEFINE INPUT  PARAM pAtributo       AS CHARACTER NO-UNDO.
    DEFINE OUTPUT PARAM pValorAtribChar AS CHARACTER NO-UNDO.

    FIND FIRST tt-tribut-item-doc NO-LOCK
         WHERE tt-tribut-item-doc.cod-serie-docto   = tt-item-docum.serie-docto
           AND tt-tribut-item-doc.cod-num-docto     = tt-item-docum.nro-docto
           AND tt-tribut-item-doc.cdn-emitente      = tt-item-docum.cod-emitente
           AND tt-tribut-item-doc.cod-natur-operac  = tt-item-docum.nat-operacao
           AND tt-tribut-item-doc.num-seq           = tt-item-docum.sequencia
           AND tt-tribut-item-doc.nom-trib          = pImposto
           AND tt-tribut-item-doc.cod-campo         = pAtributo NO-ERROR.   
    IF AVAIL tt-tribut-item-doc THEN
       ASSIGN pValorAtribChar = tt-tribut-item-doc.cod-conteudo.
    ELSE
       ASSIGN pValorAtribChar = "".

    RETURN "OK":U.        
END PROCEDURE.


PROCEDURE retornaInfoRelacClassTrib:

    DEF VAR h-reapi433     AS HANDLE                                 NO-UNDO.
    DEF VAR cClassTrib     LIKE relac-class-trib.cod-cclass-trib     NO-UNDO.
    DEF VAR cCst           LIKE relac-class-trib.cod-cst             NO-UNDO.    
    DEF VAR cClassTribReg  LIKE relac-class-trib.cod-cclass-trib-reg NO-UNDO.
    DEF VAR cCstReg        LIKE relac-class-trib.cod-cst-reg         NO-UNDO.
    DEF VAR cCredPresCBS   LIKE relac-class-trib.cod-cred-pres       NO-UNDO.
    DEF VAR cCredPresIBS   LIKE relac-class-trib.cod-cred-pres       NO-UNDO.
    
          
    IF l-NT2024002 THEN DO:
        
        IF NOT VALID-HANDLE(h-reapi433) THEN
            RUN rep/reapi433.p PERSISTENT SET h-reapi433.  
            
        RUN emptyTtRelacClassTrib IN h-reapi433. 
        RUN setTipoDocto          IN h-reapi433 (INPUT 1). /*Entrada*/
        RUN setDtIniValidade      IN h-reapi433 (INPUT dt-refer).
        RUN setCodEstabel         IN h-reapi433 (INPUT tt-docum.cod-estabel).
        RUN setNatOperacao        IN h-reapi433 (INPUT tt-item-docum.nat-of).
        RUN setItCodigo           IN h-reapi433 (INPUT tt-item-docum.it-codigo).
        RUN setClassifFiscal      IN h-reapi433 (INPUT tt-item-docum.class-fiscal).
        RUN setCodGrupEmit        IN h-reapi433 (INPUT emitente.cod-gr-forn).
        RUN setCodEmitente        IN h-reapi433 (INPUT tt-item-docum.cod-emitente).
        RUN setCFOP               IN h-reapi433 (INPUT natur-oper.cod-cfop).
        RUN setIndTributo         IN h-reapi433 (INPUT 1). /*1-IBS/CBS*/
        RUN setCodNbs             IN h-reapi433 (INPUT IF tt-item-docum.cod-nbs <> ? AND tt-item-docum.cod-nbs <> '' THEN tt-item-docum.cod-nbs ELSE '*').
        RUN buscarRelacClassTrib  IN h-reapi433. 
        
        ASSIGN cClassTrib    = ''
               cCST          = ''
               cClassTribReg = ''
               cCstReg       = ''
               cCredPresCBS  = ''
               cCredPresIBS  = ''.
               
         /*Retorna os dados do cClassTrib, CST, cClassTrib regular e CST regular*/
        RUN getCSTcClassTribAndReg   IN h-reapi433 (OUTPUT cClassTrib,
                                                    OUTPUT cCst,
                                                    OUTPUT cClassTribReg,
                                                    OUTPUT cCstReg). 
                                                    
         /*Retorna o cCredPres para o cbs ou para o IBS*/                                                                                      
        RUN getcCredPres  IN h-reapi433 (OUTPUT cCredPresCBS,
                                         OUTPUT cCredPresIBS).                                                      
                                                      
            
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:CBS,
                                   INPUT AtributoImposto:C-CLASS-TRIB,
                                   INPUT STRING(cClassTrib)).
                                   
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:CBS,
                                   INPUT AtributoImposto:CST,
                                   INPUT STRING(cCST)).
                                   
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:CBS,
                                   INPUT AtributoImposto:C-CLASS-TRIB-REG,
                                   INPUT STRING(cClassTribReg)).
                                   
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:CBS,
                                   INPUT AtributoImposto:CST-REG,
                                   INPUT STRING(cCstReg)).                                   
                                   
        IF natur-oper.cod-model-nf-eletro = '55'
        OR natur-oper.cod-model-nf-eletro = '56' THEN 
           RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                      INPUT tt-item-docum.nro-docto,   
                                      INPUT tt-item-docum.cod-emitente,
                                      INPUT tt-item-docum.nat-operacao,
                                      INPUT tt-item-docum.sequencia,
                                      INPUT rep.imp.Imposto:CBS,     
                                      INPUT AtributoImposto:C-CLASS-CP,       
                                      INPUT STRING(cCredPresCBS)).
                                  
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:IBS-UF,
                                   INPUT AtributoImposto:C-CLASS-TRIB,
                                   INPUT STRING(cClassTrib)).
                                   
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:IBS-UF,
                                   INPUT AtributoImposto:CST,
                                   INPUT STRING(cCST)).
        
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:IBS-UF,
                                   INPUT AtributoImposto:C-CLASS-TRIB-REG,
                                   INPUT STRING(cClassTribReg)).
                                   
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:IBS-UF,
                                   INPUT AtributoImposto:CST-REG,
                                   INPUT STRING(cCstReg)).  
        IF natur-oper.cod-model-nf-eletro = '55'
        OR natur-oper.cod-model-nf-eletro = '56' THEN                            
           RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                      INPUT tt-item-docum.nro-docto,   
                                      INPUT tt-item-docum.cod-emitente,
                                      INPUT tt-item-docum.nat-operacao,
                                      INPUT tt-item-docum.sequencia,
                                      INPUT rep.imp.Imposto:IBS-UF,     
                                      INPUT AtributoImposto:C-CLASS-CP,       
                                      INPUT STRING(cCredPresIBS)).                                   
                                  
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:IBS-MUN,
                                   INPUT AtributoImposto:C-CLASS-TRIB,
                                   INPUT STRING(cClassTrib)).
                                   
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:IBS-MUN,
                                   INPUT AtributoImposto:CST,
                                   INPUT STRING(cCST)).    
                                   
                                   
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:IBS-MUN,
                                   INPUT AtributoImposto:C-CLASS-TRIB-REG,
                                   INPUT STRING(cClassTribReg)).
                                   
        RUN createTtTributItemDoc (INPUT tt-item-docum.serie-docto, 
                                   INPUT tt-item-docum.nro-docto,   
                                   INPUT tt-item-docum.cod-emitente,
                                   INPUT tt-item-docum.nat-operacao,
                                   INPUT tt-item-docum.sequencia,
                                   INPUT rep.imp.Imposto:IBS-MUN,
                                   INPUT AtributoImposto:CST-REG,
                                   INPUT STRING(cCstReg)).                                   
                                                   
        
    END.
    
    RETURN "OK":U.
    FINALLY:
        IF VALID-HANDLE(h-reapi433) THEN DO:
            DELETE PROCEDURE h-reapi433.
            ASSIGN h-reapi433 = ?.
        END.                           
    END FINALLY.
END PROCEDURE.  
