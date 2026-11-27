BLOCK-LEVEL ON ERROR UNDO, THROW.

USING PROGRESS.json.*.
USING PROGRESS.json.ObjectModel.*.
USING com.totvs.framework.api.*.
USING com.totvs.po.*.

/*
    API com Regras de negocio - quotationProcess (solicit-cotac)
    Data: 13/10/2022
*/

{include/i-prgvrs.i quotationProcess 2.00.00.004 } /*** "010004" 09/07/2024 12:03:15 ***/
{include/i-license-manager.i quotationProcess ccp}

{include/i-dynqry-doc.i 
           &tables="solicit-cotac":U
           &fields=" solicit-cotac.cdd-solicit solicit-cotac.cod-usuar-solic solicit-cotac.cod-usuar-criac solicit-cotac.dtm-criac solicit-cotac.dtm-expirac solicit-cotac.dtm-liber solicit-cotac.des-solicit solicit-cotac.log-responde-via-web solicit-cotac.log-planilha-envda solicit-cotac.log-confir-entreg solicit-cotac.log-confir-recebto":U
           &indexes="solicit-cotac.slctctc_id2":U}

{method/dbotterr.i}
{inbo/boin01028.i QuotationProcessPersistent}
{inbo/boin01030.i QuotationProcessVendorPersistent}
{cdp/utils.i}
{rep/utils/errorUtil.i}
{ccp/ccapi380.i}

{ccp/rules/quotationProcessV1.i QuotationProcess}
{ccp/rules/quotationProcessVendorV1.i QuotationProcessVendor}
{ccp/rules/quotationsV1.i VendorQuotationsByProcess}
{fch/fchmat/fchmatenterquotations.i}      /* ttQuotations */
{fch/fchmat/fchmatlastpurchaseofitem.i ttNumLastPurchaseOfItem}

DEFINE VARIABLE boHandler AS HANDLE NO-UNDO.

DEFINE TEMP-TABLE ttLastPurchaseOfItem LIKE ttNumLastPurchaseOfItem
    FIELD currencyCode AS INTEGER.
    
DEFINE TEMP-TABLE ttLastPurchaseOfItemVendor LIKE ttLastPurchaseOfItem
    FIELD typeLastPurchase AS CHARACTER.
    
DEFINE TEMP-TABLE ttTributoImport NO-UNDO
    FIELD nom-trib     AS CHARACTER
    FIELD cod-campo    AS CHARACTER
    FIELD cod-conteudo AS CHARACTER.

/*:T--- FUNCTIONS ---*/

FUNCTION fn-get-id-from-path RETURNS CHARACTER (
    INPUT oRequest AS JsonAPIRequestParser,
    INPUT iPosition AS INTEGER
):
    RETURN oRequest:getPathParams():GetCharacter(iPosition).
END FUNCTION.  

FUNCTION fn-has-row-errors RETURNS LOGICAL ():

    FOR EACH RowErrors 
        WHERE UPPER(RowErrors.ErrorType) = 'INTERNAL':U:
        DELETE RowErrors. 
    END.

    RETURN CAN-FIND(FIRST RowErrors 
        WHERE UPPER(RowErrors.ErrorSubType) = 'ERROR':U).
    
END FUNCTION.

FUNCTION isToReturnTheField RETURNS LOGICAL (
    INPUT cField AS CHAR,
    INPUT cExcept AS CHAR
):
    RETURN cExcept = "":U OR lookup(cField, cExcept) = 0.
END FUNCTION.

/*:T--- DOMAIN PROCEDURES V1 ---*/
/*:T--- QUERY PROCEDURES V1 ---*/

PROCEDURE pi-get-v1:
    DEFINE INPUT  PARAM oInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM oOutput AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    DEFINE VARIABLE oRequest     AS JsonAPIRequestParser NO-UNDO.
    DEFINE VARIABLE cExcept      AS CHARACTER            NO-UNDO.
    DEFINE VARIABLE aExpandables AS JsonArray            NO-UNDO.
    
    DEFINE VARIABLE key_cdd-solicit AS DECIMAL NO-UNDO.

    ASSIGN oRequest = NEW JsonAPIRequestParser(oInput).

    ASSIGN key_cdd-solicit = DECIMAL(fn-get-id-from-path(oRequest,1)).

    ASSIGN cExcept = JsonAPIUtils:getTableExceptFieldsBySerializedFields(
        TEMP-TABLE QuotationProcess:HANDLE, oRequest:getFields()
    ).

    FOR FIRST solicit-cotac FIELDS (
         cdd-solicit cod-usuar-solic cod-usuar-criac dtm-criac dtm-expirac dtm-liber des-solicit log-responde-via-web log-planilha-envda log-confir-entreg log-confir-recebto
    ) NO-LOCK 
        WHERE solicit-cotac.cdd-solicit = key_cdd-solicit:
        
        CREATE QuotationProcess.
        TEMP-TABLE QuotationProcess:HANDLE:DEFAULT-BUFFER-HANDLE:BUFFER-COPY(
            BUFFER solicit-cotac:HANDLE, cExcept
        ).
        RUN findExtraFields (INPUT cExcept).
        RUN findExpandables (INPUT oRequest:getExpandChar()).

        ASSIGN oOutput = JsonAPIUtils:convertTempTableFirstItemToJsonObject(
            TEMP-TABLE QuotationProcess:HANDLE, (LENGTH(TRIM(cExcept)) > 0)
        ).
        RUN informationExpandables (INPUT oRequest:getExpandChar(),
                                    OUTPUT aExpandables).
        IF aExpandables:LENGTH > 0 THEN oOutput:add("_expandables":U, aExpandables).
    END.
    
    CATCH eSysError AS Progress.Lang.SysError:
        RUN piCreateTechnicalError (eSysError:getMessage(1)).
    END.
    FINALLY: 
        DELETE OBJECT oRequest NO-ERROR.
        IF fn-has-row-errors() THEN DO:
            UNDO, RETURN 'NOK':U.
        END.
    END FINALLY.

END PROCEDURE.

PROCEDURE pi-query-v1:
    DEFINE INPUT  PARAM oInput        AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM aOutput       AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM lHasNext      AS LOGICAL    NO-UNDO INITIAL FALSE.
    DEFINE OUTPUT PARAM aExpandables  AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    EMPTY TEMP-TABLE RowErrors.
    EMPTY TEMP-TABLE QuotationProcess.

    DEFINE VARIABLE oRequest   AS JsonAPIRequestParser  NO-UNDO.
    DEFINE VARIABLE iCount     AS INTEGER INITIAL 0     NO-UNDO.

    DEFINE VARIABLE cExcept    AS CHARACTER             NO-UNDO.
    DEFINE VARIABLE cQuery     AS CHARACTER             NO-UNDO.
    DEFINE VARIABLE cQueryName AS CHARACTER             NO-UNDO.
    DEFINE VARIABLE cBy        AS CHARACTER             NO-UNDO.
    DEFINE VARIABLE cMatches   AS CHARACTER             NO-UNDO.

    ASSIGN oRequest = NEW JsonAPIRequestParser(oInput).

    ASSIGN cExcept = JsonAPIUtils:getTableExceptFieldsBySerializedFields(
        TEMP-TABLE QuotationProcess:HANDLE, oRequest:getFields()
    ).
    
    ASSIGN cQuery = 'FOR EACH solicit-cotac NO-LOCK':U.

    IF oRequest:getQueryParams():has("search":U) OR (oRequest:getQueryParams():has("filter":U) AND oRequest:getQueryParams():GetJsonArray("filter":U):getCharacter(1) <> "":U) THEN DO:
        ASSIGN cMatches = IF oRequest:getQueryParams():has("search":U) THEN 
                              oRequest:getQueryParams():GetJsonArray('search':U):getCharacter(1) 
                          ELSE  
                              oRequest:getQueryParams():GetJsonArray('filter':U):getCharacter(1).


        ASSIGN cQuery = cQuery + IF (INDEX(cQuery, "WHERE":U) > 0) THEN ' AND (':U ELSE ' WHERE (':U 
                               + ' STRING(solicit-cotac.cdd-solicit) MATCHES("*' + cMatches + '*") ':U
                               + ') ':U .
    END. 
    ELSE DO:
        ASSIGN cQuery   = buildWhereLogMatches(TEMP-TABLE QuotationProcess:HANDLE, oRequest:getQueryParams(), "":U, cQuery, FALSE)                                 // FUNCTION buildWhereLogMatches NA INCLUDE CDP/UTILS.I
               cBy      = buildByWithOnlyMainTableFields(TEMP-TABLE QuotationProcess:HANDLE, TEMP-TABLE QuotationProcessPersistent:HANDLE, oRequest:getOrder()). // FUNCTION buildByWithOnlyMainTableFields    NA INCLUDE CDP/UTILS.I

    END.

    ASSIGN cQuery = cQuery + cBy.

    DEFINE QUERY findQuery FOR solicit-cotac 
        FIELDS( cdd-solicit cod-usuar-solic cod-usuar-criac dtm-criac dtm-expirac dtm-liber des-solicit log-responde-via-web log-planilha-envda log-confir-entreg log-confir-recebto)
    SCROLLING.

    QUERY findQuery:QUERY-PREPARE(cQuery).
    QUERY findQuery:QUERY-OPEN().
    QUERY findQuery:REPOSITION-TO-ROW(oRequest:getStartRow()).

    REPEAT:

        GET NEXT findQuery.
        IF QUERY findQuery:QUERY-OFF-END THEN LEAVE.

        IF oRequest:getPageSize() EQ iCount THEN DO:
            ASSIGN lHasNext = TRUE.
            LEAVE.
        END.

        CREATE QuotationProcess.
        TEMP-TABLE QuotationProcess:HANDLE:DEFAULT-BUFFER-HANDLE:BUFFER-COPY(
            BUFFER solicit-cotac:HANDLE, cExcept
        ).

        RUN findExtraFields (INPUT cExcept).
        RUN findExpandables (INPUT oRequest:getExpandChar()).

        ASSIGN iCount = iCount + 1.
    END.
    QUERY findQuery:QUERY-CLOSE().

    ASSIGN aOutput = JsonAPIUtils:convertTempTableToJsonArray(
        TEMP-TABLE QuotationProcess:HANDLE, (LENGTH(TRIM(cExcept)) > 0)
    ).
    RUN informationExpandables (INPUT oRequest:getExpandChar(),
                                OUTPUT aExpandables).

    CATCH eSysError AS Progress.Lang.SysError:
        RUN piCreateTechnicalError (eSysError:getMessage(1)).
    END.
    FINALLY: 
        DELETE OBJECT oRequest NO-ERROR.
        DELETE OBJECT (QUERY findQuery:HANDLE) NO-ERROR.
        IF fn-has-row-errors() THEN DO:
            UNDO, RETURN 'NOK':U.
        END.
    END FINALLY.

END PROCEDURE.

/*:T--- PRIVATE PROCEDURES ---*/

/**
* Busca os campos extras que nao pertencem a entidade principal
*/
PROCEDURE findExtraFields PRIVATE:
    DEFINE INPUT  PARAM cExcept  AS CHAR    NO-UNDO.

    IF NOT AVAIL solicit-cotac OR NOT AVAIL QuotationProcess THEN 
        RETURN "NOK":U.

    IF isToReturnTheField("name-do-campo-extra-field":U, cExcept) THEN DO:
        // logica para buscar o campo extra
    END.

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE findExtraFieldsVendor PRIVATE:
    DEFINE INPUT  PARAM cExcept  AS CHAR    NO-UNDO.

    IF NOT AVAIL fornec-solicit-cotac OR NOT AVAIL QuotationProcessVendor THEN 
        RETURN "NOK":U.

    {cdp/findemitente.i fornec-solicit-cotac.cdn-fornec}
    IF AVAIL emitente THEN DO:
        IF isToReturnTheField("nome-abrev":U, cExcept) THEN 
            ASSIGN QuotationProcessVendor.nome-abrev = emitente.nome-abrev.
        
        IF isToReturnTheField("nome-emit":U, cExcept) THEN 
            ASSIGN QuotationProcessVendor.nome-emit = emitente.nome-emit.
       
        IF isToReturnTheField("cgc":U, cExcept) THEN DO:
            ASSIGN QuotationProcessVendor.cgc = emitente.cgc.
        END.
    END.
    
    RETURN "OK":U.
END PROCEDURE.

/**
* Busca as sub-listas (expand=ListaXyz) referentes a entidade principal
*/
PROCEDURE findExpandables PRIVATE:
    DEFINE INPUT  PARAM cExpand  AS CHAR    NO-UNDO.

    IF NOT AVAIL solicit-cotac OR NOT AVAIL QuotationProcess THEN 
        RETURN "NOK":U.

    IF LOOKUP("listaXYZ":U, cExpand) > 0 THEN DO: /* foi enviado parametro para expandir listaXYZ */
        // logica para expandir lista XYZ
    END.

    RETURN "OK":U.
END PROCEDURE.

/**
* Retorna para o chamador a quais sub-listas podem ser expandidas
*/
PROCEDURE informationExpandables PRIVATE:
    DEFINE INPUT  PARAM cExpand       AS CHAR       NO-UNDO.
    DEFINE OUTPUT PARAM aExpandables  AS JsonArray  NO-UNDO.

    aExpandables = NEW JsonArray().

    /* IF INDEX(cExpand, "listaXYZ":U) = 0 THEN
        aExpandables:ADD("listaXYZ":U). */

    RETURN "OK":U.
END PROCEDURE.

PROCEDURE pi-get-rtc-v1:
    DEFINE INPUT  PARAM oInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM aOutput AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    DEFINE VARIABLE oRtc          AS JsonObject NO-UNDO.
    DEFINE VARIABLE l-nt2024002   AS LOGICAL    NO-UNDO.

    EMPTY TEMP-TABLE RowErrors.
    LOG-MANAGER:WRITE-MESSAGE(">>> RTC") NO-ERROR.
    ASSIGN l-nt2024002 = CAN-FIND(FIRST funcao NO-LOCK
        WHERE funcao.cd-funcao = "spp-nt2024002":U
          AND funcao.ativo
    ).
    LOG-MANAGER:WRITE-MESSAGE(">>> l-nt2024002: " + STRING(l-nt2024002)) NO-ERROR.
    

    ASSIGN aOutput = NEW JsonArray().
    ASSIGN oRtc = NEW JsonObject().

    oRtc:ADD("lRTC":U, l-nt2024002).
    aOutput:ADD(oRtc).

    //FINALLY:
    //    DELETE OBJECT oRtc NO-ERROR.
    //END FINALLY.
END PROCEDURE.

PROCEDURE pi-calculate-rtc-v1:
    DEFINE INPUT  PARAM oInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM aOutput AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    DEFINE VARIABLE oRequest         AS JsonAPIRequestParser            NO-UNDO.
    DEFINE VARIABLE oPayload         AS JsonObject                      NO-UNDO.
    DEFINE VARIABLE aTaxes           AS JsonArray                       NO-UNDO.
    DEFINE VARIABLE rCotacaoItem     AS ROWID                           NO-UNDO.
    DEFINE VARIABLE dPrecoFornec     AS DECIMAL                         NO-UNDO.
    DEFINE VARIABLE lPersist         AS LOGICAL                         NO-UNDO INITIAL NO.
    DEFINE VARIABLE key_numero-ordem LIKE cotacao-item.numero-ordem     NO-UNDO.
    DEFINE VARIABLE key_cod-emitente LIKE cotacao-item.cod-emitente     NO-UNDO.
    DEFINE VARIABLE key_it-codigo    LIKE cotacao-item.it-codigo        NO-UNDO.
    DEFINE VARIABLE key_seq-cotac    LIKE cotacao-item.seq-cotac        NO-UNDO.
    DEFINE VARIABLE key_nat-operacao AS CHARACTER                       NO-UNDO.

    EMPTY TEMP-TABLE RowErrors.
    EMPTY TEMP-TABLE ttTributosRT.

    ASSIGN aOutput  = NEW JsonArray()
           oRequest = NEW JsonAPIRequestParser(oInput)
           oPayload = oRequest:getPayload().   /* se não existir: oInput:getJsonObject("payload":U) */

    ASSIGN key_numero-ordem = oPayload:getInteger("orderId":U)
           key_cod-emitente = oPayload:getInteger("vendorId":U)
           key_it-codigo    = oPayload:getCharacter("itemCode":U)
           key_seq-cotac    = oPayload:getInteger("quotationSeq":U)
           key_nat-operacao = oPayload:getCharacter("operationNature":U).

    /* persist = YES: grava o resultado em cotacao-item-trib (usado após salvar a cotação).
       persist = NO ou ausente: só calcula e desfaz tudo. */
    IF oPayload:Has("persist":U) THEN
        ASSIGN lPersist = oPayload:getLogical("persist":U).

    IF oPayload:Has("taxes":U) THEN
        ASSIGN aTaxes = oPayload:getJsonArray("taxes":U).

    /* Regra: só calcula se existir registro em cotacao-item. */
    FOR FIRST cotacao-item NO-LOCK
        WHERE cotacao-item.numero-ordem = key_numero-ordem
          AND cotacao-item.cod-emitente = key_cod-emitente
          AND cotacao-item.it-codigo    = key_it-codigo
          AND cotacao-item.seq-cotac    = key_seq-cotac:
        ASSIGN rCotacaoItem = ROWID(cotacao-item)
               dPrecoFornec = IF oPayload:Has("vendorPrice":U)
                              THEN oPayload:getDecimal("vendorPrice":U)
                              ELSE cotacao-item.preco-fornec.
    END.

    IF TRIM(key_nat-operacao) = "":U THEN
        RUN piAddBusinessError (INPUT "Informe a natureza de operação para calcular os tributos.").
    ELSE IF rCotacaoItem = ? THEN
        RUN piAddBusinessError (INPUT SUBSTITUTE("A ordem &1 não possui cotação para o fornecedor &2. O cálculo dos tributos só está disponível para ordens cotadas.",
                                                 key_numero-ordem, key_cod-emitente)).
    ELSE
        RUN piCalculateRtc (INPUT  rCotacaoItem,
                            INPUT  key_nat-operacao,
                            INPUT  dPrecoFornec,
                            INPUT  aTaxes,
                            INPUT  lPersist,
                            INPUT-OUTPUT aOutput).

    CATCH eSysError AS Progress.Lang.SysError:
        RUN piCreateTechnicalError (eSysError:getMessage(1)).
    END.
    FINALLY:
        DELETE OBJECT oRequest NO-ERROR.
        IF fn-has-row-errors() THEN DO:
            UNDO, RETURN 'NOK':U.
        END.
    END FINALLY.
END PROCEDURE.


PROCEDURE piCalculateRtc PRIVATE:
    DEFINE INPUT        PARAM pRowid   AS ROWID      NO-UNDO.
    DEFINE INPUT        PARAM pNatOper AS CHARACTER  NO-UNDO.
    DEFINE INPUT        PARAM pPreco   AS DECIMAL    NO-UNDO.
    DEFINE INPUT        PARAM pTaxes   AS JsonArray  NO-UNDO.
    DEFINE INPUT        PARAM pPersist AS LOGICAL    NO-UNDO.
    DEFINE INPUT-OUTPUT PARAM aOutput  AS JsonArray  NO-UNDO.

    DEFINE VARIABLE h-ccapi380 AS HANDLE     NO-UNDO.
    DEFINE VARIABLE oTaxIn     AS JsonObject NO-UNDO.
    DEFINE VARIABLE oTaxOut    AS JsonObject NO-UNDO.
    DEFINE VARIABLE iTax       AS INTEGER    NO-UNDO.
    DEFINE VARIABLE cNomTrib   AS CHARACTER  NO-UNDO.
    DEFINE VARIABLE cCodCampo  AS CHARACTER  NO-UNDO.
    DEFINE VARIABLE cConteudo  AS CHARACTER  NO-UNDO.

    DEFINE BUFFER bCotacaoItem FOR cotacao-item.

    calcula-rtc:
    DO TRANSACTION ON ERROR undo calcula-rtc, leave calcula-rtc:

        /* Modo calcular: precisa alterar o preço, então trava (sem espera).
           Modo gravar: o preço já foi salvo pela rotina padrão; só lê. */
        IF pPersist THEN
            FIND FIRST bCotacaoItem NO-LOCK
                 WHERE ROWID(bCotacaoItem) = pRowid NO-ERROR.
        ELSE
            FIND FIRST bCotacaoItem EXCLUSIVE-LOCK
                 WHERE ROWID(bCotacaoItem) = pRowid NO-WAIT NO-ERROR.

        IF LOCKED bCotacaoItem THEN DO:
            RUN piAddBusinessError (INPUT "A cotação está em uso por outro usuário. Tente novamente em instantes.").
            UNDO calcula-rtc, LEAVE calcula-rtc.
        END.
        IF NOT AVAILABLE bCotacaoItem THEN DO:
            RUN piAddBusinessError (INPUT "Cotação não encontrada.").
            UNDO calcula-rtc, LEAVE calcula-rtc.
        END.

        /* 1) Preço do fornecedor da tela (só no modo calcular) */
        IF NOT pPersist THEN
            ASSIGN bCotacaoItem.preco-fornec = pPreco.

        /* 2) A tela é a verdade: remove os campos de ENTRADA gravados... */
        FOR EACH cotacao-item-trib EXCLUSIVE-LOCK
           WHERE cotacao-item-trib.numero-ordem = bCotacaoItem.numero-ordem
             AND cotacao-item-trib.cod-emitente = bCotacaoItem.cod-emitente
             AND cotacao-item-trib.it-codigo    = bCotacaoItem.it-codigo
             AND cotacao-item-trib.seq-cotac    = bCotacaoItem.seq-cotac:

            IF LOOKUP(cotacao-item-trib.nom-trib,"CBS,IBS UF,IBS Mun,IS":U) > 0
           AND LOOKUP(cotacao-item-trib.cod-campo,"BASE,VALOR,COD TRIB":U) = 0 THEN
                DELETE cotacao-item-trib.
        END.

        /* 3) ...e grava os informados na tela. Se nada foi informado, a RT busca os padrões. */
        IF VALID-OBJECT(pTaxes) THEN DO iTax = 1 TO pTaxes:LENGTH:
            ASSIGN oTaxIn    = pTaxes:getJsonObject(iTax)
                   cNomTrib  = oTaxIn:getCharacter("taxName":U)
                   cCodCampo = oTaxIn:getCharacter("fieldCode":U)
                   cConteudo = oTaxIn:getCharacter("value":U).

            IF LOOKUP(cNomTrib,"CBS,IBS UF,IBS Mun,IS":U) = 0
            OR LOOKUP(cCodCampo,"BASE,VALOR,COD TRIB":U) <> 0 THEN
                NEXT.

            RUN piUpsertTrib (INPUT bCotacaoItem.numero-ordem,
                              INPUT bCotacaoItem.cod-emitente,
                              INPUT bCotacaoItem.it-codigo,
                              INPUT bCotacaoItem.seq-cotac,
                              INPUT cNomTrib,
                              INPUT cCodCampo,
                              INPUT cConteudo).
        END.

        /* 4) A ccapi380 só calcula (lê o que acabamos de gravar, na mesma sessão) */
        RUN ccp/ccapi380.p PERSISTENT SET h-ccapi380.

        log-manager:write-message(">>> chamada ccapi380") no-error.
        RUN calculaTributosRT IN h-ccapi380 (INPUT "cotacao-item":U,
                                             INPUT pRowid,
                                             INPUT pNatOper,
                                             OUTPUT TABLE ttTributosRT).

        /* NÃO apagar oTaxOut: o array guarda a referência do objeto. */
        FOR EACH ttTributosRT NO-LOCK:
            ASSIGN oTaxOut = NEW JsonObject().
            oTaxOut:ADD("orderId":U,      ttTributosRT.numero-ordem).
            oTaxOut:ADD("vendorId":U,     ttTributosRT.cod-emitente).
            oTaxOut:ADD("itemCode":U,     ttTributosRT.it-codigo).
            oTaxOut:ADD("quotationSeq":U, ttTributosRT.seq-cotac).
            oTaxOut:ADD("taxName":U,      ttTributosRT.nom-trib).
            oTaxOut:ADD("fieldCode":U,    ttTributosRT.cod-campo).
            oTaxOut:ADD("value":U,        ttTributosRT.cod-conteudo).
            aOutput:ADD(oTaxOut).
        END.

        /* 5) Modo gravar: guarda TUDO o que a ccapi380 devolveu (entradas + COD TRIB, BASE,
              VALOR, ALIQ EFETIVA...) e a natureza. O COMMIT acontece ao sair do bloco. */
        IF pPersist THEN DO:
            FOR EACH ttTributosRT NO-LOCK:
                RUN piUpsertTrib (INPUT bCotacaoItem.numero-ordem,
                                  INPUT bCotacaoItem.cod-emitente,
                                  INPUT bCotacaoItem.it-codigo,
                                  INPUT bCotacaoItem.seq-cotac,
                                  INPUT ttTributosRT.nom-trib,
                                  INPUT ttTributosRT.cod-campo,
                                  INPUT ttTributosRT.cod-conteudo).
            END.

            RUN piUpsertTrib (INPUT bCotacaoItem.numero-ordem,
                              INPUT bCotacaoItem.cod-emitente,
                              INPUT bCotacaoItem.it-codigo,
                              INPUT bCotacaoItem.seq-cotac,
                              INPUT "NATUREZA":U,
                              INPUT "NATUREZA":U,
                              INPUT pNatOper).
        END.
        ELSE
            /* Modo calcular: SEMPRE desfaz, nada fica gravado. */
            UNDO calcula-rtc, LEAVE calcula-rtc.
    END.

    FINALLY:
        IF VALID-HANDLE(h-ccapi380) THEN DO:
            DELETE PROCEDURE h-ccapi380 NO-ERROR.
            ASSIGN h-ccapi380 = ?.
        END.
    END FINALLY.
END PROCEDURE.


PROCEDURE piUpsertTrib PRIVATE:
    DEFINE INPUT PARAM pOrdem    LIKE cotacao-item-trib.numero-ordem NO-UNDO.
    DEFINE INPUT PARAM pEmitente LIKE cotacao-item-trib.cod-emitente NO-UNDO.
    DEFINE INPUT PARAM pItem     LIKE cotacao-item-trib.it-codigo    NO-UNDO.
    DEFINE INPUT PARAM pSeq      LIKE cotacao-item-trib.seq-cotac    NO-UNDO.
    DEFINE INPUT PARAM pNomTrib  AS CHARACTER                        NO-UNDO.
    DEFINE INPUT PARAM pCampo    AS CHARACTER                        NO-UNDO.
    DEFINE INPUT PARAM pConteudo AS CHARACTER                        NO-UNDO.

    FIND FIRST cotacao-item-trib EXCLUSIVE-LOCK
         WHERE cotacao-item-trib.numero-ordem = pOrdem
           AND cotacao-item-trib.cod-emitente = pEmitente
           AND cotacao-item-trib.it-codigo    = pItem
           AND cotacao-item-trib.seq-cotac    = pSeq
           AND cotacao-item-trib.nom-trib     = pNomTrib
           AND cotacao-item-trib.cod-campo    = pCampo NO-ERROR.

    IF NOT AVAILABLE cotacao-item-trib THEN DO:
        CREATE cotacao-item-trib.
        ASSIGN cotacao-item-trib.numero-ordem = pOrdem
               cotacao-item-trib.cod-emitente = pEmitente
               cotacao-item-trib.it-codigo    = pItem
               cotacao-item-trib.seq-cotac    = pSeq
               cotacao-item-trib.nom-trib     = pNomTrib
               cotacao-item-trib.cod-campo    = pCampo.
    END.

    ASSIGN cotacao-item-trib.cod-conteudo = pConteudo.
END PROCEDURE.

PROCEDURE pi-suggest-rtc-rates-v1:
    DEFINE INPUT  PARAM oInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM aOutput AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    DEFINE VARIABLE oRequest         AS JsonAPIRequestParser         NO-UNDO.
    DEFINE VARIABLE oRate            AS JsonObject                   NO-UNDO.
    DEFINE VARIABLE h-imapi017       AS HANDLE                       NO-UNDO.
    DEFINE VARIABLE iTipo            AS INTEGER                      NO-UNDO.
    DEFINE VARIABLE cCodEstabel      AS CHARACTER                    NO-UNDO.
    DEFINE VARIABLE cFieldCode       AS CHARACTER                    NO-UNDO.
    DEFINE VARIABLE cTaxName         AS CHARACTER                    NO-UNDO.
    DEFINE VARIABLE key_numero-ordem LIKE ordem-compra.numero-ordem  NO-UNDO.
    DEFINE VARIABLE key_cod-emitente LIKE emitente.cod-emitente      NO-UNDO.
    DEFINE VARIABLE key_it-codigo    LIKE ITEM.it-codigo             NO-UNDO.
    DEFINE VARIABLE key_nat-operacao LIKE natur-oper.nat-operacao    NO-UNDO.

    EMPTY TEMP-TABLE RowErrors.

    ASSIGN aOutput  = NEW JsonArray()
           oRequest = NEW JsonAPIRequestParser(oInput).

    /* Posição 1 é o nome da rota (rtcrates); os parâmetros começam na 2 */
    ASSIGN key_numero-ordem = INTEGER(fn-get-id-from-path(oRequest,2))
           key_cod-emitente = INTEGER(fn-get-id-from-path(oRequest,3))
           key_it-codigo    = fn-get-id-from-path(oRequest,4)
           key_nat-operacao = fn-get-id-from-path(oRequest,5).

    /* O estabelecimento vem da ordem de compra (mesma fonte da ccapi380) */
    FOR FIRST ordem-compra NO-LOCK
        WHERE ordem-compra.numero-ordem = key_numero-ordem:
        ASSIGN cCodEstabel = ordem-compra.cod-estabel.
    END.

    IF TRIM(key_nat-operacao) = "":U THEN
        RUN piAddBusinessError (INPUT "Informe a natureza de operação.").
    ELSE IF cCodEstabel = "":U THEN
        RUN piAddBusinessError (INPUT SUBSTITUTE("Ordem de compra &1 não encontrada.", key_numero-ordem)).
    ELSE IF NOT CAN-FIND(FIRST ITEM NO-LOCK WHERE ITEM.it-codigo = key_it-codigo) THEN
        RUN piAddBusinessError (INPUT SUBSTITUTE("Item &1 não encontrado.", key_it-codigo)).
    ELSE DO:
        RUN imp/imapi017.p PERSISTENT SET h-imapi017.

        DO iTipo = 1 TO 4:   /* 1-CBS 2-IBS UF 3-IBS Mun 4-IS */
            RUN pi-sugere-aliquotas IN h-imapi017 (INPUT  iTipo,
                                                   INPUT  cCodEstabel,
                                                   INPUT  key_nat-operacao,
                                                   INPUT  key_it-codigo,
                                                   INPUT  key_cod-emitente,
                                                   OUTPUT TABLE ttTributoImport).

            FOR EACH ttTributoImport NO-LOCK:

                CASE ttTributoImport.cod-campo:
                    WHEN "dAliq":U        THEN ASSIGN cFieldCode = "ALIQUOTA":U.
                    WHEN "dPercRed":U     THEN ASSIGN cFieldCode = "ALIQ RED":U.
                    WHEN "dAliqEspecUN":U THEN ASSIGN cFieldCode = "ALIQ ESPEC UN":U.
                    WHEN "cUnTrib":U      THEN ASSIGN cFieldCode = "UN TRIBUT":U.
                    WHEN "dQtdeTrib":U    THEN ASSIGN cFieldCode = "QTDE TRIBUT":U.
                    OTHERWISE                  ASSIGN cFieldCode = "":U.
                END CASE.

                IF cFieldCode = "":U THEN NEXT.

                ASSIGN cTaxName = IF ttTributoImport.nom-trib = "IBS MUN":U
                                  THEN "IBS Mun":U
                                  ELSE ttTributoImport.nom-trib.

                /* NÃO apagar oRate: o array guarda a referência do objeto. */
                ASSIGN oRate = NEW JsonObject().
                oRate:ADD("taxName":U,   cTaxName).
                oRate:ADD("fieldCode":U, cFieldCode).
                oRate:ADD("value":U,     ttTributoImport.cod-conteudo).
                aOutput:ADD(oRate).
            END.
        END.
    END.

    CATCH eSysError AS Progress.Lang.SysError:
        RUN piCreateTechnicalError (eSysError:getMessage(1)).
    END.
    FINALLY:
        DELETE OBJECT oRequest NO-ERROR.
        IF VALID-HANDLE(h-imapi017) THEN DO:
            DELETE PROCEDURE h-imapi017 NO-ERROR.
            ASSIGN h-imapi017 = ?.
        END.
        IF fn-has-row-errors() THEN DO:
            UNDO, RETURN 'NOK':U.
        END.
    END FINALLY.
END PROCEDURE.


PROCEDURE pi-get-saved-rtc-v1:
    DEFINE INPUT  PARAM oInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM aOutput AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    DEFINE VARIABLE oRequest         AS JsonAPIRequestParser         NO-UNDO.
    DEFINE VARIABLE oRow             AS JsonObject                   NO-UNDO.
    DEFINE VARIABLE key_numero-ordem LIKE cotacao-item-trib.numero-ordem NO-UNDO.
    DEFINE VARIABLE key_cod-emitente LIKE cotacao-item-trib.cod-emitente NO-UNDO.
    DEFINE VARIABLE key_it-codigo    LIKE cotacao-item-trib.it-codigo    NO-UNDO.
    DEFINE VARIABLE key_seq-cotac    LIKE cotacao-item-trib.seq-cotac    NO-UNDO.

    EMPTY TEMP-TABLE RowErrors.

    ASSIGN aOutput  = NEW JsonArray()
           oRequest = NEW JsonAPIRequestParser(oInput).

    ASSIGN key_numero-ordem = INTEGER(fn-get-id-from-path(oRequest,2))
           key_cod-emitente = INTEGER(fn-get-id-from-path(oRequest,3))
           key_it-codigo    = fn-get-id-from-path(oRequest,4)
           key_seq-cotac    = INTEGER(fn-get-id-from-path(oRequest,5)).

    FOR EACH cotacao-item-trib NO-LOCK
       WHERE cotacao-item-trib.numero-ordem = key_numero-ordem
         AND cotacao-item-trib.cod-emitente = key_cod-emitente
         AND cotacao-item-trib.it-codigo    = key_it-codigo
         AND cotacao-item-trib.seq-cotac    = key_seq-cotac:

        /* NÃO apagar oRow: o array guarda a referência do objeto. */
        ASSIGN oRow = NEW JsonObject().
        oRow:ADD("taxName":U,   cotacao-item-trib.nom-trib).
        oRow:ADD("fieldCode":U, cotacao-item-trib.cod-campo).
        oRow:ADD("value":U,     cotacao-item-trib.cod-conteudo).
        aOutput:ADD(oRow).
    END.

    CATCH eSysError AS Progress.Lang.SysError:
        RUN piCreateTechnicalError (eSysError:getMessage(1)).
    END.
    FINALLY:
        DELETE OBJECT oRequest NO-ERROR.
        IF fn-has-row-errors() THEN DO:
            UNDO, RETURN 'NOK':U.
        END.
    END FINALLY.
END PROCEDURE.


PROCEDURE piEnrichRtcPrice PRIVATE:
    DEFINE INPUT-OUTPUT PARAM aRows AS JsonArray NO-UNDO.

    DEFINE VARIABLE oRow       AS JsonObject NO-UNDO.
    DEFINE VARIABLE i          AS INTEGER    NO-UNDO.
    DEFINE VARIABLE dTotal     AS DECIMAL    NO-UNDO.
    DEFINE VARIABLE dValor     AS DECIMAL    NO-UNDO.
    DEFINE VARIABLE dPreco     AS DECIMAL    NO-UNDO.
    DEFINE VARIABLE lTemTrib   AS LOGICAL    NO-UNDO.
    DEFINE VARIABLE iOrdem     AS INTEGER    NO-UNDO.
    DEFINE VARIABLE iEmitente  AS INTEGER    NO-UNDO.
    DEFINE VARIABLE cItem      AS CHARACTER  NO-UNDO.
    DEFINE VARIABLE iSeq       AS INTEGER    NO-UNDO.

    IF NOT CAN-FIND(FIRST funcao NO-LOCK
                    WHERE funcao.cd-funcao = "spp-nt2024002":U
                      AND funcao.ativo) THEN
        RETURN.

    DO i = 1 TO aRows:LENGTH:
        ASSIGN oRow = aRows:getJsonObject(i).

        /* Nomes serializados usados pelo front. Se algum não vier (filtro de campos), pula. */
        IF NOT (oRow:Has("purchaseRequisition":U) AND oRow:Has("vendor":U)
            AND oRow:Has("item":U) AND oRow:Has("seqQuotation":U)
            AND oRow:Has("vendorPrice":U)) THEN NEXT.

        ASSIGN iOrdem    = oRow:getInteger("purchaseRequisition":U)
               iEmitente = oRow:getInteger("vendor":U)
               cItem     = oRow:getCharacter("item":U)
               iSeq      = oRow:getInteger("seqQuotation":U)
               dPreco    = oRow:getDecimal("vendorPrice":U)
               dTotal    = 0
               lTemTrib  = NO.

        FOR EACH cotacao-item-trib NO-LOCK
           WHERE cotacao-item-trib.numero-ordem = iOrdem
             AND cotacao-item-trib.cod-emitente = iEmitente
             AND cotacao-item-trib.it-codigo    = cItem
             AND cotacao-item-trib.seq-cotac    = iSeq
             AND cotacao-item-trib.cod-campo    = "VALOR":U:

            IF LOOKUP(cotacao-item-trib.nom-trib,"CBS,IBS UF,IBS Mun,IS":U) = 0 THEN NEXT.

            /* cod-conteudo foi gerado em sessão do servidor; DECIMAL() usa o mesmo formato */
            ASSIGN dValor = DECIMAL(cotacao-item-trib.cod-conteudo) NO-ERROR.
            IF ERROR-STATUS:ERROR THEN NEXT.

            ASSIGN dTotal   = dTotal + dValor
                   lTemTrib = YES.
        END.

        IF lTemTrib THEN
            oRow:ADD("rtcPrice":U, dPreco + dTotal).
    END.
END PROCEDURE.


PROCEDURE piAddBusinessError PRIVATE:
    DEFINE INPUT PARAM pDescription AS CHARACTER NO-UNDO.

    CREATE RowErrors.
    ASSIGN RowErrors.ErrorSequence    = 1
           RowErrors.ErrorNumber      = 17006
           RowErrors.ErrorDescription = pDescription
           RowErrors.ErrorType        = "EMS":U
           RowErrors.ErrorSubType     = "ERROR":U.
END PROCEDURE.

PROCEDURE pi-get-vendors-v1:
    DEFINE INPUT  PARAM oInput        AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM aOutput       AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM lHasNext      AS LOGICAL    NO-UNDO INITIAL FALSE.
    DEFINE OUTPUT PARAM aExpandables  AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    EMPTY TEMP-TABLE RowErrors.
    
    DEFINE VARIABLE oRequest   AS JsonAPIRequestParser  NO-UNDO.
    DEFINE VARIABLE iCount     AS INTEGER INITIAL 0     NO-UNDO.

    DEFINE VARIABLE cExcept    AS CHARACTER             NO-UNDO.
    DEFINE VARIABLE cQuery     AS CHARACTER             NO-UNDO.
    DEFINE VARIABLE cBy        AS CHARACTER             NO-UNDO.

    DEFINE VARIABLE key_cdd-solicit AS DECIMAL          NO-UNDO.
    DEFINE VARIABLE key_cdn-fornec  AS INTEGER          NO-UNDO.

    ASSIGN oRequest = NEW JsonAPIRequestParser(oInput).

    ASSIGN key_cdd-solicit = DECIMAL(fn-get-id-from-path(oRequest,1)).
    RUN validateQuotationProcess (INPUT key_cdd-solicit).
    
    IF oRequest:getPathParams():LENGTH > 2 THEN DO:
        ASSIGN key_cdn-fornec  = INTEGER(fn-get-id-from-path(oRequest,3)).
        RUN validateVendorQuotationProcess (INPUT key_cdd-solicit, key_cdn-fornec).
    END.
    
    IF fn-has-row-errors() THEN DO:
        UNDO, RETURN 'NOK':U.
    END.
    
    ASSIGN cExcept = JsonAPIUtils:getTableExceptFieldsBySerializedFields(
        TEMP-TABLE QuotationProcessVendor:HANDLE, oRequest:getFields()
    ).
    
    ASSIGN cQuery = 'FOR EACH fornec-solicit-cotac NO-LOCK':U
                  + ' WHERE fornec-solicit-cotac.cdd-solicit = ':U + STRING(key_cdd-solicit).
    IF key_cdn-fornec > 0 THEN DO:
        ASSIGN cQuery = cQuery + ' AND fornec-solicit-cotac.cdn-fornec = ':U + STRING(key_cdn-fornec).
    END.

    
    ASSIGN cQuery   = buildWhereLogMatches(TEMP-TABLE QuotationProcessVendor:HANDLE, oRequest:getQueryParams(), "":U, cQuery, FALSE)                                 // FUNCTION buildWhereLogMatches NA INCLUDE CDP/UTILS.I
           cBy      = buildByWithOnlyMainTableFields(TEMP-TABLE QuotationProcessVendor:HANDLE, TEMP-TABLE QuotationProcessVendorPersistent:HANDLE, oRequest:getOrder()). // FUNCTION buildByWithOnlyMainTableFields    NA INCLUDE CDP/UTILS.I
 
    ASSIGN cQuery = cQuery + cBy.

    DEFINE QUERY findQuery FOR fornec-solicit-cotac SCROLLING.

    QUERY findQuery:QUERY-PREPARE(cQuery).
    QUERY findQuery:QUERY-OPEN().
    QUERY findQuery:REPOSITION-TO-ROW(oRequest:getStartRow()).

    REPEAT:

        GET NEXT findQuery.
        IF QUERY findQuery:QUERY-OFF-END THEN LEAVE.

        IF oRequest:getPageSize() EQ iCount THEN DO:
            ASSIGN lHasNext = TRUE.
            LEAVE.
        END.

        CREATE QuotationProcessVendor.
        TEMP-TABLE QuotationProcessVendor:HANDLE:DEFAULT-BUFFER-HANDLE:BUFFER-COPY(
            BUFFER fornec-solicit-cotac:HANDLE, cExcept
            ).
        ASSIGN QuotationProcessVendor.l-nt2024002 = CAN-FIND(FIRST funcao NO-LOCK
            WHERE funcao.cd-funcao = "spp-nt2024002":U
              AND funcao.ativo).

        RUN findExtraFieldsVendor (INPUT cExcept).

        ASSIGN iCount = iCount + 1.
    END.
    QUERY findQuery:QUERY-CLOSE().

    ASSIGN aOutput = JsonAPIUtils:convertTempTableToJsonArray(
        TEMP-TABLE QuotationProcessVendor:HANDLE, (LENGTH(TRIM(cExcept)) > 0)
    ).

    RUN informationExpandables (INPUT oRequest:getExpandChar(),
                                OUTPUT aExpandables).
        
    CATCH eSysError AS Progress.Lang.SysError:
        RUN piCreateTechnicalError (eSysError:getMessage(1)).
    END.
    FINALLY: 
        DELETE OBJECT oRequest NO-ERROR.
        DELETE OBJECT (QUERY findQuery:HANDLE) NO-ERROR.
        IF fn-has-row-errors() THEN DO:
            UNDO, RETURN 'NOK':U.
        END.
    END FINALLY.

END PROCEDURE.

PROCEDURE pi-get-vendor-quotations-v1:
    DEFINE INPUT  PARAM oInput        AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM aOutput       AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM lHasNext      AS LOGICAL    NO-UNDO INITIAL FALSE.
    DEFINE OUTPUT PARAM aExpandables  AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    EMPTY TEMP-TABLE RowErrors.
    
    DEFINE VARIABLE oRequest                       AS JsonAPIRequestParser NO-UNDO.
    DEFINE VARIABLE cExcept                        AS CHARACTER            NO-UNDO.
    DEFINE VARIABLE cSearch                        AS CHARACTER            NO-UNDO.  
    DEFINE VARIABLE iVisualizarOrdens              AS INTEGER              NO-UNDO.
    DEFINE VARIABLE key_cdn-fornec                 AS INTEGER              NO-UNDO.
    DEFINE VARIABLE key_cdd-solicit                AS DECIMAL              NO-UNDO. 
    DEFINE VARIABLE h-fchmatenterpackagequotations AS HANDLE               NO-UNDO.

    ASSIGN oRequest = NEW JsonAPIRequestParser(oInput).

    ASSIGN key_cdd-solicit = DECIMAL(fn-get-id-from-path(oRequest,1)).
    RUN validateQuotationProcess (INPUT key_cdd-solicit).
    
    IF oRequest:getPathParams():LENGTH > 2 THEN DO:
        ASSIGN key_cdn-fornec  = INTEGER(fn-get-id-from-path(oRequest,3)).
        RUN validateVendorQuotationProcess (INPUT key_cdd-solicit, key_cdn-fornec).
    END.
        
    IF fn-has-row-errors() THEN DO:
        UNDO, RETURN 'NOK':U.
    END.
    
    ASSIGN cExcept = JsonAPIUtils:getTableExceptFieldsBySerializedFields(
        TEMP-TABLE VendorQuotationsByProcess:HANDLE, oRequest:getFields()
    ).
    
    ASSIGN iVisualizarOrdens = 2.
    IF oRequest:getQueryParams():has("onlyWithoutQuotation":U) AND 
       oRequest:getQueryParams():GetJsonArray("onlyWithoutQuotation":U):GetCharacter(1) = 'true' THEN 
       ASSIGN iVisualizarOrdens = 1.
       
    IF oRequest:getQueryParams():has("search":U) OR (oRequest:getQueryParams():has("filter":U) AND oRequest:getQueryParams():GetJsonArray("filter":U):getCharacter(1) <> "":U) THEN DO:
        ASSIGN cSearch = IF oRequest:getQueryParams():has("search":U) THEN 
                            oRequest:getQueryParams():GetJsonArray('search':U):getCharacter(1) 
                         ELSE  
                            oRequest:getQueryParams():GetJsonArray('filter':U):getCharacter(1).
    END.
       
    RUN fch/fchmat/fchmatenterpackagequotations.p PERSISTENT SET h-fchmatenterpackagequotations.
    RUN getQuotationsByQuotationProcess IN h-fchmatenterpackagequotations (INPUT key_cdd-solicit,
                                                                           INPUT key_cdn-fornec,
                                                                           INPUT iVisualizarOrdens,
                                                                           INPUT cSearch,
                                                                           OUTPUT TABLE ttQuotations).
                                                                             
    FOR EACH ttQuotations NO-LOCK:
        CREATE VendorQuotationsByProcess.
        BUFFER-COPY ttQuotations TO VendorQuotationsByProcess NO-ERROR.
        FOR FIRST ITEM fields(inform-compl) NO-LOCK WHERE ITEM.it-codigo = ttQuotations.it-codigo:
            ASSIGN VendorQuotationsByProcess.inform-compl = ITEM.inform-compl.
        END.
    END.

    ASSIGN aOutput = JsonAPIUtils:convertTempTableToJsonArray(
        TEMP-TABLE VendorQuotationsByProcess:HANDLE, (LENGTH(TRIM(cExcept)) > 0)
    ).
    
    RUN piEnrichRtcPrice (INPUT-OUTPUT aOutput).

    RUN informationExpandables (INPUT oRequest:getExpandChar(),
                                OUTPUT aExpandables).
        
    CATCH eSysError AS Progress.Lang.SysError:
        RUN piCreateTechnicalError (eSysError:getMessage(1)).
    END.
    FINALLY: 
        DELETE OBJECT oRequest NO-ERROR.
        DELETE PROCEDURE h-fchmatenterpackagequotations NO-ERROR.
        IF fn-has-row-errors() THEN DO:
            UNDO, RETURN 'NOK':U.
        END.
    END FINALLY.

END PROCEDURE.

PROCEDURE validateQuotationProcess:
    DEFINE INPUT  PARAMETER pCddSolicit AS DECIMAL NO-UNDO.
    
    DEFINE VARIABLE h-boin01028 AS HANDLE NO-UNDO.
    
    RUN inbo/boin01028.p PERSISTENT SET h-boin01028.
    RUN emptyRowErrors IN h-boin01028.
    RUN findByKey IN h-boin01028 (INPUT pCddSolicit).
    IF RETURN-VALUE = "NOK":U THEN
        RUN getRowErrors IN h-boin01028(OUTPUT TABLE RowErrors APPEND).
    
    DELETE PROCEDURE h-boin01028.
    ASSIGN h-boin01028 = ?.
    
    RETURN "OK":U.
END PROCEDURE.

PROCEDURE validateVendorQuotationProcess:
    DEFINE INPUT  PARAMETER pCddSolicit AS DECIMAL NO-UNDO.
    DEFINE INPUT  PARAMETER pCdnFornec  AS INTEGER NO-UNDO.
    
    DEFINE VARIABLE h-boin01030 AS HANDLE NO-UNDO.
    
    RUN inbo/boin01030.p PERSISTENT SET h-boin01030.
    RUN emptyRowErrors IN h-boin01030.
    RUN findByKey IN h-boin01030 (INPUT pCddSolicit,
                                  INPUT pCdnFornec).
    IF RETURN-VALUE = "NOK":U THEN
        RUN getRowErrors IN h-boin01030 (OUTPUT TABLE RowErrors APPEND).
       
    DELETE PROCEDURE h-boin01030.
    ASSIGN h-boin01030 = ?.
    
    RETURN "OK":U.
END PROCEDURE.


PROCEDURE pi-get-last-purchases-v1:
    DEFINE INPUT  PARAM oInput        AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAM aOutput       AS JsonArray  NO-UNDO.
    DEFINE OUTPUT PARAM TABLE FOR RowErrors.

    EMPTY TEMP-TABLE RowErrors.
    
    DEFINE VARIABLE oRequest                AS JsonAPIRequestParser        NO-UNDO.
    DEFINE VARIABLE cExcept                 AS CHARACTER                   NO-UNDO.
    DEFINE VARIABLE key_it-codigo           LIKE ITEM.it-codigo            NO-UNDO.
    DEFINE VARIABLE key_numero-ordem        LIKE ordem-compra.numero-ordem NO-UNDO.
    DEFINE VARIABLE key_un                  AS CHARACTER                   NO-UNDO.
    DEFINE VARIABLE key_cdn-fornec          AS INTEGER                     NO-UNDO.
    DEFINE VARIABLE cCodEstabel             AS CHARACTER                   NO-UNDO.
    DEFINE VARIABLE h-boin082fx             AS HANDLE                      NO-UNDO.
    
    ASSIGN oRequest = NEW JsonAPIRequestParser(oInput).

    ASSIGN key_it-codigo    = fn-get-id-from-path(oRequest,2).
    ASSIGN key_numero-ordem = integer(fn-get-id-from-path(oRequest,3)).
    ASSIGN key_un           = fn-get-id-from-path(oRequest,4).
    ASSIGN key_cdn-fornec   = integer(fn-get-id-from-path(oRequest,5)).
    
    //Busca estabelec
    FOR FIRST ordem-compra FIELDS(cod-estabel) NO-LOCK WHERE ordem-compra.numero-ordem = key_numero-ordem:
        ASSIGN cCodEstabel = ordem-compra.cod-estabel.
    END.
    
    ASSIGN cExcept = JsonAPIUtils:getTableExceptFieldsBySerializedFields(
        TEMP-TABLE VendorQuotationsByProcess:HANDLE, oRequest:getFields()
    ).
    
    //Ultimas compras fornec
    IF NOT VALID-HANDLE(h-boin082fx) THEN
        RUN inbo/boin082fx.p PERSISTENT SET h-boin082fx.

    RUN getNumLastPurchaseOfItemVendor IN h-boin082fx (INPUT key_numero-ordem,
                                                       INPUT key_it-codigo,
                                                       INPUT key_un,
                                                       INPUT key_cdn-fornec,
                                                       OUTPUT TABLE ttNumLastPurchaseOfItem,
                                                       OUTPUT TABLE RowErrors).
                                                       
    FOR EACH ttNumLastPurchaseOfItem NO-LOCK:
        CREATE ttLastPurchaseOfItemVendor.
        BUFFER-COPY ttNumLastPurchaseOfItem TO ttLastPurchaseOfItemVendor NO-ERROR.
        ASSIGN ttLastPurchaseOfItemVendor.typeLastPurchase = "vendor".
    END.
    
    //Ultimas compras item
    RUN getNumLastPurchaseOfItem IN h-boin082fx (INPUT key_numero-ordem,
                                                 INPUT cCodEstabel,
                                                 INPUT key_it-codigo,
                                                 OUTPUT TABLE ttLastPurchaseOfItem,
                                                 OUTPUT TABLE RowErrors).
                                                 
    FOR EACH ttLastPurchaseOfItem NO-LOCK:
        CREATE ttLastPurchaseOfItemVendor.
        BUFFER-COPY ttLastPurchaseOfItem TO ttLastPurchaseOfItemVendor NO-ERROR.
        ASSIGN ttLastPurchaseOfItemVendor.typeLastPurchase = "item".
    END.
    
    ASSIGN aOutput = JsonAPIUtils:convertTempTableToJsonArray(
        TEMP-TABLE ttLastPurchaseOfItemVendor:HANDLE, (LENGTH(TRIM(cExcept)) > 0)
    ).
    
    CATCH eSysError AS Progress.Lang.SysError:
        RUN piCreateTechnicalError (eSysError:getMessage(1)).
    END.
    FINALLY: 
        DELETE OBJECT oRequest NO-ERROR.
        IF VALID-HANDLE(h-boin082fx) THEN DO:
            DELETE PROCEDURE h-boin082fx.
            ASSIGN h-boin082fx = ?.
        END.
        IF fn-has-row-errors() THEN DO:
            UNDO, RETURN 'NOK':U.
        END.
    END FINALLY.

END PROCEDURE.
